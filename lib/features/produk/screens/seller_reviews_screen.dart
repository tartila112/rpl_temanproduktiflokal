import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../models/review_model.dart';
import '../services/review_service.dart';

class SellerReviewsScreen extends StatefulWidget {
  const SellerReviewsScreen({super.key});

  @override
  State<SellerReviewsScreen> createState() => _SellerReviewsScreenState();
}

class _SellerReviewsScreenState extends State<SellerReviewsScreen> {
  final _svc = ReviewService();
  final _uid = Supabase.instance.client.auth.currentUser?.id ?? '';

  int? _filterRating;          // null = semua
  late Future<List<Review>> _reviewsFuture;
  late Future<Map<String, dynamic>> _statFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _reviewsFuture = _svc.getUlasanSeller(_uid, filterRating: _filterRating);
      _statFuture    = _svc.getStatistikToko(_uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(
          'Ulasan & Rating',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.gray900),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.green),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Statistik toko ──
          FutureBuilder<Map<String, dynamic>>(
            future: _statFuture,
            builder: (_, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const _StatSkeleton();
              }
              final stat  = snap.data ?? const {'avg': 0.0, 'total': 0, 'dist': <int, int>{}};
              final avg   = (stat['avg']   as double?) ?? 0.0;
              final total = (stat['total'] as int?)    ?? 0;
              final dist  = (stat['dist']  as Map<int, int>?) ?? {};
              return _StatCard(avg: avg, total: total, dist: dist);
            },
          ),

          // ── Filter rating ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChip(
                    label: 'Semua',
                    selected: _filterRating == null,
                    onTap: () { setState(() => _filterRating = null); _load(); },
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(5, (i) {
                    final star = 5 - i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterChip(
                        label: '$star ★',
                        selected: _filterRating == star,
                        selectedColor: const Color(0xFFFFB800),
                        onTap: () { setState(() => _filterRating = star); _load(); },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // ── Daftar ulasan ──
          Expanded(
            child: FutureBuilder<List<Review>>(
              future: _reviewsFuture,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.green),
                  );
                }
                if (snap.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AppColors.gray400),
                        const SizedBox(height: 12),
                        Text(
                          'Gagal memuat ulasan',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14, color: AppColors.gray700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }

                final reviews = snap.data ?? [];
                if (reviews.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.rate_review_outlined, size: 64, color: AppColors.gray200,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filterRating != null
                              ? 'Belum ada ulasan $_filterRating bintang.'
                              : 'Belum ada ulasan untuk produk Anda.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14, color: AppColors.gray400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _load(),
                  color: AppColors.green,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    itemCount: reviews.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _SellerReviewCard(review: reviews[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Statistik Card
// ══════════════════════════════════════════════════
class _StatCard extends StatelessWidget {
  final double avg;
  final int    total;
  final Map<int, int> dist;
  const _StatCard({required this.avg, required this.total, required this.dist});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Angka rata-rata
          Column(
            children: [
              Text(
                total > 0 ? avg.toStringAsFixed(1) : '-',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 40, fontWeight: FontWeight.w800,
                  color: total > 0 ? AppColors.gray900 : AppColors.gray200,
                ),
              ),
              Row(
                children: List.generate(5, (i) => Icon(
                  i < avg.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: i < avg.round() ? const Color(0xFFFFB800) : AppColors.gray200,
                  size: 16,
                )),
              ),
              const SizedBox(height: 4),
              Text(
                '$total Ulasan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, color: AppColors.gray400,
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          // Bar distribusi
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final count = dist[star] ?? 0;
                final pct   = total > 0 ? count / total : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text('$star', style: GoogleFonts.plusJakartaSans(
                        fontSize: 11, color: AppColors.gray600,
                      )),
                      const SizedBox(width: 3),
                      const Icon(Icons.star_rounded, size: 10, color: Color(0xFFFFB800)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct,
                            minHeight: 7,
                            backgroundColor: AppColors.gray100,
                            valueColor: const AlwaysStoppedAnimation(Color(0xFFFFB800)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 24,
                        child: Text(
                          '$count',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10, color: AppColors.gray400,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatSkeleton extends StatelessWidget {
  const _StatSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      height: 110,
      decoration: BoxDecoration(
        color: AppColors.gray100, borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Review card — tampilan di sisi seller
// ══════════════════════════════════════════════════
class _SellerReviewCard extends StatelessWidget {
  final Review review;
  const _SellerReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Info produk
          if (review.namaProduk != null)
            Row(
              children: [
                if (review.fotoProduk.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      review.fotoProduk.first,
                      width: 36, height: 36, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _produkPlaceholder(),
                    ),
                  )
                else
                  _produkPlaceholder(),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    review.namaProduk!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray700,
                    ),
                  ),
                ),
              ],
            ),
          if (review.namaProduk != null) const SizedBox(height: 10),

          // Pembeli + rating + tanggal
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.greenLight,
                backgroundImage: review.fotoUser != null ? NetworkImage(review.fotoUser!) : null,
                child: review.fotoUser == null
                    ? Text(
                        (review.namaUser ?? 'P').substring(0, 1).toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.greenDark,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.namaUserSensor,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                      ),
                    ),
                    Row(
                      children: [
                        ...List.generate(5, (i) => Icon(
                          i < review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: i < review.rating
                              ? const Color(0xFFFFB800) : AppColors.gray200,
                          size: 12,
                        )),
                        const SizedBox(width: 6),
                        Text(
                          _formatDate(review.tglUlasan),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10, color: AppColors.gray400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Rating badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _ratingBg(review.rating),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.star_rounded, size: 12, color: _ratingColor(review.rating)),
                    const SizedBox(width: 2),
                    Text(
                      '${review.rating}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: _ratingColor(review.rating),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Komentar
          if (review.komentar != null && review.komentar!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.gray50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                review.komentar!,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.gray700, height: 1.5,
                ),
              ),
            ),
          ],

          // Foto ulasan
          if (review.fotoUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.fotoUrls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    review.fotoUrls[i], width: 68, height: 68, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 68, height: 68, color: AppColors.gray100,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _ratingColor(int r) {
    if (r >= 4) return const Color(0xFF856404);
    if (r == 3) return AppColors.gray600;
    return AppColors.red;
  }

  Color _ratingBg(int r) {
    if (r >= 4) return const Color(0xFFFFF8E1);
    if (r == 3) return AppColors.gray100;
    return AppColors.redLight;
  }

  Widget _produkPlaceholder() => Container(
    width: 36, height: 36,
    decoration: BoxDecoration(
      color: AppColors.gray100, borderRadius: BorderRadius.circular(6),
    ),
    child: const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.gray400),
  );

  String _formatDate(DateTime dt) {
    const m = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${m[dt.month]} ${dt.year}';
  }
}

// ── Filter chip ───────────────────────────────────
class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? selectedColor;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.selectedColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = selectedColor ?? AppColors.green;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : AppColors.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? Colors.white : AppColors.gray700,
          ),
        ),
      ),
    );
  }
}
