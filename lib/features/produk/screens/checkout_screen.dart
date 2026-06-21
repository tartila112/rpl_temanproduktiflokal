import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../services/cart_service.dart';
import '../../pesanan/models/address_model.dart';
import '../../pesanan/models/order_models.dart';
import '../../pesanan/services/address_service.dart';
import '../../pesanan/services/order_service.dart';
import '../../pesanan/services/shipping_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _cartService    = CartService();
  final _orderService   = OrderService();
  final _addressService = AddressService();
  final _sb             = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> _cartFuture;
  late Future<List<AlamatPengiriman>>     _addressFuture;

  AlamatPengiriman? _selectedAddress;
  ShippingOption?   _selectedShipping;
  final _noteCtrl = TextEditingController();
  bool _isSubmitting = false;

  // ── Payment method ────────────────────────────
  String _metodePembayaran = 'transfer_bank';
  bool   _supportCod       = false;

  @override
  void initState() {
    super.initState();
    _cartFuture    = _cartService.getCartItems();
    _addressFuture = _addressService.getAddresses();
    _loadCodSupport();
  }

  Future<void> _loadCodSupport() async {
    try {
      final items = await _cartFuture;
      if (items.isEmpty) return;
      final pemilikId = (items.first['produk'] as Map?)?['pemilik_id'] as String?;
      if (pemilikId == null) return;
      final data = await _sb
          .from('pemilik_usaha')
          .select('support_cod')
          .eq('id', pemilikId)
          .maybeSingle();
      if (mounted && data != null) {
        setState(() => _supportCod = data['support_cod'] as bool? ?? false);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Total helpers ─────────────────────────────
  static const double _pajakPersen = 3.0;
  static const double _minPajakThreshold = 100000.0;

  double _subtotal(List<Map<String, dynamic>> items) {
    return items.fold(0.0, (sum, item) {
      final harga  = (item['harga_satuan'] as num?)?.toDouble() ?? 0;
      final jumlah = (item['jumlah'] as int?) ?? 0;
      return sum + harga * jumlah;
    });
  }

  double _pajakAmount(double subtotal) =>
      subtotal >= _minPajakThreshold
          ? double.parse((subtotal * _pajakPersen / 100).toStringAsFixed(2))
          : 0.0;

  int _totalBerat(List<Map<String, dynamic>> items) {
    return items.fold(0, (sum, item) {
      final produk = item['produk'] as Map<String, dynamic>? ?? {};
      final berat  = (produk['berat_gram'] as int?) ?? 500;
      final jumlah = (item['jumlah'] as int?) ?? 1;
      return sum + berat * jumlah;
    });
  }

  // ── Place order ───────────────────────────────
  Future<void> _placeOrder(List<Map<String, dynamic>> items) async {
    if (_selectedAddress == null) {
      _snack('Pilih alamat pengiriman terlebih dahulu', isError: true);
      return;
    }
    if (_selectedShipping == null) {
      _snack('Pilih kurir pengiriman terlebih dahulu', isError: true);
      return;
    }

    // Validate single seller
    final sellerIds = items
        .map((item) => (item['produk'] as Map?)?['pemilik_id'] as String?)
        .whereType<String>()
        .toSet();
    if (sellerIds.length != 1) {
      _snack('Checkout hanya mendukung satu pengrajin per transaksi', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final pemilikId = sellerIds.first;
    final subtotal  = _subtotal(items);
    final berat     = _totalBerat(items);
    final ongkir    = _selectedShipping!.hitungOngkir(berat);
    final addr      = _selectedAddress!;

    final orderItems = items.map((item) {
      final produk = item['produk'] as Map<String, dynamic>? ?? {};
      final fotoUrls = produk['foto_urls'];
      final fotoUrl  = fotoUrls is List && fotoUrls.isNotEmpty
          ? fotoUrls.first as String
          : null;
      return {
        'produk_id': item['produk_id'],
        'nama':      produk['nama_produk'] ?? 'Produk',
        'harga':     (item['harga_satuan'] as num?)?.toDouble() ?? 0,
        'jumlah':    item['jumlah'],
        if (fotoUrl != null) 'foto_url': fotoUrl,
      };
    }).toList();

    final alamatKirim = {
      'nama_penerima': addr.namaPenerima,
      'no_hp':         addr.noHp,
      'alamat_lengkap': addr.alamatLengkap,
      'kecamatan':     addr.kecamatan,
      'kota':          addr.kota,
      'provinsi':      addr.provinsi,
      'kode_pos':      addr.kodePos,
    };

    try {
      final order = await _orderService.buatPesanan(
        pemilikId:         pemilikId,
        items:             orderItems,
        totalHarga:        subtotal,
        ongkir:            ongkir,
        ekspedisi:         '${_selectedShipping!.name} ${_selectedShipping!.layanan}',
        alamatKirim:       alamatKirim,
        catatan:           _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        metodePembayaran:  _metodePembayaran,
      );
      await _cartService.clearCart();
      if (!mounted) return;
      _showSuccessDialog(order);
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal membuat pesanan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessDialog(Order order) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.greenLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: AppColors.green, size: 36),
            ),
            const SizedBox(height: 16),
            Text('Pesanan Berhasil!',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('Pesanan ${order.kodeOrder} sedang menunggu konfirmasi pengrajin.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: AppColors.gray700)),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(AppRoutes.orderHistory, (r) => r.settings.name == AppRoutes.home);
              },
              child: Text('Lihat Pesanan',
                  style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.red : AppColors.green,
    ));
  }

  // ── UI ────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text('Checkout',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: Colors.white)),
        backgroundColor: AppColors.green,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _cartFuture,
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat keranjang: ${snap.error}'));
          }

          final items = snap.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_cart_outlined, size: 64, color: AppColors.gray400),
                  const SizedBox(height: 12),
                  Text('Keranjang kosong', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray600)),
                ],
              ),
            );
          }

          final berat    = _totalBerat(items);
          final subtotal = _subtotal(items);
          final ongkir   = _selectedShipping?.hitungOngkir(berat) ?? 0.0;
          final pajak    = _pajakAmount(subtotal);
          final total    = subtotal + pajak + ongkir;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Alamat pengiriman ────────────
                _SectionHeader(
                  title: 'Alamat Pengiriman',
                  action: TextButton.icon(
                    onPressed: () => Navigator.of(context)
                        .pushNamed(AppRoutes.addressManagement)
                        .then((_) => setState(() {
                              _addressFuture = _addressService.getAddresses();
                              _selectedAddress = null;
                            })),
                    icon: const Icon(Icons.add, size: 16, color: AppColors.green),
                    label: Text('Kelola', style: GoogleFonts.plusJakartaSans(color: AppColors.green, fontSize: 13)),
                  ),
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<AlamatPengiriman>>(
                  future: _addressFuture,
                  builder: (ctx, aSnap) {
                    if (aSnap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator());
                    }
                    final addrs = aSnap.data ?? [];
                    if (addrs.isEmpty) {
                      return _EmptyAddressCard(
                        onAdd: () => Navigator.of(context)
                            .pushNamed(AppRoutes.addressManagement)
                            .then((_) => setState(() {
                                  _addressFuture = _addressService.getAddresses();
                                })),
                      );
                    }
                    // Auto-select default
                    if (_selectedAddress == null) {
                      final def = addrs.firstWhere((a) => a.isDefault, orElse: () => addrs.first);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _selectedAddress = def);
                      });
                    }
                    return _AddressPicker(
                      addresses: addrs,
                      selected: _selectedAddress,
                      onSelect: (a) => setState(() => _selectedAddress = a),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // ── Items ─────────────────────────
                _SectionHeader(title: 'Produk (${items.length} item)'),
                const SizedBox(height: 8),
                _ItemsCard(items: items),

                const SizedBox(height: 16),

                // ── Kurir ─────────────────────────
                _SectionHeader(title: 'Kurir Pengiriman'),
                const SizedBox(height: 4),
                Text('Berat total: ${berat < 1000 ? '${berat}g' : '${(berat / 1000).toStringAsFixed(1)}kg'}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600)),
                const SizedBox(height: 8),
                _ShippingPicker(
                  beratGram: berat,
                  selected: _selectedShipping,
                  onSelect: (o) => setState(() => _selectedShipping = o),
                ),

                const SizedBox(height: 16),

                // ── Catatan ───────────────────────
                _SectionHeader(title: 'Catatan Pesanan (Opsional)'),
                const SizedBox(height: 8),
                _Card(
                  child: TextFormField(
                    controller: _noteCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Pesan khusus ke pengrajin...',
                      hintStyle: GoogleFonts.plusJakartaSans(color: AppColors.gray400, fontSize: 13),
                      border: InputBorder.none,
                    ),
                    style: GoogleFonts.plusJakartaSans(fontSize: 13),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Metode Pembayaran ─────────────
                _SectionHeader(title: 'Metode Pembayaran'),
                const SizedBox(height: 8),
                _PaymentPicker(
                  selected: _metodePembayaran,
                  supportCod: _supportCod,
                  onSelect: (v) => setState(() => _metodePembayaran = v),
                ),

                const SizedBox(height: 16),

                // ── Ringkasan harga ───────────────
                _SectionHeader(title: 'Ringkasan Pembayaran'),
                const SizedBox(height: 8),
                _Card(
                  child: Column(
                    children: [
                      _PriceRow('Subtotal', subtotal),
                      const SizedBox(height: 8),
                      _PriceRow(
                          'Ongkos Kirim${_selectedShipping != null ? ' (${_selectedShipping!.name} ${_selectedShipping!.layanan})' : ''}',
                          ongkir),
                      const SizedBox(height: 8),
                      // Pajak 3% hanya jika subtotal >= Rp 100.000
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pajak (3%)',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13, color: AppColors.gray700),
                                ),
                                if (subtotal < _minPajakThreshold)
                                  Text(
                                    'Berlaku jika subtotal ≥ Rp100.000',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10, color: AppColors.gray400),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            pajak > 0 ? _formatRp(pajak) : 'Rp0',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: pajak > 0 ? AppColors.gray900 : AppColors.gray400,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Pembayaran',
                              style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.gray900)),
                          Text(_formatRp(total),
                              style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.green)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: FutureBuilder<List<Map<String, dynamic>>>(
        future: _cartFuture,
        builder: (ctx, snap) {
          final items = snap.data ?? [];
          if (items.isEmpty) return const SizedBox.shrink();
          final berat    = _totalBerat(items);
          final subtotal = _subtotal(items);
          final ongkir   = _selectedShipping?.hitungOngkir(berat) ?? 0.0;
          final pajak    = _pajakAmount(subtotal);
          final total    = subtotal + pajak + ongkir;
          return Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _isSubmitting ? null : () => _placeOrder(items),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(
                      'Bayar ${_formatRp(total)}',
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
            ),
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Helper widgets
// ════════════════════════════════════════════════

String _formatRp(double v) =>
    'Rp${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  const _SectionHeader({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.gray900)),
        if (action != null) action!,
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: child,
    );
  }
}

class _EmptyAddressCard extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyAddressCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          const Icon(Icons.location_off_outlined, color: AppColors.gray400, size: 36),
          const SizedBox(height: 8),
          Text('Belum ada alamat', style: GoogleFonts.plusJakartaSans(color: AppColors.gray600, fontSize: 13)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Tambah Alamat'),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.green, side: const BorderSide(color: AppColors.green)),
          ),
        ],
      ),
    );
  }
}

