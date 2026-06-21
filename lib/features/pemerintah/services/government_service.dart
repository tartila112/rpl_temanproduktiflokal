import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

class GovernmentService {

  // ══════════════════════════════════════════════════════════
  // REGIONAL SCOPING — setiap instance cache wilayah pemerintah
  // yang sedang login agar semua query otomatis terfilter.
  // ══════════════════════════════════════════════════════════
  String? _provinsi;
  String? _kabupaten;
  bool    _regionLoaded = false;
  List<String>? _regionPemilikIds; // cache pemilik_id di wilayah ini

  /// Muat wilayah dari DB sekali per instance. Idempoten.
  Future<void> _ensureRegion() async {
    if (_regionLoaded) return;
    try {
      final user = _sb.auth.currentUser;
      if (user == null) { _regionLoaded = true; return; }

      final data = await _sb
          .from('users')
          .select('provinsi, kabupaten')
          .eq('id', user.id)
          .single();

      _provinsi  = data['provinsi']  as String?;
      _kabupaten = data['kabupaten'] as String?;
    } catch (_) {
      // Jika gagal load region, tidak ada filter (lihat semua)
    } finally {
      _regionLoaded = true;
    }
  }

  /// Kembalikan {provinsi, kabupaten} akun yang login.
  Future<Map<String, String?>> getCurrentRegion() async {
    await _ensureRegion();
    return {'provinsi': _provinsi, 'kabupaten': _kabupaten};
  }

  /// Dapatkan semua pemilik_id yang berada di wilayah pemerintah ini.
  /// Return null = tidak ada filter (super admin tanpa wilayah).
  Future<List<String>?> _getRegionPemilikIds() async {
    await _ensureRegion();
    if (_provinsi == null) return null; // tidak ada filter wilayah

    if (_regionPemilikIds != null) return _regionPemilikIds;

    try {
      var q = _sb.from('pemilik_usaha').select('id').eq('provinsi', _provinsi!);
      if (_kabupaten != null) q = q.eq('kabupaten', _kabupaten!);
      final rows = await q;
      _regionPemilikIds = (rows as List).map((r) => r['id'] as String).toList();
    } catch (_) {
      _regionPemilikIds = [];
    }
    return _regionPemilikIds;
  }

  // ── STATISTIK DASHBOARD EKONOMI ───────────────
  Future<Map<String, dynamic>> getStatistikEkonomi() async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();

      // Jika ada filter wilayah tapi pemilik kosong, return zero
      if (pemilikIds != null && pemilikIds.isEmpty) {
        return {'total_umkm': 0, 'total_penjualan': 0, 'produk_export_ready': 0, 'workforce': 0};
      }

      // ── Total UMKM — bangun filter chain dulu, baru count ──
      var umkmFilter = _sb.from('pemilik_usaha').select('id');
      if (_provinsi != null) umkmFilter = umkmFilter.eq('provinsi', _provinsi!);
      if (_kabupaten != null) umkmFilter = umkmFilter.eq('kabupaten', _kabupaten!);
      final umkmResponse = await umkmFilter.count(CountOption.exact);

      // ── Tenaga kerja — filter wilayah ──
      var tkFilter = _sb.from('pemilik_usaha').select('jumlah_karyawan');
      if (_provinsi != null) tkFilter = tkFilter.eq('provinsi', _provinsi!);
      if (_kabupaten != null) tkFilter = tkFilter.eq('kabupaten', _kabupaten!);
      final tenagaKerjaResponse = await tkFilter;

      // ── Penjualan pesanan selesai — filter via pemilik_ids ──
      var pesananFilter = _sb.from('pesanan').select('grand_total').eq('status', 'selesai');
      if (pemilikIds != null) pesananFilter = pesananFilter.inFilter('pemilik_id', pemilikIds);
      final pesananResponse = await pesananFilter;

      // ── Produk export ready — filter via pemilik_ids ──
      var produkFilter = _sb.from('produk').select('id').eq('export_ready', true);
      if (pemilikIds != null) produkFilter = produkFilter.inFilter('pemilik_id', pemilikIds);
      final produkResponse = await produkFilter.count(CountOption.exact);

      final totalPenjualan = (pesananResponse as List)
          .fold<double>(0, (sum, row) => sum + ((row['grand_total'] as num?)?.toDouble() ?? 0));
      final totalTenagaKerja = (tenagaKerjaResponse as List)
          .fold<int>(0, (sum, row) => sum + ((row['jumlah_karyawan'] as int?) ?? 0));

