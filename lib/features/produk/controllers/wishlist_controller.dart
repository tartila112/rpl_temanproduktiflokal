// lib/features/produk/controllers/wishlist_controller.dart

import 'package:flutter/material.dart';
import '../services/wishlist_service.dart';

enum WishlistControllerState { initial, loading, success, error }

class WishlistController extends ChangeNotifier {
  final WishlistService _wishlistService = WishlistService();

  WishlistControllerState _state = WishlistControllerState.initial;
  String? _error;
  List<Map<String, dynamic>> _wishlistItems = [];
  Set<String> _wishlistProductIds = {};

  // Getters
  WishlistControllerState get state => _state;
  String? get error => _error;
  List<Map<String, dynamic>> get wishlistItems => _wishlistItems;
  bool get isLoading => _state == WishlistControllerState.loading;
  int get itemCount => _wishlistItems.length;

  // ── Fetch wishlist items ──────────────────────
  Future<void> fetchWishlistItems() async {
    _setState(WishlistControllerState.loading);
    try {
      _wishlistItems = await _wishlistService.getWishlistItems();
      _wishlistProductIds = {
        for (final item in _wishlistItems)
          item['produk_id'] as String
      };
      _setState(WishlistControllerState.success);
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Add to wishlist ───────────────────────────
  Future<bool> addToWishlist(String produkId) async {
    try {
      await _wishlistService.addToWishlist(produkId);
      _wishlistProductIds.add(produkId);
      await fetchWishlistItems();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Remove from wishlist ──────────────────────
  Future<bool> removeFromWishlist(String produkId) async {
    try {
      await _wishlistService.removeFromWishlist(produkId);
      _wishlistProductIds.remove(produkId);
      await fetchWishlistItems();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Toggle wishlist ───────────────────────────
  Future<bool> toggleWishlist(String produkId) async {
    if (_wishlistProductIds.contains(produkId)) {
      return await removeFromWishlist(produkId);
    } else {
      return await addToWishlist(produkId);
    }
  }

  // ── Check if product is in wishlist ───────────
  bool isInWishlist(String produkId) {
    return _wishlistProductIds.contains(produkId);
  }

  // ── Clear wishlist ────────────────────────────
  Future<bool> clearWishlist() async {
    try {
      await _wishlistService.clearWishlist();
      _wishlistItems = [];
      _wishlistProductIds.clear();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Private helpers ───────────────────────────
  void _setState(WishlistControllerState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = WishlistControllerState.error;
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
