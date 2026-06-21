import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _service = GovernmentService();

  late TextEditingController _nameController;
  late TextEditingController _positionController;
  late TextEditingController _agencyController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _provinsiController;
  late TextEditingController _kabupatenController;

  bool _isLoading = true;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _nameController      = TextEditingController();
    _positionController  = TextEditingController();
    _agencyController    = TextEditingController();
    _emailController     = TextEditingController();
    _phoneController     = TextEditingController();
    _provinsiController  = TextEditingController();
    _kabupatenController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;
      final data = await sb.from('users').select().eq('id', user.id).single();
      if (mounted) {
        setState(() {
          _nameController.text      = data['nama'] ?? '';
          _emailController.text     = data['email'] ?? '';
          _phoneController.text     = data['no_telepon'] ?? '';
          _positionController.text  = data['jabatan'] ?? '';
          _agencyController.text    = data['instansi'] ?? '';
          _provinsiController.text  = data['provinsi'] ?? '';
          _kabupatenController.text = data['kabupaten'] ?? '';
          _avatarUrl = data['foto_profil'] ?? data['foto_url'];
        });
      }
    } catch (e) {
      debugPrint('Error loading government profile: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;
      await sb.from('users').update({
        'nama':       _nameController.text.trim(),
        'no_telepon': _phoneController.text.trim(),
        'jabatan':    _positionController.text.trim(),
        'instansi':   _agencyController.text.trim(),
        'provinsi':   _provinsiController.text.trim().isEmpty ? null : _provinsiController.text.trim(),
        'kabupaten':  _kabupatenController.text.trim().isEmpty ? null : _kabupatenController.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', user.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profil & wilayah berhasil disimpan'),
          backgroundColor: AppColors.purple,
        ));
      }
      await _loadProfile();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan profil: $e'),
          backgroundColor: AppColors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _positionController.dispose();
    _agencyController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _provinsiController.dispose();
    _kabupatenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _nameController.text.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.purple)));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final rightChildren = <Widget>[
          _buildInfoCard(),
          const SizedBox(height: 16),
          _buildAreaCard(),
          const SizedBox(height: 16),
          _buildSecurityCard(),
          const SizedBox(height: 16),
          _buildActivityCard(),
          const SizedBox(height: 16),
          _buildSaveButton(),
          const SizedBox(height: 24),
          _buildDangerZoneCard(),
        ];

        return SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(isWide ? 24 : 16),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: _buildProfileCard()),
                      const SizedBox(width: 24),
                      Expanded(flex: 4, child: Column(children: rightChildren)),
                    ],
                  )
                : Column(
                    children: [
                      _buildProfileCard(),
                      const SizedBox(height: 16),
                      ...rightChildren,
                      const SizedBox(height: 24),
                    ],
                  ),
          ),
        );
      },
    );
  }

  // ── PROFILE CARD (kiri) ───────────────────────────────
  Widget _buildProfileCard() {
    final initial = _nameController.text.isNotEmpty ? _nameController.text[0].toUpperCase() : 'A';
    return Container(
      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.borderMed), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: AppColors.purpleLight,
              border: Border.all(color: AppColors.purple, width: 2),
              borderRadius: BorderRadius.circular(50),
              image: _avatarUrl != null ? DecorationImage(image: NetworkImage(_avatarUrl!), fit: BoxFit.cover) : null,
            ),
            child: _avatarUrl == null
                ? Center(child: Text(initial, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.purpleDark)))
                : null,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              try {
                final user = SupabaseService.currentUser;
                if (user == null) return;
                final newUrl = await SupabaseService.pickAndUploadAvatar(user.id);
                if (newUrl != null) {
                  setState(() => _avatarUrl = newUrl);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto profil berhasil diperbarui!'), backgroundColor: AppColors.purple));
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memperbarui foto profil: $e'), backgroundColor: AppColors.red));
                }
              }
            },
            child: Text('Ganti Foto', style: AppTextStyles.bodySmall.copyWith(color: AppColors.purple, decoration: TextDecoration.underline)),
          ),
          const SizedBox(height: 20),
          _buildFormField('Nama Lengkap', _nameController),
          _buildFormField('Jabatan', _positionController),
          _buildFormField('Instansi / Dinas', _agencyController),
          _buildFormField('Email Dinas', _emailController),
          _buildFormField('No. Telepon', _phoneController),
        ],
      ),
    );
  }

  // ── INFORMASI AKUN ────────────────────────────────────
  Widget _buildInfoCard() {
    return Container(
      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.borderMed), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Informasi Akun', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
          const SizedBox(height: 12),
          _buildDetailRow('Email:', _emailController.text.isNotEmpty ? _emailController.text : '-'),
          _buildDetailRow('Role:', 'Pemerintah'),
          _buildDetailRow('Instansi:', _agencyController.text.isNotEmpty ? _agencyController.text : '-'),
          _buildDetailRow('Jabatan:', _positionController.text.isNotEmpty ? _positionController.text : '-'),
        ],
      ),
    );
  }

  // ── WILAYAH & AKSES ───────────────────────────────────
  Widget _buildAreaCard() {
    return Container(
      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.borderMed), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Wilayah & Akses', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
              const Spacer(),
              StatusBadge(label: 'Admin Wilayah', status: 'Aktif'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Semua data dashboard akan difilter sesuai wilayah ini.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400, fontSize: 11),
          ),
          const SizedBox(height: 12),
          _buildFormField('Provinsi', _provinsiController,
              hint: 'cth: Sulawesi Selatan'),
          _buildFormField('Kabupaten / Kota', _kabupatenController,
              hint: 'cth: Wajo (kosongkan = seluruh provinsi)'),
        ],
      ),
    );
  }

  // ── KEAMANAN AKUN ─────────────────────────────────────
  Widget _buildSecurityCard() {
    return Container(
      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.borderMed), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Keamanan Akun', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 40,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: AppColors.purple,
                side: const BorderSide(color: AppColors.borderMed),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              onPressed: () {},
              child: const Text('Ubah Password'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity, height: 40,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 0,
              ),
              onPressed: () {},
              child: const Text('Kelola Autentikasi 2FA'),
            ),
          ),
        ],
      ),
    );
  }

  // ── LOG AKTIVITAS ─────────────────────────────────────
  Widget _buildActivityCard() {
    return Container(
      decoration: BoxDecoration(color: AppColors.white, border: Border.all(color: AppColors.borderMed), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Log Aktivitas Terakhir', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray900)),
          const SizedBox(height: 12),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _service.streamActivityLog(limit: 8),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.purple),
                ));
              }

              final logs = snapshot.data ?? [];
              if (logs.isEmpty) {
                return Text(
                  'Belum ada aktivitas tercatat',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                );
              }

              return Column(
                children: logs.map((log) {
                  final label = _formatActivityLabel(log);
                  final time = _formatActivityTime(log['verified_at']);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Icon(Icons.circle, size: 5, color: AppColors.gray400),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$label — $time',
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatActivityLabel(Map<String, dynamic> log) {
    final status = log['status']?.toString() ?? '';
    final namaUsaha = (log['pemilik_usaha'] as Map?)?['nama_usaha']?.toString() ?? 'pengrajin';
    switch (status) {
      case 'disetujui': return 'Setujui verifikasi $namaUsaha';
      case 'ditolak':   return 'Tolak verifikasi $namaUsaha';
      case 'revisi':    return 'Minta revisi $namaUsaha';
      default:          return 'Proses verifikasi $namaUsaha';
    }
  }

  String _formatActivityTime(dynamic raw) {
    if (raw == null) return '-';
    try {
      final dt = DateTime.parse(raw.toString()).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
      if (diff.inHours < 24) return '${diff.inHours} jam lalu';
      if (diff.inDays == 1) return 'kemarin ${dt.hour.toString().padLeft(2, '0')}.${dt.minute.toString().padLeft(2, '0')}';
      if (diff.inDays < 7) return '${diff.inDays} hari lalu';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '-';
    }
  }

  // ── SAVE BUTTON ───────────────────────────────────────
  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity, height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.purple,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
        onPressed: _isLoading ? null : _saveProfile,
        child: _isLoading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white), strokeWidth: 2))
            : const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ),
    );
  }

  // ── DANGER ZONE ───────────────────────────────────────
  Widget _buildDangerZoneCard() {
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
          Text('Menghapus akun akan menghapus seluruh data dan akses pemerintah secara permanen.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.red)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 44,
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

  // ── DIALOG HAPUS AKUN ─────────────────────────────────
  Future<void> _showDeleteConfirmDialog() async {
    final auth = context.read<AuthController>();
    final userEmail = _emailController.text.trim();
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
                Text('Tindakan ini TIDAK DAPAT dibatalkan. Seluruh data akun pemerintah akan dihapus permanen.', style: AppTextStyles.bodySmall),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.redLight, borderRadius: BorderRadius.circular(8)),
                  child: Text('• Data profil & instansi\n• Log aktivitas\n• Semua data akun lainnya',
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

  // ── SHARED HELPERS ────────────────────────────────────
  Widget _buildFormField(String label, TextEditingController controller, {String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500, color: AppColors.gray700)),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
              filled: true,
              fillColor: AppColors.gray50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: AppColors.borderMed)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: AppColors.borderMed)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.purple, width: 1.5)),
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
          SizedBox(
            width: 72,
            child: Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          Expanded(
            child: Text(value.isNotEmpty ? value : '-', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900)),
          ),
        ],
      ),
    );
  }
}
