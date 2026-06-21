// lib/features/pembeli/screens/buyer_profile_edit_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/wireframe_layout.dart';
import '../../../core/services/supabase_service.dart';
import '../controllers/buyer_profile_controller.dart';
import '../../auth/controllers/auth_controller.dart';

class BuyerProfileEditScreen extends StatefulWidget {
  const BuyerProfileEditScreen({super.key});

  @override
  State<BuyerProfileEditScreen> createState() =>
      _BuyerProfileEditScreenState();
}

class _BuyerProfileEditScreenState extends State<BuyerProfileEditScreen> {
  late BuyerProfileController _profileController;

  @override
  void initState() {
    super.initState();
    _profileController = context.read<BuyerProfileController>();
    Future.microtask(() {
      final authController = context.read<AuthController>();
      _profileController.loadProfile(authController.profile);
    });
  }

  @override
  Widget build(BuildContext context) {
    return WireframeLayout(
      title: 'Edit Profil',
      activeMenu: 'Edit Profil',
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Consumer<BuyerProfileController>(
          builder: (context, controller, _) {
            if (controller.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final initial = controller.profile?.nama.isNotEmpty == true
                ? controller.profile!.nama[0].toUpperCase()
                : 'P';

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 700;
                final profileCard = _buildProfileCard(controller, initial);
                final infoCard = _buildInfoCard(controller);
                final securityCard = _buildSecurityCard();
                final saveButton = _buildSaveButton(controller);
                final dangerZone = _buildDangerZone(controller);

                return SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(isWide ? 24 : 16),
                    child: isWide
                        // ── Desktop / Tablet: two columns ──
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: Column(children: [profileCard])),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 4,
                                child: Column(children: [
                                  infoCard,
                                  const SizedBox(height: 16),
                                  securityCard,
                                  const SizedBox(height: 16),
                                  saveButton,
                                  if (controller.error != null) ...[
                                    const SizedBox(height: 16),
                                    _buildErrorBox(controller.error!),
                                  ],
                                  const SizedBox(height: 24),
                                  dangerZone,
                                ]),
                              ),
                            ],
                          )
                        // ── Mobile: single column ──
                        : Column(
                            children: [
                              profileCard,
                              const SizedBox(height: 16),
                              infoCard,
                              const SizedBox(height: 16),
                              securityCard,
                              const SizedBox(height: 16),
                              saveButton,
                              if (controller.error != null) ...[
                                const SizedBox(height: 16),
                                _buildErrorBox(controller.error!),
                              ],
                              const SizedBox(height: 24),
                              dangerZone,
                              const SizedBox(height: 24),
                            ],
                          ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  // ── PROFILE CARD (avatar + form fields) ───────────────
  Widget _buildProfileCard(BuyerProfileController controller, String initial) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              border: Border.all(color: AppColors.green, width: 2),
              borderRadius: BorderRadius.circular(50),
              image: controller.profile?.fotoProfil != null
                  ? DecorationImage(image: NetworkImage(controller.profile!.fotoProfil!), fit: BoxFit.cover)
                  : null,
            ),
            child: controller.profile?.fotoProfil == null
                ? Center(child: Text(initial, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.green)))
                : null,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              try {
                final userId = controller.profile?.id;
                if (userId == null) return;
                final newUrl = await SupabaseService.pickAndUploadAvatar(userId);
                if (newUrl != null) {
                  await controller.updateProfilePicture(newUrl);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto profil berhasil diperbarui!'), backgroundColor: AppColors.green));
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memperbarui foto profil: $e'), backgroundColor: AppColors.red));
                }
              }
            },
            child: Text('Ganti Foto', style: AppTextStyles.bodySmall.copyWith(color: AppColors.green, decoration: TextDecoration.underline)),
          ),
          const SizedBox(height: 20),
          _buildFormField('Nama Lengkap', controller.namaController),
          _buildFormField('No. Telepon', controller.noTeleponController, keyboardType: TextInputType.phone),
          _buildFormField('Alamat Lengkap', controller.alamatController, maxLines: 3),
          _buildFormField('Negara', controller.negaraController),
        ],
      ),
    );
  }

  // ── INFO CARD ──────────────────────────────────────────
  Widget _buildInfoCard(BuyerProfileController controller) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Informasi Akun', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
          const SizedBox(height: 12),
          _buildDetailRow('Email:', controller.profile?.email ?? '-'),
          _buildDetailRow('Role:', controller.profile?.role.label ?? 'Pembeli'),
          _buildDetailRow('Terdaftar:', controller.profile?.createdAt?.toLocal().toString().split(' ')[0] ?? '-'),
        ],
      ),
    );
  }

  // ── SECURITY CARD ──────────────────────────────────────
  Widget _buildSecurityCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Keamanan Akun', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: AppColors.green,
                side: const BorderSide(color: AppColors.borderMed),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              onPressed: _handleChangePassword,
              child: const Text('Ubah Password'),
            ),
          ),
        ],
      ),
    );
  }

  // ── SAVE BUTTON ────────────────────────────────────────
  Widget _buildSaveButton(BuyerProfileController controller) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
        onPressed: _handleSaveProfile,
        child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ── ERROR BOX ──────────────────────────────────────────
  Widget _buildErrorBox(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(8)),
      child: Text(error, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.red)),
    );
  }

  // ── DANGER ZONE ────────────────────────────────────────
  Widget _buildDangerZone(BuyerProfileController controller) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.redLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Zona Berbahaya', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700, color: AppColors.red)),
          const SizedBox(height: 4),
          Text('Menghapus akun akan menghapus seluruh data Anda secara permanen dan tidak dapat dikembalikan.', style: AppTextStyles.bodySmall.copyWith(color: AppColors.red)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.red,
                side: const BorderSide(color: AppColors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: const Text('Hapus Akun Permanen', style: TextStyle(fontWeight: FontWeight.w600)),
              onPressed: _showDeleteConfirmDialog,
            ),
          ),
        ],
      ),
    );
  }

  // ── DELETE ACCOUNT DIALOG ──────────────────────────────
  Future<void> _showDeleteConfirmDialog() async {
    final auth = context.read<AuthController>();
    final userEmail = auth.profile?.email ?? '';
    String? typedEmail;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.red, size: 22),
            const SizedBox(width: 8),
            Text('Hapus Akun', style: AppTextStyles.displaySmall.copyWith(color: AppColors.red)),
          ]),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tindakan ini TIDAK DAPAT dibatalkan. Seluruh data akun akan dihapus permanen.', style: AppTextStyles.bodySmall),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(8)),
                  child: Text('• Data pribadi\n• Riwayat pesanan\n• Wishlist & keranjang\n• Semua data akun lainnya',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.red)),
                ),
                const SizedBox(height: 14),
                Text('Ketik email Anda untuk konfirmasi:', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextField(
                  decoration: InputDecoration(
                    hintText: userEmail,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.red)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.red)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: AppTextStyles.bodySmall,
                  onChanged: (v) => setDlgState(() => typedEmail = v.trim()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              onPressed: typedEmail == userEmail ? () => Navigator.pop(ctx, true) : null,
              child: const Text('Hapus Permanen'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await auth.deleteOwnAccount();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menghapus akun. Coba lagi.'), backgroundColor: Colors.red));
    }
  }

  Widget _buildFormField(String label, TextEditingController controller, {TextInputType? keyboardType, int? maxLines}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.gray700,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines ?? 1,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.gray50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppColors.borderMed),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppColors.borderMed),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: AppColors.green, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: value.isNotEmpty
                ? Text(
                    value,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  void _handleSaveProfile() async {
    final controller = context.read<BuyerProfileController>();
    final success = await controller.updateProfile(
      nama: controller.namaController.text,
      noTelepon: controller.noTeleponController.text,
      alamat: controller.alamatController.text,
      negara: controller.negaraController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui'),
          backgroundColor: AppColors.green,
          duration: Duration(seconds: 2),
        ),
      );
      // Optional: pop or refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.error ?? 'Gagal menyimpan profil'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  void _handleChangePassword() {
    showDialog(
      context: context,
      builder: (context) => const _ChangePasswordDialog(),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// CHANGE PASSWORD DIALOG
// ════════════════════════════════════════════════════════════════
class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Ubah Password',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _oldPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password Lama',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password Baru',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Konfirmasi Password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.redLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Batal',
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.gray600,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleChangePassword,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.green,
            elevation: 0,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  'Ubah',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }

  void _handleChangePassword() async {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      setState(() {
        _error = 'Password baru tidak cocok';
      });
      return;
    }

    setState(() => _isLoading = true);

    final controller = context.read<BuyerProfileController>();
    final success = await controller.changePassword(
      oldPassword: _oldPasswordController.text,
      newPassword: _newPasswordController.text,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diubah'),
          backgroundColor: AppColors.green,
        ),
      );
    } else {
      setState(() => _error = controller.error);
    }
  }
}

