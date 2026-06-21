// lib/core/models/product.dart
class Product {
  final String id;
  final String nama;
  final String? deskripsi;
  final double harga;
  final int stok;
  final int? beratGram;
  final String? kategori;
  final List<String> gambar;
  final String? pemilikId;
  final String status;
  final bool exportReady;
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.nama,
    this.deskripsi,
    required this.harga,
    required this.stok,
    this.beratGram,
    this.kategori,
    this.gambar = const [],
    this.pemilikId,
    this.status = 'draft',
    this.exportReady = false,
    this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      nama: json['nama_produk'] as String? ?? '',
      deskripsi: json['deskripsi'] as String?,
      harga: (json['harga'] as num?)?.toDouble() ?? 0,
      stok: (json['stok'] as int?) ?? 0,
      beratGram: json['berat_gram'] as int?,
      kategori: json['kategori'] as String?,
      gambar: List<String>.from(json['foto_urls'] ?? []),
      pemilikId: json['pemilik_id'] as String?,
      status: json['status'] as String? ?? 'draft',
      exportReady: json['export_ready'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_produk': nama,
      'deskripsi': deskripsi,
      'harga': harga,
      'stok': stok,
      'berat_gram': beratGram,
      'kategori': kategori,
      'foto_urls': gambar,
      'pemilik_id': pemilikId,
      'status': status,
      'export_ready': exportReady,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}