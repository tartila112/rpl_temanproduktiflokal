// lib/core/services/supabase_service.dart
// ═══════════════════════════════════════════════════════
// SEMUA operasi Supabase di satu tempat.
// Sesuaikan SUPABASE_URL dan SUPABASE_ANON_KEY di main.dart
// ═══════════════════════════════════════════════════════
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/auth/models/auth_models.dart';

// Shortcut global
final sb = Supabase.instance.client;

class SupabaseService {
  SupabaseService._();

  // ── Getters ────────────────────────────────────────────
  static User?    get currentUser    => sb.auth.currentUser;
  static Session? get currentSession => sb.auth.currentSession;
  static bool     get isLoggedIn     => sb.auth.currentUser != null;
  static Stream<AuthState> get authStream => sb.auth.onAuthStateChange;

  // ────────────────────────────────────────────────────────
  // AUTH: LOGIN (semua role)
  // ────────────────────────────────────────────────────────
  static Future<AuthResponse> login(String email, String password) =>
      sb.auth.signInWithPassword(email: email.trim(), password: password);

  // ────────────────────────────────────────────────────────
  // AUTH: REGISTER PEMBELI
  // Sesuai tabel: public.users dengan role='pembeli'
  // ────────────────────────────────────────────────────────
  static Future<AuthResponse> registerPembeli({
    required String namaDepan,
    required String namaBelakang,
    required String email,
    required String noTelepon,
    required String password,
    String negara = 'Indonesia',
  }) =>
      sb.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          // raw_user_meta_data → dibaca trigger handle_new_user()
          'nama': '$namaDepan $namaBelakang',
          'role': 'pembeli',
          'no_telepon': noTelepon,
          'negara': negara,
        },
      );

  // ────────────────────────────────────────────────────────
  // AUTH: REGISTER PENGRAJIN
  // Sesuai tabel: public.users + public.pemilik_usaha
  // ────────────────────────────────────────────────────────
  static Future<AuthResponse> registerPengrajin({
    required String nama,
    required String noKtp,
    required String email,
    required String noTelepon,
    required String password,
    required String namaUsaha,
    required String jenisKerajinan,
    required String alamatUsaha,
    String? noRekening,
  }) async {
    // Step 1: Buat auth user
    final res = await sb.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'nama': nama,
        'role': 'pengrajin',
        'no_telepon': noTelepon,
      },
    );

    if (res.user == null) {
      throw Exception('Gagal membuat akun. Silakan coba lagi.');
    }

    // Step 2: Polling — tunggu trigger handle_new_user() selesai
    // membuat row di public.users sebelum insert ke pemilik_usaha
    bool userRowExists = false;
    for (int attempt = 0; attempt < 10; attempt++) {
      await Future.delayed(const Duration(milliseconds: 500));
      try {
        final check = await sb
            .from('users')
            .select('id')
            .eq('id', res.user!.id)
            .maybeSingle();
        if (check != null) {
          userRowExists = true;
          break;
        }
      } catch (_) {
        // Row belum ada, retry
      }
    }

    if (!userRowExists) {
      throw Exception(
        'Timeout menunggu pembuatan profil. Akun auth sudah dibuat — '
        'silakan login ulang dan data usaha akan dilengkapi kemudian.',
      );
    }

    // Step 3: Insert ke pemilik_usaha
    // Jika gagal, tidak membatalkan registrasi — row bisa dibuat saat
    // pengguna menyimpan profil toko (updatePemilikUsaha pakai upsert).
    try {
      await sb.from('pemilik_usaha').insert({
        'user_id':          res.user!.id,
        'nama_usaha':       namaUsaha,
        'nomor_ktp':        noKtp,
        'jenis_kerajinan':  jenisKerajinan,
        'alamat_usaha':     alamatUsaha,
        'nomor_rekening':   noRekening ?? '',
        'status_verivikasi': 'menunggu',
      });
    } catch (e) {
      debugLog('Insert pemilik_usaha gagal (akan dibuat ulang saat simpan profil): $e');
    }

    return res;
  }

  /// Internal logging helper
  static void debugLog(String msg) {
    // ignore: avoid_print
    print('[SupabaseService] $msg');
  }

  // ────────────────────────────────────────────────────────
  // AUTH: LOGIN PEMERINTAH (email + password + OTP)
  // Role harus 'pemerintah' — halaman TERPISAH & RAHASIA
  // ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> loginPemerintah({
    required String email,
    required String password,
    required String otp,
  }) async {
    // Step 1: Login Supabase Auth
    final res = await sb.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    if (res.user == null) throw Exception('Email atau password salah');

    // Step 2: Verifikasi role HARUS pemerintah
    final userData = await sb
        .from('users')
        .select('role, nama, id, aktif')
        .eq('id', res.user!.id)
        .single();

    if (userData['role'] != 'pemerintah') {
      await sb.auth.signOut();
      throw Exception('Akun ini tidak memiliki akses portal pemerintah');
    }

    if (userData['aktif'] == false) {
      await sb.auth.signOut();
      throw Exception('Akun Anda ditangguhkan (suspended). Silakan hubungi administrator.');
    }

    // Step 3: Verifikasi OTP
    // Untuk production: OTP dikirim via email ke @pemda.go.id saat login
    // Untuk development: gunakan OTP statis '123456'
    final isDevMode = true; // Ganti false di production
    if (isDevMode) {
      if (otp.trim() != '123456') {
        await sb.auth.signOut();
        throw Exception('Kode OTP salah. (Dev mode: gunakan 123456)');
      }
    } else {
      // Cek OTP dari tabel gov_otp
      final otpRow = await sb
          .from('gov_otp')
          .select('kode, expires_at, used')
          .eq('user_id', res.user!.id)
          .eq('used', false)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (otpRow == null) {
        await sb.auth.signOut();
        throw Exception('OTP tidak ditemukan. Hubungi administrator.');
      }

      final expiry = DateTime.parse(otpRow['expires_at'] as String);
      if (DateTime.now().isAfter(expiry)) {
        await sb.auth.signOut();
        throw Exception('Kode OTP sudah kadaluarsa. Minta OTP baru.');
      }

      if ((otpRow['kode'] as String) != otp.trim()) {
        await sb.auth.signOut();
        throw Exception('Kode OTP salah');
      }

      // Tandai OTP sudah digunakan
      await sb
          .from('gov_otp')
          .update({'used': true})
          .eq('user_id', res.user!.id)
          .eq('kode', otp.trim());
    }

    // Step 4: Catat log aktivitas login pemerintah
    await sb.from('gov_activity_log').insert({
      'user_id': res.user!.id,
      'aksi': 'LOGIN',
      'keterangan': 'Login berhasil ke Portal Admin Pemda',
      'ip_address': 'N/A', // Bisa diisi dari device info
    });

    return userData;
  }

  // ── Ambil role user ─────────────────────────────────────
  static Future<String> getUserRole(String uid) async {
    final data = await sb
        .from('users')
        .select('role')
        .eq('id', uid)
        .single();
    return data['role'] as String? ?? 'pembeli';
  }

  // ── Ambil lengkap user profile ──────────────────────────
  static Future<UserProfile> getUserProfile(String uid) async {
    final data = await sb
        .from('users')
        .select()
        .eq('id', uid)
        .single();
    return UserProfile.fromJson(data);
  }

  // ── Update user profile ─────────────────────────────────
  static Future<void> updateUserProfile({
    required String uid,
    String? nama,
    String? noTelepon,
    String? alamat,
    String? fotoProfil,
  }) async {
    final payload = <String, dynamic>{};
    if (nama != null) payload['nama'] = nama;
    if (noTelepon != null) payload['no_telepon'] = noTelepon;
    if (alamat != null) payload['alamat'] = alamat;
    if (fotoProfil != null) payload['foto_profil'] = fotoProfil;
    payload['updated_at'] = DateTime.now().toIso8601String();

    await sb.from('users').update(payload).eq('id', uid);
  }

  // ── Dashboard helpers ───────────────────────────────
  static Future<String?> getPemilikIdByUser(String userId) async {
    final data = await sb.from('pemilik_usaha').select('id').eq('user_id', userId).maybeSingle();
    return data?['id'] as String?;
  }

  static Future<Map<String, dynamic>?> getPemilikUsaha(String userId) async {
    return await sb.from('pemilik_usaha').select().eq('user_id', userId).maybeSingle();
  }

  static Future<void> updatePemilikUsaha({
    required String userId,
    String? namaUsaha,
    String? nomorKtp,
    String? jenisKerajinan,
    String? alamatUsaha,
    String? nomorRekening,
  }) async {
    // Check whether the row already exists
    final existing = await sb
        .from('pemilik_usaha')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();

    if (existing != null) {
      // Row exists — partial UPDATE (only fields that were supplied)
      final payload = <String, dynamic>{};
      if (namaUsaha != null)      payload['nama_usaha']       = namaUsaha;
      if (nomorKtp != null)       payload['nomor_ktp']        = nomorKtp;
      if (jenisKerajinan != null) payload['jenis_kerajinan']  = jenisKerajinan;
      if (alamatUsaha != null)    payload['alamat_usaha']     = alamatUsaha;
      if (nomorRekening != null)  payload['nomor_rekening']   = nomorRekening;
      if (payload.isNotEmpty) {
        await sb.from('pemilik_usaha').update(payload).eq('user_id', userId);
      }
    } else {
      // Row doesn't exist — INSERT with all required non-null fields
      await sb.from('pemilik_usaha').insert({
        'user_id':          userId,
        'nama_usaha':       namaUsaha     ?? 'Toko Pengrajin',
        'nomor_ktp':        nomorKtp      ?? '',
        if (jenisKerajinan != null) 'jenis_kerajinan': jenisKerajinan,
        if (alamatUsaha != null)    'alamat_usaha':    alamatUsaha,
        if (nomorRekening != null)  'nomor_rekening':  nomorRekening,
        'status_verivikasi': 'menunggu',
      });
    }
  }

  static Future<List<Map<String, dynamic>>> getProdukRekomendasi({int limit = 6}) async {
    final data = await sb.from('produk')
      .select('id, nama_produk, deskripsi, harga, foto_urls, pemilik_usaha(nama_usaha), rating_avg')
      .eq('status', 'aktif')
      .order('created_at', ascending: false)
      .limit(limit);
    return List<Map<String, dynamic>>.from(data);
  }

  static Future<Map<String, int>> getSellerDashboardStats(String userId) async {
    final pemilikId = await getPemilikIdByUser(userId);
    if (pemilikId == null) return {'produk': 0, 'pesanan': 0};

    final produk  = await sb.from('produk').select('id').eq('pemilik_id', pemilikId).eq('status', 'aktif');
    final pesanan = await sb.from('pesanan').select('id').eq('pemilik_id', pemilikId);
    return {
      'produk':  List.from(produk).length,
      'pesanan': List.from(pesanan).length,
    };
  }

  /// Satu call untuk semua data yang dibutuhkan seller dashboard.
  static Future<Map<String, dynamic>> getSellerDashboardData(String userId) async {
    final pemilikId = await getPemilikIdByUser(userId);
    if (pemilikId == null) {
      return {
        'produkAktif': 0, 'pesananBaru': 0, 'stokMenipis': 0,
        'produkTerbaru': <Map<String, dynamic>>[],
        'pesananTerbaru': <Map<String, dynamic>>[],
      };
    }

    // Parallel queries
    final results = await Future.wait([
      sb.from('produk').select('id').eq('pemilik_id', pemilikId).eq('status', 'aktif'),
      sb.from('pesanan').select('id').eq('pemilik_id', pemilikId).eq('status', 'menunggu'),
      sb.from('produk').select('id').eq('pemilik_id', pemilikId).lte('stok', 5).not('status', 'eq', 'ditolak'),
      sb.from('produk')
          .select('id, nama_produk, harga, foto_urls, stok, status, kategori')
          .eq('pemilik_id', pemilikId)
          .order('created_at', ascending: false)
          .limit(4),
      sb.from('pesanan')
          .select('id, grand_total, status, created_at, items')
          .eq('pemilik_id', pemilikId)
          .order('created_at', ascending: false)
          .limit(3),
    ]);

    return {
      'produkAktif':    (results[0] as List).length,
      'pesananBaru':    (results[1] as List).length,
      'stokMenipis':   (results[2] as List).length,
      'produkTerbaru':  List<Map<String, dynamic>>.from(results[3] as List),
      'pesananTerbaru': List<Map<String, dynamic>>.from(results[4] as List),
    };
  }

  static Future<Map<String, int>> getGovernmentDashboardMetrics() async {
    try {
      final buyers = await sb.from('users').select('id').eq('role', 'pembeli');
      final sellers = await sb.from('users').select('id').eq('role', 'pengrajin');
      final products = await sb.from('produk').select('id').eq('status', 'aktif');
      final orders = await sb.from('pesanan').select('id');
      return {
        'buyers': List.from(buyers).length,
        'sellers': List.from(sellers).length,
        'products': List.from(products).length,
        'orders': List.from(orders).length,
      };
    } catch (e) {
      // Fallback data jika database error
      debugLog('getGovernmentDashboardMetrics error: $e');
      return {
        'buyers': 0,
        'sellers': 0,
        'products': 0,
        'orders': 0,
      };
    }
  }

  // ── Upload KTP foto pengrajin ke private bucket ─────────
  // Returns storage path yang disimpan di pemilik_usaha.ktp_foto_url
  static Future<String?> uploadKtpFoto(
    String userId,
    Uint8List bytes,
    String extension,
  ) async {
    try {
      final path = '$userId/ktp_${DateTime.now().millisecondsSinceEpoch}.$extension';
      await sb.storage.from('ktp-foto').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
      );
      // Simpan path (bukan URL) agar bisa generate signed URL saat diperlukan
      await sb
          .from('pemilik_usaha')
          .update({'ktp_foto_url': path})
          .eq('user_id', userId);
      return path;
    } catch (e) {
      debugPrint('Error uploadKtpFoto: $e');
      return null;
    }
  }

  // ── Cek status verifikasi pengrajin ─────────────────────
  static Future<Map<String, String?>> checkSellerVerification(String userId) async {
    try {
      final data = await sb
          .from('pemilik_usaha')
          .select('status_verivikasi, catatan_penolakan')
          .eq('user_id', userId)
          .maybeSingle();
      return {
        'status': data?['status_verivikasi'] as String? ?? 'menunggu',
        'catatan': data?['catatan_penolakan'] as String?,
      };
    } catch (_) {
      return {'status': 'menunggu', 'catatan': null};
    }
  }

  // ── Google Sign-In (Pembeli saja) ───────────────────────
  static Future<void> signInWithGoogle() async {
    await sb.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'io.supabase.tpl://login-callback',
    );
  }

  // ── Update FCM token ────────────────────────────────────
  static Future<void> updateFcmToken(String token) async {
    final uid = currentUser?.id;
    if (uid == null) return;
    await sb.from('users').update({'fcm_token': token}).eq('id', uid);
  }

  // ── Upload & update profile picture ─────────────────────
  static Future<String?> uploadProfilePicture(String userId, List<int> bytes, String extension) async {
    try {
      final path = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';
      
      // Upload to avatars bucket
      await sb.storage.from('avatars').uploadBinary(
        path,
        Uint8List.fromList(bytes),
        fileOptions: const FileOptions(
          cacheControl: '3600',
          upsert: true,
        ),
      );
      
      // Get public URL
      final publicUrl = sb.storage.from('avatars').getPublicUrl(path);
      
      // Update in users table
      await sb.from('users').update({
        'foto_profil': publicUrl,
        'foto_url': publicUrl,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      
      return publicUrl;
    } catch (e) {
      debugPrint('Error uploadProfilePicture: $e');
      rethrow;
    }
  }

  // ── Pick and upload avatar ──────────────────────────────
  static Future<String?> pickAndUploadAvatar(String userId) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (pickedFile == null) return null;

      final bytes = await pickedFile.readAsBytes();
      final extension = pickedFile.name.split('.').last.toLowerCase();
      
      return await uploadProfilePicture(userId, bytes, extension);
    } catch (e) {
      debugPrint('Error pickAndUploadAvatar: $e');
      rethrow;
    }
  }

  // ── Logout ──────────────────────────────────────────────
  static Future<void> logout() => sb.auth.signOut();
}