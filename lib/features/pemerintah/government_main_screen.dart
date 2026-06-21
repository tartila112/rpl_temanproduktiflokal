import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/government_service.dart';
import 'pages/dashboard_page.dart';
import 'pages/geotagging_page.dart';
import 'pages/verification_page.dart';
import 'pages/export_ready_page.dart';
import 'pages/tax_report_page.dart';
import 'pages/user_management_page.dart';
import 'pages/profile_page.dart';
import 'pages/e_learning_page.dart';

// ═══════════════════════════════════════════════════════
// MAIN GOVERNMENT SCREEN — Modern Sidebar Layout
// ═══════════════════════════════════════════════════════

class GovernmentMainScreen extends StatefulWidget {
  const GovernmentMainScreen({super.key});

  @override
  State<GovernmentMainScreen> createState() => _GovernmentMainScreenState();
}

class _GovernmentMainScreenState extends State<GovernmentMainScreen> {
  int _selectedPageIndex = 0;

  static const _sidebarWidth  = 220.0;
  static const _topbarHeight  = 58.0;

  // ── Realtime state ──────────────────────────────────
  final _govService = GovernmentService();
  Map<String, dynamic>? _userProfile;
  int _pendingVerifikasiCount = 0;

  StreamSubscription<Map<String, dynamic>?>? _userSub;
  StreamSubscription<int>? _pendingSub;

  @override
  void initState() {
    super.initState();
    _autoLoginPemerintahIfDebug();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    _userSub = _govService.streamCurrentUserProfile().listen((profile) {
      if (mounted) setState(() => _userProfile = profile);
    });
    _pendingSub = _govService.streamPendingVerifikasiCount().listen((count) {
      if (mounted) setState(() => _pendingVerifikasiCount = count);
    });
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _pendingSub?.cancel();
    super.dispose();
  }

