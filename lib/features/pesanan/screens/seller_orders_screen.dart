import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../services/order_service.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen>
    with SingleTickerProviderStateMixin {
  final _orderService = OrderService();

  late TabController _tabController;
  late Future<String?> _pemilikIdFuture;
  String? _pemilikId;

  // Pesanan per-status: null = semua
  static const _tabs = [
    (label: 'Semua',      status: ''),
    (label: 'Menunggu',   status: 'menunggu'),
    (label: 'Diproses',   status: 'diproses'),
    (label: 'Dikirim',    status: 'dikirim'),
    (label: 'Selesai',    status: 'selesai'),
    (label: 'Dibatalkan', status: 'dibatalkan'),
  ];

  late Future<List<Map<String, dynamic>>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _pemilikId != null) {
        _reload();
      }
    });
    _pemilikIdFuture = _initPemilikId();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<String?> _initPemilikId() async {
    final id = await SupabaseService.getPemilikIdByUser(
      SupabaseService.currentUser!.id,
    );
    if (mounted) {
      setState(() {
        _pemilikId = id;
        if (id != null) _ordersFuture = _fetchOrders(id);
      });
    }
    return id;
  }

  void _reload() {
    if (_pemilikId == null) return;
    setState(() { _ordersFuture = _fetchOrders(_pemilikId!); });
  }

  Future<List<Map<String, dynamic>>> _fetchOrders(String pemilikId) async {
    final statusFilter = _tabs[_tabController.index].status;
    final allOrders = await _orderService.getPesananMasuk(pemilikId);
    if (statusFilter.isEmpty) return allOrders;
    return allOrders
        .where((o) => (o['status'] as String? ?? '') == statusFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text(
          'Pesanan Masuk',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700, color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.blue,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          labelStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600, fontSize: 12,
          ),
          unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontSize: 12),
          tabs: _tabs.map((t) => Tab(text: t.label)).toList(),
        ),
      ),
      body: FutureBuilder<String?>(
        future: _pemilikIdFuture,
        builder: (ctx, pSnap) {
          if (pSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.blue));
          }
          if (pSnap.hasError || pSnap.data == null) {
            return Center(
              child: Text(
                'Gagal memuat data toko: ${pSnap.error ?? 'tidak ditemukan'}',
                style: GoogleFonts.plusJakartaSans(color: AppColors.gray600),
              ),
            );
          }

          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _ordersFuture,
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.blue),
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
                        'Gagal memuat pesanan',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.gray700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snap.error}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, color: AppColors.gray600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Coba Lagi'),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue),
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
                        'Belum ada pesanan masuk',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pesanan akan muncul di sini setelah pembeli checkout',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13, color: AppColors.gray600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => _reload(),
                color: AppColors.blue,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) => _SellerOrderCard(
                    order: orders[i],
                    orderService: _orderService,
                    onUpdated: _reload, // ← force-reload setelah status berubah
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Order card dengan tombol aksi status lengkap
// ════════════════════════════════════════════════
class _SellerOrderCard extends StatefulWidget {
  final Map<String, dynamic> order;
  final OrderService orderService;
  final VoidCallback onUpdated; // ← callback ke parent agar reload

  const _SellerOrderCard({
    required this.order,
    required this.orderService,
    required this.onUpdated,
  });

  @override
  State<_SellerOrderCard> createState() => _SellerOrderCardState();
}

class _SellerOrderCardState extends State<_SellerOrderCard> {
  bool _expanded = false;
  bool _updating = false;

  Map<String, dynamic> get _o => widget.order;
  String get _status => _o['status'] as String? ?? 'menunggu';

  String get _buyerName {
    final usr = _o['users'];
    if (usr is Map) return usr['nama'] as String? ?? 'Pembeli';
    final addr = _o['alamat_kirim'];
    if (addr is Map) return addr['nama_penerima'] as String? ?? 'Pembeli';
    return 'Pembeli';
  }

  List<Map<String, dynamic>> get _items {
    final raw = _o['items'];
    if (raw is List) return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return [];
  }

  double get _grandTotal => (_o['grand_total'] as num?)?.toDouble() ?? 0;

  String get _kodeOrder {
    final id = _o['id'] as String? ?? '';
    return 'TPL-${id.substring(0, id.length >= 8 ? 8 : id.length).toUpperCase()}';
  }

  String get _tanggal {
    final c = _o['created_at'] as String?;
    if (c == null) return '';
    final dt = DateTime.tryParse(c);
    if (dt == null) return '';
    const bulan = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${bulan[dt.month]} ${dt.year}';
  }

  Future<void> _updateStatus(
    String newStatus, {
    String? ekspedisi,
    String? nomorResi,
  }) async {
    setState(() => _updating = true);
    try {
      if (newStatus == 'dikirim' && ekspedisi != null && nomorResi != null) {
        await widget.orderService.simpanResi(
          _o['id'] as String,
          ekspedisi: ekspedisi,
          nomorResi: nomorResi,
        );
      } else {
        await widget.orderService.updateStatus(_o['id'] as String, newStatus);
      }
      if (mounted) {
        _snack('Status berhasil diubah → ${_statusLabel(newStatus)}', isError: false);
        widget.onUpdated(); // ← refresh list di parent
      }
    } catch (e) {
      if (mounted) _snack('Gagal mengubah status: $e', isError: true);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.red : AppColors.green,
      duration: const Duration(seconds: 3),
    ));
  }

  String _statusLabel(String s) => const {
    'menunggu':   'Menunggu',
    'dibayar':    'Dibayar',
    'diproses':   'Diproses',
    'dikirim':    'Dikirim',
    'selesai':    'Selesai',
    'dibatalkan': 'Dibatalkan',
  }[s] ?? s;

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
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _kodeOrder,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.gray900,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StatusPill(status: _status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pembeli: $_buyerName',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, color: AppColors.gray600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _tanggal,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11, color: AppColors.gray400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatRp(_grandTotal),
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: AppColors.gray600, size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Progress bar status (visual guide) ──
          _StatusProgress(status: _status),

          // ── Expandable detail ──
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items
                  Text(
                    'Item Pesanan',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._items.map((item) => _ItemRow(item: item)),
                  const SizedBox(height: 12),

                  // Alamat
                  Text(
                    'Alamat Pengiriman',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.gray700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _AddressBlock(alamatKirim: _o['alamat_kirim']),

                  if (_o['ekspedisi'] != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined, size: 14, color: AppColors.gray600),
                        const SizedBox(width: 4),
                        Text(
                          _o['ekspedisi'] as String,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12, color: AppColors.gray700,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (_o['catatan'] != null && (_o['catatan'] as String).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes, size: 14, color: AppColors.gray600),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _o['catatan'] as String,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12, color: AppColors.gray700, fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Action buttons
                  if (_updating)
                    const Center(
                      child: CircularProgressIndicator(color: AppColors.blue),
                    )
                  else
                    _StatusActions(
                      status: _status,
                      ekspedisi: _o['ekspedisi'] as String?,
                      onUpdate: _updateStatus,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Progress bar visual — alur status pesanan
// ════════════════════════════════════════════════
class _StatusProgress extends StatelessWidget {
  final String status;
  const _StatusProgress({required this.status});

  static const _steps = ['menunggu', 'diproses', 'dikirim', 'selesai'];

  @override
  Widget build(BuildContext context) {
    if (status == 'dibatalkan') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.redLight, borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '✕ Pesanan Dibatalkan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.red,
            ),
          ),
        ),
      );
    }

    final currentIdx = _steps.indexOf(status);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            // Connector line
            final stepIdx = (i + 1) ~/ 2;
            final done = currentIdx >= stepIdx;
            return Expanded(
              child: Container(
                height: 2,
                color: done ? AppColors.green : AppColors.gray200,
              ),
            );
          }
          final stepIdx = i ~/ 2;
          final done    = currentIdx >= stepIdx;
          final current = currentIdx == stepIdx;
          final labels  = ['Menunggu', 'Diproses', 'Dikirim', 'Selesai'];
          return Column(
            children: [
              Container(
                width: 20, height: 20,
                decoration: BoxDecoration(
                  color: done ? AppColors.green : AppColors.gray100,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: current ? AppColors.green : (done ? AppColors.green : AppColors.gray200),
                    width: current ? 2.5 : 1.5,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check, color: Colors.white, size: 12)
                    : null,
              ),
              const SizedBox(height: 3),
              Text(
                labels[stepIdx],
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 8,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                  color: done ? AppColors.green : AppColors.gray400,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Status action buttons — lengkap sampai 'selesai'
// ════════════════════════════════════════════════
class _StatusActions extends StatefulWidget {
  final String status;
  final String? ekspedisi;
  final Future<void> Function(String status, {String? ekspedisi, String? nomorResi}) onUpdate;

  const _StatusActions({
    required this.status,
    required this.ekspedisi,
    required this.onUpdate,
  });

  @override
  State<_StatusActions> createState() => _StatusActionsState();
}

class _StatusActionsState extends State<_StatusActions> {
  final _ekspCtrl = TextEditingController();
  final _resiCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.ekspedisi != null) _ekspCtrl.text = widget.ekspedisi!;
  }

  @override
  void dispose() {
    _ekspCtrl.dispose();
    _resiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.status) {
      // ── Menunggu: konfirmasi atau tolak ──
      case 'menunggu':
        return Row(
          children: [
            Expanded(
              child: _Btn(
                label: 'Konfirmasi & Proses',
                icon: Icons.check_circle_outline,
                color: AppColors.blue,
                onTap: () => widget.onUpdate('diproses'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Btn(
                label: 'Tolak',
                icon: Icons.cancel_outlined,
                color: AppColors.red,
                onTap: () => widget.onUpdate('dibatalkan'),
              ),
            ),
          ],
        );

      // ── Dibayar: mulai proses ──
      case 'dibayar':
        return _Btn(
          label: 'Mulai Proses',
          icon: Icons.inventory_2_outlined,
          color: AppColors.blue,
          onTap: () => widget.onUpdate('diproses'),
        );

      // ── Diproses: input resi lalu kirim ──
      case 'diproses':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.blueLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '📦 Isi data pengiriman lalu tekan "Kirim Pesanan"',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: AppColors.blueDark,
                ),
              ),
            ),
            const SizedBox(height: 10),
            _Field(ctrl: _ekspCtrl, label: 'Nama Ekspedisi (cth: JNE REG, J&T Express)'),
            const SizedBox(height: 8),
            _Field(ctrl: _resiCtrl, label: 'Nomor Resi Pengiriman'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Btn(
                    label: 'Kirim Pesanan',
                    icon: Icons.local_shipping_outlined,
                    color: AppColors.green,
                    onTap: () {
                      if (_ekspCtrl.text.trim().isEmpty || _resiCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Isi ekspedisi dan nomor resi terlebih dahulu'),
                          backgroundColor: AppColors.red,
                        ));
                        return;
                      }
                      widget.onUpdate(
                        'dikirim',
                        ekspedisi: _ekspCtrl.text.trim(),
                        nomorResi: _resiCtrl.text.trim(),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // Tombol "Tandai Selesai" langsung (tanpa resi, misal COD)
                Expanded(
                  child: _Btn(
                    label: 'Selesai Langsung',
                    icon: Icons.done_all_rounded,
                    color: AppColors.gray600,
                    onTap: () => _confirmSelesaiLangsung(context),
                  ),
                ),
              ],
            ),
          ],
        );

      // ── Dikirim: tandai selesai ──
      case 'dikirim':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.greenDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Paket sedang dalam pengiriman. Tekan "Tandai Selesai" jika pembeli sudah menerima.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12, color: AppColors.greenDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _Btn(
              label: 'Tandai Selesai',
              icon: Icons.done_all_rounded,
              color: AppColors.green,
              onTap: () => widget.onUpdate('selesai'),
            ),
          ],
        );

      // ── Selesai / dibatalkan ──
      case 'selesai':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.greenLight, borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.green, size: 18),
              const SizedBox(width: 8),
              Text(
                'Pesanan selesai. Pembeli dapat memberi ulasan.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: AppColors.greenDark,
                ),
              ),
            ],
          ),
        );

      case 'dibatalkan':
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.redLight, borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            'Pesanan ini telah dibatalkan.',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.red),
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  void _confirmSelesaiLangsung(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Tandai Selesai Langsung?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Pesanan akan ditandai selesai tanpa input nomor resi. Gunakan ini jika metode COD atau pengiriman manual.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onUpdate('selesai');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
            child: const Text('Ya, Selesaikan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Helper widgets
// ════════════════════════════════════════════════
class _Btn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _Btn({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 15, color: Colors.white),
      label: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  const _Field({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.plusJakartaSans(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
        ),
        filled: true,
        fillColor: AppColors.white,
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final nama   = item['nama']   as String? ?? 'Produk';
    final harga  = (item['harga']  as num?)?.toDouble() ?? 0;
    final jumlah = (item['jumlah'] as num?)?.toInt() ?? 1;
    final foto   = item['foto_url'] as String?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: foto != null
                ? Image.network(foto, width: 44, height: 44, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholder())
                : _placeholder(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$jumlah × ${_formatRp(harga)}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray600),
                ),
              ],
            ),
          ),
          Text(
            _formatRp(harga * jumlah),
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.gray900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() => Container(
    width: 44, height: 44, color: AppColors.gray100,
    child: const Icon(Icons.image_not_supported_outlined, size: 20, color: AppColors.gray400),
  );
}

class _AddressBlock extends StatelessWidget {
  final dynamic alamatKirim;
  const _AddressBlock({required this.alamatKirim});

  @override
  Widget build(BuildContext context) {
    if (alamatKirim is! Map) {
      return Text('—', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600));
    }
    final a    = alamatKirim as Map;
    final nama = a['nama_penerima'] ?? '';
    final hp   = a['no_hp'] ?? a['telepon'] ?? '';
    final addr = a['alamat_lengkap'] ?? a['alamat'] ?? '';
    final kec  = a['kecamatan'] ?? '';
    final kota = a['kota'] ?? '';
    final prov = a['provinsi'] ?? '';
    final pos  = a['kode_pos'] ?? '';
    return Text(
      '$nama · $hp\n$addr, $kec, $kota, $prov $pos',
      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray700),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = switch (status) {
      'selesai'    => (AppColors.green, AppColors.greenLight),
      'dikirim'    => (const Color(0xFF2196F3), const Color(0xFFE3F2FD)),
      'diproses' || 'dibayar' => (AppColors.blue, AppColors.blueLight),
      'dibatalkan' => (AppColors.red, const Color(0xFFFFEBEE)),
      _            => (AppColors.amber, AppColors.amberLight),
    };
    final label = switch (status) {
      'menunggu'   => 'Menunggu',
      'dibayar'    => 'Dibayar',
      'diproses'   => 'Diproses',
      'dikirim'    => 'Dikirim',
      'selesai'    => 'Selesai',
      'dibatalkan' => 'Dibatalkan',
      _            => status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11, fontWeight: FontWeight.w700, color: color,
        ),
      ),
    );
  }
}

String _formatRp(double v) =>
    'Rp${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
