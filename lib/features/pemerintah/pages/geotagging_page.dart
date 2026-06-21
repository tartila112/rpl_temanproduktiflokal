import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_theme.dart';
import '../services/government_service.dart';
import '../widgets/government_widgets.dart';

class GeotaggingPage extends StatefulWidget {
  const GeotaggingPage({super.key});

  @override
  State<GeotaggingPage> createState() => _GeotaggingPageState();
}

class _GeotaggingPageState extends State<GeotaggingPage> {
  final _service       = GovernmentService();
  final _mapController = MapController();

  String  _selectedKecamatan       = 'Semua';
  String  _selectedJenisKerajinan  = 'Semua';
  String  _selectedStatus          = 'Semua';
  Map<String, dynamic>? _selectedMarker;
  List<String> _availableKecamatan      = ['Semua'];
  List<String> _availableJenisKerajinan = ['Semua'];

  bool _initialFitDone = false;

  // ── Mode input lokasi ──────────────────────────────────────
  bool _inputMode            = false;
  Map<String, dynamic>? _targetPengrajin;
  LatLng? _pickedLatLng;
  List<Map<String, dynamic>> _tanpaLokasi     = [];
  bool _loadingTanpaLokasi   = false;
  bool _savingLokasi         = false;

  static const _defaultCenter = LatLng(-4.0234, 120.1234);

  @override
  void initState() {
    super.initState();
    _loadFilterOptions();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    final results = await Future.wait([
      _service.getUniqueKecamatan(),
      _service.getUniqueJenisKerajinan(),
    ]);
    if (mounted) {
      setState(() {
        _availableKecamatan      = ['Semua', ...results[0]];
        _availableJenisKerajinan = ['Semua', ...results[1]];
      });
    }
  }