  Future<void> _autoLoginPemerintahIfDebug() async {
    final client = Supabase.instance.client;
    if (client.auth.currentUser == null) {
      try {
        await client.auth.signInWithPassword(
          email: 'admin.pemda@sipedan.go.id',
          password: 'password123',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Mode Dev: Berhasil masuk otomatis sebagai Admin Pemerintah!'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 3),
          ));
        }
      } catch (_) {}
    }
  }

  final List<_NavItem> _navItems = const [
    _NavItem(label: 'Dashboard',           icon: Icons.grid_view_rounded,        section: 'Utama'),
    _NavItem(label: 'Geotagging / Peta',   icon: Icons.map_outlined,             section: null),
    _NavItem(label: 'Verifikasi Pengrajin', icon: Icons.verified_outlined,        section: null),
    _NavItem(label: 'Export Ready',         icon: Icons.inventory_2_outlined,     section: null),
    _NavItem(label: 'Laporan Pajak',        icon: Icons.receipt_long_outlined,    section: 'Laporan & Admin'),
    _NavItem(label: 'Manajemen User',       icon: Icons.people_outline,           section: null),
    _NavItem(label: 'E-Learning',           icon: Icons.school_outlined,          section: null),
    _NavItem(label: 'Edit Profil',          icon: Icons.manage_accounts_outlined, section: null),
  ];

  late final List<Widget> _pages = [
    const DashboardPage(),
    const GeotaggingPage(),
    const VerificationPage(),
    const ExportReadyPage(),
    const TaxReportPage(),
    const UserManagementPage(),
    const ELearningPage(),
    const ProfilePage(),
  ];

  String get _userName  => _userProfile?['nama']?.toString()  ?? 'Admin Pemda';
  String get _userRole  => _userProfile?['role']?.toString()  ?? 'pemerintah';
  String get _userEmail => _userProfile?['email']?.toString() ?? '';

  @override
  Widget build(BuildContext context) {
    // Index 2 = Verifikasi Pengrajin
    final badgeCounts = <int, int>{
      if (_pendingVerifikasiCount > 0) 2: _pendingVerifikasiCount,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F7),
      body: Row(
        children: [
          _Sidebar(
            items:             _navItems,
            selectedIndex:     _selectedPageIndex,
            onItemTap:         (i) => setState(() => _selectedPageIndex = i),
            onProfileTap:      () => setState(() => _selectedPageIndex = 7),
            sidebarWidth:      _sidebarWidth,
            badgeCounts:       badgeCounts,
            userName:          _userName,
            userRole:          _userRole,
            userEmail:         _userEmail,
          ),
          Expanded(
            child: Column(
              children: [
                _Topbar(
                  title:             _navItems[_selectedPageIndex].label,
                  height:            _topbarHeight,
                  onProfileTap:      () => setState(() => _selectedPageIndex = 7),
                  notificationCount: _pendingVerifikasiCount,
                  userName:          _userName,
                  onNotificationTap: () => setState(() => _selectedPageIndex = 2),
                ),
                Expanded(child: _pages[_selectedPageIndex]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data model ───────────────────────────────────────
class _NavItem {
  final String  label;
  final IconData icon;
  final String? section;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.section,
  });
}

// ─── SIDEBAR ──────────────────────────────────────────
class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.selectedIndex,
    required this.onItemTap,
    required this.onProfileTap,
    required this.sidebarWidth,
    required this.badgeCounts,
    required this.userName,
    required this.userRole,
    required this.userEmail,
  });

  final List<_NavItem> items;
  final int            selectedIndex;
  final ValueChanged<int> onItemTap;
  final VoidCallback   onProfileTap;
  final double         sidebarWidth;
  final Map<int, int>  badgeCounts;
  final String         userName;
  final String         userRole;
  final String         userEmail;

  static const _bg           = Color(0xFF1A2332);
  static const _accentGreen  = Color(0xFF10B981);
  static const _dividerColor = Color(0xFF2D3748);
  static const _textPrimary  = Colors.white;
  static const _textMuted    = Color(0xFF94A3B8);
  static const _sectionLabel = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: sidebarWidth,
      decoration: const BoxDecoration(
        color: _bg,
        boxShadow: [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(2, 0)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBrand(),
          Expanded(child: _buildNav()),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildBrand() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _dividerColor))),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: _accentGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.account_balance_rounded,
                color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SiPedan',
                  style: TextStyle(
                      color: _textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3)),
              SizedBox(height: 2),
              Text('PORTAL PEMERINTAH',
                  style: TextStyle(
                      color: _textMuted,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNav() {
    final children = <Widget>[const SizedBox(height: 8)];
    bool dividerNeeded = false;

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.section != null) {
        if (dividerNeeded) {
          children.add(const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Divider(color: _dividerColor, thickness: 1, height: 1),
          ));
        }
        children.add(_buildSectionLabel(item.section!));
      }
      children.add(_NavTile(
        item:       item,
        isSelected: selectedIndex == i,
        onTap:      () => onItemTap(i),
        badgeCount: badgeCounts[i],
      ));
      dividerNeeded = true;
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      children: children,
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 4, top: 12),
      child: Text(label.toUpperCase(),
          style: const TextStyle(
              color: _sectionLabel,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2)),
    );
  }

  Widget _buildFooter() {
    final initials = _initials(userName);
    final roleLabel = _roleLabel(userRole);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: Color(0xFF131B27),
        border: Border(top: BorderSide(color: _dividerColor)),
      ),
      child: InkWell(
        onTap: onProfileTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: const Color(0xFF2D3748),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              _MiniAvatar(label: initials, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      roleLabel,
                      style: const TextStyle(
                          color: _textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_vert_rounded, color: _textMuted, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(' ')
        .where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static String _roleLabel(String role) {
    switch (role) {
      case 'pemerintah': return 'Pemerintah';
      case 'admin':      return 'Administrator';
      case 'kurator':    return 'Kurator';
      default:           return role;
    }
  }
}

// ─── NAV TILE ─────────────────────────────────────────
class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
    this.badgeCount,
  });

  final _NavItem item;
  final bool     isSelected;
  final VoidCallback onTap;
  final int?     badgeCount;

  static const _activeBg     = Color(0xFF2563EB);
  static const _activeText   = Colors.white;
  static const _inactiveText = Color(0xFFCBD5E1);
  static const _inactiveIcon = Color(0xFF94A3B8);
  static const _hoverBg      = Color(0xFF2D3748);

  @override
  Widget build(BuildContext context) {
    final hasBadge = badgeCount != null && badgeCount! > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: isSelected ? _activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          hoverColor:  isSelected ? Colors.transparent : _hoverBg,
          splashColor: Colors.white12,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(item.icon,
                    size: 16,
                    color: isSelected ? _activeText : _inactiveIcon),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color:      isSelected ? _activeText : _inactiveText,
                      fontSize:   12.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Badge count (misal: pending verifikasi)
                if (hasBadge)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeCount! > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                          color:      Colors.white,
                          fontSize:   9,
                          fontWeight: FontWeight.w700),
                    ),
                  )
                else if (isSelected)
                  Container(
                    width: 4, height: 4,
                    decoration: const BoxDecoration(
                      color: Colors.white70,
                      shape: BoxShape.circle,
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

// ─── TOPBAR ───────────────────────────────────────────
class _Topbar extends StatelessWidget {
  const _Topbar({
    required this.title,
    required this.height,
    required this.onProfileTap,
    required this.notificationCount,
    required this.userName,
    required this.onNotificationTap,
  });

  final String        title;
  final double        height;
  final VoidCallback  onProfileTap;
  final int           notificationCount;
  final String        userName;
  final VoidCallback  onNotificationTap;

  @override
  Widget build(BuildContext context) {
    final initials = _Sidebar._initials(userName);

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE8EBF2))),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F1729))),
              const Text('Pantau data dan statistik wilayah Anda',
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A93A8))),
            ],
          ),
          const Spacer(),
          _TopbarIconButton(
            icon:  Icons.search_rounded,
            onTap: () {},
          ),
          const SizedBox(width: 6),
          _TopbarIconButton(
            icon:              Icons.notifications_none_rounded,
            onTap:             onNotificationTap,
            notificationCount: notificationCount,
          ),
          const SizedBox(width: 6),
          _TopbarIconButton(
            icon:  Icons.settings_outlined,
            onTap: () {},
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onProfileTap,
            child: _MiniAvatar(label: initials, size: 34),
          ),
        ],
      ),
    );
  }
}

class _TopbarIconButton extends StatelessWidget {
  const _TopbarIconButton({
    required this.icon,
    required this.onTap,
    this.notificationCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final int notificationCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34, height: 34,
      child: Stack(
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE8EBF2)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: const Color(0xFF6B7280)),
              ),
            ),
          ),
          // Badge dengan angka
          if (notificationCount > 0)
            Positioned(
              right: 4, top: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: Text(
                  notificationCount > 9 ? '9+' : '$notificationCount',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── SHARED AVATAR ────────────────────────────────────
class _MiniAvatar extends StatelessWidget {
  const _MiniAvatar({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.33,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
