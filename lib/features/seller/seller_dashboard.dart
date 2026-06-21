import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_theme.dart';
import '../pesanan/services/order_service.dart';
import 'screens/e_learning_screen.dart';

class SellerDashboard extends StatefulWidget {
  const SellerDashboard({super.key});

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> {
  final _orderService = OrderService();

  // ── Pemilik & COD state ───────────────────────
  String? _pemilikId;
  bool    _loadingPemilik = true;
  bool?   _supportCod;
  bool    _codUpdating = false;

  @override
  void initState() {
    super.initState();
    _initPemilik();
  }

  /// Load pemilik_id + support_cod sekali di awal.
  /// Setelah pemilikId tersedia, StreamBuilder akan aktif otomatis.
  Future<void> _initPemilik() async {
    final uid = SupabaseService.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _loadingPemilik = false);
      return;
    }
    try {
      final data = await Supabase.instance.client
          .from('pemilik_usaha')
          .select('id, support_cod')
          .eq('user_id', uid)
          .maybeSingle();
      if (mounted) {
        setState(() {
          _pemilikId      = data?['id'] as String?;
          _supportCod     = data?['support_cod'] as bool? ?? false;
          _loadingPemilik = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingPemilik = false);
    }
  }

  Future<void> _toggleCod(bool value) async {
    if (_pemilikId == null || _codUpdating) return;
    setState(() => _codUpdating = true);
    try {
      await Supabase.instance.client
          .from('pemilik_usaha')
          .update({'support_cod': value})
          .eq('id', _pemilikId!);
      if (mounted) setState(() => _supportCod = value);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal mengubah status COD: $e'),
          backgroundColor: AppColors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _codUpdating = false);
    }
  }

  String _formatRp(dynamic v) {
    final n = (v as num?)?.toDouble() ?? 0;
    final s = n.toStringAsFixed(0);
    final buf = StringBuffer();
    int c = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      c++;
      if (c % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  @override
  Widget build(BuildContext context) {
    // Tampilkan loading sampai pemilikId selesai dimuat
    if (_loadingPemilik) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: _buildAppBar(),
        body: const Center(child: CircularProgressIndicator(color: AppColors.blue)),
      );
    }

    if (_pemilikId == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: _buildAppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.store_outlined, size: 56, color: AppColors.gray200),
                const SizedBox(height: 16),
                Text(
                  'Data toko belum tersedia.\nLengkapi profil toko terlebih dahulu.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray600),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.sellerProfileEdit),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Lengkapi Profil'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _buildAppBar(),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _orderService.streamSellerDashboard(_pemilikId!),
        builder: (context, snap) {
          // Tampilkan data lama + indikator loading di pojok kanan atas
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.blue));
          }

