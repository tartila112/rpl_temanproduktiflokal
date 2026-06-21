import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class VerificationPage extends StatefulWidget {
  const VerificationPage({super.key});

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  final _service = GovernmentService();
  String _selectedTab = 'pending';

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tabs with real counts
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _service.streamPengrajinByVerificationStatus('pending'),
                builder: (context, snapshot) {
                  final pending = snapshot.data?.length ?? 0;
                  return Row(
                    children: [
                      _buildTab('Menunggu Verifikasi ($pending)',
                          isActive: _selectedTab == 'pending',
                          onTap: () => setState(() => _selectedTab = 'pending')),
                      _buildTab('Disetujui',
                          isActive: _selectedTab == 'disetujui',
                          onTap: () => setState(() => _selectedTab = 'disetujui')),
                      _buildTab('Ditolak',
                          isActive: _selectedTab == 'ditolak',
                          onTap: () => setState(() => _selectedTab = 'ditolak')),
                      _buildTab('Semua',
                          isActive: _selectedTab == 'semua',
                          onTap: () => setState(() => _selectedTab = 'semua')),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Verification Cards - REAL-TIME
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.streamPengrajinByVerificationStatus(_selectedTab),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingCards();
                }
                if (snapshot.hasError) {
                  return _buildErrorWidget(snapshot.error.toString());
                }

                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return _buildEmptyState();
                }

                return Column(
                  children: items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildVerificationCard(item),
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

  Widget _buildTab(
    String label, {
    bool isActive = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: isActive ? AppColors.purple : AppColors.gray400,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(top: 4),
                height: 2,
                width: 60,
                color: AppColors.purple,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerificationCard(Map<String, dynamic> data) {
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
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.person, color: AppColors.purple),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['nama_usaha'] ?? 'Unknown',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.gray900,
                      ),
                    ),
                    Text(
                      '${data['jenis_kerajinan'] ?? '-'} · ${data['kecamatan'] ?? '-'}',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildBadge(
                          label: 'KTP Tersedia',
                          active: data['nomor_ktp'] != null && (data['nomor_ktp'] as String).isNotEmpty,
                          activeColor: AppColors.amber,
                        ),
                        const SizedBox(width: 6),
                        _buildBadge(
                          label: 'Foto KTP',
                          active: data['ktp_foto_url'] != null && (data['ktp_foto_url'] as String).isNotEmpty,
                          activeColor: AppColors.blue,
                        ),
                        const SizedBox(width: 6),
                        _buildBadge(
                          label: 'Data Usaha Lengkap',
                          active: data['jenis_kerajinan'] != null &&
                              data['alamat_usaha'] != null &&
                              data['kecamatan'] != null,
                          activeColor: AppColors.green,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (data['status_verivikasi'] == 'pending' || data['status_verivikasi'] == 'menunggu')
                Column(
                  children: [
                    SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => _approveVerification(data),
                        child: const Text('✓ Setujui', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.redLight,
                          foregroundColor: AppColors.red,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () => _rejectVerification(data),
                        child: const Text('✗ Tolak', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 36,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.gray700,
                          side: BorderSide(color: AppColors.borderMed),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: () {},
                        child: const Text('Detail', style: TextStyle(fontSize: 11)),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: data['status_verivikasi'] == 'terverifikasi' ? AppColors.greenLight : AppColors.redLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    data['status_verivikasi'] == 'terverifikasi' ? 'Disetujui' : 'Ditolak',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: data['status_verivikasi'] == 'terverifikasi' ? AppColors.green : AppColors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.gray50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checklist Verifikasi Kurator',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.gray700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    'KTP Valid',
                    'Foto Produk Layak Jual',
                    'Deskripsi Lengkap',
                    'Harga Wajar Pasar',
                    'Bahan Baku Tercantum',
                    'Traceability Terisi',
                  ].map((item) {
                    return SizedBox(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: true,
                            onChanged: (_) {},
                            fillColor: MaterialStateColor.resolveWith((_) => AppColors.green),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item,
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Isi catatan jika ada revisi...',
                    hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                    filled: true,
                    fillColor: AppColors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: AppColors.borderMed),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  maxLines: 2,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Future<void> _approveVerification(Map<String, dynamic> data) async {
    try {
      await _service.verifikasiPengrajin(
        data['id'],
        'terverifikasi',
        catatan: 'Disetujui oleh kurator',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${data['nama_usaha']} telah diverifikasi')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _rejectVerification(Map<String, dynamic> data) async {
    String? reason;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Tolak Verifikasi', style: AppTextStyles.displaySmall),
        content: TextField(
          decoration: InputDecoration(
            hintText: 'Alasan penolakan...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          ),
          maxLines: 3,
          onChanged: (value) => reason = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _service.verifikasiPengrajin(
                  data['id'],
                  'ditolak',
                  catatan: reason ?? 'Ditolak oleh kurator',
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${data['nama_usaha']} ditolak')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: ${e.toString()}')),
                  );
                }
              }
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({required String label, required bool active, required Color activeColor}) {
    final color = active ? activeColor : AppColors.gray200;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildLoadingCards() {
    return Column(
      children: List.generate(3, (_) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SkeletonLoader(width: double.infinity, height: 120),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: AppColors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Error memuat data',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.red),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
              'Tidak ada verifikasi pending',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray400),
            ),
          ],
        ),
      ),
    );
  }

}