  // ── Filter ─────────────────────────────────────────────────
  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> data) {
    return data.where((loc) {
      if (_selectedKecamatan != 'Semua' &&
          loc['kecamatan'] != _selectedKecamatan) return false;
      if (_selectedJenisKerajinan != 'Semua' &&
          loc['jenis_kerajinan'] != _selectedJenisKerajinan) return false;
      if (_selectedStatus == 'Export Ready' && loc['export_ready'] != true) return false;
      if (_selectedStatus == 'Reguler' && loc['export_ready'] == true) return false;
      return true;
    }).toList();
  }

  // ── Camera: fit semua marker ───────────────────────────────
  void _fitMarkers(List<Map<String, dynamic>> data) {
    final points = <LatLng>[];
    for (final loc in data) {
      final lat = (loc['latitude'] as num?)?.toDouble();
      final lng = (loc['longitude'] as num?)?.toDouble();
      if (lat != null && lng != null) points.add(LatLng(lat, lng));
    }
    if (points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(points.first, 13);
      return;
    }

    double minLat = points.first.latitude, maxLat = points.first.latitude;
    double minLng = points.first.longitude, maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude  < minLat) minLat = p.latitude;
      if (p.latitude  > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng)),
        padding: const EdgeInsets.all(60),
      ),
    );
  }

  // ── Build markers ──────────────────────────────────────────
  List<Marker> _buildMarkersFrom(List<Map<String, dynamic>> data) {
    final result = <Marker>[];
    for (final loc in data) {
      final lat = (loc['latitude'] as num?)?.toDouble();
      final lng = (loc['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;

      final isExportReady = loc['export_ready'] == true;
      final isSelected    = _selectedMarker?['id'] == loc['id'];

      result.add(Marker(
        point:     LatLng(lat, lng),
        width:     40,
        height:    44,
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () => setState(() => _selectedMarker = loc),
          child: Tooltip(
            message: loc['nama_usaha']?.toString() ?? '',
            child: Icon(
              Icons.location_pin,
              size: isSelected ? 44 : 32,
              color: isSelected
                  ? AppColors.amber
                  : (isExportReady ? AppColors.green : AppColors.purple),
              shadows: const [
                Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
          ),
        ),
      ));
    }

    // Marker merah untuk lokasi yang sedang di-pick
    if (_pickedLatLng != null) {
      result.add(Marker(
        point:     _pickedLatLng!,
        width:     40,
        height:    44,
        alignment: Alignment.bottomCenter,
        child: Tooltip(
          message: _targetPengrajin?['nama_usaha'] ?? 'Lokasi Dipilih',
          child: const Icon(
            Icons.location_pin,
            size: 40,
            color: Colors.red,
            shadows: [Shadow(color: Colors.black38, blurRadius: 6)],
          ),
        ),
      ));
    }

    return result;
  }

  // ── Input lokasi ───────────────────────────────────────────
  Future<void> _toggleInputMode() async {
    if (_inputMode) {
      setState(() {
        _inputMode      = false;
        _targetPengrajin = null;
        _pickedLatLng   = null;
        _tanpaLokasi    = [];
      });
    } else {
      setState(() { _loadingTanpaLokasi = true; _inputMode = true; });
      final list = await _service.getPengrajinTanpaLokasi();
      if (mounted) setState(() { _tanpaLokasi = list; _loadingTanpaLokasi = false; });
    }
  }

  void _onMapTapped(LatLng pos) {
    if (!_inputMode || _targetPengrajin == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Pilih pengrajin dari daftar kanan terlebih dahulu'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ));
      return;
    }
    setState(() => _pickedLatLng = pos);
  }

  Future<void> _simpanLokasi() async {
    if (_targetPengrajin == null || _pickedLatLng == null) return;
    setState(() => _savingLokasi = true);
    try {
      await _service.simpanLokasi(
        _targetPengrajin!['id'] as String,
        _pickedLatLng!.latitude,
        _pickedLatLng!.longitude,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Lokasi ${_targetPengrajin!['nama_usaha']} berhasil disimpan'),
        backgroundColor: AppColors.green,
      ));
      final list = await _service.getPengrajinTanpaLokasi();
      if (mounted) {
        setState(() {
          _tanpaLokasi     = list;
          _targetPengrajin = null;
          _pickedLatLng    = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: AppColors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _savingLokasi = false);
    }
  }

  Future<void> _hapusLokasi(String pemilikId, String namaUsaha) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Lokasi'),
        content: Text('Hapus koordinat "$namaUsaha" dari peta?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.hapusLokasi(pemilikId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Lokasi $namaUsaha dihapus'),
        backgroundColor: AppColors.amber));
    setState(() => _selectedMarker = null);
  }

  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Tombol mode input ──────────────────────────────
          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _inputMode ? AppColors.amber : AppColors.purple,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                icon: Icon(
                  _inputMode
                      ? Icons.visibility_outlined
                      : Icons.add_location_alt_outlined,
                  size: 16,
                ),
                label: Text(
                  _inputMode ? 'Keluar Mode Input' : 'Input Lokasi UMKM',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: _toggleInputMode,
              ),
              if (_inputMode) ...[
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.amberLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.amber.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.touch_app_outlined,
                          size: 14, color: AppColors.amber),
                      const SizedBox(width: 6),
                      Text(
                        _targetPengrajin == null
                            ? 'Pilih pengrajin di panel kanan, lalu tap peta'
                            : 'Tap peta untuk tentukan lokasi '
                                '"${_targetPengrajin!['nama_usaha']}"',
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // ── Peta + marker realtime ─────────────────────────
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.streamGeotagging(),
              builder: (context, snapshot) {
                final rawData = snapshot.data ?? [];
                final filtered = _applyFilters(rawData);
                final markers  = _buildMarkersFrom(filtered);

                // Auto-fit saat data pertama kali muncul
                if (!_initialFitDone && filtered.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _fitMarkers(filtered);
                      setState(() => _initialFitDone = true);
                    }
                  });
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    rawData.isEmpty) {
                  return _buildLoadingBox();
                }
                if (snapshot.hasError) {
                  return _buildErrorBox(snapshot.error.toString());
                }

                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _inputMode
                          ? AppColors.amber
                          : AppColors.borderMed,
                      width: _inputMode ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _defaultCenter,
                      initialZoom: 10.0,
                      maxZoom: 19.0,
                      minZoom: 4.0,
                      onTap: _inputMode
                          ? (_, latlng) => _onMapTapped(latlng)
                          : null,
                    ),
                    children: [
                      // Tile layer OpenStreetMap (gratis, tanpa API key)
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName:
                            'com.rpl.temanproduktiflokal',
                        maxZoom: 19,
                        tileBuilder: _inputMode
                            ? (ctx, child, tile) => ColorFiltered(
                                  colorFilter: const ColorFilter.matrix([
                                    0.95, 0, 0, 0, 0,
                                    0, 0.95, 0, 0, 0,
                                    0, 0, 0.95, 0, 0,
                                    0, 0, 0,   1, 0,
                                  ]),
                                  child: child,
                                )
                            : null,
                      ),

                      // Marker layer
                      MarkerLayer(
                        markers: markers,
                        rotate: false,
                      ),

                      // Attribution OSM
                      const RichAttributionWidget(
                        attributions: [
                          TextSourceAttribution('OpenStreetMap contributors'),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // ── Panel bawah ───────────────────────────────────
          SizedBox(
            height: _inputMode ? 280 : 220,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildDetailPanel()),
                const SizedBox(width: 16),
                SizedBox(
                  width: 300,
                  child:
                      _inputMode ? _buildInputPanel() : _buildFilterPanel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Loading / error states ─────────────────────────────────
  Widget _buildLoadingBox() => Container(
        decoration: BoxDecoration(
          color: AppColors.greenLight,
          border: Border.all(color: AppColors.green.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
            child: CircularProgressIndicator(color: AppColors.purple)),
      );

  Widget _buildErrorBox(String error) => Container(
        decoration: BoxDecoration(
          color: AppColors.redLight,
          border: Border.all(color: AppColors.red.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 40, color: AppColors.red),
              const SizedBox(height: 8),
              Text('Gagal memuat peta',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.red)),
              const SizedBox(height: 4),
              Text(error,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.red),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  // ── Panel detail marker ────────────────────────────────────
  Widget _buildDetailPanel() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: _selectedMarker == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.touch_app_outlined,
                      size: 36, color: AppColors.gray200),
                  const SizedBox(height: 8),
                  Text(
                    'Klik marker di peta untuk melihat detail',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.gray400),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              child: _buildDetailContent(_selectedMarker!)),
    );
  }

  Widget _buildDetailContent(Map<String, dynamic> loc) {
    final isExportReady = loc['export_ready'] == true;
    final userName = (loc['users'] as Map?)?['nama']?.toString() ?? '-';
    final jumlahProduk = loc['jumlah_produk'] ?? 0;
    final pemilikId  = loc['id']?.toString() ?? '';
    final namaUsaha  = loc['nama_usaha']?.toString() ?? '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Detail Pengrajin',
              style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600, color: AppColors.gray900),
            ),
            Row(
              children: [
                StatusBadge(
                  label: isExportReady ? 'Export Ready' : 'Reguler',
                  status: isExportReady ? 'Aktif' : 'Pending',
                ),
                const SizedBox(width: 6),
                // Tombol hapus lokasi
                Tooltip(
                  message: 'Hapus lokasi dari peta',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: pemilikId.isEmpty
                        ? null
                        : () => _hapusLokasi(pemilikId, namaUsaha),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.location_off_outlined,
                          size: 16, color: AppColors.red),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        _detailRow('Nama Usaha',      namaUsaha),
        _detailRow('Pemilik',         userName),
        _detailRow('Jenis Kerajinan', loc['jenis_kerajinan']?.toString() ?? '-'),
        _detailRow('Kecamatan',       loc['kecamatan']?.toString() ?? '-'),
        _detailRow('Alamat',          loc['alamat']?.toString() ?? '-'),
        _detailRow('Tenaga Kerja',    '${loc['jumlah_karyawan'] ?? 0} orang'),
        _detailRow('Jumlah Produk',   '$jumlahProduk produk'),
        _detailRow(
          'Status',
          loc['status_verivikasi'] == 'terverifikasi'
              ? 'Terverifikasi'
              : 'Belum Terverifikasi',
        ),
        _detailRow(
          'Koordinat',
          '${(loc['latitude'] as num?)?.toStringAsFixed(5) ?? '-'}, '
          '${(loc['longitude'] as num?)?.toStringAsFixed(5) ?? '-'}',
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.gray400)),
          ),
          Expanded(
            child: Text(value,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.gray900)),
          ),
        ],
      ),
    );
  }

  // ── Filter + statistik ─────────────────────────────────────
  Widget _buildFilterPanel() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.borderMed),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(14),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _service.streamGeotagging(),
        builder: (context, snapshot) {
          final filtered = _applyFilters(snapshot.data ?? []);
          final exportReadyCount =
              filtered.where((e) => e['export_ready'] == true).length;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filter Peta',
                    style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.gray900)),
                const SizedBox(height: 10),

                _buildDropdown(
                    'Kecamatan',
                    _availableKecamatan,
                    _selectedKecamatan,
                    (v) => setState(() {
                          _selectedKecamatan = v!;
                          _selectedMarker    = null;
                          _initialFitDone    = false;
                        })),
                const SizedBox(height: 8),

                _buildDropdown(
                    'Jenis Kerajinan',
                    _availableJenisKerajinan,
                    _selectedJenisKerajinan,
                    (v) => setState(() {
                          _selectedJenisKerajinan = v!;
                          _selectedMarker         = null;
                          _initialFitDone         = false;
                        })),
                const SizedBox(height: 8),

                _buildDropdown(
                    'Status',
                    const ['Semua', 'Export Ready', 'Reguler'],
                    _selectedStatus,
                    (v) => setState(() {
                          _selectedStatus = v!;
                          _selectedMarker = null;
                          _initialFitDone = false;
                        })),
                const SizedBox(height: 10),

                // Tombol fit markers
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.purple,
                      side: BorderSide(color: AppColors.purple),
                      padding:
                          const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    icon: const Icon(Icons.center_focus_strong, size: 14),
                    label: const Text('Sesuaikan Tampilan',
                        style: TextStyle(fontSize: 11)),
                    onPressed: () => _fitMarkers(filtered),
                  ),
                ),
                const SizedBox(height: 10),

                // Legenda
                Text('Legenda',
                    style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.gray700)),
                const SizedBox(height: 4),
                _legendItem(Icons.location_pin, AppColors.green,
                    'Export Ready'),
                _legendItem(Icons.location_pin, AppColors.purple,
                    'Pengrajin Reguler'),
                _legendItem(Icons.location_pin, AppColors.amber,
                    'Sedang Dipilih'),
                const SizedBox(height: 10),

                // Statistik
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.purple.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Pengrajin: ${filtered.length}',
                          style: AppTextStyles.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.purple)),
                      const SizedBox(height: 2),
                      Text('Export Ready: $exportReadyCount',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.green)),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Panel input lokasi ─────────────────────────────────────
  Widget _buildInputPanel() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.amber, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.add_location_alt_outlined,
                  size: 16, color: AppColors.amber),
              const SizedBox(width: 6),
              Text('Input Lokasi UMKM',
                  style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.amber)),
            ],
          ),
          const SizedBox(height: 8),

          // Konfirmasi koordinat yang sudah dipick
          if (_pickedLatLng != null && _targetPengrajin != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(6),
                border:
                    Border.all(color: AppColors.green.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _targetPengrajin!['nama_usaha']?.toString() ?? '-',
                    style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.gray900),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '📍 ${_pickedLatLng!.latitude.toStringAsFixed(5)}, '
                    '${_pickedLatLng!.longitude.toStringAsFixed(5)}',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.green),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.green,
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed:
                              _savingLokasi ? null : _simpanLokasi,
                          child: _savingLokasi
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white))
                              : const Text('Simpan',
                                  style: TextStyle(fontSize: 11)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.gray600,
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => setState(() {
                          _pickedLatLng    = null;
                          _targetPengrajin = null;
                        }),
                        child: const Text('Batal',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Daftar pengrajin belum dipetakan
          Expanded(
            child: _loadingTanpaLokasi
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.amber))
                : _tanpaLokasi.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline,
                                size: 32, color: AppColors.green),
                            const SizedBox(height: 6),
                            Text(
                              'Semua pengrajin sudah dipetakan!',
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.gray400),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_tanpaLokasi.length} pengrajin belum dipetakan:',
                            style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.gray600,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: ListView.separated(
                              itemCount: _tanpaLokasi.length,
                              separatorBuilder: (_, __) => Divider(
                                  color: AppColors.borderMed, height: 1),
                              itemBuilder: (ctx, i) {
                                final p = _tanpaLokasi[i];
                                final isSelected =
                                    _targetPengrajin?['id'] == p['id'];
                                return InkWell(
                                  onTap: () => setState(() {
                                    _targetPengrajin =
                                        isSelected ? null : p;
                                    _pickedLatLng = null;
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8, horizontal: 6),
                                    color: isSelected
                                        ? AppColors.amberLight
                                        : Colors.transparent,
                                    child: Row(
                                      children: [
                                        Icon(
                                          isSelected
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_unchecked,
                                          size: 16,
                                          color: isSelected
                                              ? AppColors.amber
                                              : AppColors.gray400,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p['nama_usaha']
                                                        ?.toString() ??
                                                    '-',
                                                style: AppTextStyles
                                                    .bodySmall
                                                    .copyWith(
                                                  fontWeight:
                                                      FontWeight.w600,
                                                  color:
                                                      AppColors.gray900,
                                                ),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${p['jenis_kerajinan'] ?? '-'} · '
                                                '${p['kecamatan'] ?? '-'}',
                                                style: AppTextStyles
                                                    .bodySmall
                                                    .copyWith(
                                                  fontSize: 10,
                                                  color: AppColors.gray400,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  // ── Helper widgets ─────────────────────────────────────────
  Widget _buildDropdown(
    String label,
    List<String> items,
    String value,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w500, color: AppColors.gray700)),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.borderMed),
            borderRadius: BorderRadius.circular(6),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: items
                  .map((k) => DropdownMenuItem(
                        value: k,
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(k,
                              style: AppTextStyles.bodySmall),
                        ),
                      ))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendItem(IconData icon, Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(label,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.gray700)),
        ],
      ),
    );
  }
}
