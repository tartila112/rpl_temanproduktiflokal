import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../produk/services/review_service.dart';
import '../models/order_models.dart';
import '../services/order_service.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  final _svc = OrderService();
  late TabController _tabController;

  static const _tabs = [
    (label: 'Semua',      status: ''),
    (label: 'Menunggu',   status: 'menunggu'),
    (label: 'Diproses',   status: 'diproses'),
    (label: 'Dikirim',    status: 'dikirim'),
    (label: 'Selesai',    status: 'selesai'),
    (label: 'Dibatalkan', status: 'dibatalkan'),
  ];

  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) _reload();
    });
    _reload();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _reload() {
    final status = _tabs[_tabController.index].status;
    setState(() {
      _future = _svc.getPesananSaya(
        statusFilter: status.isEmpty ? null : status,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Riwayat Pesanan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.gray900),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.green),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.green,
          unselectedLabelColor: AppColors.gray600,
          indicatorColor: AppColors.green,
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 12),
          tabs: _tabs.map((t) => Tab(text: t.label)).toList(),
        ),
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.green));
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppColors.gray400),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal memuat pesanan',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snap.error}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
                  ),
                ],
              ),
            );
          }

          final orders = snap.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.inbox_outlined, size: 72, color: AppColors.gray400),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada pesanan',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mulai belanja dan pesanan akan muncul di sini',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(AppRoutes.home),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: const Text('Belanja Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) => _OrderCard(
                order: orders[i],
                onCancel: () async {
                  await _svc.batalkanPesanan(orders[i].id);
                  _reload();
                },
                onReviewSubmitted: _reload,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Order Card
// ══════════════════════════════════════════════════
class _OrderCard extends StatefulWidget {
  final Order order;
  final VoidCallback onCancel;
  final VoidCallback onReviewSubmitted;
  const _OrderCard({
    required this.order,
    required this.onCancel,
    required this.onReviewSubmitted,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _expanded = false;
  Map<String, bool> _reviewStatus = {};
  bool _loadingStatus = false;

  Order get _o => widget.order;

  @override
  void initState() {
    super.initState();
    if (_o.status == OrderStatus.selesai) _loadReviewStatus();
  }

  Future<void> _loadReviewStatus() async {
    setState(() => _loadingStatus = true);
    final produkIds = _o.items.map((i) => i.produkId).toList();
    final status = await ReviewService().getReviewStatus(_o.id, produkIds);
    if (mounted) setState(() { _reviewStatus = status; _loadingStatus = false; });
  }

  bool get _allReviewed => _o.items.isNotEmpty &&
      _o.items.every((i) => _reviewStatus[i.produkId] == true);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          // ── Header ──
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _o.kodeOrder,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.gray700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StatusBadge(status: _o.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (_o.namaToko != null)
                          Text(
                            _o.namaToko!,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12, color: AppColors.gray600, fontWeight: FontWeight.w600,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          '${_o.items.length} produk · ${_formatDate(_o.createdAt)}',
                          style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray400),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatRp(_o.totalBenar),
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        size: 20, color: AppColors.gray600,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Thumbnail produk ──
          if (_o.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  ..._o.items.take(2).map((item) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.fotoUrl != null
                          ? Image.network(item.fotoUrl!, width: 48, height: 48, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imgPlaceholder())
                          : _imgPlaceholder(),
                    ),
                  )),
                  if (_o.items.length > 2)
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.gray100, borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '+${_o.items.length - 2}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray700,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  // Tombol beri ulasan
                  if (_o.status == OrderStatus.selesai && !_loadingStatus)
                    _allReviewed
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.greenLight, borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline, size: 13, color: AppColors.green),
                                const SizedBox(width: 4),
                                Text(
                                  'Sudah diulas',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.green,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ElevatedButton.icon(
                            onPressed: () => _showReviewSheet(context),
                            icon: const Icon(Icons.star_outline_rounded, size: 14),
                            label: Text(
                              'Beri Ulasan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11, fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFB800),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                ],
              ),
            ),

          // ── Expanded detail ──
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail Produk',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._o.items.map((item) => _ItemRow(
                    item: item,
                    reviewed: _reviewStatus[item.produkId] ?? false,
                    isSelesai: _o.status == OrderStatus.selesai,
                    onBeriUlasan: () => _showReviewSheetForItem(context, item),
                  )),
                  const Divider(height: 24),

                  _PriceRow('Subtotal', _o.totalHarga),
                  const SizedBox(height: 4),
                  _PriceRow(
                    'Ongkos Kirim${_o.ekspedisi != null ? ' (${_o.ekspedisi})' : ''}',
                    _o.ongkir,
                  ),
                  if (_o.pajakNominal > 0) ...[
                    const SizedBox(height: 4),
                    _PriceRow('Pajak (3%)', _o.pajakNominal),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Pembayaran',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.gray900,
                        ),
                      ),
                      Text(
                        _formatRp(_o.totalBenar),
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.green,
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 24),
                  Text(
                    'Alamat Pengiriman',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _o.alamatRingkas,
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray700),
                  ),

                  if (_o.catatan != null && _o.catatan!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Catatan: ${_o.catatan}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, color: AppColors.gray600, fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],

                  if (_o.status == OrderStatus.menunggu) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmCancel(context),
                        icon: const Icon(Icons.cancel_outlined, size: 16, color: AppColors.red),
                        label: Text(
                          'Batalkan Pesanan',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.red, fontWeight: FontWeight.w600, fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.red),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Tampilkan bottom sheet ulasan untuk semua produk dalam pesanan
  void _showReviewSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReviewSheetAll(
        order: _o,
        reviewStatus: _reviewStatus,
        onSubmitted: () {
          _loadReviewStatus();
          widget.onReviewSubmitted();
        },
      ),
    );
  }

  // ── Tampilkan ulasan untuk satu produk spesifik
  void _showReviewSheetForItem(BuildContext context, OrderItem item) {
    if (_reviewStatus[item.produkId] == true) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReviewFormSheet(
        pesananId: _o.id,
        item: item,
        onSubmitted: () {
          _loadReviewStatus();
          widget.onReviewSubmitted();
        },
      ),
    );
  }

  void _confirmCancel(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Batalkan Pesanan?',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        content: Text('Tindakan ini tidak dapat dibatalkan.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tidak')),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); widget.onCancel(); },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Batalkan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Review Sheet — semua produk dalam satu pesanan
// ══════════════════════════════════════════════════
class _ReviewSheetAll extends StatelessWidget {
  final Order order;
  final Map<String, bool> reviewStatus;
  final VoidCallback onSubmitted;

  const _ReviewSheetAll({
    required this.order,
    required this.reviewStatus,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final unreviewed = order.items.where((i) => reviewStatus[i.produkId] != true).toList();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36, height: 4,
            decoration: BoxDecoration(
              color: AppColors.gray200, borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Pilih Produk untuk Diulas',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.gray900,
              ),
            ),
          ),
          const Divider(height: 1),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              itemCount: unreviewed.length,
              itemBuilder: (_, i) {
                final item = unreviewed[i];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: item.fotoUrl != null
                        ? Image.network(item.fotoUrl!, width: 52, height: 52, fit: BoxFit.cover)
                        : _imgPlaceholder(),
                  ),
                  title: Text(
                    item.namaProduk,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${item.jumlah}× ${_formatRp(item.hargaSatuan)}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600),
                  ),
                  trailing: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => _ReviewFormSheet(
                          pesananId: order.id,
                          item: item,
                          onSubmitted: onSubmitted,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB800),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      'Ulas',
                      style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Review Form Sheet — satu produk
// ══════════════════════════════════════════════════
class _ReviewFormSheet extends StatefulWidget {
  final String pesananId;
  final OrderItem item;
  final VoidCallback onSubmitted;

  const _ReviewFormSheet({
    required this.pesananId,
    required this.item,
    required this.onSubmitted,
  });

  @override
  State<_ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends State<_ReviewFormSheet> {
  int _rating = 5;
  final _commentCtrl = TextEditingController();
  List<XFile> _photos = [];
  bool _submitting = false;
  String? _error;

  static const _labels = ['Sangat Buruk', 'Buruk', 'Cukup', 'Bagus', 'Sangat Bagus'];

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 3) {
      _showSnack('Maksimal 3 foto per ulasan.');
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1024,
    );
    if (picked != null && mounted) {
      setState(() => _photos = [..._photos, picked]);
    }
  }

  Future<void> _submit() async {
    setState(() { _submitting = true; _error = null; });
    try {
      await ReviewService().submitUlasan(
        pesananId: widget.pesananId,
        produkId:  widget.item.produkId,
        rating:    _rating,
        komentar:  _commentCtrl.text.trim(),
        fotos:     _photos,
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.onSubmitted();
      _showSnack('Ulasan berhasil dikirim! Terima kasih.');
    } catch (e) {
      setState(() { _submitting = false; _error = e.toString(); });
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.gray200, borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Produk info
            Row(
              children: [
                if (widget.item.fotoUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      widget.item.fotoUrl!, width: 54, height: 54, fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.namaProduk,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900,
                        ),
                      ),
                      Text(
                        '${widget.item.jumlah}× ${_formatRp(widget.item.hargaSatuan)}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, color: AppColors.gray600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Rating bintang
            Center(
              child: Column(
                children: [
                  Text(
                    'Rating Produk',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (i) {
                      final active = i < _rating;
                      return GestureDetector(
                        onTap: () => setState(() => _rating = i + 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            active ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: active ? const Color(0xFFFFB800) : AppColors.gray200,
                            size: 40,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _labels[_rating - 1],
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: const Color(0xFFFFB800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Komentar
            Text(
              'Komentar (opsional)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentCtrl,
              maxLines: 4,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Bagaimana kualitas produk ini? Ceritakan pengalamanmu...',
                hintStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray400),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.green, width: 1.5),
                ),
                filled: true,
                fillColor: AppColors.gray50,
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 16),

            // Upload foto
            Text(
              'Foto Produk (opsional, maks. 3)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ..._photos.asMap().entries.map((e) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FutureBuilder<List<int>>(
                          future: e.value.readAsBytes().then((b) => b.toList()),
                          builder: (_, snap) {
                            if (snap.hasData) {
                              return Image.memory(
                                Uint8List.fromList(snap.data!),
                                width: 64, height: 64, fit: BoxFit.cover,
                              );
                            }
                            return Container(
                              width: 64, height: 64, color: AppColors.gray100,
                            );
                          },
                        ),
                      ),
                      Positioned(
                        top: 2, right: 2,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _photos = List.from(_photos)..removeAt(e.key);
                          }),
                          child: Container(
                            width: 18, height: 18,
                            decoration: const BoxDecoration(
                              color: AppColors.red, shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
                if (_photos.length < 3)
                  GestureDetector(
                    onTap: _pickPhoto,
                    child: Container(
                      width: 64, height: 64,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.gray50,
                      ),
                      child: const Icon(Icons.add_a_photo_outlined, color: AppColors.gray400, size: 24),
                    ),
                  ),
              ],
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.redLight, borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.red),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white,
                        ),
                      )
                    : Text(
                        'Kirim Ulasan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14, fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// Helper widgets
// ══════════════════════════════════════════════════
class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = switch (status) {
      OrderStatus.selesai    => (AppColors.green, AppColors.greenLight),
      OrderStatus.dikirim    => (const Color(0xFF2196F3), const Color(0xFFE3F2FD)),
      OrderStatus.diproses   => (AppColors.blue, AppColors.blueLight),
      OrderStatus.dibayar    => (AppColors.blue, AppColors.blueLight),
      OrderStatus.dibatalkan => (AppColors.red, const Color(0xFFFFEBEE)),
      _                      => (AppColors.amber, AppColors.amberLight),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        status.label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10, fontWeight: FontWeight.w700, color: color,
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final OrderItem item;
  final bool reviewed;
  final bool isSelesai;
  final VoidCallback onBeriUlasan;
  const _ItemRow({
    required this.item,
    required this.reviewed,
    required this.isSelesai,
    required this.onBeriUlasan,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.fotoUrl != null
                ? Image.network(item.fotoUrl!, width: 44, height: 44, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _imgPlaceholder())
                : _imgPlaceholder(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaProduk,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${item.jumlah}× ${_formatRp(item.hargaSatuan)}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11, color: AppColors.gray600,
                  ),
                ),
              ],
            ),
          ),
          if (isSelesai)
            reviewed
                ? const Icon(Icons.check_circle, size: 18, color: AppColors.green)
                : GestureDetector(
                    onTap: onBeriUlasan,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFFFB800)),
                      ),
                      child: Text(
                        'Ulas',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: const Color(0xFFB8860B),
                        ),
                      ),
                    ),
                  )
          else
            Text(
              _formatRp(item.subtotal),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double value;
  const _PriceRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600),
          ),
        ),
        Text(
          _formatRp(value),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12, color: AppColors.gray900, fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

Widget _imgPlaceholder() => Container(
  width: 44, height: 44, color: AppColors.gray100,
  child: const Icon(Icons.image_not_supported_outlined, size: 20, color: AppColors.gray400),
);

String _formatRp(double v) =>
    'Rp${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

String _formatDate(DateTime dt) {
  const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${dt.day} ${months[dt.month]} ${dt.year}';
}
