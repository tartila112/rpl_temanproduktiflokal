import 'dart:convert';
import 'package:http/http.dart' as http;

/// Google Maps Geocoding API via HTTP.
/// Masukkan API key yang sama dengan yang digunakan di AndroidManifest.xml / AppDelegate.swift.
class GeocodingService {
  // Ganti dengan API key project ini (Google Cloud → Credentials)
  static const String _apiKey = 'YOUR_GOOGLE_MAPS_API_KEY';

  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';

  /// Mengubah alamat teks menjadi koordinat latitude/longitude.
  /// Mengembalikan null jika geocoding gagal atau API key belum dikonfigurasi.
  static Future<({double lat, double lng})?> geocode(String alamat) async {
    if (_apiKey == 'YOUR_GOOGLE_MAPS_API_KEY' || _apiKey.isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'address': alamat,
        'key': _apiKey,
        'region': 'id',
        'language': 'id',
      });

      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['status'] != 'OK') return null;

      final results = body['results'] as List;
      if (results.isEmpty) return null;

      final location = results[0]['geometry']['location'] as Map;
      return (
        lat: (location['lat'] as num).toDouble(),
        lng: (location['lng'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Membangun string alamat dari komponen yang ada.
  static String buildAddress({
    String? alamatUsaha,
    String? kecamatan,
    String? kabupaten,
    String? provinsi,
  }) {
    return [alamatUsaha, kecamatan, kabupaten, provinsi]
        .where((s) => s != null && s.isNotEmpty)
        .join(', ');
  }
}
