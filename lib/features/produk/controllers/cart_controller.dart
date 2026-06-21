// lib/features/produk/controllers/cart_controller.dart

import 'package:flutter/material.dart';
import '../services/cart_service.dart';

enum CartControllerState { initial, loading, success, error }

class CartController extends ChangeNotifier {
  final CartService _cartService = CartService();

  CartControllerState _state = CartControllerState.initial;
  String? _error;
  List<Map<String, dynamic>> _cartItems = [];

  // Getters
  CartControllerState get state => _state;
  String? get error => _error;
  List<Map<String, dynamic>> get cartItems => _cartItems;
  bool get isLoading => _state == CartControllerState.loading;
  int get itemCount => _cartItems.length;

  double get totalPrice {
    return _cartItems.fold<double>(0, (sum, item) {
      final harga = (item['harga_satuan'] as num?)?.toDouble() ?? 0;
      final jumlah = (item['jumlah'] as int?) ?? 0;
      return sum + harga * jumlah;
    });
  }

  // ── Fetch cart items ──────────────────────────
  Future<void> fetchCartItems() async {
    _setState(CartControllerState.loading);
    try {
      _cartItems = await _cartService.getCartItems();
      _setState(CartControllerState.success);
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Add to cart ───────────────────────────────
  Future<bool> addToCart(
    String produkId,
    int jumlah, {
    String? catatan,
  }) async {
    try {
      await _cartService.addToCart(produkId, jumlah, catatan: catatan);
      await fetchCartItems();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Update quantity ──────────────────────────
  Future<bool> updateQuantity(String detailId, int newJumlah) async {
    try {
      if (newJumlah <= 0) {
        return await removeFromCart(detailId);
      }
      await _cartService.updateQuantity(detailId, newJumlah);
      await fetchCartItems();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Remove from cart ──────────────────────────
  Future<bool> removeFromCart(String detailId) async {
    try {
      await _cartService.removeFromCart(detailId);
      await fetchCartItems();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Clear cart ────────────────────────────────
  Future<bool> clearCart() async {
    try {
      await _cartService.clearCart();
      _cartItems = [];
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Get cart count ───────────────────────────
  Future<int> getCartCount() async {
    try {
      return await _cartService.getCartCount();
    } catch (e) {
      print('Error getting cart count: $e');
      return 0;
    }
  }

  // ── Private helpers ───────────────────────────
  void _setState(CartControllerState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = CartControllerState.error;
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
