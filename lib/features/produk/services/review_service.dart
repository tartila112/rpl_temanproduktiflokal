import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/review_model.dart';

final _sb = Supabase.instance.client;

class ReviewService {

  // ── SUBMIT ULASAN ─────────────────────────────────
  Future<String> submitUlasan({
    required String pesananId,
    required String produkId,
    required int rating,
    String? komentar,
    List<XFile> fotos = const [],
  }) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak valid. Silakan login kembali.');

    final fotoUrls = <String>[];
    for (int i = 0; i < fotos.length; i++) {
      final url = await _uploadFoto(fotos[i], uid, pesananId, i);
      if (url != null) fotoUrls.add(url);
    }

    final result = await _sb.from('ulasan').insert({
      'pesanan_id': pesananId,
      'produk_id':  produkId,
      'user_id':    uid,
      'rating':     rating,
      'komentar':   (komentar?.trim().isEmpty == true) ? null : komentar?.trim(),
      'foto_urls':  fotoUrls,
    }).select('id').single();

    return result['id'] as String;
  }

  // ── AMBIL ULASAN PRODUK ───────────────────────────
  Future<List<Review>> getUlasanProduk(
    String produkId, {
    int limit = 100,
    int? filterRating,
    String sortBy = 'terbaru', // 'terbaru' | 'terbaik'
  }) async {
    var q = _sb
        .from('ulasan')
        .select('*, users!inner(nama, foto_url)')
        .eq('produk_id', produkId);

    if (filterRating != null) q = q.eq('rating', filterRating);

    final data = await q
        .order('tgl_ulasan', ascending: false)
        .limit(limit);

    final reviews = List<Map<String, dynamic>>.from(data).map(Review.fromJson).toList();

    // Client-side sort for 'terbaik' (highest rating first, then most recent)
    if (sortBy == 'terbaik') {
      reviews.sort((a, b) {
        final rDiff = b.rating.compareTo(a.rating);
        if (rDiff != 0) return rDiff;
        return b.tglUlasan.compareTo(a.tglUlasan);
      });
    }

    return reviews;
  }

  // ── AMBIL ULASAN SEMUA PRODUK SELLER ─────────────
  Future<List<Review>> getUlasanSeller(
    String userId, {
    int? filterRating,
    int limit = 50,
  }) async {
    final pemilik = await _sb
        .from('pemilik_usaha')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    if (pemilik == null) return [];

    final produkRows = await _sb
        .from('produk')
        .select('id')
        .eq('pemilik_id', pemilik['id'] as String);
    final produkIds = (produkRows as List).map((e) => e['id'] as String).toList();
    if (produkIds.isEmpty) return [];

    var q = _sb
        .from('ulasan')
        .select('*, users!inner(nama, foto_url), produk!inner(nama_produk, foto_urls)')
        .inFilter('produk_id', produkIds);

    if (filterRating != null) q = q.eq('rating', filterRating);

    final data = await q.order('tgl_ulasan', ascending: false).limit(limit);
    return List<Map<String, dynamic>>.from(data).map(Review.fromJson).toList();
  }

  // ── CEK STATUS ULASAN PER PRODUK DALAM PESANAN ───
  Future<Map<String, bool>> getReviewStatus(
    String pesananId,
    List<String> produkIds,
  ) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null || produkIds.isEmpty) {
      return {for (final id in produkIds) id: false};
    }

    final data = await _sb
        .from('ulasan')
        .select('produk_id')
        .eq('pesanan_id', pesananId)
        .eq('user_id', uid)
        .inFilter('produk_id', produkIds);

    final reviewed = Set<String>.from(
      (data as List).map((e) => e['produk_id'] as String),
    );
    return {for (final id in produkIds) id: reviewed.contains(id)};
  }

  // ── STATISTIK RATING TOKO ─────────────────────────
  Future<Map<String, dynamic>> getStatistikToko(String userId) async {
    final pemilik = await _sb
        .from('pemilik_usaha')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    if (pemilik == null) return _emptyStats;

    final produkRows = await _sb
        .from('produk')
        .select('id')
        .eq('pemilik_id', pemilik['id'] as String);
    final produkIds = (produkRows as List).map((e) => e['id'] as String).toList();
    if (produkIds.isEmpty) return _emptyStats;

    final data = await _sb
        .from('ulasan')
        .select('rating')
        .inFilter('produk_id', produkIds);

    final ratings = (data as List).map((e) => (e['rating'] as num).toInt()).toList();
    if (ratings.isEmpty) return _emptyStats;

    final total = ratings.length;
    final avg   = ratings.reduce((a, b) => a + b) / total;
    final dist  = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final r in ratings) { dist[r] = (dist[r] ?? 0) + 1; }

    return {
      'avg':   double.parse(avg.toStringAsFixed(2)),
      'total': total,
      'dist':  dist,
    };
  }

  static const _emptyStats = {
    'avg':   0.0,
    'total': 0,
    'dist':  <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
  };

  // ── UPLOAD FOTO ───────────────────────────────────
  Future<String?> _uploadFoto(
    XFile file,
    String uid,
    String pesananId,
    int index,
  ) async {
    final ext = file.name.split('.').last.toLowerCase();
    const valid = {'jpg', 'jpeg', 'png', 'webp'};
    if (!valid.contains(ext)) return null;

    final mime = ext == 'png'  ? 'image/png'  :
                 ext == 'webp' ? 'image/webp' : 'image/jpeg';
    final path =
        '$uid/${pesananId}_${index}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    try {
      await _sb.storage.from('ulasan-foto').uploadBinary(
        path,
        await file.readAsBytes(),
        fileOptions: FileOptions(contentType: mime, upsert: true),
      );
      return _sb.storage.from('ulasan-foto').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }
}
