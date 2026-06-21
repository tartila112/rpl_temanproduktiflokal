import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../services/cart_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _cartService = CartService();
  late Future<List<Map<String, dynamic>>> _cartFuture;

  @override
  void initState() {
    super.initState();
    _cartFuture = _cartService.getCartItems();
  }

  Future<void> _refreshCart() async {
    setState(() {
      _cartFuture = _cartService.getCartItems();
    });
  }

  double _calculateTotal(List<Map<String, dynamic>> items) {
    return items.fold(0.0, (sum, item) {
      final harga = (item['harga_satuan'] as num?)?.toDouble() ?? 0;
      final jumlah = (item['jumlah'] as int?) ?? 0;
      return sum + harga * jumlah;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Keranjang Belanja'),
        backgroundColor: AppColors.green,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _cartFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat keranjang: ${snapshot.error}'));
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Keranjangmu kosong', style: AppTextStyles.displaySmall),
                    const SizedBox(height: 12),
                    Text('Cari produk lokal dan tambahkan ke keranjangmu.', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray700), textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.of(context).pushReplacementNamed(AppRoutes.home),
                      child: Text('Telusuri Produk', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            );
          }

          final total = _calculateTotal(items);
          return RefreshIndicator(
            onRefresh: _refreshCart,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                if (index == items.length) {
                  return _CartSummary(total: total, onCheckout: () {
                    Navigator.of(context).pushNamed(AppRoutes.checkout);
                  });
                }

                final item = items[index];
                final product = Map<String, dynamic>.from(item['produk'] as Map<String, dynamic>? ?? {});
                final title = product['nama_produk'] as String? ?? 'Produk';
                final fotoUrls = product['foto_urls'] as List<dynamic>?;
                final imageUrl = fotoUrls != null && fotoUrls.isNotEmpty ? fotoUrls.first as String : null;
                final harga = (item['harga_satuan'] as num?)?.toDouble() ?? 0;
                final jumlah = (item['jumlah'] as int?) ?? 0;
                final subtotal = harga * jumlah;

                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderMed),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.greenLight,
                              borderRadius: BorderRadius.circular(16),
                              image: imageUrl != null ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover) : null,
                            ),
                            child: imageUrl == null ? const Icon(Icons.shopping_bag_outlined, color: AppColors.green, size: 30) : null,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 8),
                                Text('Rp ${harga.toStringAsFixed(0)}', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.green)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.red),
                            onPressed: () async {
                              await _cartService.removeItem(item['id'] as String);
                              await _refreshCart();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _QuantityControl(
                            quantity: jumlah,
                            onChanged: (value) async {
                              await _cartService.updateQuantity(item['id'] as String, value);
                              await _refreshCart();
                            },
                          ),
                          const Spacer(),
                          Text('Subtotal: Rp ${subtotal.toStringAsFixed(0)}', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;

  const _QuantityControl({required this.quantity, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: quantity > 1 ? () => onChanged(quantity - 1) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: quantity > 1 ? AppColors.greenLight : AppColors.borderMed,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.remove, color: quantity > 1 ? AppColors.greenDark : AppColors.gray400),
          ),
        ),
        const SizedBox(width: 12),
        Text(quantity.toString(), style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(width: 12),
        InkWell(
          onTap: () => onChanged(quantity + 1),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.greenLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.add, color: AppColors.greenDark),
          ),
        ),
      ],
    );
  }
}

class _CartSummary extends StatelessWidget {
  final double total;
  final VoidCallback onCheckout;

  const _CartSummary({required this.total, required this.onCheckout});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderMed),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total Belanja', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Rp ${total.toStringAsFixed(0)}', style: AppTextStyles.displaySmall.copyWith(color: AppColors.green)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: onCheckout,
              child: Text('Lanjut ke Checkout', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
