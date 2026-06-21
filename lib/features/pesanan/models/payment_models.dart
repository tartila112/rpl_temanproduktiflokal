// lib/features/pesanan/models/payment_models.dart

enum PaymentMethod {
  bankTransfer('bank_transfer', 'Transfer Bank'),
  eWallet('e_wallet', 'E-Wallet'),
  card('card', 'Kartu Kredit/Debit'),
  cod('cod', 'Bayar di Tempat (COD)'),
  other('other', 'Lainnya');

  const PaymentMethod(this.value, this.label);
  final String value;
  final String label;

  static PaymentMethod fromString(String str) {
    return PaymentMethod.values.firstWhere(
      (m) => m.value == str.toLowerCase(),
      orElse: () => PaymentMethod.bankTransfer,
    );
  }
}

// ── Payment Model ──────────────────────────────────
class Payment {
  final String id;
  final String pesananId;
  final PaymentMethod method;
  final double amount;
  final String status;
  final String? referensiTransaksi;
  final String? buktiPembayaran;
  final DateTime? dibayarPada;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? keterangan;

  Payment({
    required this.id,
    required this.pesananId,
    required this.method,
    required this.amount,
    required this.status,
    this.referensiTransaksi,
    this.buktiPembayaran,
    this.dibayarPada,
    required this.createdAt,
    this.updatedAt,
    this.keterangan,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] ?? '',
      pesananId: json['pesanan_id'] ?? '',
      method: PaymentMethod.fromString(json['metode_pembayaran'] ?? 'bank_transfer'),
      amount: (json['jumlah'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      referensiTransaksi: json['referensi_transaksi'],
      buktiPembayaran: json['bukti_pembayaran'],
      dibayarPada: json['dibayar_pada'] != null ? DateTime.parse(json['dibayar_pada']) : null,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
      keterangan: json['keterangan'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pesanan_id': pesananId,
    'metode_pembayaran': method.value,
    'jumlah': amount,
    'status': status,
    'referensi_transaksi': referensiTransaksi,
    'bukti_pembayaran': buktiPembayaran,
    'dibayar_pada': dibayarPada?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt?.toIso8601String(),
    'keterangan': keterangan,
  };

  Payment copyWith({
    String? id,
    String? pesananId,
    PaymentMethod? method,
    double? amount,
    String? status,
    String? referensiTransaksi,
    String? buktiPembayaran,
    DateTime? dibayarPada,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? keterangan,
  }) {
    return Payment(
      id: id ?? this.id,
      pesananId: pesananId ?? this.pesananId,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      referensiTransaksi: referensiTransaksi ?? this.referensiTransaksi,
      buktiPembayaran: buktiPembayaran ?? this.buktiPembayaran,
      dibayarPada: dibayarPada ?? this.dibayarPada,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      keterangan: keterangan ?? this.keterangan,
    );
  }

  bool get isPaid => status == 'completed';
  bool get isPending => status == 'pending';
  bool get isFailed => status == 'failed';
}
