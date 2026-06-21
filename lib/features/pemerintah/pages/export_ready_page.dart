import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class ExportReadyPage extends StatefulWidget {
  const ExportReadyPage({super.key});

  @override
  State<ExportReadyPage> createState() => _ExportReadyPageState();
}

class _ExportReadyPageState extends State<ExportReadyPage> {
  final _service = GovernmentService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Statistics - REAL-TIME
            StreamBuilder<Map<String, dynamic>>(
              stream: _service.streamStatistikExportReady(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return GridView.count(
                    crossAxisCount: 4,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(4, (_) => const SkeletonLoader(width: double.infinity, height: 80)),
                  );
                }
                final stats = snapshot.data ?? {
                  'export_ready': 0,
                  'need_training': 0,
                  'in_curation': 0,
                  'total': 0,
                };

                return GridView.count(
                  crossAxisCount: 4,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatisticCardWidget(
                      label: 'Produk Export Ready',
                      value: '${stats['export_ready'] ?? 0}',
                      color: AppColors.green,
                    ),
                    StatisticCardWidget(
                      label: 'Perlu Pembinaan',
                      value: '${stats['need_training'] ?? 0}',
                      color: AppColors.amber,
                    ),
                    StatisticCardWidget(
                      label: 'Dalam Kurasi',
                      value: '${stats['in_curation'] ?? 0}',
                      color: AppColors.blue,
                    ),
                    StatisticCardWidget(
                      label: 'Total Dikurasi',
                      value: '${stats['total'] ?? 0}',
                      color: AppColors.purple,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Criteria Info
            Container(
              decoration: BoxDecoration(
                color: AppColors.blueLight,
                border: Border.all(color: AppColors.blue.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kriteria Export Ready (Otomatis oleh Sistem)',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      'Foto HD min. 3 buah',
                      'Deskripsi bahan baku lengkap',
                      'Harga konsisten & wajar',
                      'Rating pembeli min. 4.5',
                      'Stok tersedia min. 5 unit',
                      'Traceability terisi',
                      'Rekening & PayPal terhubung',
                      'Tidak ada laporan negatif',
                    ].map((criteria) {
                      return StatusBadge(label: criteria, status: 'aktif');
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Product List - REAL-TIME
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.streamProdukExportReady(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildProductLoadingSkeleton();
                }
                if (snapshot.hasError) {
                  return _buildErrorWidget(snapshot.error.toString());
                }

                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return _buildEmptyProductList();
                }

                return Column(
                  children: products.map((product) {
                    final isExportReady = product['export_ready'] == true;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          border: Border.all(color: AppColors.borderMed),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.gray100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.image_outlined, color: AppColors.gray400),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product['nama_produk'] ?? 'Unknown',
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.gray900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Rating: ⭐ ${product['rating_pembeli'] ?? 0} / 5.0',
                                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            StatusBadge(
                              label: isExportReady ? 'Export Ready' : 'Pembinaan',
                              status: isExportReady ? 'Aktif' : 'Pending',
                            ),
                            const SizedBox(width: 12),
                            Column(
                              children: [
                                if (isExportReady)
                                  SizedBox(
                                    height: 32,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.green,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                      ),
                                      onPressed: () {},
                                      child: const Text('Rekomendasikan', style: TextStyle(fontSize: 10)),
                                    ),
                                  )
                                else
                                  SizedBox(
                                    height: 32,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.amberLight,
                                        foregroundColor: AppColors.amber,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                      ),
                                      onPressed: () {},
                                      child: const Text('Pembinaan', style: TextStyle(fontSize: 10)),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductLoadingSkeleton() {
    return Column(
      children: List.generate(3, (_) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SkeletonLoader(width: double.infinity, height: 90),
      )),
    );
  }

  Widget _buildErrorWidget(String error) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.redLight,
        border: Border.all(color: AppColors.red.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Error memuat produk: $error',
        style: AppTextStyles.bodySmall.copyWith(color: AppColors.red),
      ),
    );
  }

  Widget _buildEmptyProductList() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 48, color: AppColors.gray200),
            const SizedBox(height: 12),
            Text(
              'Tidak ada produk export ready',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray400),
            ),
          ],
        ),
      ),
    );
  }
}
