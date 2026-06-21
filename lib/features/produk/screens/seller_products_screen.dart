// lib/features/produk/screens/seller_products_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/product.dart';
import '../controllers/product_controller.dart';
import 'add_product_screen.dart';

class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  final _searchCtrl = TextEditingController();

  String _searchQuery    = '';
  String _selectedStatus = 'Semua';

  static const _statusFilters = ['Semua', 'Aktif', 'Menunggu', 'Draft', 'Ditolak'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ProductController>().fetchSellerProducts(),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => context.read<ProductController>().fetchSellerProducts();

  // ── Format Rupiah ─────────────────────────────────────────
  String _formatRp(double v) {
    final s = v.toStringAsFixed(0);
    final buf = StringBuffer();
    int c = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      c++;
      if (c % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  // ── Navigate to AddProduct and refresh if saved ───────────
  Future<void> _goAddProduct({Product? product}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddProductScreen(product: product)),
    );
    if (result == true) _reload();
  }

  // ── Delete with confirmation ──────────────────────────────
  Future<void> _deleteProduct(Product product) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Hapus Produk',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Hapus "${product.nama}"? Tindakan ini tidak bisa dibatalkan.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final ctrl    = context.read<ProductController>();
    final success = await ctrl.deleteProduct(product.id);
    if (!mounted) return;
    _snack(
      success ? 'Produk berhasil dihapus.' : (ctrl.errorMessage ?? 'Gagal menghapus.'),
      error: !success,
    );
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        msg,
        style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      backgroundColor: error ? AppColors.red : AppColors.blue,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ));
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _buildAppBar(),
      floatingActionButton: _buildFab(),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.gray900,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      title: Text(
        'Kelola Produk',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 15, fontWeight: FontWeight.w700,
        ),
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.borderMed),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, size: 22),
          tooltip: 'Segarkan',
          onPressed: _reload,
        ),
      ],
    );
  }

  // ── FAB ───────────────────────────────────────────────────
  Widget _buildFab() {
    return FloatingActionButton.extended(
      onPressed: () => _goAddProduct(),
      backgroundColor: AppColors.blue,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: Text(
        'Tambah Produk',
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
      ),
    );
  }

  // ── Search + Filter bar ───────────────────────────────────
  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          // Search field
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
            style: GoogleFonts.plusJakartaSans(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Cari nama produk...',
              hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray400),
              prefixIcon: const Icon(Icons.search, color: AppColors.gray400, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.gray50,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borderMed),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.borderMed),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Status chips
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _statusFilters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final s        = _statusFilters[i];
                final selected = _selectedStatus == s;
                return GestureDetector(
                  onTap: () => setState(() => _selectedStatus = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.blue : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.blue : AppColors.borderMed,
                      ),
                    ),
                    child: Text(
                      s,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : AppColors.gray700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Main content area ─────────────────────────────────────
  Widget _buildContent() {
    return Consumer<ProductController>(
      builder: (context, ctrl, _) {
        // Loading state
        if (ctrl.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.blue),
          );
        }

        // Error state
        if (ctrl.status == ProductOpStatus.error) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: AppColors.red),
                  const SizedBox(height: 16),
                  Text(
                    ctrl.errorMessage ?? 'Gagal memuat produk.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, color: AppColors.gray700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Filter products by search + status
        final all = ctrl.products;
        final shown = all.where((p) {
          final matchSearch = p.nama.toLowerCase().contains(_searchQuery);
          final matchStatus = _selectedStatus == 'Semua' ||
              p.status.toLowerCase() == _selectedStatus.toLowerCase();
          return matchSearch && matchStatus;
        }).toList();

        // Empty state
        if (shown.isEmpty) {
          return _buildEmptyState(all.isEmpty);
        }

        // Product list with pull-to-refresh
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          color: AppColors.blue,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: shown.length,
            itemBuilder: (_, i) => _ProductCard(
              product: shown[i],
              priceText: _formatRp(shown[i].harga),
              onEdit:   () => _goAddProduct(product: shown[i]),
              onDelete: () => _deleteProduct(shown[i]),
            ),
          ),
        );
      },
    );
  }

  // ── Empty state ───────────────────────────────────────────
  Widget _buildEmptyState(bool noProducts) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: AppColors.blueLight, borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.inventory_2_outlined, size: 40, color: AppColors.blue),
            ),
            const SizedBox(height: 20),
            Text(
              noProducts ? 'Belum Ada Produk' : 'Tidak Ada Hasil',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              noProducts
                  ? 'Mulai jual kerajinanmu dengan menambahkan produk pertama.'
                  : 'Tidak ada produk yang cocok dengan filter saat ini.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: AppColors.gray600, height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (noProducts) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _goAddProduct(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  'Tambah Produk Pertama',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// PRODUCT CARD
// ════════════════════════════════════════════════════════════
class _ProductCard extends StatelessWidget {
  final Product       product;
  final String        priceText;
  final VoidCallback  onEdit;
  final VoidCallback  onDelete;

  const _ProductCard({
    required this.product,
    required this.priceText,
    required this.onEdit,
    required this.onDelete,
  });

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
    final sc    = _statusColor(product.status);
    final sbg   = _statusBg(product.status);
    final stxt  = product.status.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderMed),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8, offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            _Thumbnail(url: product.gambar.isNotEmpty ? product.gambar.first : null),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + export badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.nama,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14, fontWeight: FontWeight.w700,
                            color: AppColors.gray900,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (product.exportReady) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFC7D2FE)),
                          ),
                          child: Text(
                            'EKSPOR',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 8, fontWeight: FontWeight.w700,
                              color: const Color(0xFF4338CA),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Price
                  Text(
                    priceText,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, fontWeight: FontWeight.w700,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Stok + Berat
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 12, color: AppColors.gray400),
                      const SizedBox(width: 4),
                      Text(
                        'Stok: ${product.stok}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, color: AppColors.gray600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.scale_outlined, size: 12, color: AppColors.gray400),
                      const SizedBox(width: 4),
                      Text(
                        '${product.beratGram ?? 0} g',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, color: AppColors.gray600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: sbg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: sc.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      stxt,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10, fontWeight: FontWeight.w700, color: sc,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Context menu
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit')   onEdit();
                if (v == 'delete') onDelete();
              },
              iconColor: AppColors.gray400,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      const Icon(Icons.edit_outlined, color: AppColors.blue, size: 18),
                      const SizedBox(width: 10),
                      Text('Ubah Detail',
                        style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline, color: AppColors.red, size: 18),
                      const SizedBox(width: 10),
                      Text('Hapus Produk',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13, color: AppColors.red,
                        )),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Thumbnail widget ──────────────────────────────────────
class _Thumbnail extends StatelessWidget {
  final String? url;
  const _Thumbnail({this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80, height: 80,
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderMed),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _Placeholder(),
              )
            : const _Placeholder(),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();
  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(Icons.image_outlined, color: AppColors.gray400, size: 36),
  );
}
