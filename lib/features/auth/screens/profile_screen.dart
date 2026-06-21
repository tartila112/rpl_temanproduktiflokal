import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../../../core/constants/app_text_styles.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = context.watch<AuthController>().profile;
    if (profile != null) {
      _nameCtrl.text = profile.nama ?? '';
      _phoneCtrl.text = profile.noTelepon ?? '';
      _addressCtrl.text = profile.alamat ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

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
            Icon(Icons.warning_amber_rounded, color: AppColors.red, size: 22),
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
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppColors.red)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppColors.red)),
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

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final auth = context.read<AuthController>();
    final userId = auth.profile?.id;
    if (userId == null) return;

    try {
      await SupabaseService.updateUserProfile(
        uid: userId,
        nama: _nameCtrl.text.trim(),
        noTelepon: _phoneCtrl.text.trim(),
        alamat: _addressCtrl.text.trim(),
      );
      await auth.init();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil berhasil diperbarui')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memperbarui profil: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Profil Saya'),
        backgroundColor: AppColors.green,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              if (mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
            },
            tooltip: 'Keluar',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: profile == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Halo, ${profile.nama ?? 'Pengguna'}', style: AppTextStyles.displayMedium),
                    const SizedBox(height: 8),
                    Text('Kelola informasi akun dan data kontak Anda.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray700)),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInput(label: 'Nama Lengkap', controller: _nameCtrl),
                          const SizedBox(height: 16),
                          _buildInput(label: 'Email', initialValue: profile.email ?? '', enabled: false),
                          const SizedBox(height: 16),
                          _buildInput(label: 'No. Telepon', controller: _phoneCtrl, keyboardType: TextInputType.phone),
                          const SizedBox(height: 16),
                          _buildInput(label: 'Alamat', controller: _addressCtrl, maxLines: 3),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.green,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              onPressed: _isSaving ? null : _saveProfile,
                              child: Text(
                                _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    // ── Zona Berbahaya ─────────────────
                    Container(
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
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.red,
                                side: BorderSide(color: AppColors.red),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(Icons.delete_forever_outlined, size: 18),
                              label: const Text('Hapus Akun Permanen', style: TextStyle(fontWeight: FontWeight.w600)),
                              onPressed: _showDeleteConfirmDialog,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildInput({
    required String label,
    TextEditingController? controller,
    String? initialValue,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: (value) {
        if (!enabled) return null;
        if (value == null || value.isEmpty) return 'Kolom ini wajib diisi';
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        filled: true,
        fillColor: AppColors.white,
      ),
    );
  }
}
