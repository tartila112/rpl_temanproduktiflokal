import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/services/chat_service.dart';
import '../models/review_model.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';
import '../services/review_service.dart';
import '../services/wishlist_service.dart';

// ══════════════════════════════════════════════════════════════════
// PRODUCT DETAIL SCREEN — Shopee-style
// ══════════════════════════════════════════════════════════════════
class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final Future<Map<String, dynamic>> _detailFuture;
  final _wishlistService = WishlistService();
  final _reviewService   = ReviewService();
  final _cartService     = CartService();

  // Gallery
  int _selectedPhoto = 0;
  final _pageCtrl = PageController();

  // State
  int    _quantity       = 1;
  bool   _isWishlisted   = false;
  bool   _descExpanded   = false;
  bool   _addingToCart   = false;
  bool   _chatLoading    = false;

  // Review filters
  int?   _filterRating;
  String _sortReviews = 'terbaru';
  late Future<List<Review>> _reviewsFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture  = ProductService().getProdukById(widget.productId);
    _reviewsFuture = _fetchReviews();
    _loadWishlist();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<List<Review>> _fetchReviews() =>
      _reviewService.getUlasanProduk(
        widget.productId,
        filterRating: _filterRating,
        sortBy: _sortReviews,
      );

  void _applyFilter(int? rating) {
    if (_filterRating == rating) return;
    setState(() {
      _filterRating  = rating;
      _reviewsFuture = _fetchReviews();
    });
  }

  void _applySort(String sort) {
    if (_sortReviews == sort) return;
    setState(() {
      _sortReviews   = sort;
      _reviewsFuture = _fetchReviews();
    });
  }

  Future<void> _loadWishlist() async {
    final v = await _wishlistService.isWishlisted(widget.productId);
    if (mounted) setState(() => _isWishlisted = v);
  }

  Future<void> _toggleWishlist() async {
    await _wishlistService.toggleWishlist(widget.productId);
    await _loadWishlist();
    if (!mounted) return;
    _snack(_isWishlisted ? '❤️ Ditambahkan ke Wishlist' : 'Dihapus dari Wishlist');
  }

  Future<void> _addToCart(Map<String, dynamic> product) async {
    if ((product['status'] as String? ?? '') != 'aktif') {
      _snack('Produk belum tersedia untuk ditambahkan ke keranjang.');
      return;
    }
    setState(() => _addingToCart = true);
    try {
      await _cartService.addToCart(widget.productId, _quantity);
      if (!mounted) return;
      _snack('$_quantity produk ditambahkan ke keranjang 🛒');
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  Future<void> _openChat(String sellerUserId, String sellerName, String? sellerFoto) async {
    final currentUid = Supabase.instance.client.auth.currentUser?.id;
    if (currentUid == null || currentUid == sellerUserId) return;

    setState(() => _chatLoading = true);
    try {
      final roomId = await ChatService.getOrCreateRoom(
        sellerUserId,
        produkId: widget.productId,
      );
      if (!mounted) return;
      Navigator.of(context).pushNamed(
        AppRoutes.chatRoom,
        arguments: {
          'room_id':     roomId,
          'other_name':  sellerName,
          'other_foto':  sellerFoto,
          'produk_nama': null, // loaded from room
          'produk_foto': null,
        },
      );
    } catch (e) {
      if (mounted) _snack('Gagal membuka chat: $e', isError: true);
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  Future<void> _buyNow(Map<String, dynamic> product) async {
    if ((product['status'] as String? ?? '') != 'aktif') {
      _snack('Produk belum tersedia.');
      return;
    }
    setState(() => _addingToCart = true);
    try {
      await _cartService.addToCart(widget.productId, _quantity);
      if (!mounted) return;
      Navigator.of(context).pushNamed(AppRoutes.checkout);
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal: $e', isError: true);
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  void _shareProduct(String name) {
    final text = 'Lihat produk "$name" di Teman Produktif Lokal!';
    Clipboard.setData(ClipboardData(text: text));
    _snack('Link produk disalin ke clipboard 📋');
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.plusJakartaSans(fontSize: 13)),
      backgroundColor: isError ? AppColors.red : AppColors.gray900,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      duration: const Duration(seconds: 2),
    ));
  }

  // ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _detailFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return _buildShimmer();
          }
          if (snap.hasError) {
            return Scaffold(
              appBar: AppBar(
                title: Text('Detail Produk',
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700, color: Colors.white)),
                backgroundColor: AppColors.green,
                foregroundColor: Colors.white,
              ),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: AppColors.gray400),
                    const SizedBox(height: 16),
                    Text('Gagal memuat produk',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray700)),
                    const SizedBox(height: 8),
                    Text('${snap.error}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return _buildProductPage(snap.data!);
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // MAIN PAGE
  // ─────────────────────────────────────────────────
  Widget _buildProductPage(Map<String, dynamic> p) {
    final photos     = List<String>.from(p['foto_urls'] ?? []);
    final name       = p['nama_produk'] as String? ?? 'Produk';
    final price      = (p['harga'] as num?)?.toDouble() ?? 0;
    final stock      = (p['stok'] as int?) ?? 0;
    final desc       = p['deskripsi'] as String? ?? '';
    final kategori   = p['kategori'] as String? ?? '';
    final beratGram  = (p['berat_gram'] as int?) ?? 0;
    final ratingAvg  = (p['rating_avg'] as num?)?.toDouble() ?? 0.0;
    final jmlUlasan  = (p['jumlah_ulasan'] as num?)?.toInt() ?? 0;
    final terjual    = (p['terjual_count'] as num?)?.toInt() ?? 0;
    final isAktif    = (p['status'] as String?) == 'aktif';
    final exportReady = p['export_ready'] as bool? ?? false;

    final pemilik    = p['pemilik_usaha'] as Map<String, dynamic>? ?? {};
    final shopName   = pemilik['nama_usaha'] as String? ?? 'Pengrajin Lokal';
    final kecamatan  = pemilik['kecamatan'] as String? ?? '';
    final kabupaten  = pemilik['kabupaten'] as String? ?? '';
    final provinsi   = pemilik['provinsi'] as String? ?? '';
    final ratingToko = (pemilik['rating_toko'] as num?)?.toDouble() ?? 0.0;
    final totalUlasanToko = (pemilik['total_ulasan'] as num?)?.toInt() ?? 0;
    final supportCod = pemilik['support_cod'] as bool? ?? false;
    final sellerUserId    = pemilik['user_id'] as String? ?? '';
    final sellerUser      = pemilik['users'] as Map<String, dynamic>? ?? {};
    final sellerAvatarUrl = sellerUser['foto_url'] as String?;
    final currentUid      = Supabase.instance.client.auth.currentUser?.id ?? '';
    final isSeller        = currentUid == sellerUserId;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: _buildAppBar(name, p),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Gallery ──────────────────────────
            _buildGallery(photos, name),

            // ── Harga & Info utama ────────────────
            _buildPriceCard(
              name: name,
              price: price,
              stock: stock,
              kategori: kategori,
              ratingAvg: ratingAvg,
              jmlUlasan: jmlUlasan,
              terjual: terjual,
              isAktif: isAktif,
              exportReady: exportReady,
              supportCod: supportCod,
            ),

            const SizedBox(height: 8),

            // ── Pengiriman & COD ──────────────────
            _buildShippingCard(kecamatan, kabupaten, provinsi, supportCod),

            const SizedBox(height: 8),

            // ── Jumlah ────────────────────────────
            _buildQtyCard(stock),

            const SizedBox(height: 8),

            // ── Info Toko ─────────────────────────
            _buildStoreCard(
              shopName: shopName,
              kecamatan: kecamatan,
              kabupaten: kabupaten,
              ratingToko: ratingToko,
              totalUlasanToko: totalUlasanToko,
              avatarUrl: sellerAvatarUrl,
              supportCod: supportCod,
              sellerUserId: sellerUserId,
              isSeller: isSeller,
            ),

            const SizedBox(height: 8),

            // ── Deskripsi ─────────────────────────
            _buildDescCard(desc),

            const SizedBox(height: 8),

            // ── Spesifikasi ───────────────────────
            _buildSpecCard(
              kategori: kategori,
              beratGram: beratGram,
              stok: stock,
              isAktif: isAktif,
              exportReady: exportReady,
            ),

            const SizedBox(height: 8),

            // ── Ulasan & Rating ───────────────────
            _buildReviewSection(jmlUlasan, ratingAvg),

            const SizedBox(height: 96), // space for bottom bar
          ],
        ),
      ),

      // ── Sticky bottom action bar ──────────────
      bottomNavigationBar: _buildBottomBar(p, stock),
    );
  }

  // ─────────────────────────────────────────────────
  // APP BAR
  // ─────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(String name, Map<String, dynamic> p) {
    return AppBar(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: Colors.white,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isWishlisted ? Icons.favorite : Icons.favorite_border,
            color: _isWishlisted ? const Color(0xFFFF6B6B) : Colors.white,
          ),
          onPressed: _toggleWishlist,
          tooltip: 'Wishlist',
        ),
        IconButton(
          icon: const Icon(Icons.share_outlined, color: Colors.white),
          onPressed: () => _shareProduct(name),
          tooltip: 'Bagikan',
        ),
        IconButton(
          icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white),
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.cart),
          tooltip: 'Keranjang',
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────
  // GALLERY — PageView + thumbnails + zoom on tap
  // ─────────────────────────────────────────────────
  Widget _buildGallery(List<String> photos, String productName) {
    if (photos.isEmpty) {
      return Container(
        height: 300,
        color: AppColors.greenLight,
        child: const Center(
          child: Icon(Icons.image_not_supported_rounded, size: 72, color: AppColors.green),
        ),
      );
    }

    return Column(
      children: [
        // Main PageView
        SizedBox(
          height: 320,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageCtrl,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _selectedPhoto = i),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => _showZoomDialog(photos, i, productName),
                  child: Image.network(
                    photos[i],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.gray100,
                      child: const Center(
                        child: Icon(Icons.image_outlined, size: 60, color: AppColors.gray200),
                      ),
                    ),
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: AppColors.gray50,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: progress.expectedTotalBytes != null
                                ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                                : null,
                            color: AppColors.green,
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Zoom hint
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.zoom_in, color: Colors.white, size: 13),
                      const SizedBox(width: 3),
                      Text('Tap untuk zoom', style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 10)),
                    ],
                  ),
                ),
              ),
              // Dot indicators
              if (photos.length > 1)
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(photos.length, (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: _selectedPhoto == i ? 16 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: _selectedPhoto == i ? AppColors.green : Colors.white70,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )),
                  ),
                ),
            ],
          ),
        ),

        // Thumbnails row
        if (photos.length > 1)
          Container(
            height: 68,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () {
                  setState(() => _selectedPhoto = i);
                  _pageCtrl.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _selectedPhoto == i ? AppColors.green : AppColors.border,
                      width: _selectedPhoto == i ? 2.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(photos[i], fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showZoomDialog(List<String> photos, int initialIndex, String productName) {
    int idx = initialIndex;
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => Scaffold(
          backgroundColor: Colors.black87,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            title: Text(
              '${idx + 1} / ${photos.length}',
              style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 13),
            ),
          ),
          body: PageView.builder(
            controller: PageController(initialPage: initialIndex),
            itemCount: photos.length,
            onPageChanged: (i) => setSt(() => idx = i),
            itemBuilder: (_, i) => Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5.0,
                child: Image.network(
                  photos[i],
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54, size: 64),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // PRICE CARD
  // ─────────────────────────────────────────────────
  Widget _buildPriceCard({
    required String name,
    required double price,
    required int stock,
    required String kategori,
    required double ratingAvg,
    required int jmlUlasan,
    required int terjual,
    required bool isAktif,
    required bool exportReady,
    required bool supportCod,
  }) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badges row
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (kategori.isNotEmpty) _Badge(label: kategori, color: AppColors.green, bg: AppColors.greenLight),
              if (exportReady) _Badge(label: '🌍 Export Ready', color: AppColors.blue, bg: AppColors.blueLight),
              if (supportCod)  _Badge(label: '💵 Bisa COD',    color: const Color(0xFF8B5E00), bg: const Color(0xFFFFF3CD)),
              if (!isAktif)    _Badge(label: 'Tidak Aktif',    color: AppColors.red, bg: AppColors.redLight),
            ],
          ),
          const SizedBox(height: 8),

          // Nama produk
          Text(
            name,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.gray900, height: 1.3,
            ),
          ),
          const SizedBox(height: 10),

          // Harga
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                _formatRp(price),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.green,
                ),
              ),
              const Spacer(),
              _StockBadge(stock: stock),
            ],
          ),
          const SizedBox(height: 10),

          // Rating + terjual
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (jmlUlasan > 0) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...List.generate(5, (i) => Icon(
                      i < ratingAvg.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i < ratingAvg.round() ? const Color(0xFFFFB800) : AppColors.gray200,
                      size: 15,
                    )),
                    const SizedBox(width: 4),
                    Text(
                      ratingAvg.toStringAsFixed(1),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '($jmlUlasan ulasan)',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600),
                    ),
                  ],
                ),
              ] else
                Text('Belum ada ulasan', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray400)),
              if (terjual > 0)
                Text('• $terjual terjual',
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray400)),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // SHIPPING CARD
  // ─────────────────────────────────────────────────
  Widget _buildShippingCard(String kecamatan, String kabupaten, String provinsi, bool supportCod) {
    final lokasi = [kecamatan, kabupaten, provinsi].where((s) => s.isNotEmpty).join(', ');
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengiriman',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 10),
          _ShippingRow(
            icon: Icons.location_on_outlined,
            label: 'Dikirim dari',
            value: lokasi.isEmpty ? 'Wajo, Sulawesi Selatan' : lokasi,
          ),
          const SizedBox(height: 8),
          _ShippingRow(
            icon: Icons.local_shipping_outlined,
            label: 'Layanan',
            value: 'JNE, J&T, SiCepat, dan layanan ekspedisi lainnya',
          ),
          const SizedBox(height: 8),
          _ShippingRow(
            icon: Icons.access_time_outlined,
            label: 'Estimasi',
            value: '2–5 hari kerja (tergantung lokasi)',
          ),
          if (supportCod) ...[
            const SizedBox(height: 8),
            _ShippingRow(
              icon: Icons.payments_outlined,
              label: 'COD',
              value: 'Tersedia — bayar di tempat saat barang tiba',
              valueColor: const Color(0xFF8B5E00),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // QTY CARD
  // ─────────────────────────────────────────────────
  Widget _buildQtyCard(int stock) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text('Jumlah', style: GoogleFonts.plusJakartaSans(
            fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
          )),
          const Spacer(),
          _QuantityPicker(
            value: _quantity,
            maxValue: stock,
            onChanged: (v) => setState(() => _quantity = v),
          ),
          const SizedBox(width: 12),
          Text(
            'Stok: $stock',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // STORE CARD
  // ─────────────────────────────────────────────────
  Widget _buildStoreCard({
    required String shopName,
    required String kecamatan,
    required String kabupaten,
    required double ratingToko,
    required int totalUlasanToko,
    required String? avatarUrl,
    required bool supportCod,
    required String sellerUserId,
    required bool isSeller,
  }) {
    final lokasi = [kecamatan, kabupaten].where((s) => s.isNotEmpty).join(', ');

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.green, width: 1.5),
            ),
            child: avatarUrl != null
                ? ClipOval(child: Image.network(avatarUrl, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _avatarPlaceholder(shopName)))
                : _avatarPlaceholder(shopName),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        shopName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.verified_rounded, size: 14, color: AppColors.blue),
                    if (supportCod) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3CD),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text('COD', style: GoogleFonts.plusJakartaSans(
                          fontSize: 9, fontWeight: FontWeight.w700, color: const Color(0xFF8B5E00),
                        )),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                if (lokasi.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 11, color: AppColors.gray400),
                      const SizedBox(width: 2),
                      Text(lokasi, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600)),
                    ],
                  ),
                if (ratingToko > 0) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 12, color: Color(0xFFFFB800)),
                      const SizedBox(width: 3),
                      Text(
                        '${ratingToko.toStringAsFixed(1)} ($totalUlasanToko ulasan toko)',
                        style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 8),
          if (!isSeller)
            _chatLoading
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green),
                  )
                : ElevatedButton.icon(
                    onPressed: () => _openChat(sellerUserId, shopName, avatarUrl),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 13),
                    label: Text('Chat', style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, fontWeight: FontWeight.w700,
                    )),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      elevation: 0,
                    ),
                  ),
        ],
      ),
    );
  }

  Widget _avatarPlaceholder(String name) {
    final letter = name.isNotEmpty ? name[0].toUpperCase() : 'T';
    return Center(
      child: Text(letter, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
    );
  }

  // ─────────────────────────────────────────────────
  // DESKRIPSI CARD (expandable)
  // ─────────────────────────────────────────────────
  Widget _buildDescCard(String desc) {
    if (desc.isEmpty) return const SizedBox.shrink();
    final maxLines = _descExpanded ? 9999 : 4;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Deskripsi Produk', style: GoogleFonts.plusJakartaSans(
            fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
          )),
          const SizedBox(height: 8),
          Text(
            desc,
            maxLines: maxLines,
            overflow: _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray700, height: 1.6),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(() => _descExpanded = !_descExpanded),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _descExpanded ? 'Tampilkan lebih sedikit' : 'Selengkapnya',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w600),
                ),
                Icon(_descExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 16, color: AppColors.green),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // SPECS CARD
  // ─────────────────────────────────────────────────
  Widget _buildSpecCard({
    required String kategori,
    required int beratGram,
    required int stok,
    required bool isAktif,
    required bool exportReady,
  }) {
    final rows = <(String, String)>[
      if (kategori.isNotEmpty)  ('Kategori',       kategori),
      if (beratGram > 0)        ('Berat',           beratGram >= 1000 ? '${(beratGram / 1000).toStringAsFixed(1)} kg' : '$beratGram gr'),
      ('Stok',          '$stok unit'),
      ('Status',        isAktif ? 'Tersedia' : 'Tidak Tersedia'),
      ('Export Ready',  exportReady ? 'Ya' : 'Tidak'),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spesifikasi Produk', style: GoogleFonts.plusJakartaSans(
            fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
          )),
          const SizedBox(height: 10),
          ...rows.map((r) => _SpecRow(label: r.$1, value: r.$2)).toList(),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // REVIEWS SECTION
  // ─────────────────────────────────────────────────
  Widget _buildReviewSection(int jmlUlasan, double ratingAvg) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text('Ulasan Pembeli', style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
              )),
              const Spacer(),
              Text('$jmlUlasan ulasan', style: GoogleFonts.plusJakartaSans(
                fontSize: 11, color: AppColors.gray600,
              )),
            ],
          ),
          const SizedBox(height: 12),

          // Rating summary
          if (jmlUlasan > 0) ...[
            FutureBuilder<List<Review>>(
              future: _reviewsFuture,
              builder: (_, snap) {
                final reviews = snap.data ?? [];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Big number
                    Column(
                      children: [
                        Text(
                          ratingAvg.toStringAsFixed(1),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.gray900, height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(5, (i) => Icon(
                            i < ratingAvg.round() ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: i < ratingAvg.round() ? const Color(0xFFFFB800) : AppColors.gray200,
                            size: 14,
                          )),
                        ),
                        const SizedBox(height: 4),
                        Text('dari 5', style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, color: AppColors.gray400,
                        )),
                      ],
                    ),
                    const SizedBox(width: 16),
                    // Distribution bars
                    Expanded(child: _buildRatingBars(reviews, jmlUlasan)),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
          ],

          // Filter chips
          _buildReviewFilters(jmlUlasan),
          const SizedBox(height: 12),

          // Sort row
          Row(
            children: [
              Text('Urutkan:', style: GoogleFonts.plusJakartaSans(
                fontSize: 12, color: AppColors.gray600,
              )),
              const SizedBox(width: 8),
              _SortChip(label: 'Terbaru',  value: 'terbaru', selected: _sortReviews, onTap: _applySort),
              const SizedBox(width: 6),
              _SortChip(label: 'Terbaik',  value: 'terbaik', selected: _sortReviews, onTap: _applySort),
            ],
          ),
          const SizedBox(height: 12),

          // Review list
          FutureBuilder<List<Review>>(
            future: _reviewsFuture,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(color: AppColors.green),
                  ),
                );
              }
              final reviews = snap.data ?? [];
              if (reviews.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.gray50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.rate_review_outlined, size: 36, color: AppColors.gray200),
                        const SizedBox(height: 8),
                        Text(
                          _filterRating != null
                              ? 'Tidak ada ulasan bintang $_filterRating'
                              : 'Belum ada ulasan untuk produk ini',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray400),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: reviews.map((r) => _ReviewCard(review: r)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewFilters(int jmlUlasan) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(label: 'Semua', selected: _filterRating == null, onTap: () => _applyFilter(null)),
          const SizedBox(width: 6),
          ...List.generate(5, (i) {
            final star = 5 - i;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _FilterChip(
                label: '★ $star',
                selected: _filterRating == star,
                onTap: () => _applyFilter(star),
                color: const Color(0xFFFFB800),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRatingBars(List<Review> reviews, int total) {
    final dist = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final r in reviews) {
      dist[r.rating] = (dist[r.rating] ?? 0) + 1;
    }

    return Column(
      children: [5, 4, 3, 2, 1].map((star) {
        final count = dist[star] ?? 0;
        final pct   = total > 0 ? count / total : 0.0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, size: 11, color: Color(0xFFFFB800)),
              const SizedBox(width: 3),
              Text('$star', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.gray600)),
              const SizedBox(width: 5),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: AppColors.gray100,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFB800)),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              SizedBox(
                width: 20,
                child: Text('$count',
                    style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.gray400),
                    textAlign: TextAlign.right),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────
  // BOTTOM ACTION BAR
  // ─────────────────────────────────────────────────
  Widget _buildBottomBar(Map<String, dynamic> product, int stock) {
    final isAktif = (product['status'] as String?) == 'aktif';
    final canBuy  = isAktif && stock > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      child: Row(
        children: [
          // Wishlist button
          GestureDetector(
            onTap: _toggleWishlist,
            child: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _isWishlisted ? AppColors.redLight : AppColors.gray50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _isWishlisted ? const Color(0xFFFF6B6B) : AppColors.border,
                ),
              ),
              child: Icon(
                _isWishlisted ? Icons.favorite : Icons.favorite_border,
                color: _isWishlisted ? const Color(0xFFFF6B6B) : AppColors.gray600,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Add to cart
          Expanded(
            flex: 4,
            child: SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: (canBuy && !_addingToCart) ? () => _addToCart(product) : null,
                icon: _addingToCart
                    ? const SizedBox(width: 14, height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green))
                    : const Icon(Icons.shopping_cart_outlined, size: 16),
                label: Text('+ Keranjang',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.green,
                  side: const BorderSide(color: AppColors.green, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Buy now
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: (canBuy && !_addingToCart) ? () => _buyNow(product) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  elevation: 0,
                ),
                child: Text(
                  stock <= 0 ? 'Stok Habis' : 'Beli Sekarang',
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // SHIMMER LOADING
  // ─────────────────────────────────────────────────
  Widget _buildShimmer() {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.green,
        title: const _ShimmerBox(width: 160, height: 14),
        foregroundColor: Colors.white,
      ),
      body: Shimmer.fromColors(
        baseColor: AppColors.gray100,
        highlightColor: AppColors.gray50,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gallery placeholder
              Container(height: 300, color: Colors.white),
              const SizedBox(height: 8),
              // Price card
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ShimmerBox(width: 80, height: 20),
                    const SizedBox(height: 10),
                    const _ShimmerBox(width: 220, height: 16),
                    const SizedBox(height: 8),
                    const _ShimmerBox(width: 140, height: 28),
                    const SizedBox(height: 8),
                    Row(children: const [_ShimmerBox(width: 100, height: 14), SizedBox(width: 12), _ShimmerBox(width: 80, height: 14)]),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(3, (_) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: const [
                      _ShimmerBox(width: 80, height: 12), SizedBox(width: 12),
                      _ShimmerBox(width: 140, height: 12),
                    ]),
                  )),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatRp(double v) =>
      'Rp ${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
}

// ══════════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ══════════════════════════════════════════════════════════════════

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  const _Badge({required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _StockBadge extends StatelessWidget {
  final int stock;
  const _StockBadge({required this.stock});

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = stock > 10
        ? ('Stok: $stock', AppColors.greenDark, AppColors.greenLight)
        : stock > 0
            ? ('Stok: $stock', const Color(0xFF7C5A00), const Color(0xFFFFF3CD))
            : ('Habis', AppColors.red, AppColors.redLight);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _ShippingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _ShippingRow({required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.gray400),
        const SizedBox(width: 8),
        SizedBox(
          width: 80,
          child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600)),
        ),
        Expanded(
          child: Text(value,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: valueColor ?? AppColors.gray900, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;
  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600)),
          ),
          const Text(':', style: TextStyle(color: AppColors.gray400, fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(child: Text(value,
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray900))),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  const _FilterChip({required this.label, required this.selected, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.green;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.1) : AppColors.gray50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? accent : AppColors.border),
        ),
        child: Text(label,
            style: GoogleFonts.plusJakartaSans(
                fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? accent : AppColors.gray700)),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final void Function(String) onTap;
  const _SortChip({required this.label, required this.value, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.green : AppColors.gray50,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSelected ? AppColors.green : AppColors.border),
        ),
        child: Text(label, style: GoogleFonts.plusJakartaSans(
            fontSize: 11, fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.gray700)),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final formattedDate = _formatDate(review.tglUlasan);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reviewer header
          Row(
            children: [
              // Avatar
              Container(
                width: 32, height: 32,
                decoration: const BoxDecoration(color: AppColors.greenLight, shape: BoxShape.circle),
                child: review.fotoUser != null
                    ? ClipOval(child: Image.network(review.fotoUser!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _initials(review.namaUserSensor)))
                    : _initials(review.namaUserSensor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.namaUserSensor,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.gray900)),
                    Text(formattedDate,
                        style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.gray400)),
                  ],
                ),
              ),
              // Rating badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _ratingBg(review.rating),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 11, color: Color(0xFFFFB800)),
                    const SizedBox(width: 2),
                    Text('${review.rating}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: _ratingColor(review.rating))),
                  ],
                ),
              ),
            ],
          ),

          // Stars
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (i) => Icon(
              i < review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: i < review.rating ? const Color(0xFFFFB800) : AppColors.gray200,
              size: 14,
            )),
          ),

          // Comment
          if (review.komentar != null && review.komentar!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.komentar!,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray700, height: 1.5)),
          ],

          // Photos
          if (review.fotoUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.fotoUrls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => _showPhoto(context, review.fotoUrls[i]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(review.fotoUrls[i], width: 72, height: 72, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox()),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _initials(String name) {
    final letter = name.isNotEmpty ? name[0].toUpperCase() : 'P';
    return Center(child: Text(letter, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.green)));
  }

  Color _ratingBg(int r)    => r >= 4 ? AppColors.greenLight : r == 3 ? const Color(0xFFFFF3CD) : AppColors.redLight;
  Color _ratingColor(int r) => r >= 4 ? AppColors.greenDark  : r == 3 ? const Color(0xFF7C5A00) : AppColors.red;

  void _showPhoto(BuildContext context, String url) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black87,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
        body: Center(
          child: InteractiveViewer(
            maxScale: 5.0,
            child: Image.network(url, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white54, size: 64)),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const bulan = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${bulan[dt.month]} ${dt.year}';
  }
}

class _QuantityPicker extends StatelessWidget {
  final int value;
  final int maxValue;
  final ValueChanged<int> onChanged;
  const _QuantityPicker({required this.value, required this.maxValue, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _QtyBtn(
          icon: Icons.remove,
          onTap: value > 1 ? () => onChanged(value - 1) : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('$value',
              style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.gray900)),
        ),
        _QtyBtn(
          icon: Icons.add,
          onTap: value < maxValue ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: enabled ? AppColors.greenLight : AppColors.gray100,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: enabled ? AppColors.green : AppColors.border),
        ),
        child: Icon(icon, size: 16, color: enabled ? AppColors.green : AppColors.gray400),
      ),
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  const _ShimmerBox({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width, height: height,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
    );
  }
}
