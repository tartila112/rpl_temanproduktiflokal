import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════
// ENUMS & MODELS untuk dashboard pemerintah
// ═══════════════════════════════════════════════════════

enum GovernmentPage {
  dashboard('Dashboard', Icons.dashboard_outlined),
  geotagging('Geotagging / Peta', Icons.map_outlined),
  verification('Verifikasi Pengrajin', Icons.verified_outlined),
  exportReady('Export Ready', Icons.card_travel_outlined),
  tax('Laporan Pajak', Icons.receipt_outlined),
  users('Manajemen User', Icons.people_outlined),
  profile('Edit Profil', Icons.person_outline);

  final String label;
  final IconData icon;

  const GovernmentPage(this.label, this.icon);
}

class StatisticCard {
  final String label;
  final String value;
  final Color color;
  final IconData? icon;

  StatisticCard({
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });
}

class KecamatanData {
  final String name;
  final int umkm;
  final int craftsmen;
  final String totalTransaction;
  final int exportReady;
  final int workforce;
  final String status;

  KecamatanData({
    required this.name,
    required this.umkm,
    required this.craftsmen,
    required this.totalTransaction,
    required this.exportReady,
    required this.workforce,
    required this.status,
  });
}

class PengrajinVerification {
  final String id;
  final String name;
  final String product;
  final String kecamatan;
  final String status;
  final List<String> badges;
  final String? photoUrl;

  PengrajinVerification({
    required this.id,
    required this.name,
    required this.product,
    required this.kecamatan,
    required this.status,
    required this.badges,
    this.photoUrl,
  });
}

class ExportReadyProduct {
  final String id;
  final String name;
  final String shopName;
  final String status;
  final double rating;
  final int sold;
  final String? imageUrl;

  ExportReadyProduct({
    required this.id,
    required this.name,
    required this.shopName,
    required this.status,
    required this.rating,
    required this.sold,
    this.imageUrl,
  });
}
