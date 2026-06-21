class ShippingOption {
  final String id;
  final String name;
  final String layanan;
  final int estimasiHari;
  final double hargaPerKg;

  const ShippingOption({
    required this.id,
    required this.name,
    required this.layanan,
    required this.estimasiHari,
    required this.hargaPerKg,
  });

  double hitungOngkir(int beratGram) {
    final kg = (beratGram / 1000).ceil().clamp(1, 999);
    return hargaPerKg * kg;
  }

  String get estimasiLabel => '$estimasiHari-${estimasiHari + 1} hari kerja';
}

class ShippingService {
  static const List<ShippingOption> options = [
    ShippingOption(id: 'jne_reg',    name: 'JNE',        layanan: 'REG',         estimasiHari: 3, hargaPerKg: 9000),
    ShippingOption(id: 'jne_yes',    name: 'JNE',        layanan: 'YES',         estimasiHari: 1, hargaPerKg: 35000),
    ShippingOption(id: 'jnt_reg',    name: 'J&T Express',layanan: 'Regular',     estimasiHari: 3, hargaPerKg: 8000),
    ShippingOption(id: 'sicepat',    name: 'SiCepat',    layanan: 'REG',         estimasiHari: 2, hargaPerKg: 8500),
    ShippingOption(id: 'pos_reg',    name: 'Pos Indonesia',layanan: 'Reguler',   estimasiHari: 5, hargaPerKg: 7000),
  ];

  static List<ShippingOption> getOptions() => options;

  static ShippingOption? findById(String id) {
    try {
      return options.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }
}
