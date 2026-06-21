// lib/features/pesanan/controllers/payment_controller.dart

import 'package:flutter/material.dart';
import '../../pesanan/models/payment_models.dart';
import '../../pesanan/services/payment_service.dart';

enum PaymentControllerState { initial, loading, success, error }

class PaymentController extends ChangeNotifier {
  final PaymentService _paymentService = PaymentService();

  PaymentControllerState _state = PaymentControllerState.initial;
  String? _error;
  Payment? _currentPayment;
  PaymentMethod _selectedMethod = PaymentMethod.bankTransfer;
  List<PaymentMethod> _availableMethods = [];

  // Getters
  PaymentControllerState get state => _state;
  String? get error => _error;
  Payment? get currentPayment => _currentPayment;
  PaymentMethod get selectedMethod => _selectedMethod;
  List<PaymentMethod> get availableMethods => _availableMethods;
  bool get isLoading => _state == PaymentControllerState.loading;

  // ── Initialize ────────────────────────────────
  void initialize() {
    _availableMethods = _paymentService.getAvailablePaymentMethods();
    notifyListeners();
  }

  // ── Get payment by order ID ───────────────────
  Future<void> getPaymentByOrderId(String orderId) async {
    _setState(PaymentControllerState.loading);
    try {
      _currentPayment = await _paymentService.getPaymentByOrderId(orderId);
      _setState(PaymentControllerState.success);
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Create payment ────────────────────────────
  Future<Payment?> createPayment({
    required String orderId,
    required PaymentMethod method,
    required double amount,
    String? keterangan,
  }) async {
    _setState(PaymentControllerState.loading);
    try {
      _currentPayment = await _paymentService.createPayment(
        orderId: orderId,
        method: method,
        amount: amount,
        keterangan: keterangan,
      );
      _selectedMethod = method;
      _setState(PaymentControllerState.success);
      return _currentPayment;
    } catch (e) {
      _setError(e.toString());
      return null;
    }
  }

  // ── Set payment method ────────────────────────
  void setPaymentMethod(PaymentMethod method) {
    _selectedMethod = method;
    notifyListeners();
  }

  // ── Update payment status ─────────────────────
  Future<bool> updatePaymentStatus(
    String paymentId,
    String status, {
    String? referensiTransaksi,
  }) async {
    try {
      await _paymentService.updatePaymentStatus(
        paymentId,
        status,
        referensiTransaksi: referensiTransaksi,
      );
      if (_currentPayment?.id == paymentId) {
        _currentPayment = _currentPayment?.copyWith(
          status: status,
          referensiTransaksi: referensiTransaksi,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Upload payment proof ──────────────────────
  Future<String?> uploadPaymentProof(String paymentId, String filePath) async {
    _setState(PaymentControllerState.loading);
    try {
      final url = await _paymentService.uploadPaymentProof(paymentId, filePath);
      _setState(PaymentControllerState.success);
      return url;
    } catch (e) {
      _setError(e.toString());
      return null;
    }
  }

  // ── Get payment method details ────────────────
  Map<String, String> getPaymentMethodDetails(PaymentMethod method) {
    return _paymentService.getPaymentMethodDetails(method);
  }

  // ── Private helpers ───────────────────────────
  void _setState(PaymentControllerState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = PaymentControllerState.error;
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _state = PaymentControllerState.initial;
    _error = null;
    _currentPayment = null;
    _selectedMethod = PaymentMethod.bankTransfer;
    notifyListeners();
  }
}
