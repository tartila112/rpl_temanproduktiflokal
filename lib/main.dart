import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/reset_password_screen.dart';
import 'features/pemerintah/government_main_screen.dart';
import 'features/home/home_screen.dart';
import 'features/pesanan/controllers/order_controller.dart';
import 'features/pesanan/controllers/payment_controller.dart';
import 'features/pesanan/screens/address_screen.dart';
import 'features/pesanan/screens/order_history_screen.dart';
import 'features/pesanan/screens/seller_orders_screen.dart';
import 'features/pembeli/controllers/buyer_profile_controller.dart';
import 'features/pembeli/screens/buyer_profile_edit_screen.dart';
import 'features/produk/controllers/cart_controller.dart';
import 'features/produk/controllers/product_controller.dart';
import 'features/produk/controllers/wishlist_controller.dart';
import 'features/produk/screens/add_product_screen.dart';
import 'features/produk/screens/cart_screen.dart';
import 'features/produk/screens/checkout_screen.dart';
import 'features/produk/screens/product_detail_screen.dart';
import 'features/produk/screens/seller_products_screen.dart';
import 'features/produk/screens/seller_reviews_screen.dart';
import 'features/produk/screens/wishlist_screen.dart';
import 'features/seller/seller_dashboard.dart';
import 'features/seller/controllers/seller_profile_controller.dart';
import 'features/seller/screens/seller_profile_edit_screen.dart';
import 'features/auth/screens/profile_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/chat/screens/chat_inbox_screen.dart';
import 'features/chat/screens/chat_room_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Inisialisasi Supabase ─────────────────────
  await Supabase.initialize(
    url: 'https://aqsxerfhmeurrjrjruoi.supabase.co',    // ganti dengan URL project Anda
    anonKey: 'sb_publishable_LUefZnaDPRl_4sxSYF1pVw_gUIK0J8A',  // ganti dengan anon key Anda
  );

  runApp(const TplApp());
}

// Shortcut global untuk akses Supabase client
final supabase = Supabase.instance.client;

class TplApp extends StatefulWidget {
  const TplApp({super.key});

  @override
  State<TplApp> createState() => _TplAppState();
}

class _TplAppState extends State<TplApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    // Listen for Supabase password-recovery deep-link event.
    // Fires when the user opens the reset-link from their email.
    _authSub = supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        _navigatorKey.currentState?.pushNamedAndRemoveUntil(
          AppRoutes.resetPassword,
          (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        // Buyer Controllers
        ChangeNotifierProvider(create: (_) => CartController()),
        ChangeNotifierProvider(create: (_) => WishlistController()),
        ChangeNotifierProvider(create: (_) => OrderController()),
        ChangeNotifierProvider(create: (_) => PaymentController()),
        ChangeNotifierProvider(create: (_) => BuyerProfileController()),
        ChangeNotifierProvider(create: (_) => SellerProfileController()),
        ChangeNotifierProvider(create: (_) => ProductController()),
      ],
      child: MaterialApp(
        title: 'Teman Produktif Lokal',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorKey: _navigatorKey,
        routes: {
          AppRoutes.login:           (_) => const LoginScreen(),
          AppRoutes.register:        (_) => const RegisterScreen(),
          AppRoutes.forgotPassword:  (_) => const ForgotPasswordScreen(),
          AppRoutes.resetPassword:   (_) => const ResetPasswordScreen(),
          AppRoutes.home:            (_) => const HomeScreen(),
          AppRoutes.dashboard:       (_) => const SellerDashboard(),
          AppRoutes.govDash:         (_) => const GovernmentMainScreen(),
          AppRoutes.cart:            (_) => const CartScreen(),
          AppRoutes.checkout:        (_) => const CheckoutScreen(),
          AppRoutes.orderHistory:    (_) => const OrderHistoryScreen(),
          AppRoutes.sellerOrders:    (_) => const SellerOrdersScreen(),
          AppRoutes.sellerProducts:  (_) => const SellerProductsScreen(),
          AppRoutes.addProduct:      (_) => const AddProductScreen(),
          AppRoutes.wishlist:        (_) => const WishlistScreen(),
          AppRoutes.profile:         (_) => const ProfileScreen(),
          AppRoutes.buyerProfileEdit:    (_) => const BuyerProfileEditScreen(),
          AppRoutes.sellerProfileEdit:   (_) => const SellerProfileEditScreen(),
          AppRoutes.addressManagement:   (_) => const AddressScreen(),
          AppRoutes.sellerReviews:       (_) => const SellerReviewsScreen(),
          AppRoutes.chatInbox:           (_) => const ChatInboxScreen(),
          // DEBUG: Langsung akses dashboard pemerintah tanpa login
          '/debug/pemerintah': (_) => const GovernmentMainScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.productDetail) {
            final productId = settings.arguments as String?;
            return MaterialPageRoute(
              builder: (_) => ProductDetailScreen(productId: productId ?? ''),
            );
          }
          if (settings.name == AppRoutes.chatRoom) {
            final args = settings.arguments as Map<String, dynamic>? ?? {};
            return MaterialPageRoute(
              builder: (_) => ChatRoomScreen(
                roomId:      args['room_id']    as String? ?? '',
                otherName:   args['other_name'] as String? ?? 'Pengguna',
                otherFotoUrl: args['other_foto'] as String?,
                produkNama:  args['produk_nama'] as String?,
                produkFoto:  args['produk_foto'] as String?,
              ),
            );
          }
          return null;
        },
        // ═══════════════════════════════════════════════════════════════
        // UNCOMMENT salah satu untuk testing:
        // ═══════════════════════════════════════════════════════════════
        // home: const GovernmentMainScreen(),  // 👈 Preview pemerintah dashboard
        // home: const SplashScreen(),           // 👈 Normal flow dengan login
        // ═══════════════════════════════════════════════════════════════
        home: const SplashScreen(),
      ),
    );
  }
}