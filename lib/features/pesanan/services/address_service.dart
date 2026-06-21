import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/address_model.dart';

final _sb = Supabase.instance.client;

class AddressService {
  String get _uid => _sb.auth.currentUser!.id;

  Future<List<AlamatPengiriman>> getAddresses() async {
    final data = await _sb
        .from('alamat_pengiriman')
        .select()
        .eq('user_id', _uid)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data)
        .map(AlamatPengiriman.fromJson)
        .toList();
  }

  Future<AlamatPengiriman?> getDefaultAddress() async {
    final data = await _sb
        .from('alamat_pengiriman')
        .select()
        .eq('user_id', _uid)
        .eq('is_default', true)
        .maybeSingle();
    return data != null ? AlamatPengiriman.fromJson(data) : null;
  }

  Future<AlamatPengiriman> addAddress({
    required String namaPenerima,
    required String noHp,
    required String provinsi,
    required String kota,
    required String kecamatan,
    required String kodePos,
    required String alamatLengkap,
    bool isDefault = false,
  }) async {
    // If setting as default, unset previous defaults first
    if (isDefault) await _clearDefaults();

    final result = await _sb.from('alamat_pengiriman').insert({
      'user_id': _uid,
      'nama_penerima': namaPenerima,
      'no_hp': noHp,
      'provinsi': provinsi,
      'kota': kota,
      'kecamatan': kecamatan,
      'kode_pos': kodePos,
      'alamat_lengkap': alamatLengkap,
      'is_default': isDefault,
    }).select().single();
    return AlamatPengiriman.fromJson(result);
  }

  Future<AlamatPengiriman> updateAddress({
    required String id,
    required String namaPenerima,
    required String noHp,
    required String provinsi,
    required String kota,
    required String kecamatan,
    required String kodePos,
    required String alamatLengkap,
    bool isDefault = false,
  }) async {
    if (isDefault) await _clearDefaults();

    final result = await _sb.from('alamat_pengiriman').update({
      'nama_penerima': namaPenerima,
      'no_hp': noHp,
      'provinsi': provinsi,
      'kota': kota,
      'kecamatan': kecamatan,
      'kode_pos': kodePos,
      'alamat_lengkap': alamatLengkap,
      'is_default': isDefault,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id).select().single();
    return AlamatPengiriman.fromJson(result);
  }

  Future<void> setDefault(String id) async {
    await _clearDefaults();
    await _sb.from('alamat_pengiriman').update({
      'is_default': true,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> deleteAddress(String id) async {
    await _sb.from('alamat_pengiriman').delete().eq('id', id);
  }

  Future<void> _clearDefaults() async {
    await _sb
        .from('alamat_pengiriman')
        .update({'is_default': false})
        .eq('user_id', _uid)
        .eq('is_default', true);
  }
}
