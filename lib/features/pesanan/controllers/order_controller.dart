// lib/features/pesanan/controllers/order_controller.dart

import 'package:flutter/material.dart';
import '../models/order_models.dart';
import '../services/order_service.dart';

enum OrderControllerState { initial, loading, success, error }

class OrderController extends ChangeNotifier {
  final OrderService _orderService = OrderService();

  OrderControllerState _state = OrderControllerState.initial;
  String? _error;
  List<Order> _orders = [];

  OrderControllerState get state => _state;
  String? get error => _error;
  List<Order> get orders => _orders;
  bool get isLoading => _state == OrderControllerState.loading;

  // ── Fetch user orders ─────────────────────────
  Future<void> fetchUserOrders({String? status}) async {
    _setState(OrderControllerState.loading);
    try {
      _orders = await _orderService.getPesananSaya(
        statusFilter: status,
      );
      _setState(OrderControllerState.success);
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Cancel order ──────────────────────────────
  Future<bool> cancelOrder(String orderId, {String? alasan}) async {
    try {
      await _orderService.batalkanPesanan(orderId, alasan: alasan);
      _orders = _orders.map((o) {
        return o.id == orderId ? o.copyWith(status: OrderStatus.dibatalkan) : o;
      }).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Get pending orders count ──────────────────
  Future<int> getPendingOrdersCount() async {
    try {
      return await _orderService.getOrderCountByStatus('menunggu');
    } catch (_) {
      return 0;
    }
  }

  // ── Private helpers ───────────────────────────
  void _setState(OrderControllerState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String err) {
    _state = OrderControllerState.error;
    _error = err;
    notifyListeners();
  }

  void reset() {
    _state = OrderControllerState.initial;
    _error = null;
    _orders = [];
    notifyListeners();
  }
}
