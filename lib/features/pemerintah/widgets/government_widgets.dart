import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

// ═══════════════════════════════════════════════════════
// REUSABLE WIDGETS untuk dashboard pemerintah
// ═══════════════════════════════════════════════════════

/// Sidebar Navigation untuk Pemerintah
class GovernmentSidebar extends StatelessWidget {
  final int activeIndex;
  final Function(int) onPageSelected;
  final List<({String label, IconData icon})> pages;

  const GovernmentSidebar({
    Key? key,
    required this.activeIndex,
    required this.onPageSelected,
    required this.pages,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(right: BorderSide(color: AppColors.borderMed, width: 1)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Brand header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Teman Produktif Lokal',
                    style: AppTextStyles.displaySmall.copyWith(color: AppColors.purple),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Admin Portal',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                  ),
                ],
              ),
            ),
            Divider(color: AppColors.borderMed, height: 1),
            // Role badge
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.purpleLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.purple,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Pemerintah / Admin',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.purpleDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: AppColors.borderMed, height: 1),
            // Navigation menu
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(
                  pages.length,
                  (index) {
                    final isActive = index == activeIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onPageSelected(index),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: isActive ? AppColors.purpleLight : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: isActive
                                  ? Border(left: BorderSide(color: AppColors.purple, width: 3))
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  pages[index].icon,
                                  size: 18,
                                  color: isActive ? AppColors.purple : AppColors.gray400,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    pages[index].label,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: isActive ? AppColors.purple : AppColors.gray700,
                                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Topbar untuk Pemerintah
class GovernmentTopbar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final String? adminName;
  final VoidCallback? onProfileTap;

  const GovernmentTopbar({
    Key? key,
    required this.title,
    required this.subtitle,
    this.adminName,
    this.onProfileTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.borderMed, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.displaySmall.copyWith(color: AppColors.gray900),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                ),
              ],
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.purpleLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Pemerintah Daerah',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.purpleDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: onProfileTap,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.purpleLight,
                      border: Border.all(color: AppColors.purple, width: 1.5),
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Center(
                      child: Text(
                        'PD',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.purpleDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(80);
}

/// Statistic Card Widget dengan warna custom
class StatisticCardWidget extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  const StatisticCardWidget({
    Key? key,
    required this.label,
    required this.value,
    required this.color,
    this.icon,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.gray50,
          border: Border.all(color: AppColors.borderMed, width: 1),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.gray400,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge Status dengan warna sesuai status
class StatusBadge extends StatelessWidget {
  final String label;
  final String status;

  const StatusBadge({
    Key? key,
    required this.label,
    required this.status,
  }) : super(key: key);

  Color _getStatusColor() {
    switch (status.toLowerCase()) {
      case 'aktif':
      case 'tersalur':
      case 'export ready':
      case 'baik':
        return AppColors.green;
      case 'pending':
      case 'proses':
      case 'dalam pembinaan':
      case 'berkembang':
        return AppColors.amber;
      case 'ditolak':
      case 'nonaktif':
      case 'perlu perhatian':
        return AppColors.red;
      default:
        return AppColors.blue;
    }
  }

  Color _getStatusLightColor() {
    switch (status.toLowerCase()) {
      case 'aktif':
      case 'tersalur':
      case 'export ready':
      case 'baik':
        return AppColors.greenLight;
      case 'pending':
      case 'proses':
      case 'dalam pembinaan':
      case 'berkembang':
        return AppColors.amberLight;
      case 'ditolak':
      case 'nonaktif':
      case 'perlu perhatian':
        return AppColors.redLight;
      default:
        return AppColors.blueLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getStatusLightColor(),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: _getStatusColor(),
        ),
      ),
    );
  }
}

/// Data Table Header
class DataTableHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onExport;
  final VoidCallback? onFilter;

  const DataTableHeader({
    Key? key,
    required this.title,
    this.onExport,
    this.onFilter,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTextStyles.bodyLarge.copyWith(color: AppColors.gray900),
        ),
        Row(
          children: [
            if (onFilter != null)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onFilter,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Icons.filter_list_outlined, size: 18, color: AppColors.purple),
                  ),
                ),
              ),
            if (onExport != null) ...[
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onExport,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Icons.download_outlined, size: 18, color: AppColors.purple),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Loading Skeleton untuk shimmer effect
class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const SkeletonLoader({
    Key? key,
    required this.width,
    required this.height,
    this.borderRadius,
  }) : super(key: key);

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.3, end: 0.6)
          .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: AppColors.gray200,
          borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// Chart Bar untuk visualisasi data
class ChartBar extends StatelessWidget {
  final List<({String label, double value, Color color})> data;
  final double maxHeight;

  const ChartBar({
    Key? key,
    required this.data,
    this.maxHeight = 100,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<double>(0, (max, item) => item.value > max ? item.value : max);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: data.map((item) {
        final heightPercentage = item.value / maxValue;
        return Column(
          children: [
            Container(
              width: 32,
              height: maxHeight * heightPercentage,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.label,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
              textAlign: TextAlign.center,
            ),
          ],
        );
      }).toList(),
    );
  }
}
