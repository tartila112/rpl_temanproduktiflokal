// lib/features/produk/controllers/product_controller.dart
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/models/product.dart';
import '../../../core/services/supabase_service.dart';
import '../services/product_service.dart';

enum ProductOpStatus { initial, loading, success, error }

class ProductController extends ChangeNotifier {
  final _svc = ProductService();

  ProductOpStatus _status = ProductOpStatus.initial;
  String? _errorMessage;
  List<Product> _products = [];
  // true setelah addProduct jika foto tidak terupload (bucket belum ada)
  bool _lastAddHadPhotoWarning = false;

  ProductOpStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Product> get products => List.unmodifiable(_products);
  bool get isLoading => _status == ProductOpStatus.loading;
  bool get lastAddHadPhotoWarning => _lastAddHadPhotoWarning;

  // ── Fetch seller's products ───────────────────────────────
  Future<void> fetchSellerProducts() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return;
    _begin();
    try {
      _products = await _svc.getProdukBySeller(userId);
      _done();
    } catch (e) {
      _fail(e);
    }
  }

  // ── Add new product ───────────────────────────────────────
  Future<bool> addProduct({
    required Map<String, dynamic> data,
    required List<XFile> fotos,
  }) async {
    _lastAddHadPhotoWarning = false;
    _begin();
    try {
      final result = await _svc.tambahProduk(data: data, fotos: fotos);
      _lastAddHadPhotoWarning = !result.photosUploaded;
      // Refresh list so seller_products_screen shows new product immediately
      _products = await _svc.getProdukBySeller(SupabaseService.currentUser!.id);
      _done();
      return true;
    } catch (e) {
      _fail(e);
      return false;
    }
  }

  // ── Update existing product ───────────────────────────────
  Future<bool> updateProduct({
    required String id,
    required Map<String, dynamic> data,
    required List<String> existingFotoUrls,
    required List<XFile> newFotos,
  }) async {
    _begin();
    try {
      await _svc.updateProduk(
        id: id,
        data: data,
        existingFotoUrls: existingFotoUrls,
        newFotos: newFotos,
      );
      // Refresh list so changes are reflected immediately
      _products = await _svc.getProdukBySeller(SupabaseService.currentUser!.id);
      _done();
      return true;
    } catch (e) {
      _fail(e);
      return false;
    }
  }

  // ── Delete product (also removes from local list) ─────────
  Future<bool> deleteProduct(String productId) async {
    _begin();
    try {
      await _svc.hapusProduk(productId);
      _products = _products.where((p) => p.id != productId).toList();
      _done();
      return true;
    } catch (e) {
      _fail(e);
      return false;
    }
  }

  // ── Reset to initial state ────────────────────────────────
  void reset() {
    _status = ProductOpStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }

  // ── Internals ─────────────────────────────────────────────
  void _begin() {
    _status = ProductOpStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _done() {
    _status = ProductOpStatus.success;
    notifyListeners();
  }

  void _fail(Object e) {
    _status = ProductOpStatus.error;
    final raw = e.toString();
    _errorMessage = raw.startsWith('Exception: ') ? raw.substring(11) : raw;
    notifyListeners();
  }
}
