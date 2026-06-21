import 'package:supabase_flutter/supabase_flutter.dart';

final _sbWishlist = Supabase.instance.client;

class WishlistService {
  Future<List<Map<String, dynamic>>> getWishlistItems() async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return [];

    try {
      final data = await _sbWishlist.from('wishlist').select('id, produk_id, created_at, produk(*)').eq('user_id', uid).order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (_) {
      return [];
    }
  }

  Future<bool> isWishlisted(String produkId) async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return false;

    try {
      final data = await _sbWishlist.from('wishlist').select('id').eq('user_id', uid).eq('produk_id', produkId).maybeSingle();
      return data != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleWishlist(String produkId) async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return;

    final existing = await _sbWishlist.from('wishlist').select('id').eq('user_id', uid).eq('produk_id', produkId).maybeSingle();
    if (existing != null) {
      await _sbWishlist.from('wishlist').delete().eq('id', existing['id']);
    } else {
      await _sbWishlist.from('wishlist').insert({
        'user_id': uid,
        'produk_id': produkId,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> addToWishlist(String produkId) async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return;

    final existing = await _sbWishlist.from('wishlist').select('id').eq('user_id', uid).eq('produk_id', produkId).maybeSingle();
    if (existing == null) {
      await _sbWishlist.from('wishlist').insert({
        'user_id': uid,
        'produk_id': produkId,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> removeFromWishlist(String produkId) async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return;

    final existing = await _sbWishlist.from('wishlist').select('id').eq('user_id', uid).eq('produk_id', produkId).maybeSingle();
    if (existing != null) {
      await _sbWishlist.from('wishlist').delete().eq('id', existing['id']);
    }
  }

  Future<void> clearWishlist() async {
    final uid = _sbWishlist.auth.currentUser?.id;
    if (uid == null) return;

    await _sbWishlist.from('wishlist').delete().eq('user_id', uid);
  }
}
