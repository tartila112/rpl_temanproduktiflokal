// lib/features/splash/splash_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../auth/controllers/auth_controller.dart';
import '../auth/models/auth_models.dart';
import '../auth/screens/login_screen.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController _ctrl;
  late Animation<double>   _scaleAnim;
  late Animation<double>   _fadeAnim;

  bool _hasNavigated = false; // Guard: navigasi hanya sekali
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900),
    );
    _scaleAnim = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    // Timeout safety net: jika setelah 10 detik belum navigasi, paksa ke login
    _timeoutTimer = Timer(const Duration(seconds: 10), () {
      debugPrint('[SplashScreen] Timeout tercapai — fallback ke login');
      _navigateToLogin();
    });

    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Delay minimal untuk animasi splash
    await Future.delayed(const Duration(milliseconds: 2000));
    if (!mounted || _hasNavigated) return;

    try {
      final auth = context.read<AuthController>();
      await auth.init();

      if (!mounted || _hasNavigated) return;

      if (auth.isLoggedIn && auth.profile != null) {
        debugPrint('[SplashScreen] Login terdeteksi, role: ${auth.role}');
        _navigateByRole(auth.role);
      } else if (auth.isLoggedIn && auth.profile == null) {
        // Session ada tapi profil gagal dimuat — coba fallback ke home
        debugPrint('[SplashScreen] Session ada tapi profil null — fallback home');
        _navigateTo(AppRoutes.home);
      } else {
        debugPrint('[SplashScreen] Tidak ada session — ke login');
        _navigateToLogin();
      }
    } catch (e) {
      debugPrint('[SplashScreen] Error saat checkAuth: $e');
      if (!mounted || _hasNavigated) return;
      _navigateToLogin();
    }
  }

  void _navigateByRole(UserRole role) {
    if (role == UserRole.seller) {
      final auth = context.read<AuthController>();
      if (auth.sellerVerifStatus != null) {
        _navigateTo(AppRoutes.pendingVerification);
        return;
      }
      _navigateTo(AppRoutes.dashboard);
      return;
    }
    switch (role) {
      case UserRole.government:
        _navigateTo(AppRoutes.govDash);
        break;
      default:
        _navigateTo(AppRoutes.home);
    }
  }

  void _navigateTo(String route) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _timeoutTimer?.cancel();
    Navigator.of(context).pushReplacementNamed(route);
  }

  void _navigateToLogin() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;
    _timeoutTimer?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.green,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 30, offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'TPL',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 26, fontWeight: FontWeight.w800,
                        color: AppColors.green, letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Teman Produktif Lokal',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18, fontWeight: FontWeight.w800,
                    color: Colors.white, letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kerajinan lokal, go internasional',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: Colors.white.withOpacity(0.75),
                  ),
                ),
                const SizedBox(height: 48),
                const SizedBox(
                  width: 24, height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}