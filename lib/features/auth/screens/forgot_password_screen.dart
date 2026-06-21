// lib/features/auth/screens/forgot_password_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/constants/app_constants.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {

  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _emailFocus = FocusNode();

  bool _emailSent = false;

  // Cooldown: cegah spam kirim ulang (60 detik)
  int  _resendCooldown = 0;
  Timer? _cooldownTimer;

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
    _cooldownTimer?.cancel();
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendCooldown = 60;
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _resendCooldown--;
        if (_resendCooldown <= 0) t.cancel();
      });
    });
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthController>();
    final ok   = await auth.sendPasswordReset(_emailCtrl.text.trim());

    if (!mounted) return;
    if (ok) {
      auth.clearError();
      _startCooldown();
      setState(() => _emailSent = true);
    }
  }

  Future<void> _onResend() async {
    if (_resendCooldown > 0) return;

    final auth = context.read<AuthController>();
    final ok   = await auth.sendPasswordReset(_emailCtrl.text.trim());

    if (!mounted) return;
    if (ok) {
      auth.clearError();
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Email reset telah dikirim ulang.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13),
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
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
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18, color: AppColors.g700,
          ),
          onPressed: () {
            auth.clearError();
            Navigator.of(context).pop();
          },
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const TplLogo(showTagline: false),
          const SizedBox(height: 28),
          _emailSent ? _buildSuccessContent(auth) : _buildFormContent(auth),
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
              _emailSent ? _buildSuccessContent(auth) : _buildFormContent(auth),
            ],
          ),
        ),
      ),
    );
  }

  // ── FORM: masukkan email ────────────────────────────────
  Widget _buildFormContent(AuthController auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lupa Password', style: AppTextStyles.displayMedium),
        const SizedBox(height: 8),
        Text(
          'Masukkan email yang terdaftar. Kami akan mengirim link untuk mereset password Anda.',
          style: AppTextStyles.bodyMedium,
        ),
        const SizedBox(height: 28),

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
                AuthTextField(
                  controller: _emailCtrl,
                  label: 'Email',
                  hint: 'contoh@email.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  focusNode: _emailFocus,
                  textInputAction: TextInputAction.done,
                  onEditingComplete: _onSubmit,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Kirim Link Reset',
                  isLoading: auth.isLoading,
                  onPressed: _onSubmit,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ── Kembali ke login ───────────────────────────
        Center(
          child: GestureDetector(
            onTap: () {
              auth.clearError();
              Navigator.of(context).pop();
            },
            child: Text(
              'Kembali ke Login',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: AppColors.green,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── SUCCESS: email terkirim ─────────────────────────────
  Widget _buildSuccessContent(AuthController auth) {
    return Column(
      children: [
        // Icon sukses
        Center(
          child: Container(
            width: 72, height: 72,
            decoration: const BoxDecoration(
              color: AppColors.greenLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              color: AppColors.green, size: 32,
            ),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Email Terkirim!',
          style: AppTextStyles.displayMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          'Link reset password telah dikirim ke\n'
          '${_emailCtrl.text.trim()}\n\n'
          'Periksa inbox atau folder spam Anda.\n'
          'Link berlaku selama 1 jam.',
          style: AppTextStyles.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),

        // ── Action card ────────────────────────────────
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
          child: Column(
            children: [
              if (auth.error != null) ...[
                ErrorBanner(message: auth.error!, onDismiss: auth.clearError),
                const SizedBox(height: 14),
              ],
              PrimaryButton(
                label: 'Kembali ke Login',
                onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login, (route) => false,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: (auth.isLoading || _resendCooldown > 0)
                      ? null
                      : _onResend,
                  child: auth.isLoading
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                            color: AppColors.green, strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _resendCooldown > 0
                              ? 'Kirim ulang (${_resendCooldown}d)'
                              : 'Kirim ulang email',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13, fontWeight: FontWeight.w600,
                            color: _resendCooldown > 0
                                ? AppColors.g400
                                : AppColors.green,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
