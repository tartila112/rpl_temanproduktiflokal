// lib/features/auth/widgets/auth_widgets.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../controllers/auth_controller.dart';
import '../models/auth_models.dart';
import '../../../../core/theme/app_theme.dart';

// ══════════════════════════════════════════════
//  1. LOGO + TAGLINE WIDGET
// ══════════════════════════════════════════════
class TplLogo extends StatelessWidget {
  final double size;
  final bool showTagline;
  const TplLogo({super.key, this.size = 1.0, this.showTagline = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo box
        Container(
          width: 64 * size, height: 64 * size,
          decoration: BoxDecoration(
            color: AppColors.green,
            borderRadius: BorderRadius.circular(16 * size),
            boxShadow: [
              BoxShadow(
                color: AppColors.green.withOpacity(0.3),
                blurRadius: 20, offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'TPL',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20 * size, fontWeight: FontWeight.w800,
                color: Colors.white, letterSpacing: -0.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // App name
        Text(
          'Teman Produktif Lokal',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16 * size, fontWeight: FontWeight.w800,
            color: AppColors.g900, letterSpacing: -0.3,
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            'Kerajinan lokal, go internasional',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12 * size, fontWeight: FontWeight.w400,
              color: AppColors.g400,
            ),
          ),
        ],
      ],
    );
  }
}

// ══════════════════════════════════════════════
//  2. ROLE SELECTOR
// ══════════════════════════════════════════════
class RoleSelector extends StatelessWidget {
  final UserRole selected;
  final ValueChanged<UserRole> onChanged;
  final List<UserRole>? roles; // null = semua role
  final String title;

  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.roles,
    this.title = 'Masuk sebagai',
  });

  @override
  Widget build(BuildContext context) {
    final displayRoles = roles ?? UserRole.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11, fontWeight: FontWeight.w600,
            color: AppColors.g400, letterSpacing: 0.06,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: displayRoles.map((role) {
            final isSelected = role == selected;
            final color = AppColors.roleColor(role.value);
            final lightColor = AppColors.roleLightColor(role.value);
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(role),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(
                    right: role != displayRoles.last ? 6 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? lightColor : Colors.white,
                    border: Border.all(
                      color: isSelected ? color : AppColors.borderMed,
                      width: isSelected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _roleIcon(role),
                        size: 18,
                        color: isSelected ? color : AppColors.g400,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role.label,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, fontWeight: FontWeight.w600,
                          color: isSelected ? color : AppColors.g400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  IconData _roleIcon(UserRole role) {
    switch (role) {
      case UserRole.buyer:      return Icons.shopping_bag_outlined;
      case UserRole.seller:     return Icons.store_outlined;
      case UserRole.government: return Icons.account_balance_outlined;
      default:                  return Icons.person; // fallback
    }
  }
}

// ══════════════════════════════════════════════
//  3. CUSTOM TEXT FIELD
// ══════════════════════════════════════════════
class AuthTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Color accentColor;
  final TextInputAction textInputAction;
  final FocusNode? focusNode;
  final VoidCallback? onEditingComplete;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.accentColor = AppColors.green,
    this.textInputAction = TextInputAction.next,
    this.focusNode,
    this.onEditingComplete,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.isPassword && _obscure,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      textInputAction: widget.textInputAction,
      focusNode: widget.focusNode,
      onEditingComplete: widget.onEditingComplete,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14, color: AppColors.g900, fontWeight: FontWeight.w500,
      ),
      decoration: AppInputDecoration.field(
        label: widget.label,
        hint: widget.hint,
        accent: widget.accentColor,
        prefixIcon: widget.prefixIcon != null
            ? Icon(widget.prefixIcon, size: 18, color: AppColors.g400)
            : null,
        suffixIcon: widget.isPassword
            ? IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18, color: AppColors.g400,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
      ),
    );
  }
}

// ══════════════════════════════════════════════
//  4. PRIMARY BUTTON (dengan loading state)
// ══════════════════════════════════════════════
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? color;
  final Color? textColor;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.color,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = color ?? AppColors.green;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          disabledBackgroundColor: bgColor.withOpacity(0.7),
          foregroundColor: textColor ?? Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }
}

// ══════════════════════════════════════════════
//  5. GOOGLE SIGN-IN BUTTON
// ══════════════════════════════════════════════
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const GoogleSignInButton({super.key, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.g700,
          side: BorderSide(color: AppColors.borderMed),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Google G icon (menggunakan Text karena tidak ada asset)
            Container(
              width: 20, height: 20,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: Center(
                child: Text(
                  'G',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: const Color(0xFF4285F4),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Lanjutkan dengan Google',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.g700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════
//  6. DIVIDER WITH TEXT
// ══════════════════════════════════════════════
class OrDivider extends StatelessWidget {
  final String text;
  const OrDivider({super.key, this.text = '— atau masuk dengan —'});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.g200, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11, color: AppColors.g400, fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: AppColors.g200, thickness: 1)),
      ],
    );
  }
}

// ══════════════════════════════════════════════
//  7. ERROR BANNER
// ══════════════════════════════════════════════
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const ErrorBanner({super.key, required this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.redLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: AppColors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12, color: AppColors.red, fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: const Icon(Icons.close, size: 16, color: AppColors.red),
            ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════
//  8. MULTI-CURRENCY INFO CHIP
// ══════════════════════════════════════════════
class MultiCurrencyChip extends StatelessWidget {
  const MultiCurrencyChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.blue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.language, size: 14, color: AppColors.blue),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Harga & bahasa otomatis sesuai lokasi Anda (multi-currency & multilingual)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: AppColors.blueDark, fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}