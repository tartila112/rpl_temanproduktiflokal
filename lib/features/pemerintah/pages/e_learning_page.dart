import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/e_learning_service.dart';
import '../widgets/government_widgets.dart';

class ELearningPage extends StatefulWidget {
  const ELearningPage({super.key});

  @override
  State<ELearningPage> createState() => _ELearningPageState();
}

class _ELearningPageState extends State<ELearningPage> {
  final _svc = ELearningService();
  String _selectedKategori = 'Semua';

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Statistik ─────────────────────────────
            StreamBuilder<Map<String, dynamic>>(
              stream: _svc.streamStatistik(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return GridView.count(
                    crossAxisCount: 3,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(3, (_) => const SkeletonLoader(width: double.infinity, height: 80)),
                  );
                }
                final s = snap.data ?? {};
                return GridView.count(
                  crossAxisCount: 3,
                  childAspectRatio: 1.5,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatisticCardWidget(
                      label: 'Total Materi',
                      value: '${s['total_materi'] ?? 0}',
                      color: AppColors.purple,
                    ),
                    StatisticCardWidget(
                      label: 'Pengrajin Mengakses',
                      value: '${s['total_pengrajin_akses'] ?? 0}',
                      color: AppColors.blue,
                    ),
                    StatisticCardWidget(
                      label: 'Materi Terpopuler',
                      value: (s['materi_terpopuler'] ?? '-').toString(),
                      color: AppColors.green,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // ── Toolbar ───────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Tab kategori
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: kKategoriELearning.map((k) {
                      final active = _selectedKategori == k;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedKategori = k),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: active ? AppColors.purple : AppColors.white,
                            border: Border.all(
                              color: active ? AppColors.purple : AppColors.borderMed,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            k,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: active ? Colors.white : AppColors.gray700,
                              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Tombol tambah
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Materi'),
                  onPressed: () => _showMateriDialog(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Daftar Materi ─────────────────────────
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _svc.streamAllMateri(
                  kategori: _selectedKategori == 'Semua' ? null : _selectedKategori),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return Column(
                    children: List.generate(3, (_) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SkeletonLoader(width: double.infinity, height: 72),
                    )),
                  );
                }
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return _buildEmpty();
                }
                return Column(
                  children: list.map((m) => _buildMateriTile(context, m)).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.school_outlined, size: 48, color: AppColors.gray200),
            const SizedBox(height: 12),
            Text('Belum ada materi',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.gray400)),
            const SizedBox(height: 4),
            Text('Klik "Tambah Materi" untuk mulai membuat konten e-learning.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildMateriTile(BuildContext context, Map<String, dynamic> m) {
    final isArsip = m['arsip'] == true;
    final tipe = m['tipe_konten']?.toString() ?? '-';
    final label = kTipeKontenLabel[tipe] ?? tipe;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isArsip ? AppColors.gray50 : AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _tipeColor(tipe).withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_tipeIcon(tipe), color: _tipeColor(tipe), size: 22),
        ),
        title: Text(
          m['judul']?.toString() ?? '-',
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: isArsip ? AppColors.gray400 : AppColors.gray900,
          ),
        ),
        subtitle: Row(
          children: [
            StatusBadge(label: label, status: 'aktif'),
            if (m['kategori'] != null) ...[
              const SizedBox(width: 6),
              StatusBadge(label: m['kategori'].toString(), status: 'Pending'),
            ],
            if (isArsip) ...[
              const SizedBox(width: 6),
              StatusBadge(label: 'Diarsipkan', status: 'Nonaktif'),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _iconBtn(
              Icons.edit_outlined,
              AppColors.blue,
              () => _showMateriDialog(context, existing: m),
            ),
            const SizedBox(width: 4),
            _iconBtn(
              isArsip ? Icons.unarchive_outlined : Icons.archive_outlined,
              AppColors.amber,
              () async {
                await _svc.toggleArsip(m['id'], !isArsip);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(isArsip ? 'Materi dipulihkan' : 'Materi diarsipkan'),
                    backgroundColor: AppColors.amber,
                  ));
                }
              },
            ),
            const SizedBox(width: 4),
            _iconBtn(Icons.delete_outline, AppColors.red, () => _confirmDelete(context, m)),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  // ── DIALOG TAMBAH / EDIT ────────────────────────
  void _showMateriDialog(BuildContext context, {Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final judulCtrl = TextEditingController(text: existing?['judul'] ?? '');
    final deskCtrl = TextEditingController(text: existing?['deskripsi'] ?? '');
    final urlCtrl = TextEditingController(text: existing?['url_konten'] ?? '');
    final teksCtrl = TextEditingController(text: existing?['konten_teks'] ?? '');
    String tipe = existing?['tipe_konten'] ?? 'artikel';
    String kategori = existing?['kategori'] ?? kKategoriELearning[1];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text(isEdit ? 'Edit Materi' : 'Tambah Materi',
              style: AppTextStyles.displaySmall),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dialogField('Judul Materi', judulCtrl, hint: 'Judul konten pembelajaran'),
                  const SizedBox(height: 12),
                  _dialogField('Deskripsi', deskCtrl, hint: 'Deskripsi singkat', maxLines: 2),
                  const SizedBox(height: 12),
                  // Tipe konten
                  Text('Tipe Konten', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: kTipeKonten.map((t) {
                      final selected = tipe == t;
                      return ChoiceChip(
                        label: Text(kTipeKontenLabel[t] ?? t, style: AppTextStyles.bodySmall),
                        selected: selected,
                        selectedColor: AppColors.purple,
                        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.gray700),
                        onSelected: (_) => setDlg(() => tipe = t),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  // Kategori
                  Text('Kategori', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray700)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: kategori,
                    decoration: InputDecoration(
                      filled: true, fillColor: AppColors.gray50,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppColors.borderMed)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: kKategoriELearning.skip(1).map((k) => DropdownMenuItem(value: k, child: Text(k, style: AppTextStyles.bodySmall))).toList(),
                    onChanged: (v) { if (v != null) setDlg(() => kategori = v); },
                  ),
                  const SizedBox(height: 12),
                  if (tipe == 'artikel')
                    _dialogField('Konten Artikel', teksCtrl, hint: 'Tulis artikel di sini...', maxLines: 5)
                  else
                    _dialogField('URL Konten', urlCtrl, hint: tipe == 'video_youtube' ? 'https://youtube.com/watch?v=...' : 'URL file atau embed'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                if (judulCtrl.text.trim().isEmpty) return;
                final data = {
                  'judul': judulCtrl.text.trim(),
                  'deskripsi': deskCtrl.text.trim(),
                  'tipe_konten': tipe,
                  'kategori': kategori,
                  'url_konten': urlCtrl.text.trim().isEmpty ? null : urlCtrl.text.trim(),
                  'konten_teks': teksCtrl.text.trim().isEmpty ? null : teksCtrl.text.trim(),
                };
                try {
                  if (isEdit) {
                    await _svc.updateMateri(existing['id'], data);
                  } else {
                    await _svc.createMateri(data);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(isEdit ? 'Materi diperbarui' : 'Materi berhasil ditambahkan'),
                      backgroundColor: AppColors.green,
                    ));
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                      content: Text('Gagal: $e'),
                      backgroundColor: AppColors.red,
                    ));
                  }
                }
              },
              child: Text(isEdit ? 'Simpan' : 'Tambahkan',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogField(String label, TextEditingController ctrl,
      {String? hint, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600, color: AppColors.gray700)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400),
            filled: true,
            fillColor: AppColors.gray50,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.borderMed)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, Map<String, dynamic> m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Hapus Materi', style: AppTextStyles.displaySmall.copyWith(color: AppColors.red)),
        content: Text('Hapus "${m['judul']}"? Tindakan ini tidak dapat dibatalkan.',
            style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: AppTextStyles.bodySmall.copyWith(color: AppColors.gray400)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _svc.deleteMateri(m['id']);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('"${m['judul']}" dihapus'),
            backgroundColor: AppColors.red,
          ));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Gagal hapus: $e'),
            backgroundColor: AppColors.red,
          ));
        }
      }
    }
  }

  IconData _tipeIcon(String tipe) {
    switch (tipe) {
      case 'video_youtube': return Icons.play_circle_outline;
      case 'video_upload':  return Icons.video_file_outlined;
      case 'pdf':           return Icons.picture_as_pdf_outlined;
      case 'gambar':        return Icons.image_outlined;
      default:              return Icons.article_outlined;
    }
  }

  Color _tipeColor(String tipe) {
    switch (tipe) {
      case 'video_youtube': return AppColors.red;
      case 'video_upload':  return AppColors.blue;
      case 'pdf':           return AppColors.amber;
      case 'gambar':        return AppColors.green;
      default:              return AppColors.purple;
    }
  }
}
