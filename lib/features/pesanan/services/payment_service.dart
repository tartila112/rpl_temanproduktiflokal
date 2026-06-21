// lib/features/pesanan/services/payment_service.dart

import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/payment_models.dart';

final _sb = Supabase.instance.client;

class PaymentService {
  /// Get payment by order ID
  Future<Payment?> getPaymentByOrderId(String orderId) async {
    try {
      final data = await _sb
          .from('pembayaran')
          .select()
          .eq('pesanan_id', orderId)
          .maybeSingle();

      return data != null ? Payment.fromJson(data) : null;
    } catch (e) {
      print('[PaymentService] getPaymentByOrderId error: $e');
      rethrow;
    }
  }

  /// Create payment record
  Future<Payment> createPayment({
    required String orderId,
    required PaymentMethod method,
    required double amount,
    String? keterangan,
  }) async {
    try {
      final paymentData = await _sb.from('pembayaran').insert({
        'pesanan_id': orderId,
        'metode_pembayaran': method.value,
        'jumlah': amount,
        'status': 'pending',
        'keterangan': keterangan,
        'created_at': DateTime.now().toIso8601String(),
      }).select().single();

      return Payment.fromJson(paymentData);
    } catch (e) {
      print('[PaymentService] createPayment error: $e');
      rethrow;
    }
  }

  /// Update payment status
  Future<void> updatePaymentStatus(
    String paymentId,
    String status, {
    String? referensiTransaksi,
  }) async {
    try {
      await _sb.from('pembayaran').update({
        'status': status,
        if (referensiTransaksi != null) 'referensi_transaksi': referensiTransaksi,
        if (status == 'completed') 'dibayar_pada': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', paymentId);
    } catch (e) {
      print('[PaymentService] updatePaymentStatus error: $e');
      rethrow;
    }
  }

  /// Upload payment proof
  Future<String> uploadPaymentProof(String paymentId, String filePath) async {
    try {
      final fileName = 'payment_$paymentId\_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      // Upload ke storage
      final storageResponse = await _sb.storage
          .from('payment-proofs')
          .upload(fileName, File(filePath));

      // Get public URL
      final publicUrl = _sb.storage
          .from('payment-proofs')
          .getPublicUrl(fileName);

      // Update payment dengan bukti_pembayaran URL
      await _sb
          .from('pembayaran')
          .update({
            'bukti_pembayaran': publicUrl,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', paymentId);

      return publicUrl;
    } catch (e) {
      print('[PaymentService] uploadPaymentProof error: $e');
      rethrow;
    }
  }

  /// Get payment methods available
  List<PaymentMethod> getAvailablePaymentMethods() {
    return [
      PaymentMethod.bankTransfer,
      PaymentMethod.eWallet,
      PaymentMethod.card,
      PaymentMethod.cod,
    ];
  }

  /// Get payment details for display
  Map<String, String> getPaymentMethodDetails(PaymentMethod method) {
    final details = {
      'BankTransfer': {
        'title': 'Transfer Bank',
        'description': 'Transfer ke rekening toko',
        'icon': '🏦',
      },
      'EWallet': {
        'title': 'E-Wallet',
        'description': 'Gunakan OVO, GoPay, DANA, Linkaja',
        'icon': '📱',
      },
      'Card': {
        'title': 'Kartu Kredit/Debit',
        'description': 'Visa, Mastercard, atau Amex',
        'icon': '💳',
      },
      'COD': {
        'title': 'Bayar di Tempat',
        'description': 'Bayar saat produk diterima',
        'icon': '💵',
      },
    };

    final key = method.name[0].toUpperCase() + method.name.substring(1);
    return details[key] ?? {
      'title': 'Lainnya',
      'description': 'Metode pembayaran lainnya',
      'icon': '💰',
    };
  }
}

