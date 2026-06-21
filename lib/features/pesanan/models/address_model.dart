class AlamatPengiriman {
  final String id;
  final String userId;
  final String namaPenerima;
  final String noHp;
  final String provinsi;
  final String kota;
  final String kecamatan;
  final String kodePos;
  final String alamatLengkap;
  final bool isDefault;
  final DateTime createdAt;

  const AlamatPengiriman({
    required this.id,
    required this.userId,
    required this.namaPenerima,
    required this.noHp,
    required this.provinsi,
    required this.kota,
    required this.kecamatan,
    required this.kodePos,
    required this.alamatLengkap,
    required this.isDefault,
    required this.createdAt,
  });

  factory AlamatPengiriman.fromJson(Map<String, dynamic> json) {
    return AlamatPengiriman(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      namaPenerima: json['nama_penerima'] as String,
      noHp: json['no_hp'] as String,
      provinsi: json['provinsi'] as String,
      kota: json['kota'] as String,
      kecamatan: json['kecamatan'] as String,
      kodePos: json['kode_pos'] as String,
      alamatLengkap: json['alamat_lengkap'] as String,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'nama_penerima': namaPenerima,
    'no_hp': noHp,
    'provinsi': provinsi,
    'kota': kota,
    'kecamatan': kecamatan,
    'kode_pos': kodePos,
    'alamat_lengkap': alamatLengkap,
    'is_default': isDefault,
  };

  String get ringkasan =>
      '$alamatLengkap, $kecamatan, $kota, $provinsi $kodePos';

  AlamatPengiriman copyWith({
    String? namaPenerima,
    String? noHp,
    String? provinsi,
    String? kota,
    String? kecamatan,
    String? kodePos,
    String? alamatLengkap,
    bool? isDefault,
  }) {
    return AlamatPengiriman(
      id: id,
      userId: userId,
      namaPenerima: namaPenerima ?? this.namaPenerima,
      noHp: noHp ?? this.noHp,
      provinsi: provinsi ?? this.provinsi,
      kota: kota ?? this.kota,
      kecamatan: kecamatan ?? this.kecamatan,
      kodePos: kodePos ?? this.kodePos,
      alamatLengkap: alamatLengkap ?? this.alamatLengkap,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt,
    );
  }
}
