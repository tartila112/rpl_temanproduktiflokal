import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final _service = GovernmentService();
  late TextEditingController _searchController;
  String _selectedRole = 'pengrajin';
  String? _selectedStatus;

  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _allUsers = [];
  bool _isLoading = true;
  String? _error;

  // Track loading state untuk action buttons
  String? _loadingUserId;
  String? _actionInProgress;

  // Stream subscriptions untuk realtime
  StreamSubscription<List<Map<String, dynamic>>>? _allUsersSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _usersSubscription;

  static const Map<String, String> roleLabels = {
    'pengrajin': 'Pengrajin',
    'pembeli': 'Pembeli',
  };

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _subscribeToStreams();
  }

  @override
  void dispose() {
    _allUsersSubscription?.cancel();
    _usersSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _subscribeToStreams() {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    _allUsersSubscription = _service.streamAllUsers(limit: 200).listen(
      (data) {
        if (mounted) setState(() => _allUsers = data);
      },
      onError: (e) {
        if (mounted) setState(() => _error = e.toString());
      },
    );

    _resubscribeUsers();
  }

  void _resubscribeUsers() {
    _usersSubscription?.cancel();
    _usersSubscription = _service.streamPenggunaByRole(_selectedRole, limit: 100).listen(
      (data) {
        if (mounted) setState(() {
          _users = data;
          _isLoading = false;
        });
      },
      onError: (e) {
        if (mounted) setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      },
    );
  }

  void _loadUsersByRole(String role) {
    setState(() {
      _selectedRole = role;
      _isLoading = true;
    });
    _resubscribeUsers();
  }

  // ── SUSPEND USER ──────────────────────────
  Future<void> _suspendUser(Map<String, dynamic> user) async {
    final userId = user['id'];
    if (userId == null) {
      _showErrorSnackBar('Error: User ID tidak ditemukan');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Suspend User', style: AppTextStyles.displaySmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Suspend akun "${user['nama'] ?? 'User'}"?',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.amberLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '⚠ User tidak akan bisa login setelah di-suspend. Akun bisa diaktifkan kembali.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.amber),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.amber,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Suspend'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() {
          _loadingUserId = userId;
          _actionInProgress = 'suspend';
        });

        await _service.updateUserStatus(userId, false);
        
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          
          _showSuccessSnackBar('${user['nama']} berhasil di-suspend');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          _showErrorSnackBar('Error suspend user: $e');
        }
      }
    }
  }

  // ── ACTIVATE USER ─────────────────────────
  Future<void> _activateUser(Map<String, dynamic> user) async {
    final userId = user['id'];
    if (userId == null) {
      _showErrorSnackBar('Error: User ID tidak ditemukan');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Aktifkan User', style: AppTextStyles.displaySmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aktifkan kembali akun "${user['nama'] ?? 'User'}"?',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '✓ User akan bisa login kembali setelah diaktifkan.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.green),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Aktifkan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        setState(() {
          _loadingUserId = userId;
          _actionInProgress = 'activate';
        });

        await _service.updateUserStatus(userId, true);
        
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          
          _showSuccessSnackBar('${user['nama']} berhasil diaktifkan');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          _showErrorSnackBar('Error aktifkan user: $e');
        }
      }
    }
  }

  // ── DELETE USER ───────────────────────────
  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final userId = user['id'];
    if (userId == null) {
      _showErrorSnackBar('Error: User ID tidak ditemukan');
      return;
    }

    String? deleteConfirmText;

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.red, size: 24),
              const SizedBox(width: 8),
              Text('Hapus User', style: AppTextStyles.displaySmall.copyWith(color: AppColors.red)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Anda yakin ingin menghapus akun "${user['nama'] ?? 'User'}"?',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.redLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠ PERINGATAN: TINDAKAN INI TIDAK DAPAT DIBATALKAN',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• Semua data user akan dihapus permanen\n• Riwayat pesanan akan hilang\n• Data tidak bisa dipulihkan',
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.red),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ketik nama user untuk konfirmasi:',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.gray700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(
                    hintText: user['nama'] ?? 'Masukkan nama user',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppColors.borderMed),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppColors.borderMed),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppColors.red),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (value) {
                    setState(() => deleteConfirmText = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: deleteConfirmText == (user['nama'] ?? '')
                  ? () => Navigator.pop(context, true)
                  : null,
              child: const Text('Hapus Permanen'),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        setState(() {
          _loadingUserId = userId;
          _actionInProgress = 'delete';
        });

        await _service.deleteUser(userId);
        
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          
          _showSuccessSnackBar('${user['nama']} berhasil dihapus permanen');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _loadingUserId = null;
            _actionInProgress = null;
          });
          final msg = e.toString();
          if (msg.contains('foreign key') || msg.contains('violates')) {
            _showErrorSnackBar('Gagal hapus: jalankan SQL migration di Supabase terlebih dahulu.');
          } else if (msg.contains('does not exist') || msg.contains('PGRST202')) {
            _showErrorSnackBar('Fungsi admin_delete_user belum ada. Jalankan SQL migration di Supabase.');
          } else if (msg.contains('Access denied')) {
            _showErrorSnackBar('Akses ditolak: akun ini bukan pemerintah.');
          } else {
            _showErrorSnackBar('Gagal menghapus: $msg');
          }
        }
      }
    }
  }

  // ── SHOW USER DETAIL ──────────────────────
  void _showUserDetail(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.purpleLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  (user['nama'] ?? '?').toString()[0].toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.purple,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user['nama'] ?? '-', style: AppTextStyles.displaySmall),
                  Text(user['email'] ?? '-', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailItem(Icons.person_outline, 'Role', roleLabels[user['role']] ?? user['role'] ?? '-'),
              _detailItem(Icons.phone_outlined, 'Telepon', user['no_telepon'] ?? '-'),
              _detailItem(Icons.location_on_outlined, 'Kecamatan', user['kecamatan'] ?? '-'),
              _detailItem(Icons.home_outlined, 'Alamat', user['alamat'] ?? '-'),
              _detailItem(
                (user['aktif'] ?? true) == true ? Icons.check_circle_outline : Icons.cancel_outlined,
                'Status',
                (user['aktif'] ?? true) == true ? 'Aktif' : 'Nonaktif',
              ),
              _detailItem(Icons.calendar_today_outlined, 'Terdaftar', _formatDate(user['created_at'])),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _detailItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.gray400),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.gray900, fontWeight: FontWeight.w500,
            )),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border.all(color: AppColors.borderMed),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tabs with Real-time Count
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 16),
                    child: Builder(
                      builder: (context) {
                        final pengrajinCount = _allUsers.where((u) => u['role'] == 'pengrajin').length;
                        final pembeliCount = _allUsers.where((u) => u['role'] == 'pembeli').length;

                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildUserTab('Pengrajin ($pengrajinCount)', 'pengrajin'),
                              _buildUserTab('Pembeli ($pembeliCount)', 'pembeli'),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Divider(color: AppColors.borderMed, height: 1),

                  // Filter Row
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 280,
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Cari nama atau email...',
                              hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                              prefixIcon: Icon(Icons.search, color: AppColors.gray400, size: 20),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: AppColors.borderMed),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: AppColors.borderMed),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                              fillColor: AppColors.gray50,
                              filled: true,
                            ),
                            style: AppTextStyles.bodySmall,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        _buildStatusDropdown(),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.gray50,
                            foregroundColor: AppColors.gray700,
                            side: BorderSide(color: AppColors.borderMed),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            elevation: 0,
                          ),
                          icon: Icon(Icons.refresh, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _selectedStatus = null);
                          },
                          label: const Text('Reset', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),

                  // User Table (realtime via stream)
                  Builder(
                    builder: (context) {
                      if (_isLoading) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      if (_error != null) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              children: [
                                Icon(Icons.error_outline, size: 40, color: AppColors.red),
                                const SizedBox(height: 8),
                                Text(
                                  'Error memuat data user',
                                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.red),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _error!,
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: _subscribeToStreams,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      var users = List<Map<String, dynamic>>.from(_users);

                      // Apply search filter
                      if (_searchController.text.isNotEmpty) {
                        final searchText = _searchController.text.toLowerCase();
                        users = users.where((u) =>
                            (u['nama'] ?? '').toString().toLowerCase().contains(searchText) ||
                            (u['email'] ?? '').toString().toLowerCase().contains(searchText)).toList();
                      }

                      // Apply status filter
                      if (_selectedStatus != null) {
                        final isActive = _selectedStatus == 'active';
                        users = users.where((u) => (u['aktif'] ?? true) == isActive).toList();
                      }

                      // Show empty state only when no users match filters
                      if (users.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Column(
                              children: [
                                Icon(Icons.people_outline, size: 48, color: AppColors.gray200),
                                const SizedBox(height: 12),
                                Text(
                                  'Tidak ada pengguna ${roleLabels[_selectedRole] ?? ''}',
                                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray400),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _selectedStatus != null
                                      ? 'Tidak ada user dengan status ${_selectedStatus == 'active' ? 'Aktif' : 'Nonaktif'}'
                                      : 'Data akan muncul saat pengguna mendaftar',
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _subscribeToStreams,
                                  icon: const Icon(Icons.refresh, size: 16),
                                  label: const Text('Refresh'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateColor.resolveWith((_) => AppColors.gray50),
                          dataRowMinHeight: 56,
                          dataRowMaxHeight: 64,
                          columnSpacing: 24,
                          horizontalMargin: 16,
                          columns: [
                            _dataColumn('Nama'),
                            _dataColumn('Email'),
                            _dataColumn('Telepon'),
                            _dataColumn('Status'),
                            _dataColumn('Terdaftar'),
                            _dataColumn('Aksi'),
                          ],
                          rows: users.map((user) => _buildUserRow(user)).toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  DataColumn _dataColumn(String label) {
    return DataColumn(
      label: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.gray700,
        ),
      ),
    );
  }

  DataRow _buildUserRow(Map<String, dynamic> user) {
    final isActive = user['aktif'] ?? true;
    final createdAt = _formatDate(user['created_at']);

    return DataRow(cells: [
      // Nama
      DataCell(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isActive
                      ? [AppColors.purple, AppColors.purpleDark]
                      : [AppColors.gray200, AppColors.gray400],
                ),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  ((user['nama'] ?? '?').toString().isNotEmpty ? (user['nama'] ?? '?').toString()[0] : '?').toUpperCase(),
                  style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              user['nama'] ?? '-',
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.gray900,
              ),
            ),
          ],
        ),
      ),
      // Email
      DataCell(Text(
        user['email'] ?? '-',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray600),
      )),
      // Telepon
      DataCell(Text(
        user['no_telepon'] ?? '-',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray600),
      )),
      // Status
      DataCell(StatusBadge(
        label: isActive ? 'Aktif' : 'Nonaktif',
        status: isActive ? 'Aktif' : 'Nonaktif',
      )),
      // Terdaftar
      DataCell(Text(
        createdAt,
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray600),
      )),
      // Aksi
      DataCell(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _actionBtn(
              Icons.visibility_outlined,
              'Detail',
              AppColors.blue,
              () => _showUserDetail(user),
              isLoading: _loadingUserId == user['id'],
            ),
            const SizedBox(width: 6),
            if (isActive)
              _actionBtn(
                Icons.block,
                'Suspend',
                AppColors.amber,
                () => _suspendUser(user),
                isLoading: _loadingUserId == user['id'] && _actionInProgress == 'suspend',
              )
            else
              _actionBtn(
                Icons.check_circle_outline,
                'Aktifkan',
                AppColors.green,
                () => _activateUser(user),
                isLoading: _loadingUserId == user['id'] && _actionInProgress == 'activate',
              ),
            const SizedBox(width: 6),
            _actionBtn(
              Icons.delete_outline,
              'Hapus',
              AppColors.red,
              () => _deleteUser(user),
              isLoading: _loadingUserId == user['id'] && _actionInProgress == 'delete',
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _actionBtn(IconData icon, String tooltip, Color color, VoidCallback onTap, {bool isLoading = false}) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            border: Border.all(color: isLoading ? color.withOpacity(0.2) : color.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(6),
            color: isLoading ? color.withOpacity(0.1) : Colors.transparent,
          ),
          child: isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                )
              : Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return '-';
    try {
      final parsedDate = DateTime.parse(date.toString());
      return '${parsedDate.day}/${parsedDate.month}/${parsedDate.year}';
    } catch (_) {
      return '-';
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: AppTextStyles.bodySmall.copyWith(color: Colors.white))),
          ],
        ),
        backgroundColor: AppColors.green,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: AppTextStyles.bodySmall.copyWith(color: Colors.white))),
          ],
        ),
        backgroundColor: AppColors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(8),
      ),
      child: PopupMenuButton<String?>(
        initialValue: _selectedStatus,
        onSelected: (value) => setState(() => _selectedStatus = value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedStatus == null
                    ? 'Semua Status'
                    : _selectedStatus == 'active' ? 'Aktif' : 'Nonaktif',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray700),
              ),
              const SizedBox(width: 8),
              Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.gray400),
            ],
          ),
        ),
        itemBuilder: (context) => [
          PopupMenuItem(value: null, child: Text('Semua Status', style: AppTextStyles.bodySmall)),
          PopupMenuItem(value: 'active', child: Text('Aktif', style: AppTextStyles.bodySmall)),
          PopupMenuItem(value: 'inactive', child: Text('Nonaktif', style: AppTextStyles.bodySmall)),
        ],
      ),
    );
  }

  Widget _buildUserTab(String label, String role) {
    final isActive = _selectedRole == role;
    return GestureDetector(
      onTap: () => _loadUsersByRole(role),
      child: Padding(
        padding: const EdgeInsets.only(right: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: isActive ? AppColors.purple : AppColors.gray400,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            if (isActive)
              Container(height: 2, width: 40, color: AppColors.purple)
            else
              const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}
