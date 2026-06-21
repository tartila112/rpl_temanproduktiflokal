import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_models.dart';

final _sb = Supabase.instance.client;

class OrderService {
  // ── PESANAN SAYA (Pembeli) ─────────────────────
  Future<List<Order>> getPesananSaya({String? statusFilter}) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak valid');

    var query = _sb.from('pesanan')
        .select('*, pajak_nominal, pajak_otomatis, ongkir, pemilik_usaha(nama_usaha), pembayaran(*)')
        .eq('buyer_id', uid)
        .order('created_at', ascending: false);

    final data = await query;
    final orders = List<Map<String, dynamic>>.from(data as List)
        .map((e) => Order.fromJson(e))
        .toList();

    if (statusFilter != null && statusFilter.isNotEmpty) {
      return orders.where((o) => o.status.value == statusFilter).toList();
    }
    return orders;
  }

  // Legacy alias used by OrderController
  Future<List<Order>> getUserOrders({String? statusFilter}) =>
      getPesananSaya(statusFilter: statusFilter);

  Future<Order?> getOrderById(String pesananId) async {
    final data = await _sb.from('pesanan')
        .select('*, pemilik_usaha(nama_usaha), pembayaran(*)')
        .eq('id', pesananId)
        .maybeSingle();
    return data != null ? Order.fromJson(data) : null;
  }

  // ── BUAT PESANAN ──────────────────────────────
  Future<Order> buatPesanan({
    required String pemilikId,
    required List<Map<String, dynamic>> items,
    required double totalHarga,
    required double ongkir,
    required String ekspedisi,
    required Map<String, dynamic> alamatKirim,
    String? catatan,
    String metodePembayaran = 'transfer_bank',
  }) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) throw Exception('Sesi tidak valid. Silakan login kembali.');

    // Pajak 3% hanya jika subtotal >= Rp 100.000
    const pajakPersen = 3.0;
    const minPajakThreshold = 100000.0;
    final pajakNominal = totalHarga >= minPajakThreshold
        ? double.parse((totalHarga * pajakPersen / 100).toStringAsFixed(2))
        : 0.0;
    final grandTotal = totalHarga + pajakNominal + ongkir;

    final result = await _sb.from('pesanan').insert({
      'buyer_id':          uid,
      'pemilik_id':        pemilikId,
      'items':             items,
      'total_harga':       totalHarga,
      'pajak_persen':      pajakPersen,
      'pajak_nominal':     pajakNominal,
      'pajak_otomatis':    pajakNominal,
      'grand_total':       grandTotal,
      'ongkir':            ongkir,
      'ekspedisi':         ekspedisi,
      'alamat_kirim':      alamatKirim,
      'catatan':           catatan,
      'metode_pembayaran': metodePembayaran,
    }).select('*, pemilik_usaha(nama_usaha)').single();

    return Order.fromJson(result);
  }

  // ── PESANAN MASUK (Seller) ─────────────────────
  Stream<List<Map<String, dynamic>>> streamPesananMasuk(String pemilikId) {
    return _sb.from('pesanan')
        .stream(primaryKey: ['id'])
        .eq('pemilik_id', pemilikId)
        .order('created_at', ascending: false);
  }

  // ── DASHBOARD SELLER — REAL-TIME ───────────────
  // Dipicu setiap kali ada perubahan di tabel pesanan.
  // Mengambil semua data dashboard sekaligus: stats, penjualan, terbaru.
  Stream<Map<String, dynamic>> streamSellerDashboard(String pemilikId) {
    return _sb
        .from('pesanan')
        .stream(primaryKey: ['id'])
        .eq('pemilik_id', pemilikId)
        .asyncMap((_) async {
          final results = await Future.wait([
            // 0 — Produk aktif
            _sb.from('produk')
                .select('id')
                .eq('pemilik_id', pemilikId)
                .eq('status', 'aktif'),
            // 1 — Pesanan menunggu konfirmasi
            _sb.from('pesanan')
                .select('id')
                .eq('pemilik_id', pemilikId)
                .eq('status', 'menunggu'),
            // 2 — Stok menipis (≤5)
            _sb.from('produk')
                .select('id')
                .eq('pemilik_id', pemilikId)
                .lte('stok', 5)
                .not('status', 'eq', 'ditolak'),
            // 3 — Produk terbaru (4 item)
            _sb.from('produk')
                .select('id, nama_produk, harga, foto_urls, stok, status, kategori')
                .eq('pemilik_id', pemilikId)
                .order('created_at', ascending: false)
                .limit(4),
            // 4 — Pesanan terbaru (5 item)
            _sb.from('pesanan')
                .select('id, grand_total, status, created_at, items')
                .eq('pemilik_id', pemilikId)
                .order('created_at', ascending: false)
                .limit(5),
            // 5 — Semua pesanan selesai untuk hitung total penjualan
            _sb.from('pesanan')
                .select('grand_total')
                .eq('pemilik_id', pemilikId)
                .eq('status', 'selesai'),
          ]);

          final totalPenjualan = (results[5] as List).fold<double>(
            0,
            (sum, r) => sum + ((r['grand_total'] as num?)?.toDouble() ?? 0),
          );

          return {
            'produkAktif':    (results[0] as List).length,
            'pesananBaru':    (results[1] as List).length,
            'stokMenipis':    (results[2] as List).length,
            'produkTerbaru':  List<Map<String, dynamic>>.from(results[3] as List),
            'pesananTerbaru': List<Map<String, dynamic>>.from(results[4] as List),
            'totalPenjualan': totalPenjualan,
          };
        })
        .handleError((_) => <String, dynamic>{
          'produkAktif': 0, 'pesananBaru': 0, 'stokMenipis': 0,
          'produkTerbaru': <Map<String, dynamic>>[],
          'pesananTerbaru': <Map<String, dynamic>>[],
          'totalPenjualan': 0.0,
        });
  }

  // ── AMBIL PESANAN MASUK (Seller) one-shot ─────
  Future<List<Map<String, dynamic>>> getPesananMasuk(String pemilikId) async {
    final data = await _sb.from('pesanan')
        .select('*, users!buyer_id(nama, no_telepon)')
        .eq('pemilik_id', pemilikId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data as List);
  }

  // ── UPDATE STATUS PESANAN ─────────────────────
  Future<void> updateStatus(String pesananId, String status) async {
    await _sb.from('pesanan').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', pesananId);
  }

  // ── SIMPAN NOMOR RESI ─────────────────────────
  Future<void> simpanResi(
    String pesananId, {
    required String ekspedisi,
    required String nomorResi,
  }) async {
    await _sb.from('pengiriman').upsert({
      'pesanan_id':   pesananId,
      'ekspedisi':    ekspedisi,
      'nomor_resi':   nomorResi,
      'status_kirim': 'dikirim',
      'dikirim_at':   DateTime.now().toIso8601String(),
    }, onConflict: 'pesanan_id');
    await updateStatus(pesananId, 'dikirim');
  }

  // ── BATALKAN PESANAN ──────────────────────────
  Future<void> batalkanPesanan(String pesananId, {String? alasan}) async {
    await _sb.from('pesanan').update({
      'status': 'dibatalkan',
      'catatan': alasan,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', pesananId);
  }

  // Legacy aliases used by OrderController
  Future<void> updateOrderStatus(String orderId, String newStatus) =>
      updateStatus(orderId, newStatus);

  Future<void> cancelOrder(String orderId, {String? alasan}) =>
      batalkanPesanan(orderId, alasan: alasan);

  Future<int> getOrderCountByStatus(String status) async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) return 0;
    final data = await _sb.from('pesanan')
        .select('id')
        .eq('buyer_id', uid)
        .eq('status', status);
    return (data as List).length;
  }
}
