// lib/features/produk/screens/add_product_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/product.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/models/auth_models.dart';
import '../controllers/product_controller.dart';

// ── Formatter: tampilkan angka dengan pemisah ribuan (titik) ─
class _ThousandFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue current) {
    final digits = current.text.replaceAll('.', '');
    if (digits.isEmpty) return current.copyWith(text: '');
    if (int.tryParse(digits) == null) return old;
    final formatted = _separate(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _separate(String s) {
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

// ── Kategori produk kerajinan ────────────────────────────────
const _kKategori = [
  'Tas & Dompet',
  'Anyaman Rotan',
  'Tenun Tradisional',
  'Kerajinan Purun',
  'Kerajinan Bambu',
  'Dekorasi Rumah',
  'Aksesoris Fashion',
  'Sepatu & Sandal',
  'Pakaian',
  'Lainnya',
];

const _kValidExtensions = {'jpg', 'jpeg', 'png'};
const _kMaxImages = 5;

// ════════════════════════════════════════════════════════════════
class AddProductScreen extends StatefulWidget {
  final Product? product;
  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _namaCtrl     = TextEditingController();
  final _deskripsiCtrl = TextEditingController();
  final _hargaCtrl    = TextEditingController();
  final _stokCtrl     = TextEditingController();
  final _beratCtrl    = TextEditingController();

  String?       _selectedKategori;
  List<String>  _existingImages = [];
  final List<XFile> _newImages  = [];
  final _picker = ImagePicker();

  bool _isLoading   = false;
  bool _exportReady = false;
  String _uploadMsg = '';

  // untuk custom kategori saat edit mode yang tidak ada di list
  final List<String> _kategoriList = List.from(_kKategori);

  bool get _isEditMode => widget.product != null;
  int  get _totalImages => _existingImages.length + _newImages.length;

  // ── Init ───────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    if (_isEditMode) _fillFromProduct(widget.product!);
    // Guard: hanya penjual (pengrajin) yang boleh akses form ini
    WidgetsBinding.instance.addPostFrameCallback((_) => _guardSellerOnly());
  }

  void _guardSellerOnly() {
    if (!mounted) return;
    final role = context.read<AuthController>().role;
    if (role != UserRole.seller) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Halaman ini hanya untuk Pengrajin.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          backgroundColor: AppColors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
    }
  }

  void _fillFromProduct(Product p) {
    _namaCtrl.text      = p.nama;
    _deskripsiCtrl.text = p.deskripsi ?? '';
    _hargaCtrl.text     = _ThousandFormatter()
        ._separate(p.harga.toStringAsFixed(0));
    _stokCtrl.text      = p.stok.toString();
    _beratCtrl.text     = (p.beratGram ?? 0).toString();
    _exportReady        = p.exportReady;
    _existingImages     = List<String>.from(p.gambar);

    final cat = p.kategori ?? '';
    if (cat.isNotEmpty) {
      if (!_kategoriList.contains(cat)) _kategoriList.add(cat);
      _selectedKategori = cat;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _deskripsiCtrl.dispose();
    _hargaCtrl.dispose();
    _stokCtrl.dispose();
    _beratCtrl.dispose();
    super.dispose();
  }

  // ── Reset Form ─────────────────────────────────────────────
  void _resetForm() {
    _formKey.currentState?.reset();
    setState(() {
      _namaCtrl.clear();
      _deskripsiCtrl.clear();
      _hargaCtrl.clear();
      _stokCtrl.clear();
      _beratCtrl.clear();
      _selectedKategori = null;
      _existingImages.clear();
      _newImages.clear();
      _exportReady = false;
    });
  }

  // ── Image Picker ───────────────────────────────────────────
  Future<void> _pickImages() async {
    final canAdd = _kMaxImages - _totalImages;
    if (canAdd <= 0) return;

    final picked = await _picker.pickMultiImage(imageQuality: 85);
    if (picked.isEmpty) return;

    final List<XFile> valid   = [];
    final List<String> bad    = [];

    for (final img in picked) {
      final ext = img.name.split('.').last.toLowerCase();
      if (_kValidExtensions.contains(ext)) {
        valid.add(img);
      } else {
        bad.add(img.name);
      }
    }

    final toAdd = valid.take(canAdd).toList();
    setState(() => _newImages.addAll(toAdd));

    if (bad.isNotEmpty) {
      _snack('Format tidak didukung: ${bad.join(", ")}. Gunakan JPG atau PNG.', error: true);
    } else if (valid.length > canAdd) {
      _snack('Hanya $canAdd foto lagi yang bisa ditambahkan (maks. $_kMaxImages).');
    }
  }

  void _removeExisting(int i) => setState(() => _existingImages.removeAt(i));
  void _removeNew(int i)      => setState(() => _newImages.removeAt(i));

  // ── Submit ─────────────────────────────────────────────────
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_totalImages == 0) {
      _snack('Pilih minimal 1 foto produk.', error: true);
      return;
    }

    final ctrl = context.read<ProductController>();
    final hargaRaw = double.parse(_hargaCtrl.text.replaceAll('.', ''));
    final data = {
      'nama_produk':  _namaCtrl.text.trim(),
      'deskripsi':    _deskripsiCtrl.text.trim(),
      'harga':        hargaRaw,
      'stok':         int.parse(_stokCtrl.text.trim()),
      'berat_gram':   int.parse(_beratCtrl.text.trim()),
      'kategori':     _selectedKategori ?? '',
      'export_ready': _exportReady,
    };

    setState(() {
      _isLoading  = true;
      _uploadMsg  = _newImages.isNotEmpty
          ? 'Mengupload ${_newImages.length} foto...'
          : _isEditMode ? 'Menyimpan perubahan...' : 'Menyimpan produk...';
    });

    var success = false;
    try {
      if (_isEditMode) {
        success = await ctrl.updateProduct(
          id: widget.product!.id,
          data: data,
          existingFotoUrls: _existingImages,
          newFotos: _newImages,
        );
      } else {
        data['status'] = 'aktif';
        success = await ctrl.addProduct(data: data, fotos: _newImages);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    if (!mounted) return;
    if (success) {
      if (ctrl.lastAddHadPhotoWarning) {
        await _showSuccessWithPhotoWarningDialog();
      } else {
        await _showSuccessDialog();
      }
      if (mounted) Navigator.of(context).pop(true);
    } else {
      final msg = ctrl.errorMessage ?? 'Gagal menyimpan produk.';
      if (msg.contains('Profil toko tidak ditemukan') ||
          msg.contains('profil toko')) {
        _showProfileIncompleteDialog();
      } else {
        _snack(msg, error: true);
      }
    }
  }

  // ── Dialog: profil toko belum dibuat ─────────────────────────
  void _showProfileIncompleteDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.store_outlined, color: AppColors.amber, size: 22),
            const SizedBox(width: 10),
            Text(
              'Profil Toko Belum Lengkap',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15, fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Text(
          'Untuk menambahkan produk, Anda perlu melengkapi profil toko terlebih dahulu '
          '(nama toko, nomor KTP, dan informasi usaha).',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Nanti',
              style: GoogleFonts.plusJakartaSans(color: AppColors.gray400),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushNamed(AppRoutes.sellerProfileEdit);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Lengkapi Profil',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ── Success Dialog ─────────────────────────────────────────
  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon check dalam lingkaran biru
              Container(
                width: 76, height: 76,
                decoration: const BoxDecoration(
                  color: AppColors.blueLight, shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.blue, size: 46,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _isEditMode ? 'Produk Diperbarui!' : 'Produk Berhasil Ditambahkan!',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17, fontWeight: FontWeight.w700,
                  color: AppColors.gray900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _isEditMode
                    ? 'Perubahan pada produk Anda telah berhasil disimpan.'
                    : 'Produk telah ditambahkan dan langsung tampil di katalog toko.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.gray600, height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: Text(
                    'Lihat Daftar Produk',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (!_isEditMode)
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _resetForm();
                  },
                  child: Text(
                    'Tambah Produk Lain',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, color: AppColors.gray600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Success Dialog: produk tersimpan tapi foto gagal ──────
  Future<void> _showSuccessWithPhotoWarningDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76, height: 76,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF3CD), shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.amber, size: 46,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Produk Tersimpan!',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17, fontWeight: FontWeight.w700,
                  color: AppColors.gray900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Data produk berhasil disimpan, tetapi foto belum bisa diupload '
                'karena storage bucket belum dikonfigurasi.\n\n'
                'Minta administrator untuk menjalankan:\n'
                'supabase/migrations/20260526_ensure_storage_buckets.sql\n'
                'di Supabase Studio → SQL Editor.\n\n'
                'Setelah itu, edit produk ini untuk menambahkan foto.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: AppColors.gray600, height: 1.55,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: Text(
                    'Lihat Daftar Produk',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14, fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── SnackBar helper ────────────────────────────────────────
  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        backgroundColor: error ? AppColors.red : AppColors.blue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          _buildBody(),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.gray900,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        _isEditMode ? 'Edit Produk' : 'Tambah Produk',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.gray900,
        ),
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.borderMed),
      ),
    );
  }

  // ── Body ───────────────────────────────────────────────────
  Widget _buildBody() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPhotoSection(),
          const SizedBox(height: 12),
          _buildInfoSection(),
          const SizedBox(height: 12),
          _buildPriceSection(),
          const SizedBox(height: 12),
          _buildPreferencesSection(),
          const SizedBox(height: 28),
          _buildButtons(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Loading Overlay ────────────────────────────────────────
  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.35),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.blue, strokeWidth: 3),
              const SizedBox(height: 16),
              Text(
                _uploadMsg.isNotEmpty ? _uploadMsg
                    : (_isEditMode ? 'Menyimpan perubahan...' : 'Mengupload produk...'),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gray900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // SECTION WIDGETS
  // ════════════════════════════════════════════════════════════

  // ── Section card wrapper ───────────────────────────────────
  Widget _sectionCard({required String title, String? subtitle, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderMed),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12, offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.gray400),
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // ── Section 1: Foto Produk ─────────────────────────────────
  Widget _buildPhotoSection() {
    return _sectionCard(
      title: 'Foto Produk',
      subtitle: 'Maks. $_kMaxImages foto · Format: JPG, PNG',
      child: _buildImageGrid(),
    );
  }

  Widget _buildImageGrid() {
    final cells = <Widget>[];

    // Existing images
    for (int i = 0; i < _existingImages.length; i++) {
      cells.add(_ImageCell.network(
        url: _existingImages[i],
        onRemove: () => _removeExisting(i),
        isFirst: i == 0,
      ));
    }

    // New images
    for (int i = 0; i < _newImages.length; i++) {
      cells.add(_ImageCell.xfile(
        xfile: _newImages[i],
        onRemove: () => _removeNew(i),
        isFirst: cells.isEmpty,
      ));
    }

    // Add button (if under limit)
    if (_totalImages < _kMaxImages) {
      cells.add(_AddImageCell(
        isEmpty: _totalImages == 0,
        onTap: _pickImages,
      ));
    }

    if (cells.isEmpty) {
      // Should not reach here since _AddImageCell covers it, but fallback
      return _AddImageCell(isEmpty: true, onTap: _pickImages);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 3;
        const gap     = 8.0;
        final cellSize = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cells
              .map((c) => SizedBox(width: cellSize, height: cellSize, child: c))
              .toList(),
        );
      },
    );
  }

  // ── Section 2: Informasi Produk ────────────────────────────
  Widget _buildInfoSection() {
    return _sectionCard(
      title: 'Informasi Produk',
      child: Column(
        children: [
          // Nama Produk
          _buildField(
            controller: _namaCtrl,
            label: 'Nama Produk',
            hint: 'Contoh: Dompet Serat Alam Premium',
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Nama produk wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),

          // Kategori
          _buildKategoriDropdown(),
          const SizedBox(height: 14),

          // Deskripsi
          _buildField(
            controller: _deskripsiCtrl,
            label: 'Deskripsi Produk',
            hint: 'Jelaskan bahan, ukuran, dan keunggulan produk...',
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Deskripsi wajib diisi'
                : null,
          ),
        ],
      ),
    );
  }

  // ── Section 3: Harga & Inventori ──────────────────────────
  Widget _buildPriceSection() {
    return _sectionCard(
      title: 'Harga & Inventori',
      child: Column(
        children: [
          // Harga + Stok (side by side)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildField(
                  controller: _hargaCtrl,
                  label: 'Harga (Rp)',
                  hint: '50.000',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_ThousandFormatter()],
                  prefixIcon: const Icon(Icons.payments_outlined, size: 16, color: AppColors.gray400),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                    final n = double.tryParse(v.replaceAll('.', ''));
                    if (n == null || n <= 0) return 'Harus > 0';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildField(
                  controller: _stokCtrl,
                  label: 'Stok',
                  hint: '10',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  prefixIcon: const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.gray400),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                    final n = int.tryParse(v);
                    if (n == null || n < 0) return 'Harus ≥ 0';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Berat
          _buildField(
            controller: _beratCtrl,
            label: 'Berat Produk (gram)',
            hint: '250',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            prefixIcon: const Icon(Icons.scale_outlined, size: 16, color: AppColors.gray400),
            suffixText: 'gram',
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Berat wajib diisi';
              final n = int.tryParse(v);
              if (n == null || n <= 0) return 'Harus > 0';
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ── Section 4: Preferensi ──────────────────────────────────
  Widget _buildPreferencesSection() {
    return _sectionCard(
      title: 'Preferensi',
      child: Container(
        decoration: BoxDecoration(
          color: _exportReady ? AppColors.blueLight : AppColors.gray50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _exportReady
                ? AppColors.blue.withValues(alpha: 0.3)
                : AppColors.borderMed,
          ),
        ),
        child: SwitchListTile(
          activeThumbColor: AppColors.blue,
          activeTrackColor: AppColors.blueLight,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          title: Text(
            'Siap Ekspor (Export Ready)',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: _exportReady ? AppColors.blueDark : AppColors.gray900,
            ),
          ),
          subtitle: Text(
            'Aktifkan jika produk memenuhi standar pasar luar negeri',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: _exportReady ? AppColors.blueDark : AppColors.gray400,
            ),
          ),
          value: _exportReady,
          onChanged: (v) => setState(() => _exportReady = v),
        ),
      ),
    );
  }

  // ── Buttons ────────────────────────────────────────────────
  Widget _buildButtons() {
    return Column(
      children: [
        // Simpan
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _isLoading ? null : _submitForm,
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: Text(
              _isEditMode ? 'Simpan Perubahan' : 'Simpan Produk',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14, fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.blue,
              disabledBackgroundColor: AppColors.blue.withValues(alpha: 0.6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Reset
        if (!_isEditMode)
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _confirmReset,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                'Reset Form',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14, fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.gray700,
                side: const BorderSide(color: AppColors.borderMed, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmReset() async {
    // Only ask if there's data to lose
    final hasData = _namaCtrl.text.isNotEmpty ||
        _deskripsiCtrl.text.isNotEmpty ||
        _hargaCtrl.text.isNotEmpty ||
        _totalImages > 0;

    if (!hasData) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset Form',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Semua isian akan dikosongkan. Lanjutkan?',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) _resetForm();
  }

  // ════════════════════════════════════════════════════════════
  // SHARED FIELD BUILDER
  // ════════════════════════════════════════════════════════════
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    List<TextInputFormatter>? inputFormatters,
    Widget? prefixIcon,
    String? suffixText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      validator: validator,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray900,
      ),
      decoration: AppInputDecoration.field(
        label: label,
        hint: hint,
        accent: AppColors.blue,
        prefixIcon: prefixIcon,
        suffixIcon: suffixText != null
            ? Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  suffixText,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, color: AppColors.gray400,
                  ),
                ),
              )
            : null,
      ).copyWith(
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }

  Widget _buildKategoriDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedKategori,
      isExpanded: true,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray900,
      ),
      decoration: AppInputDecoration.field(
        label: 'Kategori',
        hint: 'Pilih kategori produk',
        accent: AppColors.blue,
        prefixIcon: const Icon(Icons.category_outlined, size: 16, color: AppColors.gray400),
      ),
      items: _kategoriList
          .map((k) => DropdownMenuItem(value: k, child: Text(k)))
          .toList(),
      onChanged: (v) => setState(() => _selectedKategori = v),
      validator: (v) =>
          (v == null || v.isEmpty) ? 'Kategori wajib dipilih' : null,
    );
  }
}

