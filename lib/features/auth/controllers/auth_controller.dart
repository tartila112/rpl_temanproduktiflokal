import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/supabase_service.dart';
import '../models/auth_models.dart';

// Deep-link redirect untuk password recovery — harus didaftarkan di
// Supabase Dashboard → Authentication → URL Configuration → Redirect URLs
const _kResetRedirectUrl = 'io.supabase.tpl://reset-callback';

final _sb = Supabase.instance.client;

class AuthController extends ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  String?    _error;
  UserRole   _role    = UserRole.buyer;
  UserProfile? _profile;

  // Status verifikasi khusus pengrajin ('menunggu' / 'ditolak' / null = sudah terverifikasi)
  String? _sellerVerifStatus;
  String? _sellerCatatanPenolakan;

  AuthStatus get status    => _status;
  String?    get error     => _error;
  UserRole   get role      => _role;
  UserProfile? get profile => _profile;
  bool       get isLoading => _status == AuthStatus.loading;
  bool       get isLoggedIn => _sb.auth.currentUser != null;
  String?    get sellerVerifStatus => _sellerVerifStatus;
  String?    get sellerCatatanPenolakan => _sellerCatatanPenolakan;

  // ── Cek role & profile dari tabel users ───────
  Future<void> init() async {
    final user = _sb.auth.currentUser;
    if (user == null) return;
    try {
      await _loadProfile(user.id);

      // Auto logout jika ditangguhkan (suspended)
      if (_profile != null && _profile!.aktif == false) {
        debugPrint('[AuthController] User ditangguhkan. Logging out.');
        await logout();
        return;
      }

      // Cek status verifikasi jika pengrajin
      if (_profile?.role == UserRole.seller) {
        await _checkSellerVerification(user.id);
      } else {
        _sellerVerifStatus = null;
        _sellerCatatanPenolakan = null;
      }
    } catch (e) {
      debugPrint('[AuthController] init error: $e');

      // Jika user tidak ditemukan di public.users (menandakan user telah dihapus permanen),
      // maka log out dan bersihkan session agar tidak tersangkut sebagai ghost user.
      final errStr = e.toString();
      if (errStr.contains('PGRST116') ||
          errStr.contains('0 rows') ||
          errStr.contains('not found') ||
          errStr.contains('406')) {
        debugPrint('[AuthController] User tidak ditemukan di DB (dihapus). Logging out.');
        await logout();
      }
    }
  }

  // ── Helper: cek status verifikasi pengrajin ───
  Future<void> _checkSellerVerification(String userId) async {
    _sellerVerifStatus = null;
    _sellerCatatanPenolakan = null;
    try {
      final data = await _sb
          .from('pemilik_usaha')
          .select('status_verivikasi, catatan_penolakan')
          .eq('user_id', userId)
          .maybeSingle();
      final status = data?['status_verivikasi'] as String? ?? 'menunggu';
      if (status != 'terverifikasi') {
        _sellerVerifStatus = status;
        _sellerCatatanPenolakan = data?['catatan_penolakan'] as String?;
      }
    } catch (e) {
      debugPrint('[AuthController] _checkSellerVerification error: $e');
    }
    notifyListeners();
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final profile = await SupabaseService.getUserProfile(uid)
          .timeout(const Duration(seconds: 8), onTimeout: () {
        throw Exception('Timeout memuat profil pengguna');
      });
      _profile = profile;
      _role = profile.role;
      notifyListeners();
    } catch (e) {
      debugPrint('[AuthController] _loadProfile error: $e');
      rethrow;
    }
  }

  // ── LOGIN ─────────────────────────────────────
  Future<bool> login({required String email, required String password}) async {
    _setLoading();
    try {
      final response = await _sb.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user ?? _sb.auth.currentUser;
      if (user == null) {
        throw AuthException('Email atau password salah');
      }

      await _loadProfile(user.id);

      if (_profile != null && _profile!.aktif == false) {
        await _sb.auth.signOut();
        _profile = null;
        throw AuthException('Akun Anda ditangguhkan (suspended). Silakan hubungi administrator.');
      }

      // Cek status verifikasi pengrajin
      if (_profile?.role == UserRole.seller) {
        await _checkSellerVerification(user.id);
      } else {
        _sellerVerifStatus = null;
        _sellerCatatanPenolakan = null;
      }

      _setSuccess();
      return true;
    } on AuthException catch (e) {
      _setError(_mapAuthError(e.message));
      return false;
    } catch (e) {
      _setError('Terjadi kesalahan saat login: ${e.toString()}');
      return false;
    }
  }

  // ── REGISTER ──────────────────────────────────
  Future<bool> register({
    required UserRole role,
    required String email,
    required String password,
    required String noTelepon,
    String? namaDepan,
    String? namaBelakang,
    String? nama,
    String? noKtp,
    String? namaUsaha,
    String? jenisKerajinan,
    String? alamatUsaha,
    String? noRekening,
  }) async {
    // ── Guard: role pemerintah TIDAK boleh register ──
    if (role == UserRole.government) {
      _setError('Akun pemerintah tidak dapat didaftarkan secara mandiri. '
          'Hubungi administrator untuk mendapatkan akses.');
      return false;
    }

    _setLoading();
    try {
      // Pastikan membersihkan sesi aktif sebelumnya agar tidak bercampur dengan akun baru
      await _sb.auth.signOut();

      final AuthResponse response;
      if (role == UserRole.buyer) {
        response = await SupabaseService.registerPembeli(
          namaDepan: namaDepan ?? '',
          namaBelakang: namaBelakang ?? '',
          email: email,
          noTelepon: noTelepon,
          password: password,
        );
      } else if (role == UserRole.seller) {
        response = await SupabaseService.registerPengrajin(
          nama: nama ?? '',
          noKtp: noKtp ?? '',
          email: email,
          noTelepon: noTelepon,
          password: password,
          namaUsaha: namaUsaha ?? '',
          jenisKerajinan: jenisKerajinan ?? '',
          alamatUsaha: alamatUsaha ?? '',
          noRekening: noRekening,
        );
      } else {
        // Fallback — seharusnya tidak pernah tercapai
        _setError('Role tidak dikenali.');
        return false;
      }

      if (response.user == null) {
        throw Exception('Gagal membuat akun. Coba lagi.');
      }

      // Jika sign-up tidak langsung menghasilkan session, login ulang otomatis.
      if (_sb.auth.currentUser == null) {
        final loginResponse = await _sb.auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        if (loginResponse.user == null) {
          throw Exception('Akun dibuat, tetapi login otomatis gagal. Silakan masuk kembali.');
        }
      }

      final currentUser = _sb.auth.currentUser ?? response.user;
      if (currentUser == null) {
        throw Exception('Gagal memuat sesi pengguna setelah registrasi.');
      }

      await _loadProfile(currentUser.id);

      // Pengrajin baru selalu dimulai dengan status 'menunggu'
      if (role == UserRole.seller) {
        _sellerVerifStatus = 'menunggu';
        _sellerCatatanPenolakan = null;
      } else {
        _sellerVerifStatus = null;
        _sellerCatatanPenolakan = null;
      }

      _setSuccess();
      return true;
    } on AuthException catch (e) {
      _setError(_mapAuthError(e.message));
      return false;
    } catch (e) {
      _setError('Terjadi kesalahan: ${e.toString()}');
      return false;
    }
  }

  // ── FORGOT PASSWORD: kirim email reset ───────────────────
  Future<bool> sendPasswordReset(String email) async {
    _setLoading();
    try {
      final exists = await _sb
          .from('users')
          .select('id')
          .eq('email', email.trim())
          .maybeSingle();

      if (exists == null) {
        _setError('Email tidak terdaftar di sistem kami');
        return false;
      }

      await _sb.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: _kResetRedirectUrl,
      );

      _setSuccess();
      return true;
    } on AuthException catch (e) {
      _setError(_mapAuthError(e.message));
      return false;
    } catch (e) {
      _setError('Gagal mengirim email reset. Periksa koneksi internet Anda.');
      return false;
    }
  }

  // ── RESET PASSWORD: simpan password baru ─────────────────
  Future<bool> updatePassword(String newPassword) async {
    _setLoading();
    try {
      await _sb.auth.updateUser(UserAttributes(password: newPassword));
      await _sb.auth.signOut();
      _profile = null;
      _role    = UserRole.buyer;
      _setSuccess();
      return true;
    } on AuthException catch (e) {
      _setError(_mapAuthError(e.message));
      return false;
    } catch (e) {
      _setError('Gagal mengubah password: ${e.toString()}');
      return false;
    }
  }

  // ── HAPUS AKUN PERMANEN ───────────────────────
  // Menghapus row dari public.users (cascade ke semua tabel relasi).
  // Setelah berhasil: session di-signOut dan state direset.
  Future<bool> deleteOwnAccount() async {
    try {
      final userId = _sb.auth.currentUser?.id;
      if (userId == null) return false;
      await _sb.from('users').delete().eq('id', userId);
      await _sb.auth.signOut();
      _role = UserRole.buyer;
      _profile = null;
      _status = AuthStatus.initial;
      _sellerVerifStatus = null;
      _sellerCatatanPenolakan = null;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[AuthController] deleteOwnAccount error: $e');
      return false;
    }
  }

  // ── LOGOUT ────────────────────────────────────
  Future<void> logout() async {
    await _sb.auth.signOut();
    _role   = UserRole.buyer;
    _profile = null;
    _status = AuthStatus.initial;
    _sellerVerifStatus = null;
    _sellerCatatanPenolakan = null;
    notifyListeners();
  }

  // ── SET ROLE ───────────────────────────────────
  void setRole(UserRole role) {
    _role = role;
    notifyListeners();
  }

  String _mapAuthError(String msg) {
    if (msg.contains('Invalid login'))       return 'Email atau password salah';
    if (msg.contains('already registered'))  return 'Email sudah terdaftar';
    if (msg.contains('network'))             return 'Periksa koneksi internet';
    if (msg.contains('429') ||
        msg.contains('Too many requests') ||
        msg.contains('rate limit') ||
        msg.contains('over_email_send_rate_limit') ||
        msg.contains('security purposes')) {
      return 'Terlalu banyak permintaan. Tunggu beberapa menit sebelum mencoba lagi';
    }
    if (msg.contains('email_not_confirmed')) return 'Email belum dikonfirmasi. Cek inbox Anda';
    return 'Terjadi kesalahan: $msg';
  }

  void _setLoading() { _status = AuthStatus.loading; _error = null; notifyListeners(); }
  void _setSuccess() { _status = AuthStatus.success; _error = null; notifyListeners(); }
  void _setError(String msg) { _status = AuthStatus.error; _error = msg; notifyListeners(); }
  void clearError() { _error = null; _status = AuthStatus.initial; notifyListeners(); }
}