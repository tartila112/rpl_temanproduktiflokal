// lib/features/seller/controllers/seller_profile_controller.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/geocoding_service.dart';
import '../../auth/models/auth_models.dart';
import '../../pemerintah/services/government_service.dart';

enum SellerProfileState { initial, loading, success, error }

class SellerProfileController extends ChangeNotifier {
  SellerProfileState _state = SellerProfileState.initial;
  String? _error;
  UserProfile? _profile;
  Map<String, dynamic>? _pemilikUsaha;

  // Profile form fields
  late TextEditingController namaController;
  late TextEditingController noTeleponController;
  late TextEditingController alamatController;
  late TextEditingController negaraController;

  // Pemilik Usaha form fields
  late TextEditingController namaUsahaController;
  late TextEditingController noKtpController;
  late TextEditingController jenisKerajinanController;
  late TextEditingController alamatUsahaController;
  late TextEditingController noRekeningController;

  // Structured address fields
  late TextEditingController provinsiController;
  late TextEditingController kotaKabupatenController;
  late TextEditingController kecamatanController;
  late TextEditingController kelurahanController;
  late TextEditingController detailAlamatController;
  late TextEditingController kodePosController;

  // Getters
  SellerProfileState get state => _state;
  String? get error => _error;
  UserProfile? get profile => _profile;
  Map<String, dynamic>? get pemilikUsaha => _pemilikUsaha;
  bool get isLoading => _state == SellerProfileState.loading;

  SellerProfileController() {
    namaController = TextEditingController();
    noTeleponController = TextEditingController();
    alamatController = TextEditingController();
    negaraController = TextEditingController();

    namaUsahaController = TextEditingController();
    noKtpController = TextEditingController();
    jenisKerajinanController = TextEditingController();
    alamatUsahaController = TextEditingController();
    noRekeningController = TextEditingController();

    provinsiController = TextEditingController();
    kotaKabupatenController = TextEditingController();
    kecamatanController = TextEditingController();
    kelurahanController = TextEditingController();
    detailAlamatController = TextEditingController();
    kodePosController = TextEditingController();
  }

  @override
  void dispose() {
    namaController.dispose();
    noTeleponController.dispose();
    alamatController.dispose();
    negaraController.dispose();

    namaUsahaController.dispose();
    noKtpController.dispose();
    jenisKerajinanController.dispose();
    alamatUsahaController.dispose();
    noRekeningController.dispose();

    provinsiController.dispose();
    kotaKabupatenController.dispose();
    kecamatanController.dispose();
    kelurahanController.dispose();
    detailAlamatController.dispose();
    kodePosController.dispose();
    super.dispose();
  }

  Future<void> loadProfile(UserProfile? userProfile) async {
    _setState(SellerProfileState.loading);
    try {
      if (userProfile != null) {
        _profile = userProfile;
        
        final userId = userProfile.id;
        final pemilik = await SupabaseService.getPemilikUsaha(userId);
        _pemilikUsaha = pemilik;
        
        _populateFields(userProfile, pemilik);
        _setState(SellerProfileState.success);
      } else {
        throw Exception('Profile tidak ditemukan');
      }
    } catch (e) {
      _setError(e.toString());
    }
  }

