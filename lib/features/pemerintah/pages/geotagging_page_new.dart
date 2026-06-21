import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class GeotaggingPage extends StatefulWidget {
  const GeotaggingPage({super.key});

  @override
  State<GeotaggingPage> createState() => _GeotaggingPageState();
}

class _GeotaggingPageState extends State<GeotaggingPage> {
  final _service = GovernmentService();
  String _selectedKecamatan = 'Semua Kecamatan';
  Map<String, dynamic>? _selectedLocation;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Map area placeholder
            Container(
              height: 300,
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                border: Border.all(color: AppColors.green.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 48, color: AppColors.greenDark),
                    const SizedBox(height: 12),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _service.streamGeotagging(),
                      builder: (context, snapshot) {
                        final count = snapshot.hasData ? snapshot.data!.length : 0;
                        return Column(
                          children: [
                            Text(
                              'Peta Interaktif Kab. Wajo — Google Maps API',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.greenDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$count titik pengrajin terpetakan',
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.green),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Filter dan Data List section
            Row(
              children: [
                Expanded(
                  child: _selectedLocation != null
                      ? _buildDetailPanel(_selectedLocation!)
                      : Container(
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            border: Border.all(color: AppColors.borderMed),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: Text(
                              'Pilih titik di peta untuk melihat detail',
                              style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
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
                          'Daftar Pengrajin',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.gray900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _service.streamGeotagging(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const SkeletonLoader(height: 200);
                            }

                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return Text(
                                'Tidak ada data pengrajin',
                                style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                              );
                            }

                            final locations = snapshot.data!;
                            return SizedBox(
                              height: 300,
                              child: ListView.separated(
                                separatorBuilder: (context, index) => Divider(color: AppColors.borderMed),
                                itemCount: locations.length,
                                itemBuilder: (context, index) {
                                  final location = locations[index];
                                  final nama = location['nama_usaha'] ?? 'N/A';
                                  final kecamatan = location['kecamatan'] ?? 'N/A';
                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        _selectedLocation = location;
                                        _selectedKecamatan = kecamatan;
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            nama,
                                            style: AppTextStyles.bodySmall.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.gray900,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            kecamatan,
                                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailPanel(Map<String, dynamic> location) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Titik',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.gray900,
              ),
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Nama Usaha:', location['nama_usaha']?.toString() ?? 'N/A'),
            _buildDetailRow('Kecamatan:', location['kecamatan']?.toString() ?? 'N/A'),
            _buildDetailRow('Pemilik:', location['nama_pemilik']?.toString() ?? 'N/A'),
            _buildDetailRow('Email:', location['email']?.toString() ?? 'N/A'),
            _buildDetailRow('Telepon:', location['telepon']?.toString() ?? 'N/A'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                onPressed: () {
                  setState(() => _selectedLocation = null);
                },
                child: const Text('Tutup Detail'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.gray700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray900),
          ),
        ],
      ),
    );
  }
}
