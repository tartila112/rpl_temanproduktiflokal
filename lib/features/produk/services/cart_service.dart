import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

class CartService {
  Future<Map<String, dynamic>?> _fetchCart() async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) return null;

    final cart = await _sb.from('keranjang').select().eq('user_id', uid).maybeSingle();
    if (cart == null) return null;
    return Map<String, dynamic>.from(cart);
  }

  Future<Map<String, dynamic>> _ensureCart() async {
    final uid = _sb.auth.currentUser!.id;
    final existing = await _sb.from('keranjang').select().eq('user_id', uid).maybeSingle();
    if (existing != null) {
      return Map<String, dynamic>.from(existing);
    }

    final created = await _sb.from('keranjang').insert({'user_id': uid}).select().single();
    return Map<String, dynamic>.from(created);
  }

  Future<List<Map<String, dynamic>>> getCartItems() async {
    final cart = await _fetchCart();
    if (cart == null) return [];

    final data = await _sb.from('detail_keranjang')
      .select('id, produk_id, jumlah, harga_satuan, catatan, produk(nama_produk, foto_urls, stok, pemilik_id, kategori)')
      .eq('keranjang_id', cart['id']);

    return List<Map<String, dynamic>>.from(data);
  }

  Future<int> getCartCount() async {
    final cart = await _fetchCart();
    if (cart == null) return 0;

    final items = await _sb.from('detail_keranjang')
      .select('id')
      .eq('keranjang_id', cart['id']);

    return List.from(items).length;
  }

  Future<double> _fetchHargaProduk(String produkId) async {
    final data = await _sb.from('produk').select('harga').eq('id', produkId).maybeSingle();
    return (data?['harga'] as num?)?.toDouble() ?? 0;
  }

  Future<void> addToCart(String produkId, int jumlah, {String? catatan}) async {
    final cart = await _ensureCart();
    final existing = await _sb.from('detail_keranjang')
      .select('id, jumlah, catatan')
      .eq('keranjang_id', cart['id'])
      .eq('produk_id', produkId)
      .maybeSingle();

    final hargaSatuan = await _fetchHargaProduk(produkId);
    if (existing != null) {
      await _sb.from('detail_keranjang').update({
        'jumlah': (existing['jumlah'] as int) + jumlah,
        'catatan': catatan ?? existing['catatan'],
      }).eq('id', existing['id']);
    } else {
      await _sb.from('detail_keranjang').insert({
        'keranjang_id': cart['id'],
        'produk_id': produkId,
        'jumlah': jumlah,
        'harga_satuan': hargaSatuan,
        'catatan': catatan ?? '',
      });
    }

    await _sb.from('keranjang').update({'updated_at': DateTime.now().toIso8601String()}).eq('id', cart['id']);
  }

  Future<void> updateQuantity(String detailId, int jumlah) async {
    if (jumlah <= 0) return;
    await _sb.from('detail_keranjang').update({'jumlah': jumlah}).eq('id', detailId);
    final item = await _sb.from('detail_keranjang').select('keranjang_id').eq('id', detailId).maybeSingle();
    if (item != null) {
      await _sb.from('keranjang').update({'updated_at': DateTime.now().toIso8601String()}).eq('id', item['keranjang_id']);
    }
  }

  Future<void> removeItem(String detailId) async {
    final item = await _sb.from('detail_keranjang').select('keranjang_id').eq('id', detailId).maybeSingle();
    await _sb.from('detail_keranjang').delete().eq('id', detailId);
    if (item != null) {
      await _sb.from('keranjang').update({'updated_at': DateTime.now().toIso8601String()}).eq('id', item['keranjang_id']);
    }
  }

  Future<void> removeFromCart(String detailId) async {
    return removeItem(detailId);
  }

  Future<void> clearCart() async {
    final cart = await _fetchCart();
    if (cart == null) return;
    await _sb.from('detail_keranjang').delete().eq('keranjang_id', cart['id']);
    await _sb.from('keranjang').update({'updated_at': DateTime.now().toIso8601String()}).eq('id', cart['id']);
  }
}
