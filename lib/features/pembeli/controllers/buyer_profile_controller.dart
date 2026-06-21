// lib/features/pembeli/controllers/buyer_profile_controller.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../auth/models/auth_models.dart';

enum BuyerProfileState { initial, loading, success, error }

class BuyerProfileController extends ChangeNotifier {
  BuyerProfileState _state = BuyerProfileState.initial;
  String? _error;
  UserProfile? _profile;

  // Profile form fields
  late TextEditingController namaController;
  late TextEditingController noTeleponController;
  late TextEditingController alamatController;
  late TextEditingController negaraController;

  // Getters
  BuyerProfileState get state => _state;
  String? get error => _error;
  UserProfile? get profile => _profile;
  bool get isLoading => _state == BuyerProfileState.loading;

  BuyerProfileController() {
    namaController = TextEditingController();
    noTeleponController = TextEditingController();
    alamatController = TextEditingController();
    negaraController = TextEditingController();
  }

  @override
  void dispose() {
    namaController.dispose();
    noTeleponController.dispose();
    alamatController.dispose();
    negaraController.dispose();
    super.dispose();
  }

  // ── Load profile ──────────────────────────────
  Future<void> loadProfile(UserProfile? userProfile) async {
    _setState(BuyerProfileState.loading);
    try {
      if (userProfile != null) {
        _profile = userProfile;
        _populateFields(userProfile);
        _setState(BuyerProfileState.success);
      } else {
        throw Exception('Profile tidak ditemukan');
      }
    } catch (e) {
      _setError(e.toString());
    }
  }

  // ── Update profile ────────────────────────────
  Future<bool> updateProfile({
    required String nama,
    required String noTelepon,
    required String alamat,
    required String negara,
  }) async {
    _setState(BuyerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      
      if (userId == null) throw Exception('User tidak login');

      await supabase.from('users').update({
        'nama': nama,
        'no_telepon': noTelepon,
        'alamat': alamat,
        'negara': negara,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      // Update local profile
      _profile = _profile?.copyWith(
        nama: nama,
        noTelepon: noTelepon,
        alamat: alamat,
        negara: negara,
      );

      _setState(BuyerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Update profile picture ────────────────────
  Future<bool> updateProfilePicture(String imageUrl) async {
    _setState(BuyerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) throw Exception('User tidak login');

      await supabase.from('users').update({
        'foto_profil': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      _profile = _profile?.copyWith(fotoProfil: imageUrl);
      _setState(BuyerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Change password ───────────────────────────
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    _setState(BuyerProfileState.loading);
    try {
      final supabase = Supabase.instance.client;
      
      // Verify old password by attempting to re-authenticate
      final email = supabase.auth.currentUser?.email;
      if (email == null) throw Exception('Email tidak ditemukan');

      // Try to sign in with old password
      try {
        await supabase.auth.signInWithPassword(
          email: email,
          password: oldPassword,
        );
      } catch (e) {
        throw Exception('Password lama tidak sesuai');
      }

      // Update to new password
      await supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );

      _setState(BuyerProfileState.success);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Private helpers ───────────────────────────
  void _populateFields(UserProfile profile) {
    namaController.text = profile.nama;
    noTeleponController.text = profile.noTelepon ?? '';
    alamatController.text = profile.alamat ?? '';
    negaraController.text = profile.negara ?? 'Indonesia';
  }

  void _setState(BuyerProfileState state) {
    _state = state;
    _error = null;
    notifyListeners();
  }

  void _setError(String error) {
    _state = BuyerProfileState.error;
    _error = error;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
