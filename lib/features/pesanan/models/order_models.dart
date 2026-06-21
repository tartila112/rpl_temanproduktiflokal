// lib/features/pesanan/models/order_models.dart

import './payment_models.dart';

// Status sesuai CHECK constraint di tabel pesanan
enum OrderStatus {
  menunggu('menunggu', 'Menunggu Pembayaran'),
  dibayar('dibayar', 'Dibayar'),
  diproses('diproses', 'Diproses'),
  dikirim('dikirim', 'Dikirim'),
  selesai('selesai', 'Selesai'),
  dibatalkan('dibatalkan', 'Dibatalkan');

  const OrderStatus(this.value, this.label);
  final String value;
  final String label;

  static OrderStatus fromString(String str) {
    return OrderStatus.values.firstWhere(
      (s) => s.value == str.toLowerCase(),
      orElse: () => OrderStatus.menunggu,
    );
  }
}

// ── Order Item (from JSONB items column) ───────────
class OrderItem {
  final String produkId;
  final String namaProduk;
  final int jumlah;
  final double hargaSatuan;
  final String? fotoUrl;
  final String? catatan;

  const OrderItem({
    required this.produkId,
    required this.namaProduk,
    required this.jumlah,
    required this.hargaSatuan,
    this.fotoUrl,
    this.catatan,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      produkId: json['produk_id'] as String? ?? '',
      namaProduk: json['nama'] as String? ?? 'Produk',
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 1,
      hargaSatuan: (json['harga'] as num?)?.toDouble() ?? 0.0,
      fotoUrl: json['foto_url'] as String?,
      catatan: json['catatan'] as String?,
    );
  }

  double get subtotal => jumlah * hargaSatuan;

  Map<String, dynamic> toJson() => {
    'produk_id': produkId,
    'nama': namaProduk,
    'harga': hargaSatuan,
    'jumlah': jumlah,
    if (fotoUrl != null) 'foto_url': fotoUrl,
    if (catatan != null) 'catatan': catatan,
  };
}

// ── Order Model ────────────────────────────────────
class Order {
  final String id;
  final String userId;   // buyer_id
  final String kodeOrder; // generated from id
  final double totalHarga;
  final double grandTotal;
  final double ongkir;
  final double pajakNominal; // pajak_otomatis / pajak_nominal dari DB
  final OrderStatus status;
  final String? catatan;
  final Map<String, dynamic> alamatKirim;
  final String? ekspedisi;
  final String? namaToko;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<OrderItem> items;
  final Payment? payment;

  const Order({
    required this.id,
    required this.userId,
    required this.kodeOrder,
    required this.totalHarga,
    required this.grandTotal,
    required this.ongkir,
    this.pajakNominal = 0.0,
    required this.status,
    this.catatan,
    required this.alamatKirim,
    this.ekspedisi,
    this.namaToko,
    required this.createdAt,
    this.updatedAt,
    required this.items,
    this.payment,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    // Parse items from JSONB column
    final rawItems = json['items'];
    final List<OrderItem> parsedItems;
    if (rawItems is List) {
      parsedItems = rawItems
          .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } else {
      parsedItems = [];
    }

    // alamat_kirim is JSONB
    final rawAlamat = json['alamat_kirim'];
    final Map<String, dynamic> alamatMap = rawAlamat is Map
        ? Map<String, dynamic>.from(rawAlamat)
        : {};

    // Seller name from join: pemilik_usaha(nama_usaha)
    final pemilikData = json['pemilik_usaha'];
    final String? namaToko = pemilikData is Map
        ? pemilikData['nama_usaha'] as String?
        : null;

    final id = json['id'] as String? ?? '';

    return Order(
      id: id,
      userId: json['buyer_id'] as String? ?? '',
      kodeOrder: 'TPL-${id.substring(0, 8).toUpperCase()}',
      totalHarga: (json['total_harga'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      ongkir: (json['ongkir'] as num?)?.toDouble() ?? 0.0,
      pajakNominal: ((json['pajak_nominal'] as num?)?.toDouble() ??
                     (json['pajak_otomatis'] as num?)?.toDouble() ?? 0.0),
      status: OrderStatus.fromString(json['status'] as String? ?? 'menunggu'),
      catatan: json['catatan'] as String?,
      alamatKirim: alamatMap,
      ekspedisi: json['ekspedisi'] as String?,
      namaToko: namaToko,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      items: parsedItems,
      payment: (json['pembayaran'] is Map)
          ? Payment.fromJson(Map<String, dynamic>.from(json['pembayaran'] as Map))
          : (json['pembayaran'] is List && (json['pembayaran'] as List).isNotEmpty)
              ? Payment.fromJson(Map<String, dynamic>.from((json['pembayaran'] as List).first as Map))
              : null,
    );
  }

  // Total yang benar: subtotal + pajak + ongkir
  // Digunakan di UI agar tidak bergantung pada grand_total DB yang mungkin salah
  double get totalBenar => totalHarga + pajakNominal + ongkir;

  // Alamat ringkas untuk ditampilkan
  String get alamatRingkas {
    final nama = alamatKirim['nama_penerima'] ?? '';
    final hp = alamatKirim['no_hp'] ?? alamatKirim['telepon'] ?? '';
    final addr = alamatKirim['alamat_lengkap'] ?? alamatKirim['alamat'] ?? '';
    final kota = alamatKirim['kota'] ?? '';
    final prov = alamatKirim['provinsi'] ?? '';
    final kodePos = alamatKirim['kode_pos'] ?? '';
    return '$nama • $hp\n$addr, $kota, $prov $kodePos'.trim();
  }

  Order copyWith({
    OrderStatus? status,
    String? catatan,
    String? ekspedisi,
  }) {
    return Order(
      id: id,
      userId: userId,
      kodeOrder: kodeOrder,
      totalHarga: totalHarga,
      grandTotal: grandTotal,
      ongkir: ongkir,
      pajakNominal: pajakNominal,
      status: status ?? this.status,
      catatan: catatan ?? this.catatan,
      alamatKirim: alamatKirim,
      ekspedisi: ekspedisi ?? this.ekspedisi,
      namaToko: namaToko,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      items: items,
      payment: payment,
    );
  }
}