      return {
        'total_umkm': umkmResponse.count ?? 0,
        'total_penjualan': totalPenjualan,
        'produk_export_ready': produkResponse.count ?? 0,
        'workforce': totalTenagaKerja,
      };
    } catch (e) {
      return {'total_umkm': 0, 'total_penjualan': 0, 'produk_export_ready': 0, 'workforce': 0};
    }
  }

  // ── GEOTAGGING: posisi semua pengrajin ────────
  Future<List<Map<String, dynamic>>> getGeotagging({String? kecamatan}) async {
    try {
      await _ensureRegion();
      var query = _sb
          .from('pemilik_usaha')
          .select(
            'id, nama_usaha, kecamatan, alamat_usaha, latitude, longitude, '
            'status_verivikasi, export_ready, jenis_kerajinan, jumlah_karyawan, '
            'users!inner(id, nama)',
          )
          .eq('status_verivikasi', 'terverifikasi')
          .not('latitude', 'is', null)
          .not('longitude', 'is', null);

      // Filter wilayah pemerintah
      if (_provinsi != null) query = query.eq('provinsi', _provinsi!);
      if (_kabupaten != null) query = query.eq('kabupaten', _kabupaten!);

      if (kecamatan != null && kecamatan != 'Semua') {
        query = query.eq('kecamatan', kecamatan);
      }

      final data = await query.limit(200);
      // Ambil jumlah produk per pemilik secara terpisah (Supabase tidak support COUNT dalam select FK)
      final result = List<Map<String, dynamic>>.from(data);
      final pemilikIds = result.map((r) => r['id'] as String).toList();

      if (pemilikIds.isNotEmpty) {
        final produkData = await _sb
            .from('produk')
            .select('pemilik_id')
            .inFilter('pemilik_id', pemilikIds);
        final Map<String, int> produkCount = {};
        for (final p in produkData as List) {
          final pid = p['pemilik_id'] as String;
          produkCount[pid] = (produkCount[pid] ?? 0) + 1;
        }
        return result.map((r) {
          return {...r, 'jumlah_produk': produkCount[r['id']] ?? 0, 'alamat': r['alamat_usaha']};
        }).toList();
      }
      return result.map((r) => {...r, 'jumlah_produk': 0, 'alamat': r['alamat_usaha']}).toList();
    } catch (e) {
      return [];
    }
  }

  // ── GEOTAGGING DETAIL: Get single location detail ────────
  Future<Map<String, dynamic>?> getGeotaggingDetail(String pemilikId) async {
    try {
      final data = await _sb
          .from('pemilik_usaha')
          .select('id, nama_usaha, kecamatan, latitude, longitude, status_verivikasi, export_ready, jenis_kerajinan, jumlah_karyawan, alamat, users!inner(id, nama, email)')
          .eq('id', pemilikId)
          .single();
      return data;
    } catch (e) {
      print('Error getGeotaggingDetail: $e');
      return null;
    }
  }

  // ── GET UNIQUE KECAMATAN ────────────────────────
  Future<List<String>> getUniqueKecamatan() async {
    try {
      await _ensureRegion();
      var q = _sb.from('pemilik_usaha').select('kecamatan')
          .eq('status_verivikasi', 'terverifikasi')
          .not('latitude', 'is', null);
      if (_provinsi != null) q = q.eq('provinsi', _provinsi!);
      if (_kabupaten != null) q = q.eq('kabupaten', _kabupaten!);
      final data = await q;

      final result = <String>{};
      for (final row in data as List) {
        if (row['kecamatan'] != null) result.add(row['kecamatan'].toString());
      }
      return result.toList()..sort();
    } catch (_) {
      return [];
    }
  }

  // ── GET UNIQUE JENIS KERAJINAN ──────────────────
  Future<List<String>> getUniqueJenisKerajinan() async {
    try {
      await _ensureRegion();
      var q = _sb.from('pemilik_usaha').select('jenis_kerajinan')
          .eq('status_verivikasi', 'terverifikasi');
      if (_provinsi != null) q = q.eq('provinsi', _provinsi!);
      if (_kabupaten != null) q = q.eq('kabupaten', _kabupaten!);
      final data = await q;

      final result = <String>{};
      for (final row in data as List) {
        if (row['jenis_kerajinan'] != null && (row['jenis_kerajinan'] as String).isNotEmpty) {
          result.add(row['jenis_kerajinan'].toString());
        }
      }
      return result.toList()..sort();
    } catch (_) {
      return [];
    }
  }

  // ── VERIFIKASI PENGRAJIN ──────────────
  Future<List<Map<String, dynamic>>> getPengrajinByVerificationStatus(String? status) async {
    try {
      await _ensureRegion();
      var query = _sb
          .from('pemilik_usaha')
          .select('id, nama_usaha, jenis_kerajinan, kecamatan, status_verivikasi, nomor_ktp, ktp_foto_url, alamat_usaha, jumlah_karyawan');

      // Filter wilayah pemerintah
      if (_provinsi != null) query = query.eq('provinsi', _provinsi!);
      if (_kabupaten != null) query = query.eq('kabupaten', _kabupaten!);

      if (status == 'pending' || status == 'menunggu') {
        query = query.inFilter('status_verivikasi', ['pending', 'menunggu']);
      } else if (status == 'disetujui') {
        query = query.eq('status_verivikasi', 'terverifikasi');
      } else if (status == 'ditolak') {
        query = query.eq('status_verivikasi', 'ditolak');
      }

      final data = await query.limit(50);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ── LOG AKTIVITAS PEMERINTAH ──────────────────
  Future<List<Map<String, dynamic>>> getActivityLog({int limit = 8}) async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return [];

      final data = await _sb
          .from('verifikasi')
          .select('status, verified_at, tipe, pemilik_usaha!inner(nama_usaha)')
          .eq('kurator_id', user.id)
          .not('verified_at', 'is', null)
          .order('verified_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamActivityLog({int limit = 8}) {
    return _sb
        .from('verifikasi')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getActivityLog(limit: limit));
  }

  // ── VERIFIKASI PENGRAJIN ──────────────────────
  Future<void> verifikasiPengrajin(
    String pemilikId,
    String status, {
    String? catatan,
  }) async {
    try {
      await _sb
          .from('pemilik_usaha')
          .update({'status_verivikasi': status})
          .eq('id', pemilikId);

      await _sb.from('verifikasi').upsert({
        'pemilik_id': pemilikId,
        'status': status == 'terverifikasi' ? 'disetujui' : 'ditolak',
        'catatan': catatan,
        'kurator_id': _sb.auth.currentUser!.id,
        'verified_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // ── LAPORAN PAJAK ─────────────────────────────
  // Selalu hitung dari pesanan (agar terfilter per wilayah), lalu merge
  // status 'tersalur'/'proses' dari tabel laporan_pajak.
  Future<List<Map<String, dynamic>>> getLaporanPajak({String? tahun}) async {
    final liveData = await _generateLaporanFromPesanan(tahun: tahun);
    if (liveData.isEmpty) return liveData;

    // Ambil status tersimpan dari laporan_pajak
    try {
      final periodeKeys = liveData
          .map((r) => r['_periode_raw'] as String?)
          .whereType<String>()
          .toList();

      if (periodeKeys.isNotEmpty) {
        final statusRows = await _sb
            .from('laporan_pajak')
            .select('periode, status')
            .inFilter('periode', periodeKeys);

        final statusMap = <String, String>{
          for (final r in statusRows as List)
            (r['periode'] as String): (r['status'] as String? ?? 'proses'),
        };

        return liveData.map((row) {
          final rawPeriode = row['_periode_raw'] as String? ?? '';
          return <String, dynamic>{
            ...row,
            'status': statusMap[rawPeriode] ?? 'proses',
          };
        }).toList();
      }
    } catch (_) {}

    return liveData;
  }

  // ── DETAIL TRANSAKSI PER PERIODE ──────────────
  Future<List<Map<String, dynamic>>> getDetailTransaksiPajak(String periodeRaw) async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();
      if (pemilikIds != null && pemilikIds.isEmpty) return [];

      final parts = periodeRaw.split('-');
      final year  = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final nextYear  = month == 12 ? year + 1 : year;
      final nextMonth = month == 12 ? 1 : month + 1;
      final startDate = '$periodeRaw-01T00:00:00.000Z';
      final endDate   = '$nextYear-${nextMonth.toString().padLeft(2, '0')}-01T00:00:00.000Z';

      var q = _sb
          .from('pesanan')
          .select('id, created_at, total_harga, pajak_nominal, grand_total, users!buyer_id(nama)')
          .eq('status', 'selesai')
          .gte('created_at', startDate)
          .lt('created_at', endDate);

      if (pemilikIds != null) q = q.inFilter('pemilik_id', pemilikIds);

      final data = await q.order('created_at', ascending: false).limit(100);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (_) {
      return [];
    }
  }

  // ── UPDATE STATUS LAPORAN PAJAK ───────────────
  Future<void> updateStatusLaporan(
    String periodeRaw,
    String status, {
    double totalPajak = 0,
    int totalTransaksi = 0,
    double totalPenjualan = 0,
  }) async {
    await _sb.from('laporan_pajak').upsert({
      'periode':         periodeRaw,
      'total_pajak':     totalPajak,
      'total_transaksi': totalTransaksi,
      'total_penjualan': totalPenjualan,
      'status':          status,
    }, onConflict: 'periode');
  }

  String _formatPeriodeLabel(String periode) {
    const monthNames = [
      '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    if (periode.length == 7 && periode.contains('-')) {
      final parts = periode.split('-');
      final monthNum = int.tryParse(parts[1]) ?? 0;
      if (monthNum >= 1 && monthNum <= 12) {
        return '${monthNames[monthNum]} ${parts[0]}';
      }
    }
    return periode;
  }

  Future<List<Map<String, dynamic>>> _generateLaporanFromPesanan({String? tahun}) async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();

      var query = _sb
          .from('pesanan')
          .select('created_at, grand_total, pajak_otomatis')
          .eq('status', 'selesai');

      // Filter wilayah via pemilik_ids
      if (pemilikIds != null) {
        if (pemilikIds.isEmpty) return [];
        query = query.inFilter('pemilik_id', pemilikIds);
      }

      if (tahun != null) {
        final nextYear = (int.tryParse(tahun) ?? 2024) + 1;
        query = query
            .gte('created_at', '$tahun-01-01T00:00:00.000Z')
            .lt('created_at', '$nextYear-01-01T00:00:00.000Z');
      }

      final pesanan = await query.order('created_at', ascending: false);
      if ((pesanan as List).isEmpty) return [];

      const monthNames = [
        '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
      ];

      final Map<String, Map<String, dynamic>> byMonth = {};
      for (final p in pesanan) {
        final date = DateTime.parse(p['created_at'] as String);
        final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';
        byMonth.putIfAbsent(key, () => {
          'periode': '${monthNames[date.month]} ${date.year}',
          'jumlah_transaksi': 0,
          'total_penjualan': 0.0,
          'total_pajak': 0.0,
          'status': 'Proses',
          '_key': key,
        });
        byMonth[key]!['jumlah_transaksi'] = (byMonth[key]!['jumlah_transaksi'] as int) + 1;
        byMonth[key]!['total_penjualan'] = (byMonth[key]!['total_penjualan'] as double) + ((p['grand_total'] as num?)?.toDouble() ?? 0);
        byMonth[key]!['total_pajak'] = (byMonth[key]!['total_pajak'] as double) + ((p['pajak_otomatis'] as num?)?.toDouble() ?? 0);
      }

      final sorted = byMonth.values.toList()
        ..sort((a, b) => (b['_key'] as String).compareTo(a['_key'] as String));

      return sorted.map((row) => {
        '_periode_raw':    row['_key'],           // YYYY-MM, dipakai untuk DB lookup
        'periode':         row['periode'],
        'jumlah_transaksi': row['jumlah_transaksi'],
        'total_penjualan': row['total_penjualan'],
        'total_pajak':     row['total_pajak'],
        'status':          row['status'],
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ── DATA PER KECAMATAN ────────────────────────
  Future<List<Map<String, dynamic>>> getDataPerKecamatan() async {
    try {
      await _ensureRegion();
      // Ambil semua pemilik_usaha — filter wilayah
      var pemilikQ = _sb.from('pemilik_usaha').select('id, kecamatan, jumlah_karyawan, export_ready');
      if (_provinsi != null) pemilikQ = pemilikQ.eq('provinsi', _provinsi!);
      if (_kabupaten != null) pemilikQ = pemilikQ.eq('kabupaten', _kabupaten!);
      final pemilikList = await pemilikQ;

      final Map<String, int> umkmCount = {};
      final Map<String, int> workforceCount = {};
      final Map<String, int> exportReadyCount = {};
      final Map<String, String> pemilikToKecamatan = {};

      for (final p in pemilikList as List) {
        final id = p['id'] as String;
        final kec = (p['kecamatan'] as String?) ?? 'Unknown';
        pemilikToKecamatan[id] = kec;
        umkmCount[kec] = (umkmCount[kec] ?? 0) + 1;
        workforceCount[kec] = (workforceCount[kec] ?? 0) + ((p['jumlah_karyawan'] as int?) ?? 0);
        if (p['export_ready'] == true) {
          exportReadyCount[kec] = (exportReadyCount[kec] ?? 0) + 1;
        }
      }

      // Ambil pesanan selesai untuk total transaksi per kecamatan
      final pesananList = await _sb
          .from('pesanan')
          .select('pemilik_id, grand_total')
          .eq('status', 'selesai');

      final Map<String, double> transTotal = {};
      for (final o in pesananList as List) {
        final pId = o['pemilik_id'] as String?;
        if (pId != null && pemilikToKecamatan.containsKey(pId)) {
          final kec = pemilikToKecamatan[pId]!;
          transTotal[kec] = (transTotal[kec] ?? 0) + ((o['grand_total'] as num?)?.toDouble() ?? 0);
        }
      }

      final keys = umkmCount.keys.toList()..sort();
      return keys.map((kec) {
        final total = transTotal[kec] ?? 0;
        final umkm = umkmCount[kec] ?? 0;
        final exportReady = exportReadyCount[kec] ?? 0;

        String status = 'Baik';
        if (umkm >= 10 && exportReady >= 3) status = 'Sangat Baik';
        else if (umkm < 3) status = 'Perlu Perhatian';

        return {
          'kecamatan': kec,
          'umkm_count': umkm,
          'craftsmen_count': umkm,
          'transaction_total': _formatRupiah(total),
          'export_ready_count': exportReady,
          'workforce': workforceCount[kec] ?? 0,
          'status': status,
        };
      }).toList();
    } catch (e) {
      return [];
    }
  }

  String _formatRupiah(double value) {
    if (value <= 0) return 'Rp 0';
    final intVal = value.toInt();
    final str = intVal.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) buf.write('.');
      buf.write(str[i]);
      count++;
    }
    return 'Rp ${buf.toString().split('').reversed.join()}';
  }

  // ── PRODUK EXPORT READY ──────────────────────
  Future<List<Map<String, dynamic>>> getProdukExportReady() async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();

      var q = _sb.from('produk')
          .select('id, nama_produk, export_ready, rating_pembeli, pemilik_id')
          .eq('export_ready', true);
      if (pemilikIds != null) {
        if (pemilikIds.isEmpty) return [];
        q = q.inFilter('pemilik_id', pemilikIds);
      }
      final data = await q.order('rating_pembeli', ascending: false).limit(50);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ── GET ALL USERS (semua role) ────────────────
  Future<List<Map<String, dynamic>>> getAllUsers({int limit = 200}) async {
    try {
      final data = await _sb
          .from('users')
          .select('id, nama, email, no_telepon, role, aktif, created_at')
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ── HAPUS USER PERMANEN ───────────────────────
  /// Memanggil fungsi SECURITY DEFINER admin_delete_user() yang:
  /// 1. Memverifikasi caller adalah pemerintah
  /// 2. Menghapus dari public.users (bypass RLS, runs as postgres)
  /// 3. FK CASCADE menghapus semua data relasi otomatis
  /// Prerequisite: jalankan 20260530_fix_cascade_delete_user.sql di Supabase.
  Future<void> deleteUser(String userId) async {
    await _sb.rpc('admin_delete_user', params: {'target_user_id': userId});
  }

  // ── DATA PENGGUNA (PENGRAJIN, PEMBELI, ETC) ──
  Future<List<Map<String, dynamic>>> getPenggunaPengrajin({int limit = 50}) async {
    try {
      final data = await _sb
          .from('users')
          .select('id, nama, email, no_telepon, role, aktif, created_at')
          .eq('role', 'pengrajin')
          .limit(limit)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ── GET USERS BY ROLE ─────────────────────────
  // Untuk role 'pengrajin': otomatis filter berdasarkan wilayah pemerintah.
  // Untuk role lain (pembeli, pemerintah): tidak ada filter wilayah.
  Future<List<Map<String, dynamic>>> getPenggunaByRole(String role, {int limit = 50}) async {
    try {
      if (role == 'pengrajin') {
        await _ensureRegion();
        if (_provinsi != null) {
          // Join melalui pemilik_usaha untuk filter wilayah
          var pemilikQ = _sb
              .from('pemilik_usaha')
              .select('user_id')
              .eq('provinsi', _provinsi!);
          if (_kabupaten != null) pemilikQ = pemilikQ.eq('kabupaten', _kabupaten!);
          final pemilikRows = await pemilikQ;
          final userIds = (pemilikRows as List).map((r) => r['user_id'] as String).toList();

          if (userIds.isEmpty) return [];

          final data = await _sb
              .from('users')
              .select('id, nama, email, no_telepon, role, aktif, created_at')
              .eq('role', 'pengrajin')
              .inFilter('id', userIds)
              .limit(limit)
              .order('created_at', ascending: false);
          return List<Map<String, dynamic>>.from(data);
        }
      }

      // Tanpa filter wilayah (pembeli, pemerintah, dll)
      final data = await _sb
          .from('users')
          .select('id, nama, email, no_telepon, role, aktif, created_at')
          .eq('role', role)
          .limit(limit)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ── GET USER COUNT BY STATUS ──────────────────
  Future<Map<String, int>> getCountUsersByRoleAndStatus(String role) async {
    try {
      final active = await _sb
          .from('users')
          .select('id')
          .eq('role', role)
          .eq('aktif', true)
          .count(CountOption.exact);

      final inactive = await _sb
          .from('users')
          .select('id')
          .eq('role', role)
          .eq('aktif', false)
          .count(CountOption.exact);

      return {
        'active': active.count ?? 0,
        'inactive': inactive.count ?? 0,
      };
    } catch (e) {
      return {'active': 0, 'inactive': 0};
    }
  }

  // ═══════════════════════════════════════════════════════
  // STREAM METHODS - REAL-TIME UPDATES
  // ═══════════════════════════════════════════════════════

  Stream<Map<String, dynamic>> streamStatistikEkonomi() {
    return _sb
        .from('pemilik_usaha')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getStatistikEkonomi());
  }

  Stream<List<Map<String, dynamic>>> streamGeotagging({String? kecamatan}) {
    return _sb
        .from('pemilik_usaha')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getGeotagging(kecamatan: kecamatan))
        .handleError((error) {
          print('Stream error geotagging: $error');
          return <Map<String, dynamic>>[];
        });
  }

  Stream<List<Map<String, dynamic>>> streamPengrajinByVerificationStatus(String? status) {
    return _sb
        .from('pemilik_usaha')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getPengrajinByVerificationStatus(status));
  }

  Stream<List<Map<String, dynamic>>> streamLaporanPajak({String? tahun}) {
    // Listen to pesanan so real-time updates trigger when laporan_pajak is empty
    return _sb
        .from('pesanan')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getLaporanPajak(tahun: tahun));
  }

  Stream<List<Map<String, dynamic>>> streamDataPerKecamatan() {
    return _sb
        .from('pemilik_usaha')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getDataPerKecamatan());
  }

  Stream<List<Map<String, dynamic>>> streamProdukExportReady() {
    return _sb
        .from('produk')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getProdukExportReady());
  }

  Stream<List<Map<String, dynamic>>> streamPenggunaPengrajin({int limit = 50}) {
    return _sb
        .from('users')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getPenggunaPengrajin(limit: limit));
  }

  // ── STREAM USERS BY ROLE ──────────────────────
  Stream<List<Map<String, dynamic>>> streamPenggunaByRole(String role, {int limit = 50}) {
    return _sb
        .from('users')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getPenggunaByRole(role, limit: limit))
        .handleError((error) {
          print('Stream error for role $role: $error');
          return <Map<String, dynamic>>[];
        });
  }

  Stream<List<Map<String, dynamic>>> streamAllUsers({int limit = 200}) {
    return _sb
        .from('users')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getAllUsers(limit: limit))
        .handleError((error) {
          print('Stream error getAllUsers: $error');
          return <Map<String, dynamic>>[];
        });
  }

  // ── STREAM PROFIL USER YANG SEDANG LOGIN ─────────
  Stream<Map<String, dynamic>?> streamCurrentUserProfile() {
    final userId = _sb.auth.currentUser?.id;
    if (userId == null) return Stream.value(null);
    return _sb
        .from('users')
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .map((data) => (data as List).isNotEmpty
            ? Map<String, dynamic>.from(data.first)
            : null);
  }

  // ── STREAM COUNT VERIFIKASI PENDING (per wilayah) ─
  Stream<int> streamPendingVerifikasiCount() {
    return _sb
        .from('pemilik_usaha')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async {
          try {
            await _ensureRegion();
            var q = _sb
                .from('pemilik_usaha')
                .select('id')
                .inFilter('status_verivikasi', ['pending', 'menunggu']);
            if (_provinsi != null)  q = q.eq('provinsi', _provinsi!);
            if (_kabupaten != null) q = q.eq('kabupaten', _kabupaten!);
            final data = await q;
            return (data as List).length;
          } catch (_) {
            return 0;
          }
        });
  }

  Stream<Map<String, dynamic>> streamStatistikPajak() {
    return _sb
        .from('pesanan')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getStatistikPajak());
  }

  Stream<Map<String, dynamic>> streamStatistikExportReady() {
    return _sb
        .from('produk')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getStatistikExportReady());
  }

  Stream<List<Map<String, dynamic>>> streamGrowthData({int months = 6}) {
    return _sb
        .from('pesanan')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getGrowthData(months: months));
  }

  // ── ADDITIONAL HELPER METHODS ────────────────
  Future<Map<String, dynamic>> getStatistikExportReady() async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();

      if (pemilikIds != null && pemilikIds.isEmpty) {
        return {'export_ready': 0, 'need_training': 0, 'in_curation': 0, 'total': 0};
      }

      var exportReadyQ = _sb.from('produk').select('id').eq('export_ready', true);
      var needTrainingQ = _sb.from('produk').select('id').eq('export_ready', false).gte('rating_pembeli', 4.0);
      var totalQ = _sb.from('produk').select('id');

      if (pemilikIds != null) {
        exportReadyQ = exportReadyQ.inFilter('pemilik_id', pemilikIds);
        needTrainingQ = needTrainingQ.inFilter('pemilik_id', pemilikIds);
        totalQ = totalQ.inFilter('pemilik_id', pemilikIds);
      }

      final results = await Future.wait([
        exportReadyQ.count(CountOption.exact),
        needTrainingQ.count(CountOption.exact),
        totalQ.count(CountOption.exact),
      ]);

      return {
        'export_ready': results[0].count ?? 0,
        'need_training': results[1].count ?? 0,
        'in_curation': results[2].count ?? 0,
        'total': results[2].count ?? 0,
      };
    } catch (e) {
      return {'export_ready': 0, 'need_training': 0, 'in_curation': 0, 'total': 0};
    }
  }

  Future<Map<String, dynamic>> getStatistikPajak() async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();

      // Jika ada filter wilayah tapi kosong, return zero
      if (pemilikIds != null && pemilikIds.isEmpty) {
        return {'total_pajak': 0, 'total_transaksi': 0, 'rata_komisi': 0.03, 'laporan_terakhir': '-'};
      }

      // Laporan_pajak tidak punya kolom wilayah → fallback ke pesanan langsung
      // Fallback: hitung dari pesanan sesuai wilayah
      var pesananQ = _sb
          .from('pesanan')
          .select('grand_total, pajak_otomatis, created_at')
          .eq('status', 'selesai');
      if (pemilikIds != null) pesananQ = pesananQ.inFilter('pemilik_id', pemilikIds);
      final pesanan = await pesananQ.order('created_at', ascending: false);

      final rows = pesanan as List;
      final totalPajak = rows.fold<double>(
          0, (sum, row) => sum + ((row['pajak_otomatis'] as num?)?.toDouble() ?? 0));
      final totalPenjualan = rows.fold<double>(
          0, (sum, row) => sum + ((row['grand_total'] as num?)?.toDouble() ?? 0));

      String lastPeriode = '-';
      if (rows.isNotEmpty) {
        final lastDate = DateTime.parse(rows.first['created_at'] as String);
        lastPeriode = _formatPeriodeLabel(
            '${lastDate.year}-${lastDate.month.toString().padLeft(2, '0')}');
      }

      return {
        'total_pajak': totalPajak,
        'total_transaksi': rows.length,
        'rata_komisi': totalPenjualan > 0 ? totalPajak / totalPenjualan : 0.03,
        'laporan_terakhir': lastPeriode,
      };
    } catch (e) {
      return {
        'total_pajak': 0,
        'total_transaksi': 0,
        'rata_komisi': 0.03,
        'laporan_terakhir': '-',
      };
    }
  }

  Future<Map<String, int>> getCountUsersByRole() async {
    try {
      final pengrajin = await _sb
          .from('users')
          .select('id')
          .eq('role', 'pengrajin')
          .count(CountOption.exact);

      final pembeli = await _sb
          .from('users')
          .select('id')
          .eq('role', 'pembeli')
          .count(CountOption.exact);

      final admin = await _sb
          .from('users')
          .select('id')
          .eq('role', 'admin')
          .count(CountOption.exact);

      return {
        'pengrajin': pengrajin.count ?? 0,
        'pembeli': pembeli.count ?? 0,
        'admin': admin.count ?? 0,
      };
    } catch (e) {
      return {'pengrajin': 0, 'pembeli': 0, 'admin': 0};
    }
  }

  Future<void> updateUserStatus(String userId, bool isActive) async {
    try {
      await _sb
          .from('users')
          .update({'aktif': isActive})
          .eq('id', userId);
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getAdminProfile() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return null;

      final data = await _sb
          .from('users')
          .select('*')
          .eq('id', user.id)
          .single();

      return data;
    } catch (e) {
      return null;
    }
  }

  Future<void> updateAdminProfile(Map<String, dynamic> updates) async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) throw Exception('User tidak login');

      await _sb
          .from('users')
          .update(updates)
          .eq('id', user.id);
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getGrowthData({int months = 6}) async {
    try {
      await _ensureRegion();
      final pemilikIds = await _getRegionPemilikIds();
      if (pemilikIds != null && pemilikIds.isEmpty) return [];

      final startDate = DateTime.now().subtract(Duration(days: months * 30));
      var q = _sb.from('pesanan')
          .select('created_at, grand_total')
          .gte('created_at', startDate.toIso8601String())
          .eq('status', 'selesai');
      if (pemilikIds != null) q = q.inFilter('pemilik_id', pemilikIds);
      final data = await q.order('created_at', ascending: true);

      final Map<String, double> monthlyData = {};
      for (var row in data) {
        final date = DateTime.parse(row['created_at']);
        final month = '${date.year}-${date.month.toString().padLeft(2, '0')}';
        monthlyData[month] = (monthlyData[month] ?? 0) + (row['grand_total'] as num).toDouble();
      }

      return monthlyData.entries.map((e) => {'month': e.key, 'total': e.value}).toList();
    } catch (e) {
      return [];
    }
  }

  /// Update address fields on pemilik_usaha via user_id.
  /// Only columns that exist in the table are written:
  ///   provinsi, kabupaten (← kotaKabupaten), kecamatan.
  Future<void> updatePengrajinAddressByUserId({
    required String userId,
    String? provinsi,
    String? kotaKabupaten,
    String? kecamatan,
    String? kelurahan,   // not in DB — ignored
    String? detailAlamat, // not in DB — ignored
    String? kodePos,      // not in DB — ignored
  }) async {
    final payload = <String, dynamic>{};
    if (provinsi != null && provinsi.isNotEmpty) {
      payload['provinsi']  = provinsi;
    }
    if (kotaKabupaten != null && kotaKabupaten.isNotEmpty) {
      payload['kabupaten'] = kotaKabupaten;
    }
    if (kecamatan != null && kecamatan.isNotEmpty) {
      payload['kecamatan'] = kecamatan;
    }

    if (payload.isEmpty) return;
    await _sb
        .from('pemilik_usaha')
        .update(payload)
        .eq('user_id', userId);
  }

  // ── GEOTAGGING INPUT: pengrajin terverifikasi tanpa koordinat ──
  Future<List<Map<String, dynamic>>> getPengrajinTanpaLokasi() async {
    try {
      await _ensureRegion();
      var q = _sb
          .from('pemilik_usaha')
          .select('id, nama_usaha, kecamatan, kabupaten, jenis_kerajinan, alamat_usaha')
          .eq('status_verivikasi', 'terverifikasi')
          .or('latitude.is.null,longitude.is.null');
      if (_provinsi != null) q = q.eq('provinsi', _provinsi!);
      if (_kabupaten != null) q = q.eq('kabupaten', _kabupaten!);
      final data = await q.order('nama_usaha');
      return List<Map<String, dynamic>>.from(data);
    } catch (_) {
      return [];
    }
  }

  // ── GEOTAGGING INPUT: simpan koordinat pengrajin ──────────────
  Future<void> simpanLokasi(String pemilikId, double lat, double lng) async {
    await _sb.from('pemilik_usaha').update({
      'latitude':  lat,
      'longitude': lng,
    }).eq('id', pemilikId);
  }

  // ── GEOTAGGING INPUT: hapus koordinat pengrajin ───────────────
  Future<void> hapusLokasi(String pemilikId) async {
    await _sb.from('pemilik_usaha').update({
      'latitude':  null,
      'longitude': null,
    }).eq('id', pemilikId);
  }
}