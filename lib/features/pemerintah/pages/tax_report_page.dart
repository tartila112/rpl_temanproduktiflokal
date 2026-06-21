import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_saver.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class TaxReportPage extends StatefulWidget {
  const TaxReportPage({super.key});

  @override
  State<TaxReportPage> createState() => _TaxReportPageState();
}

class _TaxReportPageState extends State<TaxReportPage> {
  final _service = GovernmentService();
  late String _selectedYear;
  late final TextEditingController _yearController;

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year.toString();
    _yearController = TextEditingController(text: _selectedYear);
  }

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  void _applyYear() {
    final text = _yearController.text.trim();
    if (text.length == 4 && int.tryParse(text) != null) {
      setState(() => _selectedYear = text);
    }
  }

  String _formatRupiah(double value) {
    if (value <= 0) return 'Rp 0';
    final intVal = value.toInt();
    final str    = intVal.toString();
    final buf    = StringBuffer();
    int count    = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buf.write('.');
      buf.write(str[i]);
      count++;
    }
    return 'Rp ${buf.toString().split('').reversed.join()}';
  }

  // ── EXPORT PDF ────────────────────────────────
  Future<void> _exportPDF(List<Map<String, dynamic>> data) async {
    final doc = pw.Document();

    final headerStyle = pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      fontSize:   10,
    );
    final cellStyle = const pw.TextStyle(fontSize: 9);

    doc.addPage(
      pw.MultiPage(
        pageFormat:  PdfPageFormat.a4,
        margin:      const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('LAPORAN PAJAK',
                  style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text('Teman Produktif Lokal',
                  style: const pw.TextStyle(fontSize: 12)),
              pw.Text('Tahun: $_selectedYear',
                  style: const pw.TextStyle(fontSize: 11)),
              pw.Text(
                'Dicetak: ${DateTime.now().day.toString().padLeft(2,'0')}-'
                '${DateTime.now().month.toString().padLeft(2,'0')}-'
                '${DateTime.now().year}',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(),
          pw.SizedBox(height: 12),

          // Table
          pw.Table.fromTextArray(
            headers: [
              'Periode', 'Transaksi', 'Total Penjualan (Rp)', 'Pajak 3% (Rp)', 'Status',
            ],
            data: data.map((row) {
              final penjualan = (row['total_penjualan'] as num?)?.toDouble() ?? 0;
              final pajak     = (row['total_pajak'] as num?)?.toDouble() ?? 0;
              return [
                row['periode']          ?? '-',
                '${row['jumlah_transaksi'] ?? 0}',
                _formatRupiah(penjualan),
                _formatRupiah(pajak),
                (row['status']?.toString().toUpperCase()) ?? 'PROSES',
              ];
            }).toList(),
            headerStyle:     headerStyle,
            cellStyle:       cellStyle,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1.2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(1.2),
            },
          ),

          pw.SizedBox(height: 12),

          // Ringkasan
          if (data.isNotEmpty) ...[
            pw.Divider(),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Total Transaksi: ${data.fold<int>(0, (s, r) => s + ((r['jumlah_transaksi'] as int?) ?? 0))}',
                    style: headerStyle),
                pw.Text(
                  'Total Pajak Terkumpul: ${_formatRupiah(data.fold<double>(0, (s, r) => s + ((r['total_pajak'] as num?)?.toDouble() ?? 0)))}',
                  style: headerStyle,
                ),
              ],
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: 'laporan_pajak_$_selectedYear.pdf',
    );
  }

  // ── EXPORT CSV ────────────────────────────────
  Future<void> _exportCSV(List<Map<String, dynamic>> data) async {
    final csv = StringBuffer();
    csv.writeln('Periode,Jumlah Transaksi,Total Penjualan (Rp),Pajak 3% (Rp),Status');
    for (final row in data) {
      final penjualan = (row['total_penjualan'] as num?)?.toDouble() ?? 0;
      final pajak     = (row['total_pajak']     as num?)?.toDouble() ?? 0;
      csv.writeln(
        '"${row['periode'] ?? ''}",'
        '${row['jumlah_transaksi'] ?? 0},'
        '${penjualan.toStringAsFixed(0)},'
        '${pajak.toStringAsFixed(0)},'
        '"${row['status'] ?? 'proses'}"',
      );
    }

    final bytes    = utf8.encode(csv.toString());
    final filename = 'laporan_pajak_$_selectedYear.csv';

    try {
      final path = await saveFile(filename, bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(path != null
              ? 'CSV disimpan: $path'
              : 'File CSV diunduh'),
          backgroundColor: AppColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan CSV: $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  // ── DETAIL DIALOG ─────────────────────────────
  void _showDetailPajak(Map<String, dynamic> row) {
    showDialog(
      context: context,
      builder: (_) => _DetailPajakDialog(
        service:         _service,
        periodeRaw:      row['_periode_raw']?.toString() ?? '',
        periodeDisplay:  row['periode']?.toString() ?? '',
        totalPajak:      (row['total_pajak'] as num?)?.toDouble() ?? 0,
        totalPenjualan:  (row['total_penjualan'] as num?)?.toDouble() ?? 0,
        jumlahTransaksi: (row['jumlah_transaksi'] as int?) ?? 0,
        currentStatus:   row['status']?.toString() ?? 'proses',
        formatRupiah:    _formatRupiah,
        onStatusChanged: () => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Statistik real-time
            StreamBuilder<Map<String, dynamic>>(
              stream: _service.streamStatistikPajak(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return GridView.count(
                    crossAxisCount: 4,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: List.generate(4, (_) =>
                        const SkeletonLoader(width: double.infinity, height: 80)),
                  );
                }
                final stats         = snapshot.data ?? {};
                final totalPajak    = (stats['total_pajak']    as num?)?.toDouble() ?? 0;
                final totalTransaksi = stats['total_transaksi'] ?? 0;
                final rataKomisi    = (stats['rata_komisi']    as num?)?.toDouble() ?? 0.03;
                final laporan       = stats['laporan_terakhir']?.toString() ?? '-';

                return GridView.count(
                  crossAxisCount: 4,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatisticCardWidget(
                      label: 'Total Pajak Terkumpul',
                      value: totalPajak >= 1000000
                          ? 'Rp ${(totalPajak / 1000000).toStringAsFixed(1)}jt'
                          : _formatRupiah(totalPajak),
                      color: AppColors.purple,
                    ),
                    StatisticCardWidget(
                      label: 'Transaksi Tercatat',
                      value: '$totalTransaksi',
                      color: AppColors.blue,
                    ),
                    StatisticCardWidget(
                      label: 'Komisi per Transaksi',
                      value: '${(rataKomisi * 100).toStringAsFixed(1)}%',
                      color: AppColors.green,
                    ),
                    StatisticCardWidget(
                      label: 'Laporan Terakhir',
                      value: laporan.isEmpty || laporan == '-' ? '-' : laporan,
                      color: AppColors.amber,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Tabel laporan pajak
            Container(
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
                        'Riwayat Pajak per Bulan $_selectedYear',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray900,
                        ),
                      ),
                      Row(
                        children: [
                          SizedBox(
                            width: 100,
                            height: 32,
                            child: TextField(
                              controller: _yearController,
                              keyboardType: TextInputType.number,
                              maxLength: 4,
                              decoration: InputDecoration(
                                hintText: 'Tahun',
                                hintStyle: AppTextStyles.bodySmall,
                                filled: true,
                                fillColor: AppColors.gray50,
                                counterText: '',
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 6),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide:
                                      BorderSide(color: AppColors.borderMed),
                                ),
                              ),
                              onSubmitted: (_) => _applyYear(),
                              onEditingComplete: _applyYear,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Export PDF
                          StreamBuilder<List<Map<String, dynamic>>>(
                            key: ValueKey('pdf_$_selectedYear'),
                            stream: _service.streamLaporanPajak(tahun: _selectedYear),
                            builder: (_, snap) {
                              final data = snap.data ?? [];
                              return SizedBox(
                                height: 32,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.purple,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6)),
                                  ),
                                  onPressed: data.isEmpty
                                      ? null
                                      : () => _exportPDF(data),
                                  child: const Text('Export PDF',
                                      style: TextStyle(fontSize: 11)),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          // Export Excel (CSV)
                          StreamBuilder<List<Map<String, dynamic>>>(
                            key: ValueKey('csv_$_selectedYear'),
                            stream: _service.streamLaporanPajak(tahun: _selectedYear),
                            builder: (_, snap) {
                              final data = snap.data ?? [];
                              return SizedBox(
                                height: 32,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: AppColors.purple,
                                    side: BorderSide(
                                        color: AppColors.borderMed),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6)),
                                  ),
                                  onPressed: data.isEmpty
                                      ? null
                                      : () => _exportCSV(data),
                                  child: const Text('Export Excel',
                                      style: TextStyle(fontSize: 11)),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    key: ValueKey(_selectedYear),
                    stream: _service.streamLaporanPajak(tahun: _selectedYear),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                          children: List.generate(
                            3,
                            (_) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: SkeletonLoader(
                                  width: double.infinity, height: 48),
                            ),
                          ),
                        );
                      }

                      final data = snapshot.data ?? [];
                      if (data.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_outlined,
                                    size: 48, color: AppColors.gray200),
                                const SizedBox(height: 12),
                                Text(
                                  'Tidak ada data laporan pajak untuk tahun $_selectedYear',
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(color: AppColors.gray400),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateColor.resolveWith(
                              (_) => AppColors.gray50),
                          headingRowHeight: 44,
                          dataRowMinHeight: 48,
                          dataRowMaxHeight: 48,
                          columnSpacing: 20,
                          columns: [
                            DataColumn(
                                label: Text('Periode',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                            DataColumn(
                                label: Text('Jumlah Transaksi',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                            DataColumn(
                                label: Text('Total Penjualan',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                            DataColumn(
                                label: Text('Komisi Pajak (3%)',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                            DataColumn(
                                label: Text('Status',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                            DataColumn(
                                label: Text('Aksi',
                                    style: AppTextStyles.bodySmall.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.gray700))),
                          ],
                          rows: data.map((row) {
                            final totalPenjualan =
                                (row['total_penjualan'] as num?)?.toDouble() ??
                                    0;
                            final totalPajak =
                                (row['total_pajak'] as num?)?.toDouble() ?? 0;
                            final status =
                                row['status']?.toString() ?? 'proses';
                            return DataRow(cells: [
                              DataCell(Text(
                                  row['periode']?.toString() ?? '-',
                                  style: AppTextStyles.bodySmall)),
                              DataCell(Text(
                                  '${row['jumlah_transaksi'] ?? 0} transaksi',
                                  style: AppTextStyles.bodySmall)),
                              DataCell(Text(_formatRupiah(totalPenjualan),
                                  style: AppTextStyles.bodySmall)),
                              DataCell(Text(
                                _formatRupiah(totalPajak),
                                style: AppTextStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.purple),
                              )),
                              DataCell(
                                  StatusBadge(label: status, status: status)),
                              DataCell(
                                SizedBox(
                                  height: 28,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      foregroundColor: AppColors.purple,
                                      side: BorderSide(
                                          color: AppColors.borderMed),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(6)),
                                    ),
                                    onPressed: () => _showDetailPajak(row),
                                    child: const Text('Detail',
                                        style: TextStyle(fontSize: 10)),
                                  ),
                                ),
                              ),
                            ]);
                          }).toList(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Info box
            Container(
              decoration: BoxDecoration(
                color: AppColors.blueLight,
                border:
                    Border.all(color: AppColors.blue.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(12),
              child: Text(
                'Laporan pajak dihitung otomatis dari setiap pesanan yang berstatus selesai. '
                'Pajak 3% dikenakan pada pesanan dengan subtotal ≥ Rp 100.000.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.blue),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// DIALOG DETAIL TRANSAKSI PAJAK
// ═══════════════════════════════════════════════
class _DetailPajakDialog extends StatefulWidget {
  final GovernmentService service;
  final String periodeRaw;
  final String periodeDisplay;
  final double totalPajak;
  final double totalPenjualan;
  final int jumlahTransaksi;
  final String currentStatus;
  final String Function(double) formatRupiah;
  final VoidCallback onStatusChanged;

  const _DetailPajakDialog({
    required this.service,
    required this.periodeRaw,
    required this.periodeDisplay,
    required this.totalPajak,
    required this.totalPenjualan,
    required this.jumlahTransaksi,
    required this.currentStatus,
    required this.formatRupiah,
    required this.onStatusChanged,
  });

  @override
  State<_DetailPajakDialog> createState() => _DetailPajakDialogState();
}

class _DetailPajakDialogState extends State<_DetailPajakDialog> {
  late String _status;
  bool _loading       = true;
  bool _updatingStatus = false;
  List<Map<String, dynamic>> _transaksi = [];

  @override
  void initState() {
    super.initState();
    _status = widget.currentStatus;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (widget.periodeRaw.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    final data =
        await widget.service.getDetailTransaksiPajak(widget.periodeRaw);
    if (mounted) setState(() { _transaksi = data; _loading = false; });
  }

  Future<void> _toggleStatus() async {
    final newStatus = _status == 'tersalur' ? 'proses' : 'tersalur';
    setState(() => _updatingStatus = true);
    try {
      await widget.service.updateStatusLaporan(
        widget.periodeRaw,
        newStatus,
        totalPajak:      widget.totalPajak,
        totalTransaksi:  widget.jumlahTransaksi,
        totalPenjualan:  widget.totalPenjualan,
      );
      setState(() => _status = newStatus);
      widget.onStatusChanged();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal update status: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  String _formatTanggal(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      return '${dt.day.toString().padLeft(2,'0')}/'
             '${dt.month.toString().padLeft(2,'0')}/'
             '${dt.year}  '
             '${dt.hour.toString().padLeft(2,'0')}:'
             '${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTersalur = _status == 'tersalur';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 600),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              decoration: BoxDecoration(
                color: AppColors.purple.withOpacity(0.07),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(Icons.receipt_long, color: AppColors.purple, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Detail Transaksi Pajak — ${widget.periodeDisplay}',
                      style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.gray900),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18),
                    color: AppColors.gray400,
                  ),
                ],
              ),
            ),

            // Ringkasan
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: AppColors.gray50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SummaryChip(
                    label: 'Transaksi',
                    value: '${widget.jumlahTransaksi}',
                    color: AppColors.blue,
                  ),
                  _SummaryChip(
                    label: 'Total Penjualan',
                    value: widget.formatRupiah(widget.totalPenjualan),
                    color: AppColors.green,
                  ),
                  _SummaryChip(
                    label: 'Total Pajak',
                    value: widget.formatRupiah(widget.totalPajak),
                    color: AppColors.purple,
                  ),
                  _SummaryChip(
                    label: 'Status',
                    value: isTersalur ? 'Tersalur' : 'Proses',
                    color: isTersalur ? AppColors.green : AppColors.amber,
                  ),
                ],
              ),
            ),

            // Tabel transaksi
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _transaksi.isEmpty
                      ? Center(
                          child: Text(
                            'Tidak ada data transaksi',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppColors.gray400),
                          ),
                        )
                      : SingleChildScrollView(
                          child: DataTable(
                            headingRowColor: WidgetStateColor.resolveWith(
                                (_) => AppColors.gray100),
                            headingRowHeight: 40,
                            dataRowMinHeight: 44,
                            dataRowMaxHeight: 44,
                            columnSpacing: 16,
                            columns: [
                              DataColumn(
                                  label: Text('Tanggal',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          fontWeight: FontWeight.w600))),
                              DataColumn(
                                  label: Text('Pembeli',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          fontWeight: FontWeight.w600))),
                              DataColumn(
                                  label: Text('Total Harga',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          fontWeight: FontWeight.w600))),
                              DataColumn(
                                  label: Text('Pajak',
                                      style: AppTextStyles.bodySmall.copyWith(
                                          fontWeight: FontWeight.w600))),
                            ],
                            rows: _transaksi.map((t) {
                              final namaPembeli =
                                  (t['users'] as Map?)?['nama']?.toString() ??
                                      'Anonim';
                              final totalHarga =
                                  (t['total_harga'] as num?)?.toDouble() ?? 0;
                              final pajak =
                                  (t['pajak_nominal'] as num?)?.toDouble() ?? 0;
                              final tanggal =
                                  t['created_at']?.toString() ?? '';
                              return DataRow(cells: [
                                DataCell(Text(_formatTanggal(tanggal),
                                    style: AppTextStyles.bodySmall)),
                                DataCell(Text(namaPembeli,
                                    style: AppTextStyles.bodySmall)),
                                DataCell(Text(widget.formatRupiah(totalHarga),
                                    style: AppTextStyles.bodySmall)),
                                DataCell(Text(
                                  widget.formatRupiah(pajak),
                                  style: AppTextStyles.bodySmall.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.purple),
                                )),
                              ]);
                            }).toList(),
                          ),
                        ),
            ),

            // Footer actions
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: AppColors.borderMed)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Tombol tandai tersalur / proses
                  if (widget.periodeRaw.isNotEmpty)
                    _updatingStatus
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isTersalur
                                  ? AppColors.amber
                                  : AppColors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _toggleStatus,
                            icon: Icon(
                              isTersalur
                                  ? Icons.undo_rounded
                                  : Icons.check_circle_outline,
                              size: 16,
                            ),
                            label: Text(
                              isTersalur
                                  ? 'Tandai Proses'
                                  : 'Tandai Tersalur',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;

  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.bodySmall
                .copyWith(color: AppColors.gray400, fontSize: 10)),
        const SizedBox(height: 2),
        Text(value,
            style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w700, color: color, fontSize: 12)),
      ],
    );
  }
}