// ════════════════════════════════════════════════════════════════
// IMAGE CELL WIDGETS
// ════════════════════════════════════════════════════════════════

class _ImageCell extends StatelessWidget {
  final Widget imageWidget;
  final VoidCallback onRemove;
  final bool isFirst;

  const _ImageCell({
    required this.imageWidget,
    required this.onRemove,
    required this.isFirst,
  });

  factory _ImageCell.network({
    required String url,
    required VoidCallback onRemove,
    required bool isFirst,
  }) =>
      _ImageCell(
        imageWidget: Image.network(url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const _BrokenImage()),
        onRemove: onRemove,
        isFirst: isFirst,
      );

  factory _ImageCell.xfile({
    required XFile xfile,
    required VoidCallback onRemove,
    required bool isFirst,
  }) =>
      _ImageCell(
        imageWidget: FutureBuilder<Uint8List>(
          future: xfile.readAsBytes(),
          builder: (_, snap) => snap.hasData
              ? Image.memory(snap.data!, fit: BoxFit.cover)
              : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        onRemove: onRemove,
        isFirst: isFirst,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFirst ? AppColors.blue : AppColors.borderMed,
          width: isFirst ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
            // "Utama" badge on first photo
            if (isFirst)
              Positioned(
                left: 0, right: 0, bottom: 0,
                child: Container(
                  color: AppColors.blue.withValues(alpha: 0.75),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    'UTAMA',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9, fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            // Remove button
            Positioned(
              top: 4, right: 4,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddImageCell extends StatelessWidget {
  final bool isEmpty;
  final VoidCallback onTap;
  const _AddImageCell({required this.isEmpty, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (isEmpty) {
      // Full-width dashed upload zone
      return GestureDetector(
        onTap: onTap,
        child: DashedBorderBox(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_outlined,
                  size: 32, color: AppColors.blue),
              const SizedBox(height: 8),
              Text(
                'Ketuk untuk pilih foto',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.blue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'JPG, PNG  ·  Maks. $_kMaxImages foto',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, color: AppColors.gray400,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Small "+" cell in grid
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.blueLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.blue.withValues(alpha: 0.4)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                size: 22, color: AppColors.blue),
            const SizedBox(height: 4),
            Text(
              'Tambah',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Dashed border container ──────────────────────────────────
class DashedBorderBox extends StatelessWidget {
  final Widget child;
  const DashedBorderBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.blueLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.blue.withValues(alpha: 0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashLen  = 6.0;
    const gapLen   = 4.0;
    const radius   = 12.0;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(radius),
    );
    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double d = 0;
      while (d < metric.length) {
        final end = (d + dashLen).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _BrokenImage extends StatelessWidget {
  const _BrokenImage();
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.gray100,
        child: const Icon(Icons.broken_image_outlined,
            color: AppColors.gray400, size: 28),
      );
}
