import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../pemerintah/services/e_learning_service.dart';

class ELearningScreen extends StatefulWidget {
  const ELearningScreen({super.key});

  @override
  State<ELearningScreen> createState() => _ELearningScreenState();
}

class _ELearningScreenState extends State<ELearningScreen> {
  final _svc = ELearningService();
  String _selectedKategori = 'Semua';
  Map<String, bool> _progressMap = {};
  Map<String, dynamic>? _openedMateri;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final p = await _svc.getProgressMap();
    if (mounted) setState(() => _progressMap = p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text('E-Learning Pengrajin',
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700, color: Colors.white)),
        backgroundColor: AppColors.purple,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: _openedMateri != null
          ? _buildDetailView(_openedMateri!)
          : _buildListView(),
    );
  }

  // ── DAFTAR MATERI ───────────────────────────────
  Widget _buildListView() {
    return Column(
      children: [
        // Progress bar ringkasan
        StreamBuilder<Map<String, bool>>(
          stream: _svc.streamProgressMap(),
          builder: (context, snap) {
            final progress = snap.data ?? _progressMap;
            final done = progress.values.where((v) => v).length;
            final total = progress.length;
            if (total == 0) return const SizedBox.shrink();
            return Container(
              color: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Progres Belajar: $done / $total materi selesai',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.gray700)),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: done / total,
                    backgroundColor: AppColors.gray100,
                    color: AppColors.purple,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            );
          },
        ),

        // Tab kategori
        Container(
          color: AppColors.white,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: kKategoriELearning.map((k) {
                final active = _selectedKategori == k;
                return GestureDetector(
                  onTap: () => setState(() => _selectedKategori = k),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? AppColors.purple : AppColors.gray50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: active ? AppColors.purple : AppColors.borderMed),
                    ),
                    child: Text(k,
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: active ? Colors.white : AppColors.gray700,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Daftar materi
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _svc.streamMateri(
                kategori: _selectedKategori == 'Semua' ? null : _selectedKategori),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: AppColors.purple));
              }
              final list = snap.data ?? [];
              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.school_outlined, size: 56, color: AppColors.gray200),
                      const SizedBox(height: 12),
                      Text('Belum ada materi',
                          style: GoogleFonts.plusJakartaSans(
                              color: AppColors.gray400, fontSize: 14)),
                    ],
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) => _buildMateriCard(list[i]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMateriCard(Map<String, dynamic> m) {
    final id = m['id'] as String;
    final tipe = m['tipe_konten']?.toString() ?? '';
    final selesai = _progressMap[id] == true;
    final accessed = _progressMap.containsKey(id);

    return GestureDetector(
      onTap: () async {
        await _svc.recordAccess(id);
        final updated = await _svc.getProgressMap();
        if (mounted) setState(() { _progressMap = updated; _openedMateri = m; });
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selesai ? AppColors.green.withOpacity(0.4) : AppColors.borderMed),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6, offset: const Offset(0, 2))
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Ikon tipe
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: _tipeColor(tipe).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_tipeIcon(tipe), color: _tipeColor(tipe), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m['judul']?.toString() ?? '-',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.gray900),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        _chip(_tipeLabel(tipe), _tipeColor(tipe)),
                        if (m['kategori'] != null) ...[
                          const SizedBox(width: 6),
                          _chip(m['kategori'].toString(), AppColors.gray400),
                        ],
                      ],
                    ),
                    if (m['deskripsi'] != null && (m['deskripsi'] as String).isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(m['deskripsi'].toString(),
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: AppColors.gray400),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  if (selesai)
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.green, size: 22)
                  else if (accessed)
                    Icon(Icons.play_circle_outline,
                        color: AppColors.purple, size: 22)
                  else
                    Icon(Icons.circle_outlined,
                        color: AppColors.gray200, size: 22),
                  const SizedBox(height: 4),
                  Text(
                    selesai ? 'Selesai' : accessed ? 'Dipelajari' : 'Belum',
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        color: selesai
                            ? AppColors.green
                            : accessed
                                ? AppColors.purple
                                : AppColors.gray400),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── DETAIL MATERI ───────────────────────────────
  Widget _buildDetailView(Map<String, dynamic> m) {
    final id = m['id'] as String;
    final tipe = m['tipe_konten']?.toString() ?? '';
    final selesai = _progressMap[id] == true;

    return Column(
      children: [
        // Header
        Container(
          color: AppColors.white,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () => setState(() => _openedMateri = null),
                    child: const Icon(Icons.arrow_back_ios_rounded,
                        size: 18, color: AppColors.gray700),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(m['judul']?.toString() ?? '',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.gray900)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _chip(_tipeLabel(tipe), _tipeColor(tipe)),
                  if (m['kategori'] != null) ...[
                    const SizedBox(width: 6),
                    _chip(m['kategori'].toString(), AppColors.gray600),
                  ],
                ],
              ),
              if (m['deskripsi'] != null &&
                  (m['deskripsi'] as String).isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(m['deskripsi'].toString(),
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 13, color: AppColors.gray600)),
              ],
            ],
          ),
        ),

        // Konten
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: _buildKonten(m, tipe),
          ),
        ),

        // Tombol Tandai Selesai
        if (!selesai)
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.check_circle_outline),
                label: Text('Tandai Selesai',
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                onPressed: () async {
                  await _svc.markSelesai(id);
                  final updated = await _svc.getProgressMap();
                  if (mounted) setState(() => _progressMap = updated);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Materi "${m['judul']}" ditandai selesai'),
                        backgroundColor: AppColors.green,
                      ),
                    );
                  }
                },
              ),
            ),
          )
        else
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.green, size: 20),
                  const SizedBox(width: 8),
                  Text('Materi Selesai',
                      style: GoogleFonts.plusJakartaSans(
                          color: AppColors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildKonten(Map<String, dynamic> m, String tipe) {
    final url = m['url_konten']?.toString() ?? '';
    final teks = m['konten_teks']?.toString() ?? '';

    if (tipe == 'artikel') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderMed),
        ),
        child: Text(
          teks.isEmpty ? 'Konten artikel belum tersedia.' : teks,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 14, color: AppColors.gray900, height: 1.7),
        ),
      );
    }

    // Video YouTube / upload / PDF / gambar — tampilkan link dan instruksi
    final icon = _tipeIcon(tipe);
    final color = _tipeColor(tipe);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderMed),
      ),
      child: Column(
        children: [
          Icon(icon, size: 56, color: color),
          const SizedBox(height: 12),
          Text(_tipeLabel(tipe),
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 8),
          if (url.isNotEmpty) ...[
            Text('Buka tautan berikut untuk mengakses konten:',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: AppColors.gray600),
                textAlign: TextAlign.center),
            const SizedBox(height: 10),
            SelectableText(
              url,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppColors.blue,
                  decoration: TextDecoration.underline),
              textAlign: TextAlign.center,
            ),
          ] else
            Text('URL konten belum tersedia.',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: AppColors.gray400)),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }

  IconData _tipeIcon(String tipe) {
    switch (tipe) {
      case 'video_youtube': return Icons.play_circle_outline_rounded;
      case 'video_upload':  return Icons.video_file_outlined;
      case 'pdf':           return Icons.picture_as_pdf_outlined;
      case 'gambar':        return Icons.image_outlined;
      default:              return Icons.article_outlined;
    }
  }

  Color _tipeColor(String tipe) {
    switch (tipe) {
      case 'video_youtube': return const Color(0xFFEF4444);
      case 'video_upload':  return AppColors.blue;
      case 'pdf':           return AppColors.amber;
      case 'gambar':        return AppColors.green;
      default:              return AppColors.purple;
    }
  }

  String _tipeLabel(String tipe) {
    switch (tipe) {
      case 'video_youtube': return 'Video YouTube';
      case 'video_upload':  return 'Video Upload';
      case 'pdf':           return 'Dokumen PDF';
      case 'gambar':        return 'Gambar';
      default:              return 'Artikel';
    }
  }
}
