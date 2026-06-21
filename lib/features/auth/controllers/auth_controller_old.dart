// // lib/features/auth/controllers/auth_controller.dart
// import 'package:flutter/material.dart';
// import '../../../core/services/supabase_service.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import '../models/auth_models.dart';

// extension UserRoleX on UserRole {
//   static UserRole fromString(String s) {
//     switch (s) {
//       case 'pengrajin':  return UserRole.seller;
//       case 'pemerintah': return UserRole.government;
//       default:           return UserRole.buyer;
//     }
//   }
// }

// // ─── Controller ───────────────────────────────────────────
// class AuthController extends ChangeNotifier {
//   AuthStatus _status = AuthStatus.initial;
//   String?    _error;
//   UserRole   _role   = UserRole.buyer;

//   // Getters
//   AuthStatus get status    => _status;
//   String?    get error     => _error;
//   UserRole   get role      => _role;
//   bool       get isLoading => _status == AuthStatus.loading;
//   bool       get isLoggedIn => SupabaseService.isLoggedIn;

//   // ── Init: cek sesi aktif saat app dibuka ─────────────────
//   Future<void> init() async {
//     if (!SupabaseService.isLoggedIn) return;
//     try {
//       final r = await SupabaseService.getUserRole(
//         SupabaseService.currentUser!.id,
//       );
//       _role = UserRoleX.fromString(r);
//       notifyListeners();
//     } catch (_) {}
//   }

//   // ═══════════════════════════════════════════════════════
//   // PEMBELI: LOGIN
//   // ═══════════════════════════════════════════════════════
//   Future<bool> loginPembeli({
//     required String email,
//     required String password,
//   }) async {
//     _loading();
//     try {
//       final res = await SupabaseService.login(email, password);
//       if (res.user == null) { _err('Login gagal, coba lagi'); return false; }

//       // Verifikasi role
//       final r = await SupabaseService.getUserRole(res.user!.id);
//       if (r != 'pembeli') {
//         await SupabaseService.logout();
//         _err('Akun ini bukan akun Pembeli. Gunakan portal yang sesuai.');
//         return false;
//       }
//       _role = UserRole.buyer;
//       _ok();
//       return true;
//     } on AuthException catch (e) {
//       _err(_mapAuthErr(e.message));
//       return false;
//     } catch (e) {
//       _err('Terjadi kesalahan. Periksa koneksi internet.');
//       return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // PEMBELI: REGISTER
//   // ═══════════════════════════════════════════════════════
//   Future<bool> registerPembeli({
//     required String namaDepan,
//     required String namaBelakang,
//     required String email,
//     required String noTelepon,
//     required String password,
//     String negara = 'Indonesia',
//   }) async {
//     _loading();
//     try {
//       await SupabaseService.registerPembeli(
//         namaDepan: namaDepan,
//         namaBelakang: namaBelakang,
//         email: email,
//         noTelepon: noTelepon,
//         password: password,
//         negara: negara,
//       );
//       _role = UserRole.buyer;
//       _ok();
//       return true;
//     } on AuthException catch (e) {
//       _err(_mapAuthErr(e.message));
//       return false;
//     } catch (e) {
//       _err(e.toString().replaceAll('Exception: ', ''));
//       return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // PENGRAJIN: LOGIN
//   // ═══════════════════════════════════════════════════════
//   Future<bool> loginPengrajin({
//     required String email,
//     required String password,
//   }) async {
//     _loading();
//     try {
//       final res = await SupabaseService.login(email, password);
//       if (res.user == null) { _err('Login gagal'); return false; }