          if (snap.hasError && !snap.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: AppColors.red),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat data real-time.\nPeriksa koneksi internet Anda.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray600),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _initPemilik,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Coba Lagi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final d = snap.data ?? {};
          final produkTerbaru  = List<Map<String, dynamic>>.from(d['produkTerbaru']  as List? ?? []);
          final pesananTerbaru = List<Map<String, dynamic>>.from(d['pesananTerbaru'] as List? ?? []);
          final totalPenjualan = (d['totalPenjualan'] as num?)?.toDouble() ?? 0.0;

          return RefreshIndicator(
            onRefresh: () => _initPemilik(),
            color: AppColors.blue,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── 4 Stat Cards — real-time ─────────────
                  Row(
                    children: [
                      _StatCard(label: 'Produk Aktif',  value: '${d['produkAktif'] ?? 0}',  valueColor: AppColors.blue),
                      const SizedBox(width: 8),
                      _StatCard(label: 'Pesanan Baru',  value: '${d['pesananBaru'] ?? 0}',  valueColor: AppColors.amber),
                      const SizedBox(width: 8),
                      _StatCard(label: 'Stok Menipis',  value: '${d['stokMenipis'] ?? 0}',  valueColor: AppColors.red),
                      const SizedBox(width: 8),
                      _StatCard(
                        label: 'Penjualan',
                        value: totalPenjualan >= 1000000
                            ? 'Rp ${(totalPenjualan / 1000000).toStringAsFixed(1)}jt'
                            : _formatRp(totalPenjualan),
                        valueColor: AppColors.green,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ── Action Cards ──────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _ActionCard(
                          title: 'Lihat Pesanan',
                          subtitle: 'Kelola order masuk & status',
                          icon: Icons.list_alt_outlined,
                          color: AppColors.blue,
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.sellerOrders),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionCard(
                          title: 'Tambah Produk',
                          subtitle: 'Unggah produk kerajinan baru',
                          icon: Icons.add_shopping_cart_outlined,
                          color: AppColors.blue,
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.addProduct),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionCard(
                          title: 'Kelola Produk',
                          subtitle: 'Lihat, ubah, & hapus produk',
                          icon: Icons.inventory_2_outlined,
                          color: AppColors.blue,
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.sellerProducts),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── Baris action kedua ────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _ActionCard(
                          title: 'Ulasan & Rating',
                          subtitle: 'Lihat feedback dari pembeli',
                          icon: Icons.star_half_rounded,
                          color: const Color(0xFFB8860B),
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.sellerReviews),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CodToggleCard(
                          supportCod: _supportCod,
                          updating: _codUpdating,
                          onToggle: _toggleCod,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionCard(
                          title: 'Pesan Masuk',
                          subtitle: 'Chat dengan pembeli',
                          icon: Icons.chat_bubble_outline_rounded,
                          color: AppColors.green,
                          onTap: () => Navigator.of(context).pushNamed(AppRoutes.chatInbox),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // ── E-Learning Hub ────────────────────────
                  _ActionCard(
                    title: 'E-Learning Hub',
                    subtitle: 'Pelajari materi pemasaran, ekspor & bisnis',
                    icon: Icons.school_outlined,
                    color: AppColors.purple,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ELearningScreen()),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Produk Terbaru — real-time ────────────
                  _buildSectionHeader(
                    title: 'Produk Terbaru',
                    onMore: () => Navigator.of(context).pushNamed(AppRoutes.sellerProducts),
                  ),
                  const SizedBox(height: 10),

                  if (produkTerbaru.isEmpty)
                    _EmptySection(
                      icon: Icons.inventory_2_outlined,
                      message: 'Belum ada produk. Tambahkan produk pertama Anda.',
                      onAction: () => Navigator.of(context).pushNamed(AppRoutes.addProduct),
                      actionLabel: 'Tambah Produk',
                    )
                  else
                    Column(
                      children: produkTerbaru
                          .map((p) => _ProdukCard(produk: p, formatRp: _formatRp))
                          .toList(),
                    ),

                  const SizedBox(height: 20),

                  // ── Pesanan Terbaru — real-time ───────────
                  _buildSectionHeader(
                    title: 'Pesanan Terbaru',
                    onMore: () => Navigator.of(context).pushNamed(AppRoutes.sellerOrders),
                  ),
                  const SizedBox(height: 10),

                  if (pesananTerbaru.isEmpty)
                    const _EmptySection(
                      icon: Icons.receipt_long_outlined,
                      message: 'Belum ada pesanan masuk.',
                    )
                  else
                    Column(
                      children: pesananTerbaru
                          .map((o) => _PesananCard(pesanan: o, formatRp: _formatRp))
                          .toList(),
                    ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader({required String title, VoidCallback? onMore}) {
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
          ),
        ),
        const Spacer(),
        if (onMore != null)
          GestureDetector(
            onTap: onMore,
            child: Text(
              'Lihat Semua →',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: AppColors.blue, fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.border),
      ),
      title: Row(
        children: [
          RichText(
            text: TextSpan(
              children: [
                const TextSpan(
                  text: 'TPL ',
                  style: TextStyle(
                    fontFamily: 'Syne', fontSize: 16, fontWeight: FontWeight.w800,
                    color: AppColors.blue, letterSpacing: -0.3,
                  ),
                ),
                TextSpan(
                  text: 'Pengrajin',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.blue, fontWeight: FontWeight.w400, fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Terverifikasi',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.greenDark, fontSize: 10, fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: AppColors.gray700, size: 20),
          tooltip: 'Segarkan',
          onPressed: _initPemilik,
        ),
        IconButton(
          icon: const Icon(Icons.person_outline, color: AppColors.gray700),
          tooltip: 'Profil Toko',
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.sellerProfileEdit),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════
// STAT CARD
// ════════════════════════════════════════════════════════════
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatCard({required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20, fontWeight: FontWeight.w700, color: valueColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(fontSize: 9, color: AppColors.gray400),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// PRODUK CARD (real data)
// ════════════════════════════════════════════════════════════
class _ProdukCard extends StatelessWidget {
  final Map<String, dynamic> produk;
  final String Function(dynamic) formatRp;

  const _ProdukCard({required this.produk, required this.formatRp});

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'aktif':    return AppColors.green;
      case 'menunggu': return AppColors.amber;
      case 'ditolak':  return AppColors.red;
      default:         return AppColors.gray400;
    }
  }

  Color _statusBg(String s) {
    switch (s.toLowerCase()) {
      case 'aktif':    return AppColors.greenLight;
      case 'menunggu': return AppColors.amberLight;
      case 'ditolak':  return AppColors.redLight;
      default:         return AppColors.gray100;
    }
  }

  @override
  Widget build(BuildContext context) {
    final images   = List<String>.from(produk['foto_urls'] ?? []);
    final imageUrl = images.isNotEmpty ? images.first : null;
    final nama     = produk['nama_produk'] as String? ?? '—';
    final harga    = produk['harga'];
    final stok     = produk['stok'] as int? ?? 0;
    final status   = produk['status'] as String? ?? 'draft';
    final kategori = produk['kategori'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderMed),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6, offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Thumbnail
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: AppColors.gray100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderMed),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl != null
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.image_outlined, color: AppColors.gray200, size: 28,
                    ),
                  )
                : const Icon(Icons.image_outlined, color: AppColors.gray200, size: 28),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
                  ),
                ),
                if (kategori.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    kategori,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10, color: AppColors.gray400,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  formatRp(harga),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Right side: stok + status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Stok: $stok',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, color: stok <= 5 ? AppColors.red : AppColors.gray600,
                  fontWeight: stok <= 5 ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusBg(status),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _statusColor(status).withValues(alpha: 0.35)),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9, fontWeight: FontWeight.w700, color: _statusColor(status),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// PESANAN CARD (real data)
// ════════════════════════════════════════════════════════════
class _PesananCard extends StatelessWidget {
  final Map<String, dynamic> pesanan;
  final String Function(dynamic) formatRp;

  const _PesananCard({required this.pesanan, required this.formatRp});

  Color _statusColor(String s) {
    switch (s) {
      case 'menunggu':  return AppColors.amber;
      case 'dibayar':   return AppColors.blue;
      case 'diproses':  return AppColors.blue;
      case 'dikirim':   return AppColors.green;
      case 'selesai':   return AppColors.green;
      case 'dibatalkan': return AppColors.red;
      default:          return AppColors.gray400;
    }
  }

  Color _statusBg(String s) {
    switch (s) {
      case 'menunggu':  return AppColors.amberLight;
      case 'dibayar':   return AppColors.blueLight;
      case 'diproses':  return AppColors.blueLight;
      case 'dikirim':   return AppColors.greenLight;
      case 'selesai':   return AppColors.greenLight;
      case 'dibatalkan': return AppColors.redLight;
      default:          return AppColors.gray100;
    }
  }

  String _idShort(String id) => '#${id.substring(0, 8).toUpperCase()}';

  String _items(dynamic items) {
    final list = items is List ? items : [];
    if (list.isEmpty) return '—';
    final first = list.first;
    final nama  = first is Map ? (first['nama_produk'] ?? first['nama'] ?? 'Produk') : 'Produk';
    return list.length > 1 ? '$nama +${list.length - 1} lainnya' : '$nama';
  }

  @override
  Widget build(BuildContext context) {
    final id      = pesanan['id'] as String? ?? '';
    final total   = pesanan['grand_total'];
    final status  = pesanan['status'] as String? ?? 'menunggu';
    final items   = pesanan['items'];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderMed),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6, offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.blueLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _idShort(id),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _items(items),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRp(total),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusBg(status),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _statusColor(status).withValues(alpha: 0.35)),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9, fontWeight: FontWeight.w700, color: _statusColor(status),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// EMPTY SECTION
// ════════════════════════════════════════════════════════════
class _EmptySection extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onAction;
  final String? actionLabel;

  const _EmptySection({
    required this.icon,
    required this.message,
    this.onAction,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderMed),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.gray200),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray400),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: AppColors.blue, fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// ACTION CARD
// ════════════════════════════════════════════════════════════
class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title, required this.subtitle,
    required this.icon, required this.color, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderMed),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.01),
              blurRadius: 8, offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: AppColors.blueLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.blueDark, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.gray900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.gray600, fontSize: 9,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════
// COD TOGGLE CARD
// ════════════════════════════════════════════════
class _CodToggleCard extends StatelessWidget {
  final bool? supportCod;   // null = loading
  final bool  updating;
  final void Function(bool) onToggle;

  const _CodToggleCard({
    required this.supportCod,
    required this.updating,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isOn = supportCod ?? false;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOn ? const Color(0xFFD4A017) : AppColors.borderMed,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.01),
            blurRadius: 8, offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: isOn ? const Color(0xFFFFF3CD) : AppColors.gray50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.payments_outlined,
              color: isOn ? const Color(0xFF8B5E00) : AppColors.gray400,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'COD',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold, fontSize: 12,
              color: isOn ? const Color(0xFF8B5E00) : AppColors.gray900,
            ),
          ),
          const SizedBox(height: 6),
          supportCod == null
              ? const SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.gray400,
                  ),
                )
              : updating
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.green,
                      ),
                    )
                  : Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: isOn,
                        onChanged: onToggle,
                        activeThumbColor: AppColors.green,
                        activeTrackColor: AppColors.greenLight,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
          Text(
            isOn ? 'Aktif' : 'Nonaktif',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9,
              color: isOn ? AppColors.green : AppColors.gray600,
            ),
          ),
        ],
      ),
    );
  }
}
