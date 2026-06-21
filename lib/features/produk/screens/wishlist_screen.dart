import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../services/wishlist_service.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final _service = WishlistService();
  late Future<List<Map<String, dynamic>>> _wishlistFuture;

  @override
  void initState() {
    super.initState();
    _loadWishlist();
  }

  void _loadWishlist() {
    _wishlistFuture = _service.getWishlistItems();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Wishlist'),
        backgroundColor: AppColors.green,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _wishlistFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat wishlist: ${snapshot.error}'));
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Belum ada wishlist', style: AppTextStyles.displaySmall),
                    const SizedBox(height: 12),
                    Text('Simpan produk favorit Anda untuk dilihat kembali nanti.',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray700), textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.of(context).pushReplacementNamed(AppRoutes.home),
                      child: Text('Jelajahi Produk', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final item = items[index];
              final product = Map<String, dynamic>.from(item['produk'] as Map<String, dynamic>? ?? {});
              final fotoUrls = product['foto_urls'] as List<dynamic>?;
              final imageUrl = fotoUrls != null && fotoUrls.isNotEmpty ? fotoUrls.first as String : null;
              final price = (product['harga'] as num?)?.toDouble() ?? 0;
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderMed),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: AppColors.greenLight,
                      image: imageUrl != null ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover) : null,
                    ),
                    child: imageUrl == null ? const Icon(Icons.image_outlined, color: AppColors.green, size: 30) : null,
                  ),
                  title: Text(product['nama_produk'] as String? ?? 'Produk', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text('Rp ${price.toStringAsFixed(0)}', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.green)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.red),
                    onPressed: () async {
                      await _service.toggleWishlist(product['id'] as String? ?? '');
                      if (mounted) {
                        setState(_loadWishlist);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk dihapus dari wishlist')));
                      }
                    },
                  ),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.productDetail, arguments: product['id'] as String? ?? ''),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
