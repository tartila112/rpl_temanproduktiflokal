import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';

/// Avatar lingkaran dengan inisial sebagai fallback
class ChatAvatar extends StatelessWidget {
  final String  name;
  final String? fotoUrl;
  final double  size;
  const ChatAvatar({super.key, required this.name, required this.fotoUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    final letter = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: AppColors.greenLight,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.green.withValues(alpha: 0.3), width: 1),
      ),
      child: fotoUrl != null
          ? ClipOval(child: Image.network(fotoUrl!, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _initials(letter, size)))
          : _initials(letter, size),
    );
  }

  Widget _initials(String letter, double s) => Center(
    child: Text(letter, style: TextStyle(
      fontSize: s * 0.38, fontWeight: FontWeight.w800, color: AppColors.green,
    )),
  );
}

/// Empty state reusable untuk halaman chat
class ChatEmptyState extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String   subtitle;
  const ChatEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: AppColors.gray200),
          const SizedBox(height: 16),
          Text(title, style: GoogleFonts.plusJakartaSans(
            fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray700,
          )),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(subtitle, style: GoogleFonts.plusJakartaSans(
              fontSize: 13, color: AppColors.gray600,
            ), textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

/// Error state reusable
class ChatErrorState extends StatelessWidget {
  final String       error;
  final VoidCallback onRetry;
  const ChatErrorState({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 56, color: AppColors.gray400),
          const SizedBox(height: 12),
          Text('Gagal memuat pesan', style: GoogleFonts.plusJakartaSans(
            fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray700,
          )),
          const SizedBox(height: 6),
          Text(error, style: GoogleFonts.plusJakartaSans(
            fontSize: 11, color: AppColors.gray600,
          ), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
          ),
        ],
      ),
    );
  }
}
