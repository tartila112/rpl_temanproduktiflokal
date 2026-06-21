import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../models/address_model.dart';
import '../services/address_service.dart';

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final _svc = AddressService();
  late Future<List<AlamatPengiriman>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => setState(() { _future = _svc.getAddresses(); });

  Future<void> _setDefault(AlamatPengiriman addr) async {
    try {
      await _svc.setDefault(addr.id);
      _reload();
    } catch (e) {
      _snack('Gagal mengubah alamat utama: $e', isError: true);
    }
  }

  Future<void> _delete(AlamatPengiriman addr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Hapus Alamat',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        content: Text('Alamat ${addr.namaPenerima} akan dihapus.',
            style: GoogleFonts.plusJakartaSans(fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await _svc.deleteAddress(addr.id);
        _reload();
      } catch (e) {
        _snack('Gagal menghapus alamat: $e', isError: true);
      }
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.red : AppColors.green,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text('Alamat Pengiriman',
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700, color: Colors.white)),
        backgroundColor: AppColors.green,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.green,
        onPressed: () async {
          await _showAddressForm(context);
          _reload();
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text('Tambah Alamat',
            style: GoogleFonts.plusJakartaSans(
                color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: FutureBuilder<List<AlamatPengiriman>>(
        future: _future,
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Gagal memuat alamat: ${snap.error}'));
          }
          final addrs = snap.data ?? [];
          if (addrs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_off_outlined,
                      size: 72, color: AppColors.gray400),
                  const SizedBox(height: 16),
                  Text('Belum ada alamat',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray700)),
                  const SizedBox(height: 8),
                  Text('Tambahkan alamat pengiriman Anda',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 13, color: AppColors.gray600)),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: addrs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _AddressCard(
              address: addrs[i],
              onSetDefault: () => _setDefault(addrs[i]),
              onEdit: () async {
                await _showAddressForm(context, existing: addrs[i]);
                _reload();
              },
              onDelete: () => _delete(addrs[i]),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddressForm(BuildContext context,
      {AlamatPengiriman? existing}) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddressFormSheet(
        existing: existing,
        onSave: (data, isDefault) async {
          if (existing == null) {
            await _svc.addAddress(
              namaPenerima: data['nama_penerima']!,
              noHp: data['no_hp']!,
              provinsi: data['provinsi']!,
              kota: data['kota']!,
              kecamatan: data['kecamatan']!,
              kodePos: data['kode_pos']!,
              alamatLengkap: data['alamat_lengkap']!,
              isDefault: isDefault,
            );
          } else {
            await _svc.updateAddress(
              id: existing.id,
              namaPenerima: data['nama_penerima']!,
              noHp: data['no_hp']!,
              provinsi: data['provinsi']!,
              kota: data['kota']!,
              kecamatan: data['kecamatan']!,
              kodePos: data['kode_pos']!,
              alamatLengkap: data['alamat_lengkap']!,
              isDefault: isDefault,
            );
          }
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Address Card
// ════════════════════════════════════════════════
class _AddressCard extends StatelessWidget {
  final AlamatPengiriman address;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AddressCard({
    required this.address,
    required this.onSetDefault,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: address.isDefault ? AppColors.green : const Color(0xFFE5E7EB),
          width: address.isDefault ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(address.namaPenerima,
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.greenLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('Utama',
                            style: GoogleFonts.plusJakartaSans(
                                color: AppColors.green,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'default') onSetDefault();
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  if (!address.isDefault)
                    PopupMenuItem(
                      value: 'default',
                      child: Row(children: [
                        const Icon(Icons.star_outline, size: 18),
                        const SizedBox(width: 8),
                        Text('Jadikan Utama',
                            style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                      ]),
                    ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      const Icon(Icons.edit_outlined, size: 18),
                      const SizedBox(width: 8),
                      Text('Edit',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      const Icon(Icons.delete_outline,
                          size: 18, color: AppColors.red),
                      const SizedBox(width: 8),
                      Text('Hapus',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 13, color: AppColors.red)),
                    ]),
                  ),
                ],
                child: const Icon(Icons.more_vert, color: AppColors.gray600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(address.noHp,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.gray600)),
          const SizedBox(height: 6),
          Text(address.ringkasan,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 13, color: AppColors.gray700),
              maxLines: 3,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!address.isDefault)
                OutlinedButton(
                  onPressed: onSetDefault,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.green,
                    side: const BorderSide(color: AppColors.green),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Jadikan Utama',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 14),
                label: Text('Edit',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: AppColors.blue),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════
// Address Form Bottom Sheet
// ════════════════════════════════════════════════
class _AddressFormSheet extends StatefulWidget {
  final AlamatPengiriman? existing;
  final Future<void> Function(Map<String, String> data, bool isDefault) onSave;

  const _AddressFormSheet({this.existing, required this.onSave});

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _hpCtrl;
  late final TextEditingController _provCtrl;
  late final TextEditingController _kotaCtrl;
  late final TextEditingController _kecCtrl;
  late final TextEditingController _posCtrl;
  late final TextEditingController _addrCtrl;
  bool _isDefault = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _namaCtrl = TextEditingController(text: e?.namaPenerima ?? '');
    _hpCtrl   = TextEditingController(text: e?.noHp ?? '');
    _provCtrl = TextEditingController(text: e?.provinsi ?? '');
    _kotaCtrl = TextEditingController(text: e?.kota ?? '');
    _kecCtrl  = TextEditingController(text: e?.kecamatan ?? '');
    _posCtrl  = TextEditingController(text: e?.kodePos ?? '');
    _addrCtrl = TextEditingController(text: e?.alamatLengkap ?? '');
    _isDefault = e?.isDefault ?? false;
  }

  @override
  void dispose() {
    _namaCtrl.dispose(); _hpCtrl.dispose(); _provCtrl.dispose();
    _kotaCtrl.dispose(); _kecCtrl.dispose(); _posCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave({
        'nama_penerima': _namaCtrl.text.trim(),
        'no_hp':         _hpCtrl.text.trim(),
        'provinsi':      _provCtrl.text.trim(),
        'kota':          _kotaCtrl.text.trim(),
        'kecamatan':     _kecCtrl.text.trim(),
        'kode_pos':      _posCtrl.text.trim(),
        'alamat_lengkap': _addrCtrl.text.trim(),
      }, _isDefault);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: AppColors.red));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.gray400,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text(isEdit ? 'Edit Alamat' : 'Tambah Alamat',
                  style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 16),
              _Field(ctrl: _namaCtrl, label: 'Nama Penerima'),
              _Field(ctrl: _hpCtrl,   label: 'No. HP', type: TextInputType.phone),
              _Field(ctrl: _provCtrl, label: 'Provinsi'),
              _Field(ctrl: _kotaCtrl, label: 'Kota / Kabupaten'),
              _Field(ctrl: _kecCtrl,  label: 'Kecamatan'),
              _Field(ctrl: _posCtrl,  label: 'Kode Pos', type: TextInputType.number),
              _Field(ctrl: _addrCtrl, label: 'Alamat Lengkap', maxLines: 3),
              const SizedBox(height: 4),
              SwitchListTile.adaptive(
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
                title: Text('Jadikan Alamat Utama',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                activeThumbColor: AppColors.green,
                activeTrackColor: AppColors.greenLight,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text('Simpan',
                          style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final TextInputType type;
  final int maxLines;

  const _Field({
    required this.ctrl,
    required this.label,
    this.type = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: type,
        maxLines: maxLines,
        style: GoogleFonts.plusJakartaSans(fontSize: 13),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? 'Kolom wajib diisi' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.plusJakartaSans(fontSize: 13),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.green, width: 1.5),
          ),
        ),
      ),
    );
  }
}
