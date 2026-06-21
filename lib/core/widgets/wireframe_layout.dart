// lib/core/widgets/wireframe_layout.dart
import 'package:flutter/material.dart';

/// Wrapper for managing layout structure
class WireframeLayout extends StatelessWidget {
  final String? title;
  final String? activeMenu;
  final Widget child;

  const WireframeLayout({
    super.key,
    this.title,
    this.activeMenu,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