//       final r = await SupabaseService.getUserRole(res.user!.id);
//       if (r != 'pengrajin') {
//         await SupabaseService.logout();
//         _err('Akun ini bukan akun Pengrajin.');
//         return false;
//       }
//       _role = UserRole.seller;
//       _ok();
//       return true;
//     } on AuthException catch (e) {
//       _err(_mapAuthErr(e.message));
//       return false;
//     } catch (e) {
//       _err('Terjadi kesalahan. Periksa koneksi internet.');
//       return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // PENGRAJIN: REGISTER (Self-Onboarding sesuai wireframe)
//   // ═══════════════════════════════════════════════════════
//   Future<bool> registerPengrajin({
//     required String nama,
//     required String noKtp,
//     required String email,
//     required String noTelepon,
//     required String password,
//     required String namaUsaha,
//     required String jenisKerajinan,
//     required String alamatUsaha,
//     String? noRekening,
//   }) async {
//     _loading();
//     try {
//       await SupabaseService.registerPengrajin(
//         nama: nama,
//         noKtp: noKtp,
//         email: email,
//         noTelepon: noTelepon,
//         password: password,
//         namaUsaha: namaUsaha,
//         jenisKerajinan: jenisKerajinan,
//         alamatUsaha: alamatUsaha,
//         noRekening: noRekening,
//       );
//       _role = UserRole.seller;
//       _ok();
//       return true;
//     } on AuthException catch (e) {
//       _err(_mapAuthErr(e.message));
//       return false;
//     } catch (e) {
//       _err(e.toString().replaceAll('Exception: ', ''));
//       return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // PEMERINTAH: LOGIN (HALAMAN TERPISAH & RAHASIA)
//   // Email + Password + OTP wajib
//   // ═══════════════════════════════════════════════════════
//   Future<bool> loginPemerintah({
//     required String email,
//     required String password,
//     required String otp,
//   }) async {
//     _loading();
//     try {
//       await SupabaseService.loginPemerintah(
//         email: email,
//         password: password,
//         otp: otp,
//       );
//       _role = UserRole.government;
//       _ok();
//       return true;
//     } on AuthException catch (e) {
//       _err(_mapAuthErr(e.message));
//       return false;
//     } catch (e) {
//       _err(e.toString().replaceAll('Exception: ', ''));
//       return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // GOOGLE SIGN-IN (Pembeli)
//   // ═══════════════════════════════════════════════════════
//   Future<void> loginGoogle() async {
//     _loading();
//     try {
//       await SupabaseService.signInWithGoogle();
//       _ok();
//     } catch (e) {
//       _err('Google Sign-In gagal. Coba lagi.');
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // UNIFIED LOGIN (based on role)
//   // ═══════════════════════════════════════════════════════
//   Future<bool> login({
//     required String email,
//     required String password,
//   }) async {
//     switch (_role) {
//       case UserRole.buyer:
//         return loginPembeli(email: email, password: password);
//       case UserRole.seller:
//         return loginPengrajin(email: email, password: password);
//       case UserRole.government:
//         // Government login requires OTP, but for now assume no OTP or handle separately
//         return loginPemerintah(email: email, password: password, otp: ''); // TODO: handle OTP
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // SET ROLE
//   // ═══════════════════════════════════════════════════════
//   void setRole(UserRole role) {
//     _role = role;
//     notifyListeners();
//   }

//   // ═══════════════════════════════════════════════════════
//   // UNIFIED REGISTER
//   // ═══════════════════════════════════════════════════════
//   Future<bool> register({
//     required String email,
//     required String password,
//     required String namaDepan,
//     required String namaBelakang,
//     required String noTelepon,
//     String? noKtp,
//     String? namaUsaha,
//     String? jenisKerajinan,
//     String? alamatUsaha,
//     String? noRekening,
//   }) async {
//     switch (_role) {
//       case UserRole.buyer:
//         return registerPembeli(
//           namaDepan: namaDepan,
//           namaBelakang: namaBelakang,
//           email: email,
//           noTelepon: noTelepon,
//           password: password,
//         );
//       case UserRole.seller:
//         return registerPengrajin(
//           nama: '$namaDepan $namaBelakang',
//           noKtp: noKtp!,
//           email: email,
//           noTelepon: noTelepon,
//           password: password,
//           namaUsaha: namaUsaha!,
//           jenisKerajinan: jenisKerajinan!,
//           alamatUsaha: alamatUsaha!,
//           noRekening: noRekening,
//         );
//       case UserRole.government:
//         // Government register not implemented yet
//         _err('Pendaftaran pemerintah belum tersedia');
//         return false;
//     }
//   }

//   // ═══════════════════════════════════════════════════════
//   // LOGOUT
//   // ═══════════════════════════════════════════════════════
//   Future<void> logout() async {
//     await SupabaseService.logout();
//     _role   = UserRole.buyer;
//     _status = AuthStatus.initial;
//     _error  = null;
//     notifyListeners();
//   }

//   // ── Helpers ───────────────────────────────────────────
//   String _mapAuthErr(String msg) {
//     if (msg.contains('Invalid login credentials')) return 'Email atau password salah';
//     if (msg.contains('Email not confirmed'))       return 'Verifikasi email Anda terlebih dahulu';
//     if (msg.contains('already registered'))        return 'Email sudah terdaftar';
//     if (msg.contains('Password should be'))        return 'Password minimal 8 karakter';
//     if (msg.contains('Unable to validate'))        return 'Email tidak valid';
//     if (msg.contains('network'))                   return 'Periksa koneksi internet';
//     return msg;
//   }

//   void _loading() { _status = AuthStatus.loading;  _error = null; notifyListeners(); }
//   void _ok()      { _status = AuthStatus.success;  _error = null; notifyListeners(); }
//   void _err(String m) { _status = AuthStatus.error; _error = m;   notifyListeners(); }
//   void clearError() {
//     _error = null;
//     if (_status == AuthStatus.error) _status = AuthStatus.initial;
//     notifyListeners();
//   }
// }