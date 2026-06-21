// lib/features/auth/screens/register_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../controllers/auth_controller.dart';
import '../models/auth_models.dart';
import '../widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {

  final _formKey         = GlobalKey<FormState>();
  final _firstNameCtrl   = TextEditingController();
  final _lastNameCtrl    = TextEditingController();
  final _nameCtrl        = TextEditingController(); // For seller full name
  final _emailCtrl       = TextEditingController();
  final _phoneCtrl       = TextEditingController();
  final _passwordCtrl    = TextEditingController();
  final _confirmCtrl     = TextEditingController();
  final _nikCtrl         = TextEditingController();
  final _businessNameCtrl = TextEditingController();
  final _craftTypeCtrl   = TextEditingController();
  final _businessAddressCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();

  // Focus nodes
  final _nameFocus    = FocusNode();
  final _emailFocus   = FocusNode();
  final _phoneFocus   = FocusNode();
  final _passFocus    = FocusNode();
  final _confirmFocus = FocusNode();

  UserRole _selectedRole = UserRole.buyer;
  bool     _agreeTerms   = false;
  bool     _termsError   = false;
  bool     _isSubmitting = false;  // Proteksi double-submit

  // KTP upload state
  Uint8List? _ktpBytes;
  String?    _ktpExtension;
  bool       _ktpError = false;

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
    _firstNameCtrl.dispose(); _lastNameCtrl.dispose(); _nameCtrl.dispose();
    _emailCtrl.dispose(); _phoneCtrl.dispose();
    _passwordCtrl.dispose(); _confirmCtrl.dispose();
    _nikCtrl.dispose(); _businessNameCtrl.dispose(); _craftTypeCtrl.dispose();
    _businessAddressCtrl.dispose(); _accountNumberCtrl.dispose();
    _nameFocus.dispose(); _emailFocus.dispose(); _phoneFocus.dispose();
    _passFocus.dispose(); _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _onRegister() async {
    // Proteksi double-submit
    if (_isSubmitting) return;
    _isSubmitting = true;

    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState!.validate();
    if (!_agreeTerms) setState(() => _termsError = true);

    // Validasi KTP wajib untuk pengrajin
    if (_selectedRole == UserRole.seller && _ktpBytes == null) {
      setState(() => _ktpError = true);
    }

    if (!formOk || !_agreeTerms || (_selectedRole == UserRole.seller && _ktpBytes == null)) {
      _isSubmitting = false;
      return;
    }

    final auth = context.read<AuthController>();
    final ok   = await auth.register(
      role: _selectedRole,
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      noTelepon: _phoneCtrl.text.trim(),
      namaDepan: _selectedRole == UserRole.buyer ? _firstNameCtrl.text.trim() : null,
      namaBelakang: _selectedRole == UserRole.buyer ? _lastNameCtrl.text.trim() : null,
      nama: _selectedRole != UserRole.buyer ? _nameCtrl.text.trim() : null,
      noKtp: _selectedRole == UserRole.seller ? _nikCtrl.text.trim() : null,
      namaUsaha: _selectedRole == UserRole.seller ? _businessNameCtrl.text.trim() : null,
      jenisKerajinan: _selectedRole == UserRole.seller ? _craftTypeCtrl.text.trim() : null,
      alamatUsaha: _selectedRole == UserRole.seller ? _businessAddressCtrl.text.trim() : null,
      noRekening: _selectedRole == UserRole.seller ? _accountNumberCtrl.text.trim() : null,
    );

    if (!mounted) {
      _isSubmitting = false;
      return;
    }

    if (ok) {
      if (_selectedRole == UserRole.seller) {
        // Upload KTP ke private storage
        if (_ktpBytes != null) {
          final uid = Supabase.instance.client.auth.currentUser?.id;
          if (uid != null) {
            try {
              await SupabaseService.uploadKtpFoto(uid, _ktpBytes!, _ktpExtension ?? 'jpg');
            } catch (e) {
              debugPrint('[RegisterScreen] KTP upload failed (non-fatal): $e');
            }
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pendaftaran berhasil! Akun sedang menunggu verifikasi pemerintah.'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 1000));
        if (!mounted) { _isSubmitting = false; return; }
        Navigator.of(context).pushReplacementNamed(AppRoutes.pendingVerification);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat! Selamat datang!'),
            backgroundColor: AppColors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        await Future.delayed(const Duration(milliseconds: 800));
        if (!mounted) { _isSubmitting = false; return; }
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      }
    }

    _isSubmitting = false;
  }

  // ── KTP IMAGE PICKER ───────────────────────────────────
  Future<void> _pickKtpImage() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last.toLowerCase();
      if (!mounted) return;
      setState(() {
        _ktpBytes = bytes;
        _ktpExtension = ext;
        _ktpError = false;
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
    }
  }

  Widget _buildKtpPicker(Color accentColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Foto / Scan KTP *',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.g700,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: _pickKtpImage,
          child: Container(
            width: double.infinity,
            height: _ktpBytes != null ? 130 : 76,
            decoration: BoxDecoration(
              border: Border.all(
                color: _ktpError
                    ? AppColors.red
                    : _ktpBytes != null
                        ? AppColors.green
                        : AppColors.borderMed,
                width: _ktpError ? 1.5 : 1,
              ),
              borderRadius: BorderRadius.circular(8),
              color: AppColors.background,
            ),
            child: _ktpBytes != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_ktpBytes!, fit: BoxFit.cover),
                        Positioned(
                          top: 6, right: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.green,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'Ganti',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_file_outlined, color: accentColor, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        'Tap untuk upload foto KTP',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.g400),
                      ),
                      Text(
                        'Format: JPG, PNG, WEBP (maks. 10 MB)',
                        style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.g400),
                      ),
                    ],
                  ),
          ),
        ),
        if (_ktpError)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(
              'Foto KTP wajib diupload',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.red),
            ),
          ),
      ],
    );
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
          icon: const Icon(Icons.arrow_back, color: AppColors.g700),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: isWide
            ? _buildWideLayout(auth)
            : _buildNarrowLayout(auth),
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TplLogo(showTagline: false),
              const SizedBox(height: 20),
              Text('Buat akun baru', style: AppTextStyles.displayMedium),
              const SizedBox(height: 4),
              Text('Bergabung dan promosikan kerajinan Anda ke dunia',
                  style: AppTextStyles.bodyMedium),
              const SizedBox(height: 24),
              _buildFormCard(auth),
              const SizedBox(height: 16),
              _buildLoginLink(),
              const SizedBox(height: 32),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left panel
          Expanded(
            child: Container(
              color: AppColors.greenLight,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const TplLogo(size: 1.3),
                      const SizedBox(height: 40),
                      _buildStepGuide(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Right panel
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(48),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Buat akun baru', style: AppTextStyles.displayMedium),
                    const SizedBox(height: 6),
                    Text('Daftar gratis & mulai berjualan hari ini',
                        style: AppTextStyles.bodyMedium),
                    const SizedBox(height: 24),
                    _buildFormCard(auth),
                    const SizedBox(height: 16),
                    _buildLoginLink(),
                  ],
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
    final accentColor = AppColors.roleColor(_selectedRole.value);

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
          children: [

            // ── Role selector ────────────────────
            RoleSelector(
              selected: _selectedRole,
              onChanged: (r) => setState(() => _selectedRole = r),
              roles: const [UserRole.buyer, UserRole.seller],
              title: 'Daftar sebagai',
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

            // ── Nama ─────────────────────
            if (_selectedRole == UserRole.buyer) ...[
              AuthTextField(
                controller: _firstNameCtrl,
                label: 'Nama Depan',
                hint: 'Sesuai KTP',
                prefixIcon: Icons.person_outline,
                validator: Validators.name,
                focusNode: _nameFocus,
                accentColor: accentColor,
              ),
              const SizedBox(height: 14),
              AuthTextField(
                controller: _lastNameCtrl,
                label: 'Nama Belakang',
                hint: 'Sesuai KTP',
                prefixIcon: Icons.person_outline,
                validator: Validators.name,
                accentColor: accentColor,
              ),
            ] else ...[
              AuthTextField(
                controller: _nameCtrl,
                label: 'Nama Lengkap',
                hint: 'Sesuai KTP',
                prefixIcon: Icons.person_outline,
                validator: Validators.name,
                focusNode: _nameFocus,
                accentColor: accentColor,
              ),
            ],
            const SizedBox(height: 14),

            // ── Email ────────────────────────────
            AuthTextField(
              controller: _emailCtrl,
              label: 'Email',
              hint: 'contoh@email.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
              accentColor: accentColor,
              focusNode: _emailFocus,
              onEditingComplete: () =>
                  FocusScope.of(context).requestFocus(_phoneFocus),
            ),
            const SizedBox(height: 14),

            // ── No. Telepon ──────────────────────
            AuthTextField(
              controller: _phoneCtrl,
              label: 'No. Telepon',
              hint: '+62 812 xxxx xxxx',
              prefixIcon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
              accentColor: accentColor,
              focusNode: _phoneFocus,
              onEditingComplete: () =>
                  FocusScope.of(context).requestFocus(_passFocus),
            ),
            const SizedBox(height: 14),

            // ── Field khusus pengrajin ───────────
            if (_selectedRole == UserRole.seller) ...[
              _buildSellerExtraFields(accentColor),
              const SizedBox(height: 14),
            ],

            // ── Password ─────────────────────────
            AuthTextField(
              controller: _passwordCtrl,
              label: 'Password',
              hint: 'Min. 8 karakter',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              validator: Validators.password,
              accentColor: accentColor,
              focusNode: _passFocus,
              onEditingComplete: () =>
                  FocusScope.of(context).requestFocus(_confirmFocus),
            ),
            const SizedBox(height: 14),

            // ── Konfirmasi password ──────────────
            AuthTextField(
              controller: _confirmCtrl,
              label: 'Konfirmasi Password',
              hint: 'Ulangi password',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              validator: (v) => Validators.confirmPassword(v, _passwordCtrl.text),
              accentColor: accentColor,
              focusNode: _confirmFocus,
              textInputAction: TextInputAction.done,
              onEditingComplete: _onRegister,
            ),
            const SizedBox(height: 16),

            // ── Persetujuan terms ────────────────
            _buildTermsCheckbox(),
            const SizedBox(height: 20),

            // ── Multi-currency info (buyer) ──────
            if (_selectedRole == UserRole.buyer) ...[
              const MultiCurrencyChip(),
              const SizedBox(height: 16),
            ],

            // ── Submit button ────────────────────
            PrimaryButton(
              label: 'Buat Akun ${_selectedRole.label}',
              isLoading: auth.isLoading,
              onPressed: _onRegister,
              color: accentColor,
            ),

            // ── Catatan verifikasi (seller) ──────
            if (_selectedRole == UserRole.seller) ...[
              const SizedBox(height: 12),
              _buildSellerNote(),
            ],
          ],
        ),
      ),
    );
  }

  // ── FIELD EXTRA UNTUK PENGRAJIN ────────────────────────
  Widget _buildSellerExtraFields(Color accentColor) {
    return Column(
      children: [
        // Nama Usaha
        AuthTextField(
          controller: _businessNameCtrl,
          label: 'Nama Usaha',
          hint: 'Masukkan nama usaha Anda',
          prefixIcon: Icons.store_outlined,
          validator: Validators.required,
          accentColor: accentColor,
        ),
        const SizedBox(height: 14),
        // Jenis produk
        DropdownButtonFormField<String>(
          decoration: AppInputDecoration.field(
            label: 'Jenis Kerajinan Utama',
            prefixIcon: const Icon(Icons.category_outlined, size: 18, color: AppColors.g400),
            accent: accentColor,
          ),
          items: [
            'Tas & Dompet Eceng Gondok',
            'Anyaman Rotan',
            'Tenun Tradisional',
            'Kerajinan Purun',
            'Kerajinan Bambu',
            'Dekorasi Rumah',
            'Lainnya',
          ].map((e) => DropdownMenuItem(value: e, child: Text(e,
            style: GoogleFonts.plusJakartaSans(fontSize: 13)))).toList(),
          onChanged: (v) => _craftTypeCtrl.text = v ?? '',
          validator: (v) => v == null ? 'Pilih jenis kerajinan' : null,
        ),
        const SizedBox(height: 14),
        // Nomor KTP
        AuthTextField(
          controller: _nikCtrl,
          label: 'Nomor KTP',
          hint: '16 digit NIK',
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.number,
          validator: Validators.nik,
          accentColor: accentColor,
        ),
        const SizedBox(height: 14),
        // Alamat Usaha
        AuthTextField(
          controller: _businessAddressCtrl,
          label: 'Alamat Usaha',
          hint: 'Masukkan alamat lengkap usaha',
          prefixIcon: Icons.location_on_outlined,
          validator: Validators.required,
          accentColor: accentColor,
        ),
        const SizedBox(height: 14),
        // Nomor Rekening
        AuthTextField(
          controller: _accountNumberCtrl,
          label: 'Nomor Rekening (Opsional)',
          hint: 'Untuk pencairan dana',
          prefixIcon: Icons.account_balance_outlined,
          keyboardType: TextInputType.number,
          accentColor: accentColor,
        ),
        const SizedBox(height: 14),
        // Upload KTP
        _buildKtpPicker(accentColor),
      ],
    );
  }

  // ── TERMS & CONDITIONS ─────────────────────────────────
  Widget _buildTermsCheckbox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.scale(
              scale: 0.9,
              child: Checkbox(
                value: _agreeTerms,
                onChanged: (v) => setState(() {
                  _agreeTerms = v ?? false;
                  _termsError = false;
                }),
                activeColor: AppColors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                side: BorderSide(
                  color: _termsError ? AppColors.red : AppColors.borderMed,
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, color: AppColors.g700,
                    ),
                    children: [
                      const TextSpan(text: 'Saya menyetujui '),
                      TextSpan(
                        text: 'Syarat & Ketentuan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                        recognizer: TapGestureRecognizer()..onTap = () {
                          // TODO: buka halaman syarat & ketentuan
                        },
                      ),
                      const TextSpan(text: ' dan '),
                      TextSpan(
                        text: 'Kebijakan Privasi',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: AppColors.green,
                        ),
                        recognizer: TapGestureRecognizer()..onTap = () {
                          // TODO: buka halaman kebijakan privasi
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_termsError)
          Padding(
            padding: const EdgeInsets.only(left: 32, top: 2),
            child: Text(
              'Anda harus menyetujui syarat & ketentuan',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: AppColors.red,
              ),
            ),
          ),
      ],
    );
  }

  // ── CATATAN VERIFIKASI PENGRAJIN ───────────────────────
  Widget _buildSellerNote() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.amberLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.amber.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 14, color: AppColors.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Akun pengrajin akan diverifikasi oleh tim kurator dalam 1–3 hari kerja',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: AppColors.amber, fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── LOGIN LINK ─────────────────────────────────────────
  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Sudah punya akun? ',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.g400),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Text(
            'Masuk di sini',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13, fontWeight: FontWeight.w700,
              color: AppColors.roleColor(_selectedRole.value),
            ),
          ),
        ),
      ],
    );
  }

  // ── STEP GUIDE (web left panel) ────────────────────────
  Widget _buildStepGuide() {
    final steps = [
      ('1', 'Isi data diri & pilih role akun'),
      ('2', 'Verifikasi email Anda'),
      ('3', 'Pengrajin: upload KTP untuk verifikasi'),
      ('4', 'Mulai berjualan ke pasar global!'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cara daftar akun',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.greenDark,
          ),
        ),
        const SizedBox(height: 16),
        ...steps.map((s) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    s.$1,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  s.$2,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: AppColors.greenDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}