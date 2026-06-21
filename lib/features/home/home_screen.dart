import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../produk/services/product_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _productService = ProductService();
  late TabController _tabController;

  String _searchQuery = '';
  String? _selectedCategory;
  String _sortBy = 'terbaru';
  int _homeLimit = 20;

  late Future<List<Map<String, dynamic>>> _productsFuture;
  late Future<List<Map<String, dynamic>>> _categoryFuture;
  late Future<List<Map<String, dynamic>>> _flashSaleFuture;
  late Future<List<Map<String, dynamic>>> _b2bFuture;

  static const _allCategories = [
    'Semua',
    'Tas & Dompet',
    'Anyaman Rotan',
    'Tenun Tradisional',
    'Kerajinan Purun',
    'Kerajinan Bambu',
    'Dekorasi Rumah',
    'Aksesoris Fashion',
    'Sepatu & Sandal',
    'Pakaian',
    'Lainnya',
  ];

  static const _sortOptions = [
    ('terbaru', 'Terbaru'),
    ('terlaris', 'Terlaris'),
    ('termurah', 'Termurah'),
    ('termahal', 'Termahal'),
  ];

  final _homeCategories = const [
    ('Tas & Dompet',    Icons.shopping_bag_outlined),
    ('Anyaman Rotan',   Icons.workspaces_outline),
    ('Tenun Tradisional', Icons.grid_on_outlined),
    ('Kerajinan Purun', Icons.eco_outlined),
    ('Dekorasi Rumah',  Icons.home_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _loadAll();
  }

  void _loadAll() {
    _productsFuture  = _fetch(limit: _homeLimit);
    _categoryFuture  = _fetch(kategori: _selectedCategory);
    _flashSaleFuture = _fetch(exportReady: true);
    _b2bFuture       = _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetch({
    String? kategori,
    bool? exportReady,
    int limit = 20,
  }) =>
      _productService.getProdukAktif(
        search:      _searchQuery.isEmpty ? null : _searchQuery,
        kategori:    kategori,
        exportReady: exportReady,
        limit:       limit,
        sortBy:      _sortBy,
      );

  void _onSearch() {
    _searchQuery = _searchController.text.trim();
    final idx = _tabController.index;
    setState(() {
      if (idx == 1) {
        _categoryFuture = _fetch(kategori: _selectedCategory);
      } else if (idx == 2) {
        _flashSaleFuture = _fetch(exportReady: true);
      } else if (idx == 3) {
        _b2bFuture = _fetch();
      } else {
        _homeLimit = 20;
        _productsFuture = _fetch(limit: _homeLimit);
      }
    });
  }

  void _changeSort(String sort) {
    if (_sortBy == sort) return;
    setState(() {
      _sortBy = sort;
      _homeLimit = 20;
      _loadAll();
    });
  }

  // ─────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildHomeTab(),
                  _buildCategoryTab(),
                  _buildFlashSaleTab(),
                  _buildB2BTab(),
                  _buildAboutTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── TOP BAR ──────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        children: [
          Text(
            'TPL',
            style: GoogleFonts.syne(
              color: AppColors.green,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.gray50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.gray900, fontSize: 12,
                      ),
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _onSearch(),
                      decoration: InputDecoration(
                        hintText: 'Cari produk kerajinan lokal...',
                        hintStyle: GoogleFonts.plusJakartaSans(
                          color: AppColors.gray400, fontSize: 12,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _onSearch,
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: const BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(5),
                          bottomRight: Radius.circular(5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Cari',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          _TopBarIcon(
            icon: Icons.shopping_cart_outlined,
            label: 'Keranjang',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.cart),
          ),
          _TopBarIcon(
            icon: Icons.receipt_long_outlined,
            label: 'Pesanan',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.orderHistory),
          ),
          _TopBarIcon(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Pesan',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.chatInbox),
          ),
          _TopBarIcon(
            icon: Icons.favorite_border,
            label: 'Wishlist',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.wishlist),
          ),
          _TopBarIcon(
            icon: Icons.person_outline,
            label: 'Akun',
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.buyerProfileEdit),
          ),
        ],
      ),
    );
  }

  // ── TAB BAR ───────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: AppColors.white,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: AppColors.green,
        unselectedLabelColor: AppColors.gray400,
        indicatorColor: AppColors.green,
        indicatorWeight: 2,
        dividerColor: AppColors.border,
        labelStyle: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 11),
        tabs: const [
          Tab(text: 'Beranda'),
          Tab(text: 'Kategori'),
          Tab(text: 'Flash Sale'),
          Tab(text: 'B2B'),
          Tab(text: 'Tentang'),
        ],
        onTap: (i) => setState(() {
          if (i == 0) _productsFuture  = _fetch(limit: _homeLimit);
          if (i == 1) _categoryFuture  = _fetch(kategori: _selectedCategory);
          if (i == 2) _flashSaleFuture = _fetch(exportReady: true);
          if (i == 3) _b2bFuture       = _fetch();
        }),
      ),
    );
  }

  // ── SORT BAR ──────────────────────────────────────
  Widget _buildSortBar() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        height: 28,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: _sortOptions.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final (key, label) = _sortOptions[i];
            final selected = _sortBy == key;
            return GestureDetector(
              onTap: () => _changeSort(key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.green : Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: selected ? AppColors.green : AppColors.border,
                  ),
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
          },
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // HOME TAB
  // ─────────────────────────────────────────────────
  Widget _buildHomeTab() {
    final isDesktop = MediaQuery.of(context).size.width > 800;
    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _homeLimit = 20;
          _productsFuture = _fetch(limit: _homeLimit);
        });
      },
      color: AppColors.green,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroBanner(isDesktop),
            _buildOrderQuickAccess(),
            _buildCategoryRow(),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _buildFeaturedSection(isDesktop),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _buildStorytellingCard(),
            ),
            const SizedBox(height: 14),
            // Sort + header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Text(
                    'Semua Produk',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.gray900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            _buildSortBar(),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              child: _buildAllProductsGrid(isDesktop),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner(bool isDesktop) {
    return Container(
      height: isDesktop ? 180 : 130,
      width: double.infinity,
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.greenLight,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HatchPainter(color: AppColors.green)),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Kerajinan Lokal Berkelas Dunia',
                  style: GoogleFonts.syne(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.greenDark,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Terverifikasi Pemerintah · Langsung dari Pengrajin',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10, color: AppColors.greenMid,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Jelajahi Produk',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── PESANAN SAYA — Quick access panel ────────────
  Widget _buildOrderQuickAccess() {
    final items = [
      (Icons.hourglass_top_rounded,   'Menunggu\nPembayaran', const Color(0xFFF59E0B), const Color(0xFFFEF3C7)),
      (Icons.inventory_2_outlined,    'Sedang\nDiproses',     AppColors.blue,           AppColors.blueLight),
      (Icons.local_shipping_outlined, 'Sedang\nDikirim',      const Color(0xFF2196F3),  const Color(0xFFE3F2FD)),
      (Icons.check_circle_outline,    'Selesai',              AppColors.green,          AppColors.greenLight),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header row
          InkWell(
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.orderHistory),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_outlined, size: 16, color: AppColors.green),
                  const SizedBox(width: 6),
                  Text(
                    'Pesanan Saya',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Lihat Semua',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, color: AppColors.green,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 14, color: AppColors.green),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          // Status icons row
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: items.map((item) {
                final (icon, label, color, bg) = item;
                return GestureDetector(
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.orderHistory),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, size: 22, color: color),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5, color: AppColors.gray700,
                          height: 1.3,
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

  Widget _buildCategoryRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: _homeCategories.map((cat) {
          return GestureDetector(
            onTap: () => setState(() {
              _selectedCategory = cat.$1;
              _categoryFuture = _fetch(kategori: cat.$1);
              _tabController.animateTo(1);
            }),
            child: Column(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.gray100,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(cat.$2, color: AppColors.gray400, size: 18),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 54,
                  child: Text(
                    cat.$1,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9, color: AppColors.gray400, height: 1.3,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFeaturedSection(bool isDesktop) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Produk Unggulan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
                ),
              ),
              const SizedBox(width: 6),
              const _WfBadge(label: 'Export Ready', bg: AppColors.greenLight, fg: AppColors.greenDark),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _tabController.animateTo(2)),
                child: Text(
                  'Lihat Semua →',
                  style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppColors.green),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _productsFuture,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return _buildShimmerGrid(
                  isDesktop ? 4 : (MediaQuery.of(context).size.width > 600 ? 4 : 2),
                  height: 200, count: isDesktop ? 4 : 2,
                );
              }
              final products = snap.data ?? [];
              if (products.isEmpty) {
                return _buildEmptyState('Belum ada produk unggulan');
              }
              final cols = isDesktop ? 4 : (MediaQuery.of(context).size.width > 600 ? 4 : 2);
              final showCount = products.length > cols ? cols : products.length;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  childAspectRatio: 0.62,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: showCount,
                itemBuilder: (_, i) => _buildProductCard(products[i]),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStorytellingCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Storytelling Corner · Traceability',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.blueDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tas Eceng Gondok ini dibuat dari eceng gondok segar yang dipanen dari '
            'Danau Tempe, Kab. Wajo. Dirajut tangan oleh pengrajin lokal selama 3 hari '
            'menggunakan teknik tradisional turun-temurun. Setiap produk melewati kurasi '
            'tim pemerintah sebelum dipasarkan.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11, color: AppColors.blueDark, height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllProductsGrid(bool isDesktop) {
    final cols = isDesktop ? 5 : (MediaQuery.of(context).size.width > 600 ? 4 : 2);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _productsFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _buildShimmerGrid(cols, count: 8);
        }
        if (snap.hasError) {
          return _buildErrorState(() => setState(() {
            _productsFuture = _fetch(limit: _homeLimit);
          }));
        }
        final products = snap.data ?? [];
        if (products.isEmpty) {
          return _buildEmptyState(
            _searchQuery.isNotEmpty
                ? 'Produk "$_searchQuery" tidak ditemukan.'
                : 'Belum ada produk tersedia.',
          );
        }
        return Column(
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                childAspectRatio: 0.62,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: products.length,
              itemBuilder: (_, i) => _buildProductCard(products[i]),
            ),
            if (products.length >= _homeLimit)
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 4),
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _homeLimit += 20;
                    _productsFuture = _fetch(limit: _homeLimit);
                  }),
                  icon: const Icon(Icons.expand_more_rounded, size: 16),
                  label: Text(
                    'Muat Lebih Banyak',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.green,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.green,
                    side: const BorderSide(color: AppColors.green),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ─────────────────────────────────────────────────
  // SHOPEE-STYLE PRODUCT CARD
  // ─────────────────────────────────────────────────
  Widget _buildProductCard(Map<String, dynamic> item) {
    final images      = List<String>.from(item['foto_urls'] ?? []);
    final imageUrl    = images.isNotEmpty ? images.first : null;
    final price       = (item['harga'] as num?)?.toDouble() ?? 0;
    final name        = item['nama_produk'] as String? ?? 'Produk';
    final stok        = (item['stok'] as num?)?.toInt() ?? 0;
    final isExport    = item['export_ready'] as bool? ?? false;
    final id          = item['id'] as String;
    final avgRating   = (item['rating_avg'] as num?)?.toDouble() ?? 0.0;
    final reviewCount = (item['jumlah_ulasan'] as num?)?.toInt() ?? 0;
    final totalSold   = (item['terjual_count'] as num?)?.toInt() ?? 0;
    final pemilik     = item['pemilik_usaha'] as Map<String, dynamic>?;
    final shopName    = pemilik?['nama_usaha'] as String? ?? 'Pengrajin Lokal';

    return GestureDetector(
      onTap: () => Navigator.of(context).pushNamed(AppRoutes.productDetail, arguments: id),
      child: _HoverCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Gambar ──
            Expanded(
              flex: 10,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    child: SizedBox.expand(
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imgPlaceholder(),
                            )
                          : _imgPlaceholder(),
                    ),
                  ),
                  // Badge Export Ready
                  if (isExport)
                    Positioned(
                      top: 5, left: 5,
                      child: _CardBadge(
                        label: 'Terverifikasi',
                        bg: AppColors.greenDark.withValues(alpha: 0.88),
                      ),
                    ),
                  // Badge Stok Menipis
                  if (stok > 0 && stok <= 5)
                    Positioned(
                      top: 5, right: 5,
                      child: _CardBadge(
                        label: 'Sisa $stok',
                        bg: const Color(0xFFE03E2D).withValues(alpha: 0.88),
                      ),
                    ),
                  // Habis overlay
                  if (stok == 0)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.35),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Habis',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── Info ──
            Expanded(
              flex: 9,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nama toko
                    Text(
                      shopName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8, color: AppColors.gray400, height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),

                    // Nama produk
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.gray900, fontSize: 10,
                        fontWeight: FontWeight.w600, height: 1.3,
                      ),
                    ),

                    const Spacer(),

                    // Rating / terjual
                    if (reviewCount > 0)
                      Row(
                        children: [
                          ...List.generate(5, (i) => Icon(
                            i < avgRating.round()
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: i < avgRating.round()
                                ? const Color(0xFFFFB800)
                                : AppColors.gray200,
                            size: 9,
                          )),
                          const SizedBox(width: 2),
                          Text(
                            '($reviewCount)',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 8, color: AppColors.gray400,
                            ),
                          ),
                        ],
                      )
                    else if (totalSold > 0)
                      Text(
                        '$totalSold Terjual',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 8, color: AppColors.gray400,
                        ),
                      )
                    else
                      const SizedBox(height: 10),

                    const SizedBox(height: 3),

                    // Harga
                    Text(
                      _formatHarga(price),
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // Tombol
                    SizedBox(
                      width: double.infinity,
                      height: 22,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context)
                            .pushNamed(AppRoutes.productDetail, arguments: id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shopping_cart_outlined, size: 9),
                            const SizedBox(width: 3),
                            Text(
                              'Beli',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9, fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // SHIMMER SKELETON
  // ─────────────────────────────────────────────────
  Widget _buildShimmerGrid(int cols, {int count = 6, double? height}) {
    final grid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        childAspectRatio: 0.62,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: count,
      itemBuilder: (_, __) => _buildShimmerCard(),
    );
    return height != null ? SizedBox(height: height, child: grid) : grid;
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: AppColors.gray100,
      highlightColor: AppColors.gray50,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 10,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.gray100,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(7)),
                ),
              ),
            ),
            Expanded(
              flex: 9,
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _shimmerBox(8, 60),
                    const SizedBox(height: 4),
                    _shimmerBox(10, double.infinity),
                    const SizedBox(height: 3),
                    _shimmerBox(10, 80),
                    const Spacer(),
                    _shimmerBox(9, 70),
                    const SizedBox(height: 3),
                    _shimmerBox(12, 90),
                    const SizedBox(height: 5),
                    _shimmerBox(22, double.infinity),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerBox(double height, double width) => Container(
    height: height,
    width: width == double.infinity ? double.infinity : width,
    decoration: BoxDecoration(
      color: AppColors.gray100,
      borderRadius: BorderRadius.circular(4),
    ),
  );

  // ─────────────────────────────────────────────────
  // SHARED: grid from future (kategori / flash sale / b2b)
  // ─────────────────────────────────────────────────
  Widget _buildProductsFromFuture({
    required Future<List<Map<String, dynamic>>> future,
    required VoidCallback onRefresh,
    String emptyMessage = 'Tidak ada produk ditemukan.',
    bool showSort = true,
  }) {
    final isDesktop = MediaQuery.of(context).size.width > 800;
    final cols = isDesktop ? 5 : (MediaQuery.of(context).size.width > 600 ? 4 : 2);

    return Column(
      children: [
        if (showSort) ...[
          _buildSortBar(),
          const Divider(height: 1, color: AppColors.border),
        ],
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => onRefresh(),
            color: AppColors.green,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      childAspectRatio: 0.62,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: 8,
                    itemBuilder: (_, __) => _buildShimmerCard(),
                  );
                }
                if (snap.hasError) {
                  return _buildErrorStateCenter(onRefresh);
                }
                final products = snap.data ?? [];
                if (products.isEmpty) {
                  return _buildEmptyStateCenter(emptyMessage);
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) => _buildProductCard(products[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────
  // OTHER TABS
  // ─────────────────────────────────────────────────
  Widget _buildCategoryTab() {
    return Column(
      children: [
        Container(
          color: AppColors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _allCategories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = _allCategories[i];
                final isAll = cat == 'Semua';
                final selected = isAll ? _selectedCategory == null : _selectedCategory == cat;
                return GestureDetector(
                  onTap: () {
                    final newCat = isAll ? null : cat;
                    setState(() {
                      _selectedCategory = newCat;
                      _categoryFuture = _fetch(kategori: newCat);
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.green : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.green : AppColors.border,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                        color: selected ? Colors.white : AppColors.gray700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: _buildProductsFromFuture(
            future: _categoryFuture,
            onRefresh: () => setState(
              () => _categoryFuture = _fetch(kategori: _selectedCategory),
            ),
            emptyMessage: 'Belum ada produk\npada kategori ini.',
          ),
        ),
      ],
    );
  }

  Widget _buildFlashSaleTab() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.greenDark, AppColors.green],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flash Sale',
                      style: GoogleFonts.syne(
                        color: Colors.white, fontSize: 18,
                        fontWeight: FontWeight.w800, letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Produk kerajinan lokal siap ekspor · Terverifikasi pemerintah',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.85), fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.local_offer_outlined, color: Colors.white, size: 32),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _buildProductsFromFuture(
            future: _flashSaleFuture,
            onRefresh: () async => setState(() { _flashSaleFuture = _fetch(exportReady: true); }),
            emptyMessage: 'Belum ada produk\nExport Ready saat ini.',
          ),
        ),
      ],
    );
  }

  Widget _buildB2BTab() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.blueLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.blue.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.business_outlined, color: AppColors.blue, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'B2B Marketplace',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.blueDark,
                      ),
                    ),
                    Text(
                      'Pembelian grosir langsung dari pengrajin lokal terverifikasi.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10, color: AppColors.blueDark, height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _buildProductsFromFuture(
            future: _b2bFuture,
            onRefresh: () async => setState(() { _b2bFuture = _fetch(); }),
            emptyMessage: 'Belum ada produk B2B tersedia.',
          ),
        ),
      ],
    );
  }

  Widget _buildAboutTab() {
    return Center(
      child: Text(
        'Tentang',
        style: GoogleFonts.plusJakartaSans(color: AppColors.gray400, fontSize: 14),
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────────
  String _formatHarga(double price) {
    final s = price.toStringAsFixed(0);
    final buf = StringBuffer();
    int c = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      c++;
      if (c % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  Widget _imgPlaceholder() => Container(
    color: AppColors.gray100,
    child: const Center(
      child: Icon(Icons.image_outlined, color: AppColors.gray200, size: 24),
    ),
  );

  Widget _buildEmptyState(String msg) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 42, color: AppColors.gray200),
          const SizedBox(height: 10),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray400),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmptyStateCenter(String msg) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.gray200),
          const SizedBox(height: 12),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13, color: AppColors.gray400, height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildErrorState(VoidCallback onRetry) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 32, color: AppColors.gray400),
          const SizedBox(height: 8),
          Text(
            'Gagal memuat produk',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 14),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    ),
  );

  Widget _buildErrorStateCenter(VoidCallback onRetry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.red),
          const SizedBox(height: 12),
          Text(
            'Gagal memuat produk',
            style: GoogleFonts.plusJakartaSans(fontSize: 14, color: AppColors.gray700),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
          ),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────
// Hover Card — adds subtle shadow on hover (web)
// ─────────────────────────────────────────────────
class _HoverCard extends StatefulWidget {
  final Widget child;
  const _HoverCard({required this.child});

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _hovered ? AppColors.green.withValues(alpha: 0.4) : AppColors.border.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.08 : 0.03),
              blurRadius: _hovered ? 12 : 6,
              offset: Offset(0, _hovered ? 4 : 2),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────
// Shared small widgets
// ─────────────────────────────────────────────────
class _CardBadge extends StatelessWidget {
  final String label;
  final Color bg;
  const _CardBadge({required this.label, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 7, fontWeight: FontWeight.w700, color: Colors.white,
        ),
      ),
    );
  }
}

class _TopBarIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _TopBarIcon({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.gray700, size: 20),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(fontSize: 8, color: AppColors.gray400),
            ),
          ],
        ),
      ),
    );
  }
}

class _WfBadge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _WfBadge({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _HatchPainter extends CustomPainter {
  final Color color;
  _HatchPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (double i = -size.height; i < size.width + size.height; i += 8) {
      canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_HatchPainter old) => false;
}