  Future<bool> updateProfile({
    required String nama,
    required String noTelepon,
    required String alamat,
    required String negara,
    required String namaUsaha,
    required String noKtp,
    required String jenisKerajinan,
    required String alamatUsaha,
    required String noRekening,
  }) async {
    _setState(SellerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      
      if (userId == null) throw Exception('User tidak login');

      // 1. Update users table
      await supabase.from('users').update({
        'nama': nama,
        'no_telepon': noTelepon,
        'alamat': alamat,
        'negara': negara,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      // 2. Update pemilik_usaha table
      await SupabaseService.updatePemilikUsaha(
        userId: userId,
        namaUsaha: namaUsaha,
        nomorKtp: noKtp,
        jenisKerajinan: jenisKerajinan,
        alamatUsaha: alamatUsaha,
        nomorRekening: noRekening,
      );

      // Update local state
      _profile = _profile?.copyWith(
        nama: nama,
        noTelepon: noTelepon,
        alamat: alamat,
        negara: negara,
      );

      // Reload pemilik_usaha dari DB — penting agar row baru (hasil INSERT)
      // langsung tersimpan di state sehingga cek pemilikId selanjutnya benar.
      _pemilikUsaha = await SupabaseService.getPemilikUsaha(userId);

      // 3. Update structured address + auto-geocoding
      if (provinsiController.text.isNotEmpty && kecamatanController.text.isNotEmpty) {
        try {
          final govService = GovernmentService();
          await govService.updatePengrajinAddressByUserId(
            userId: userId,
            provinsi: provinsiController.text,
            kotaKabupaten: kotaKabupatenController.text,
            kecamatan: kecamatanController.text,
            kelurahan: kelurahanController.text,
            detailAlamat: detailAlamatController.text,
            kodePos: kodePosController.text,
          );

          // Auto-geocode: convert address text → lat/lng → save to DB
          final fullAddress = GeocodingService.buildAddress(
            alamatUsaha: alamatUsahaController.text,
            kecamatan:   kecamatanController.text,
            kabupaten:   kotaKabupatenController.text,
            provinsi:    provinsiController.text,
          );
          if (fullAddress.isNotEmpty) {
            final coords = await GeocodingService.geocode(fullAddress);
            if (coords != null) {
              final pemilik = _pemilikUsaha;
              if (pemilik != null) {
                await Supabase.instance.client
                    .from('pemilik_usaha')
                    .update({'latitude': coords.lat, 'longitude': coords.lng})
                    .eq('user_id', userId);
                debugPrint('[Geocoding] Saved: ${coords.lat}, ${coords.lng}');
              }
            }
          }
        } catch (e) {
          debugPrint('Address/geocoding update error: $e');
        }
      }

      _setState(SellerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> updateProfilePicture(String imageUrl) async {
    _setState(SellerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) throw Exception('User tidak login');

      await supabase.from('users').update({
        'foto_profil': imageUrl,
        'foto_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      _profile = _profile?.copyWith(fotoProfil: imageUrl);
      _setState(SellerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    _setState(SellerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      final email = supabase.auth.currentUser?.email;
      if (email == null) throw Exception('Email tidak ditemukan');

      try {
        await supabase.auth.signInWithPassword(
          email: email,
          password: oldPassword,
        );
      } catch (e) {
        throw Exception('Password lama tidak sesuai');
      }

      await supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );

      _setState(SellerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  void _populateFields(UserProfile profile, Map<String, dynamic>? pemilik) {
    namaController.text = profile.nama;
    noTeleponController.text = profile.noTelepon ?? '';
    alamatController.text = profile.alamat ?? '';
    negaraController.text = profile.negara ?? 'Indonesia';

    if (pemilik != null) {
      namaUsahaController.text = pemilik['nama_usaha'] ?? '';
      noKtpController.text = pemilik['nomor_ktp'] ?? '';
      jenisKerajinanController.text = pemilik['jenis_kerajinan'] ?? '';
      alamatUsahaController.text = pemilik['alamat_usaha'] ?? pemilik['alamat'] ?? '';
      noRekeningController.text = pemilik['nomor_rekening'] ?? '';

      // Structured address fields
      provinsiController.text = pemilik['provinsi'] ?? '';
      kotaKabupatenController.text = pemilik['kota_kabupaten'] ?? '';
      kecamatanController.text = pemilik['kecamatan'] ?? '';
      kelurahanController.text = pemilik['kelurahan'] ?? '';
      detailAlamatController.text = pemilik['alamat'] ?? '';
      kodePosController.text = pemilik['kode_pos'] ?? '';
    }
  }

  void _setState(SellerProfileState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = SellerProfileState.error;
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
