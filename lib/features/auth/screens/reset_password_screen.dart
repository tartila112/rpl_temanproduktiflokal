// lib/features/auth/screens/reset_password_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/constants/app_constants.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen>
    with SingleTickerProviderStateMixin {

  final _formKey        = GlobalKey<FormState>();
  final _passCtrl       = TextEditingController();
  final _confirmCtrl    = TextEditingController();
  final _passFocus      = FocusNode();
  final _confirmFocus   = FocusNode();

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500),
    );
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06), end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _passFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthController>();
    final ok   = await auth.updatePassword(_passCtrl.text);

    if (!mounted) return;
    if (ok) {
      auth.clearError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password berhasil diubah. Silakan masuk dengan password baru Anda.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 4),
        ),
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login, (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth   = context.watch<AuthController>();
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Reset Password',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.g900,
          ),
        ),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: isWide
                ? _buildWideLayout(auth)
                : _buildNarrowLayout(auth),
          ),
        ),
      ),
    );
  }

  // ── MOBILE ─────────────────────────────────────────────
  Widget _buildNarrowLayout(AuthController auth) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TplLogo(showTagline: false),
          const SizedBox(height: 28),
          _buildFormContent(auth),
        ],
      ),
    );
  }

  // ── TABLET / WEB ────────────────────────────────────────
  Widget _buildWideLayout(AuthController auth) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(48),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TplLogo(showTagline: false),
              const SizedBox(height: 32),
              _buildFormContent(auth),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormContent(AuthController auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Buat Password Baru', style: AppTextStyles.displayMedium),
        const SizedBox(height: 8),
        Text(
          'Masukkan password baru Anda. Pastikan minimal 8 karakter dan mudah diingat.',
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 28),

        // ── Password strength hint ────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.blueLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 16, color: AppColors.blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Password minimal 8 karakter.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, color: AppColors.blueDark, fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── Form card ──────────────────────────────────
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 20, offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (auth.error != null) ...[
                  ErrorBanner(message: auth.error!, onDismiss: auth.clearError),
                  const SizedBox(height: 16),
                ],

                // ── Password baru ────────────────────
                AuthTextField(
                  controller: _passCtrl,
                  label: 'Password Baru',
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                  focusNode: _passFocus,
                  textInputAction: TextInputAction.next,
                  onEditingComplete: () =>
                      FocusScope.of(context).requestFocus(_confirmFocus),
                ),
                const SizedBox(height: 14),

                // ── Konfirmasi password ──────────────
                AuthTextField(
                  controller: _confirmCtrl,
                  label: 'Konfirmasi Password',
                  hint: '••••••••',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  validator: (v) =>
                      Validators.confirmPass(v, _passCtrl.text),
                  focusNode: _confirmFocus,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: _onSubmit,
                ),
                const SizedBox(height: 22),

                PrimaryButton(
                  label: 'Simpan Password Baru',
                  isLoading: auth.isLoading,
                  onPressed: _onSubmit,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ── Link ke login ──────────────────────────────
        Center(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.login, (route) => false,
            ),
            child: Text(
              'Batal — Kembali ke Login',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: AppColors.g400,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
