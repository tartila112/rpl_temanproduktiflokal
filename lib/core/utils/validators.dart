// lib/core/utils/validators.dart
class Validators {
  Validators._();

  static String? required(String? v, {String field = 'Kolom ini'}) =>
      (v == null || v.trim().isEmpty) ? '$field wajib diisi' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(v.trim()))
      return 'Format email tidak valid';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password wajib diisi';
    if (v.length < 8) return 'Password minimal 8 karakter';
    return null;
  }

  static String? confirmPass(String? v, String original) {
    if (v == null || v.isEmpty) return 'Konfirmasi password wajib diisi';
    if (v != original) return 'Password tidak cocok';
    return null;
  }

  static String? confirmPassword(String? v, String original) => confirmPass(v, original);

  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'Nama wajib diisi';
    if (v.trim().length < 2) return 'Nama minimal 2 karakter';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'No. HP wajib diisi';
    final c = v.replaceAll(RegExp(r'[\s\-]'), '');
    if (c.length < 10 || c.length > 15) return 'No. HP tidak valid';
    return null;
  }

  static String? nik(String? v) {
    if (v == null || v.trim().isEmpty) return 'NIK wajib diisi';
    if (v.replaceAll(' ', '').length != 16) return 'NIK harus 16 digit';
    return null;
  }

  static String? otp(String? v) {
    if (v == null || v.trim().isEmpty) return 'Kode OTP wajib diisi';
    if (v.trim().length != 6) return 'OTP harus 6 digit angka';
    return null;
  }
}

const List<String> kNegaraList = [
  '🇮🇩 Indonesia',
  '🇺🇸 United States',
  '🇸🇬 Singapore',
  '🇲🇾 Malaysia',
  '🇦🇺 Australia',
  '🇬🇧 United Kingdom',
  '🇩🇪 Germany',
  '🇯🇵 Japan',
  '🇰🇷 South Korea',
  '🇨🇳 China',
];

const List<String> kJenisKerajinan = [
  'Tas & Dompet Eceng Gondok',
  'Anyaman Rotan',
  'Tenun Tradisional',
  'Kerajinan Purun',
  'Kerajinan Bambu',
  'Dekorasi Rumah',
  'Aksesoris Fashion',
  'Lainnya',
];