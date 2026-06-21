import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

// ═══════════════════════════════════════════════════════
// DASHBOARD PAGE - Halaman Utama dengan Statistik & Grafik
// ═══════════════════════════════════════════════════════

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _service = GovernmentService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // STATISTICS CARDS - REAL-TIME
            StreamBuilder<Map<String, dynamic>>(
              stream: _service.streamStatistikEkonomi(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildStatisticSkeletons();
                }
                if (snapshot.hasError) {
                  return _buildErrorWidget('Gagal memuat statistik');
                }
                final stats = snapshot.data ?? {};
                return GridView.count(
                  crossAxisCount: 4,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatisticCardWidget(
                      label: 'UMKM Aktif',
                      value: '${stats['total_umkm'] ?? 0}',
                      color: AppColors.purple,
                    ),
                    StatisticCardWidget(
                      label: 'Total Transaksi',
                      value: 'Rp ${_formatCurrency(stats['total_penjualan'] ?? 0)}',
                      color: AppColors.green,
                    ),
                    StatisticCardWidget(
                      label: 'Tenaga Kerja Terserap',
                      value: '${stats['workforce'] ?? 0}',
                      color: AppColors.blue,
                    ),
                    StatisticCardWidget(
                      label: 'Produk Export Ready',
                      value: '${stats['produk_export_ready'] ?? 0}',
                      color: AppColors.amber,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // GROWTH CHARTS
            Row(
              children: [
                Expanded(
                  child: _buildChartCard(
                    title: 'Pertumbuhan UMKM per Kecamatan',
                    height: 200,
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _service.streamDataPerKecamatan(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final data = snapshot.data ?? [];
                        if (data.isEmpty) return const Center(child: Text('Tidak ada data'));
                        
                        final chartData = data.take(6).map((item) {
                          return (
                            label: (item['kecamatan'] as String).split(' ').last,
                            value: (item['umkm_count'] as num).toDouble(),
                            color: AppColors.purple,
                          );
                        }).toList();
                        
                        return ChartBar(data: chartData, maxHeight: 150);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildChartCard(
                    title: 'Total Transaksi per Bulan (Rp Juta)',
                    height: 200,
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _service.streamGrowthData(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final data = snapshot.data ?? [];
                        if (data.isEmpty) return const Center(child: Text('Tidak ada data'));

                        final chartData = data.map((item) {
                          final label = item['month'].toString().substring(5);
                          return (
                            label: label,
                            value: ((item['total'] as num) / 1000000).toDouble(),
                            color: AppColors.green,
                          );
                        }).toList();

                        return ChartBar(data: chartData, maxHeight: 150);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // DATA TABLE
            _buildTableCard(
              title: 'Rekapitulasi per Kecamatan',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticSkeletons() {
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

  Widget _buildErrorWidget(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blueLight,
        border: Border.all(color: AppColors.blue.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Data Tidak Dapat Dimuat',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Menampilkan data mock. Pastikan database Supabase sudah terkoneksi dengan baik.\n\nError: $message',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required double height,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(height: height - 60, child: child),
        ],
      ),
    );
  }

  Widget _buildTableCard({required String title}) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _service.streamDataPerKecamatan(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildTableSkeleton();
        }
        if (snapshot.hasError) {
          return _buildErrorWidget('Gagal memuat data kecamatan');
        }

        final data = snapshot.data ?? [];
        if (data.isEmpty) {
          return _buildEmptyTable();
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            border: Border.all(color: AppColors.borderMed),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray900,
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Export PDF: ${data.length} baris data')),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          children: [
                            Icon(Icons.download_outlined, size: 16, color: AppColors.purple),
                            const SizedBox(width: 6),
                            Text(
                              'Export PDF',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.purple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: MaterialStateColor.resolveWith((_) => AppColors.gray50),
                  headingRowHeight: 44,
                  dataRowHeight: 48,
                  columnSpacing: 20,
                  columns: [
                    DataColumn(
                      label: Text(
                        'Kecamatan',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'UMKM',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Pengrajin',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Total Transaksi',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Export Ready',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Tenaga Kerja',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        'Status',
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray700,
                        ),
                      ),
                    ),
                  ],
                  rows: data.map((row) {
                    return DataRow(
                      cells: [
                        DataCell(Text(row['kecamatan'] ?? '-', style: AppTextStyles.bodySmall)),
                        DataCell(Text('${row['umkm_count'] ?? 0}', style: AppTextStyles.bodySmall)),
                        DataCell(Text('${row['craftsmen_count'] ?? 0}', style: AppTextStyles.bodySmall)),
                        DataCell(Text(row['transaction_total'] ?? '-', style: AppTextStyles.bodySmall)),
                        DataCell(Text('${row['export_ready_count'] ?? 0}', style: AppTextStyles.bodySmall)),
                        DataCell(Text('${row['workforce'] ?? 0}', style: AppTextStyles.bodySmall)),
                        DataCell(
                          StatusBadge(
                            label: row['status'] ?? 'Baik',
                            status: row['status'] ?? 'Baik',
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTableSkeleton() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(5, (_) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SkeletonLoader(width: double.infinity, height: 40),
        )),
      ),
    );
  }

  Widget _buildEmptyTable() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 48, color: AppColors.gray200),
            const SizedBox(height: 12),
            Text(
              'Tidak ada data',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray400),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(dynamic value) {
    if (value == null) return '0';
    final numValue = (value as num).toInt();
    if (numValue >= 1000000) {
      return '${(numValue / 1000000).toStringAsFixed(1)}M';
    } else if (numValue >= 1000) {
      return '${(numValue / 1000).toStringAsFixed(1)}K';
    }
    return '$numValue';
  }
}
