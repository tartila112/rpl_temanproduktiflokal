class Review {
  final String id;
  final String pesananId;
  final String produkId;
  final String userId;
  final int rating;
  final String? komentar;
  final List<String> fotoUrls;
  final DateTime tglUlasan;
  // From joins
  final String? namaUser;
  final String? fotoUser;
  final String? namaProduk;
  final List<String> fotoProduk;

  const Review({
    required this.id,
    required this.pesananId,
    required this.produkId,
    required this.userId,
    required this.rating,
    this.komentar,
    this.fotoUrls = const [],
    required this.tglUlasan,
    this.namaUser,
    this.fotoUser,
    this.namaProduk,
    this.fotoProduk = const [],
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    final userData   = json['users']  as Map<String, dynamic>?;
    final produkData = json['produk'] as Map<String, dynamic>?;

    return Review(
      id:          json['id']         as String,
      pesananId:   json['pesanan_id'] as String,
      produkId:    json['produk_id']  as String,
      userId:      json['user_id']    as String,
      rating:      (json['rating'] as num).toInt(),
      komentar:    json['komentar'] as String?,
      fotoUrls:    List<String>.from(json['foto_urls'] ?? []),
      tglUlasan:   DateTime.parse(json['tgl_ulasan'] as String),
      namaUser:    userData?['nama']     as String?,
      fotoUser:    userData?['foto_url'] as String?,
      namaProduk:  produkData?['nama_produk'] as String?,
      fotoProduk:  produkData != null
          ? List<String>.from(produkData['foto_urls'] ?? [])
          : const [],
    );
  }

  /// "Khairatulhusna" → "Kha**********a"
  String get namaUserSensor {
    final name = namaUser ?? 'Pembeli';
    if (name.length <= 4) return name;
    final stars = '*' * (name.length - 4);
    return '${name.substring(0, 3)}$stars${name[name.length - 1]}';
  }
}
