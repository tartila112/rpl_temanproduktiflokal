// lib/features/auth/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';
import '../models/auth_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/constants/app_constants.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {

  final _formKey        = GlobalKey<FormState>();
  final _emailCtrl      = TextEditingController();
  final _passwordCtrl   = TextEditingController();
  final _emailFocus     = FocusNode();
  final _passwordFocus  = FocusNode();

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06), end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthController>();
    final ok   = await auth.login(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    if (ok) _navigateByRole(auth.role);
  }

  void _navigateByRole(UserRole role) {
    final auth = context.read<AuthController>();
    if (role == UserRole.seller && auth.sellerVerifStatus != null) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.pendingVerification);
      return;
    }
    switch (role) {
      case UserRole.buyer:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.seller:
        Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
        break;
      case UserRole.government:
        Navigator.of(context).pushReplacementNamed(AppRoutes.govDash);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth   = context.watch<AuthController>();
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: isWide ? _buildWideLayout(auth) : _buildNarrowLayout(auth),
      ),
    );
  }

  // ── MOBILE LAYOUT ──────────────────────────────────────
  Widget _buildNarrowLayout(AuthController auth) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              const TplLogo(),
              const SizedBox(height: 36),
              _buildFormCard(auth),
              const SizedBox(height: 20),
              _buildFooterLinks(),
            ],
          ),
        ),
      ),
    );
  }

  // ── WEB / TABLET LAYOUT ────────────────────────────────
  Widget _buildWideLayout(AuthController auth) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Row(
        children: [
          // ── Left panel: brand visual ──────────────
          Expanded(
            child: Container(
              color: AppColors.greenLight,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const TplLogo(size: 1.4),
                      const SizedBox(height: 40),
                      _buildFeatureList(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // ── Right panel: form ─────────────────────
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selamat datang kembali',
                        style: AppTextStyles.displayMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Masuk untuk melanjutkan',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: 28),
                      _buildFormCard(auth),
                      const SizedBox(height: 16),
                      _buildFooterLinks(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── FORM CARD ──────────────────────────────────────────
  Widget _buildFormCard(AuthController auth) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20, offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [

            // ── Role selector ────────────────────
            RoleSelector(
              selected: auth.role,
              onChanged: auth.setRole,
            ),
            const SizedBox(height: 20),

            // ── Error banner ─────────────────────
            if (auth.error != null) ...[
              ErrorBanner(
                message: auth.error!,
                onDismiss: auth.clearError,
              ),
              const SizedBox(height: 14),
            ],

            // ── Email field ──────────────────────
            AuthTextField(
              controller: _emailCtrl,
              label: 'Email',
              hint: 'contoh@email.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
              focusNode: _emailFocus,
              textInputAction: TextInputAction.next,
              onEditingComplete: () =>
                  FocusScope.of(context).requestFocus(_passwordFocus),
            ),
            const SizedBox(height: 14),

            // ── Password field ───────────────────
            AuthTextField(
              controller: _passwordCtrl,
              label: 'Password',
              hint: '••••••••',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              validator: Validators.password,
              focusNode: _passwordFocus,
              textInputAction: TextInputAction.done,
              onEditingComplete: _onLogin,
            ),
            const SizedBox(height: 10),

            // ── Forgot password ──────────────────
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 0),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Lupa password?',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: _roleColor(auth.role),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Login button ─────────────────────
            PrimaryButton(
              label: 'Masuk sebagai ${auth.role.label}',
              isLoading: auth.isLoading,
              onPressed: _onLogin,
              color: _roleColor(auth.role),
            ),
            const SizedBox(height: 18),

            // ── Or divider ───────────────────────
            const OrDivider(),
            const SizedBox(height: 14),

            // ── Google button ────────────────────
            GoogleSignInButton(
              onPressed: () {
                // TODO: implementasi Google Sign-In
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Google Sign-In belum diimplementasikan')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── FOOTER LINKS ───────────────────────────────────────
  Widget _buildFooterLinks() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Belum punya akun? ',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: AppColors.g400,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.register),
              child: Text(
                'Daftar Gratis',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: AppColors.green,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Masuk sebagai: ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11, color: AppColors.g400,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _roleLink('Pengrajin', AppColors.blue),
            Text(' · ', style: TextStyle(color: AppColors.g400)),
            _roleLink('Pemerintah', AppColors.purple),
          ],
        ),
      ],
    );
  }

  Widget _roleLink(String label, Color color) {
    return GestureDetector(
      onTap: () {},
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11, color: color, fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ── FEATURE LIST (web left panel) ─────────────────────
  Widget _buildFeatureList() {
    final features = [
      ('🏺', 'Ribuan produk kerajinan lokal terverifikasi'),
      ('🌏', 'Jangkau pembeli dari 50+ negara'),
      ('🏛', 'Dimonitor dan diverifikasi Pemerintah Daerah'),
      ('💳', 'Pembayaran aman: PayPal, GoPay, Transfer Bank'),
      ('📦', 'Logistik terintegrasi lokal & internasional'),
    ];

    return Column(
      children: features.map((f) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: Text(f.$1, style: const TextStyle(fontSize: 16))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                f.$2,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.greenDark, fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  Color _roleColor(UserRole role) {
    switch (role) {
      case UserRole.seller:     return AppColors.blue;
      case UserRole.government: return AppColors.purple;
      default:                  return AppColors.green;
    }
  }
}