class _AddressPicker extends StatelessWidget {
  final List<AlamatPengiriman> addresses;
  final AlamatPengiriman? selected;
  final ValueChanged<AlamatPengiriman> onSelect;
  const _AddressPicker({required this.addresses, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: addresses.map((addr) {
          final isSelected = selected?.id == addr.id;
          return InkWell(
            onTap: () => onSelect(addr),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.greenLight : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? AppColors.green : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  _RadioDot(selected: isSelected),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(addr.namaPenerima,
                                style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                            if (addr.isDefault) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.greenLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text('Utama',
                                    style: GoogleFonts.plusJakartaSans(
                                        color: AppColors.green, fontSize: 10, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(addr.noHp,
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray600)),
                        const SizedBox(height: 2),
                        Text(addr.ringkasan,
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.gray700),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _ItemsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: items.map((item) {
          final produk   = item['produk'] as Map<String, dynamic>? ?? {};
          final nama     = produk['nama_produk'] as String? ?? 'Produk';
          final harga    = (item['harga_satuan'] as num?)?.toDouble() ?? 0;
          final jumlah   = (item['jumlah'] as int?) ?? 1;
          final fotoUrls = produk['foto_urls'];
          final fotoUrl  = fotoUrls is List && fotoUrls.isNotEmpty ? fotoUrls.first as String : null;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: fotoUrl != null
                      ? Image.network(fotoUrl,
                          width: 56, height: 56, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _imgPlaceholder())
                      : _imgPlaceholder(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 2),
                      Text('${jumlah}x · ${_formatRp(harga)}',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12, color: AppColors.gray600)),
                    ],
                  ),
                ),
                Text(_formatRp(harga * jumlah),
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.gray900)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
        width: 56,
        height: 56,
        color: AppColors.gray100,
        child: const Icon(Icons.image_not_supported_outlined,
            size: 24, color: AppColors.gray400),
      );
}

class _ShippingPicker extends StatelessWidget {
  final int beratGram;
  final ShippingOption? selected;
  final ValueChanged<ShippingOption> onSelect;
  const _ShippingPicker({required this.beratGram, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: ShippingService.getOptions().map((option) {
          final isSelected = selected?.id == option.id;
          final ongkir     = option.hitungOngkir(beratGram);
          return InkWell(
            onTap: () => onSelect(option),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.greenLight : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? AppColors.green : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  _RadioDot(selected: isSelected),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('${option.name} ${option.layanan}',
                                style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('Estimasi ${option.estimasiLabel}',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 11, color: AppColors.gray600)),
                      ],
                    ),
                  ),
                  Text(_formatRp(ongkir),
                      style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.gray900)),
                ],
              ),
            ),
          );
        }).toList(),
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
          child: Text(label,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.gray700)),
        ),
        Text(_formatRp(value),
            style: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: AppColors.gray900, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool selected;
  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.green : AppColors.gray400,
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.green,
                ),
              ),
            )
          : null,
    );
  }
}

