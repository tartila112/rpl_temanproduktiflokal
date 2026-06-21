// lib/core/constants/app_constants.dart

class AppRoutes {
  AppRoutes._();
  static const String splash    = '/';
  static const String login     = '/login';
  static const String register  = '/register';
  static const String home          = '/home';
  static const String dashboard     = '/dashboard';
  static const String govDash       = '/gov-dashboard';
  static const String productDetail = '/product-detail';
  static const String cart          = '/cart';
  static const String checkout      = '/checkout';
  static const String orderHistory  = '/orders';
  static const String sellerOrders  = '/seller-orders';
  static const String sellerProducts = '/seller-products';
  static const String addProduct     = '/add-product';
  static const String wishlist       = '/wishlist';
  static const String profile        = '/profile';
  static const String buyerProfileEdit  = '/buyer-profile-edit';
  static const String sellerProfileEdit = '/seller-profile-edit';
  static const String forgotPassword      = '/forgot-password';
  static const String resetPassword       = '/reset-password';
  static const String addressManagement   = '/addresses';
  static const String orderDetail         = '/order-detail';
  static const String sellerReviews       = '/seller-reviews';
  static const String chatInbox             = '/chat-inbox';
  static const String chatRoom              = '/chat-room';
  static const String pendingVerification   = '/pending-verification';

  // legacy / role-specific aliases
  static const String buyerLogin     = login;
  static const String buyerRegister  = register;
  static const String buyerHome      = home;
  static const String sellerLogin    = '/pengrajin/login';
  static const String sellerRegister = '/pengrajin/daftar';
  static const String sellerDash     = dashboard;
  static const String govLogin       = '/admin-pemda/masuk';
  static const String govDashboard   = govDash;
}

class AppStrings {
  AppStrings._();

  static const String appName       = 'Teman Produktif Lokal';
  static const String appTagline    = 'Kerajinan lokal, go internasional';
  static const String appTaglineEn  = 'Local crafts, going international';

  // Auth
  static const String loginTitle         = 'Masuk ke akun Anda';
  static const String registerTitle      = 'Buat akun baru';
  static const String emailLabel         = 'Email';
  static const String emailHint          = 'contoh@email.com';
  static const String passwordLabel      = 'Password';
  static const String passwordHint       = 'Min. 8 karakter';
  static const String confirmPassLabel   = 'Konfirmasi Password';
  static const String nameLabel          = 'Nama Lengkap';
  static const String phoneLabel         = 'No. Telepon';
  static const String loginBtn           = 'Masuk';
  static const String registerBtn        = 'Buat Akun';
  static const String forgotPassword     = 'Lupa password?';
  static const String noAccount          = 'Belum punya akun?';
  static const String hasAccount         = 'Sudah punya akun?';
  static const String signupLink         = 'Daftar Gratis';
  static const String loginLink          = 'Masuk di sini';
  static const String orWith             = '— atau masuk dengan —';
  static const String googleBtn          = 'Lanjutkan dengan Google';
  static const String termsText          = 'Saya menyetujui Syarat & Ketentuan dan Kebijakan Privasi';

  // Role
  static const String roleBuyer         = 'Pembeli';
  static const String roleSeller        = 'Pengrajin';
  static const String roleGovernment    = 'Pemerintah';
  static const String selectRole        = 'Masuk sebagai';

  // Validation
  static const String fieldRequired     = 'Kolom ini wajib diisi';
  static const String emailInvalid      = 'Format email tidak valid';
  static const String passMinLength     = 'Password minimal 8 karakter';
  static const String passNotMatch      = 'Password tidak cocok';
  static const String phoneInvalid      = 'Format nomor telepon tidak valid';
}

class AppApi {
  AppApi._();
  // Ganti dengan URL backend Anda
  static const String baseUrl    = 'https://api.temanproduktiflokal.id';
  static const String login      = '/api/auth/login';
  static const String register   = '/api/auth/register';
  static const String googleAuth = '/api/auth/google';
}