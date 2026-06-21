import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/models/product.dart';

final _sb = Supabase.instance.client;

class ProductService {

  // ── AMBIL SEMUA PRODUK AKTIF ──────────────────────
  /// [sortBy] : 'terbaru' | 'terlaris' | 'termurah' | 'termahal'
  Future<List<Map<String, dynamic>>> getProdukAktif({
    String? kategori,
    String? search,
    bool? exportReady,
    int limit = 20,
    int offset = 0,
    String sortBy = 'terbaru',
  }) async {
    var query = _sb.from('produk').select('''
      id, nama_produk, harga, stok, kategori, deskripsi,
      foto_urls, export_ready, rating_avg, jumlah_ulasan, terjual_count,
      created_at,
      pemilik_usaha!inner(nama_usaha, kecamatan, rating_toko,
        users!inner(nama, foto_url))
    ''').eq('status', 'aktif');

    if (kategori != null) query = query.eq('kategori', kategori);
    if (exportReady == true) query = query.eq('export_ready', true);
    if (search != null && search.isNotEmpty) {
      query = query.ilike('nama_produk', '%$search%');
    }

    final String orderCol;
    final bool ascending;
    switch (sortBy) {
      case 'terlaris': orderCol = 'terjual_count'; ascending = false; break;
      case 'termurah': orderCol = 'harga';      ascending = true;  break;
      case 'termahal': orderCol = 'harga';      ascending = false; break;
      default:         orderCol = 'created_at'; ascending = false; break;
    }

    final data = await query
        .order(orderCol, ascending: ascending)
        .range(offset, offset + limit - 1);
    return List<Map<String, dynamic>>.from(data);
  }

  // ── AMBIL DETAIL PRODUK ───────────────────────────
  Future<Map<String, dynamic>> getProdukById(String id) async {
    final data = await _sb.from('produk').select('''
      *, pemilik_usaha!inner(id, user_id, nama_usaha, kecamatan, kabupaten, provinsi,
        rating_toko, total_ulasan,
        users!inner(nama, foto_url))
    ''').eq('id', id).maybeSingle();

    if (data == null) throw Exception('Produk tidak ditemukan');

    // Load support_cod separately — column added by migration 20260527_cod_payment.sql
    // Falls back to false silently if migration hasn't been run yet
    try {
      final pemilikId = data['pemilik_id'] as String?;
      if (pemilikId != null) {
        final cod = await _sb
            .from('pemilik_usaha')
            .select('support_cod')
            .eq('id', pemilikId)
            .maybeSingle();
        if (cod != null && data['pemilik_usaha'] is Map) {
          (data['pemilik_usaha'] as Map)['support_cod'] = cod['support_cod'];
        }
      }
    } catch (_) {}

    return Map<String, dynamic>.from(data);
  }

  // ── TAMBAH PRODUK BARU ────────────────────────────
  Future<({String id, bool photosUploaded})> tambahProduk({
    required Map<String, dynamic> data,
    required List<XFile> fotos,
  }) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak valid. Silakan login kembali.');

    final pemilikId = await _getPemilikId(uid);
    if (pemilikId == null) {
      throw Exception(
        'Profil toko tidak ditemukan. Pastikan akun pengrajin Anda sudah lengkap.',
      );
    }

    final fotoUrls = <String>[];
    for (int i = 0; i < fotos.length; i++) {
      final url = await uploadFotoProduk(fotos[i], uid, i);
      if (url != null) fotoUrls.add(url);
    }

    final result = await _sb.from('produk').insert({
      ...data,
      'pemilik_id': pemilikId,
      'foto_urls':  fotoUrls,
      'status':     data['status'] ?? 'aktif',
    }).select().single();

    return (id: result['id'] as String, photosUploaded: fotoUrls.isNotEmpty || fotos.isEmpty);
  }

  // ── UPDATE PRODUK ─────────────────────────────────
  Future<void> updateProduk({
    required String id,
    required Map<String, dynamic> data,
    required List<String> existingFotoUrls,
    required List<XFile> newFotos,
  }) async {
    final uid = _sb.auth.currentUser!.id;
    final fotoUrls = List<String>.from(existingFotoUrls);
    for (int i = 0; i < newFotos.length; i++) {
      final url = await uploadFotoProduk(newFotos[i], uid, i + existingFotoUrls.length);
      if (url != null) fotoUrls.add(url);
    }
    await _sb.from('produk').update({
      ...data,
      'foto_urls':  fotoUrls,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // ── UPLOAD FOTO KE SUPABASE STORAGE ──────────────
  Future<String?> uploadFotoProduk(XFile file, String uid, int index) async {
    final ext = file.name.split('.').last.toLowerCase();
    const validExt = {'jpg', 'jpeg', 'png'};
    if (!validExt.contains(ext)) {
      throw Exception('Format file tidak didukung: $ext. Gunakan JPG atau PNG.');
    }

    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';
    final path = '$uid/produk_${index}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    try {
      await _sb.storage.from('produk-foto').uploadBinary(
        path,
        await file.readAsBytes(),
        fileOptions: FileOptions(contentType: contentType, upsert: true),
      );
      return _sb.storage.from('produk-foto').getPublicUrl(path);
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('bucket not found') ||
          msg.contains('bucketnotfound') ||
          (msg.contains('404') && msg.contains('bucket'))) {
        return null;
      }
      throw Exception('Gagal mengupload foto: $e');
    }
  }

  // ── UPDATE STOK ───────────────────────────────────
  Future<void> updateStok(String produkId, int stokBaru) async {
    await _sb.from('produk').update({
      'stok': stokBaru,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', produkId);
  }

  // ── REALTIME: Stream stok menipis ─────────────────
  Stream<List<Map<String, dynamic>>> streamStokMenipis(String pemilikId) {
    return _sb
        .from('produk')
        .stream(primaryKey: ['id'])
        .eq('pemilik_id', pemilikId)
        .map((rows) => rows.where((r) => (r['stok'] as int) <= 5).toList());
  }

  // ── AMBIL PRODUK BY SELLER ────────────────────────
  Future<List<Product>> getProdukBySeller(String userId) async {
    final pemilikId = await _getPemilikId(userId);
    if (pemilikId == null) throw Exception('Data pemilik usaha tidak ditemukan');

    final data = await _sb
        .from('produk')
        .select()
        .eq('pemilik_id', pemilikId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(data)
        .map(Product.fromJson)
        .toList();
  }

  // ── HAPUS PRODUK ──────────────────────────────────
  Future<void> hapusProduk(String productId) async {
    await _sb.from('produk').delete().eq('id', productId);
  }

  Future<String?> _getPemilikId(String uid) async {
    final data = await _sb
        .from('pemilik_usaha')
        .select('id')
        .eq('user_id', uid)
        .maybeSingle();
    return data?['id'];
  }
}