// ════════════════════════════════════════════════
// PAYMENT METHOD PICKER
// ════════════════════════════════════════════════
class _PaymentPicker extends StatelessWidget {
  final String selected;
  final bool supportCod;
  final ValueChanged<String> onSelect;

  const _PaymentPicker({
    required this.selected,
    required this.supportCod,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final methods = [
      _PayMethod(
        value: 'transfer_bank',
        icon:  Icons.account_balance_outlined,
        label: 'Transfer Bank',
        desc:  'BCA, BNI, BRI, Mandiri, dan bank lainnya',
        color: AppColors.blue,
        bg:    AppColors.blueLight,
      ),
      _PayMethod(
        value: 'e_wallet',
        icon:  Icons.phone_android_outlined,
        label: 'E-Wallet',
        desc:  'GoPay, OVO, DANA, ShopeePay',
        color: const Color(0xFF6D4C9F),
        bg:    const Color(0xFFF0EAFB),
      ),
      if (supportCod) _PayMethod(
        value: 'cod',
        icon:  Icons.payments_outlined,
        label: 'COD (Bayar di Tempat)',
        desc:  'Bayar tunai saat paket tiba di tangan Anda',
        color: const Color(0xFF8B5E00),
        bg:    const Color(0xFFFFF3CD),
      ),
    ];

    return _Card(
      child: Column(
        children: methods.map((m) {
          final isSelected = selected == m.value;
          return GestureDetector(
            onTap: () => onSelect(m.value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? m.bg : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? m.color : const Color(0xFFE5E7EB),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: m.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(m.icon, size: 20, color: m.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.label,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? m.color : AppColors.gray900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m.desc,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11, color: AppColors.gray600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _RadioDot(selected: isSelected),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PayMethod {
  final String value;
  final IconData icon;
  final String label;
  final String desc;
  final Color color;
  final Color bg;
  const _PayMethod({
    required this.value, required this.icon, required this.label,
    required this.desc,  required this.color, required this.bg,
  });
}
