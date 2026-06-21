import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

const List<String> kKategoriELearning = [
  'Semua',
  'Pemasaran Digital',
  'Desain Produk',
  'Ekspor',
  'Keuangan UMKM',
  'Pengembangan Usaha',
];

const List<String> kTipeKonten = [
  'video_youtube',
  'video_upload',
  'artikel',
  'pdf',
  'gambar',
];

const Map<String, String> kTipeKontenLabel = {
  'video_youtube': 'Video YouTube',
  'video_upload':  'Video Upload',
  'artikel':       'Artikel',
  'pdf':           'PDF',
  'gambar':        'Gambar',
};

class ELearningService {

  // ── BACA MATERI (pengrajin & publik) ──────────────
  Future<List<Map<String, dynamic>>> getMateri({String? kategori}) async {
    try {
      var query = _sb
          .from('e_learning')
          .select('*')
          .eq('aktif', true)
          .eq('arsip', false);
      if (kategori != null && kategori != 'Semua') {
        query = query.eq('kategori', kategori);
      }
      final data = await query.order('urutan').order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (_) {
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamMateri({String? kategori}) {
    return _sb
        .from('e_learning')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => getMateri(kategori: kategori));
  }

  // ── BACA SEMUA MATERI (pemerintah CMS) ─────────────
  Future<List<Map<String, dynamic>>> getAllMateri({String? kategori}) async {
    try {
      var query = _sb.from('e_learning').select('*');
      if (kategori != null && kategori != 'Semua') {
        query = query.eq('kategori', kategori);
      }
      final data = await query.order('urutan').order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (_) {
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamAllMateri({String? kategori}) {
    return _sb
        .from('e_learning')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => getAllMateri(kategori: kategori));
  }

  // ── TAMBAH MATERI ───────────────────────────────────
  Future<void> createMateri(Map<String, dynamic> data) async {
    final user = _sb.auth.currentUser;
    if (user == null) throw Exception('Belum login');
    await _sb.from('e_learning').insert({
      ...data,
      'created_by': user.id,
      'aktif': true,
      'arsip': false,
    });
  }

  // ── EDIT MATERI ─────────────────────────────────────
  Future<void> updateMateri(String id, Map<String, dynamic> data) async {
    await _sb.from('e_learning').update({
      ...data,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // ── HAPUS MATERI ────────────────────────────────────
  Future<void> deleteMateri(String id) async {
    await _sb.from('e_learning').delete().eq('id', id);
  }

  // ── ARSIPKAN / PULIHKAN ─────────────────────────────
  Future<void> toggleArsip(String id, bool arsip) async {
    await _sb.from('e_learning').update({
      'arsip': arsip,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // ── PROGRESS PENGRAJIN ──────────────────────────────
  Future<void> recordAccess(String materiId) async {
    final user = _sb.auth.currentUser;
    if (user == null) return;
    await _sb.from('e_learning_progress').upsert({
      'user_id':       user.id,
      'materi_id':     materiId,
      'last_accessed': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,materi_id');
  }

  Future<void> markSelesai(String materiId) async {
    final user = _sb.auth.currentUser;
    if (user == null) return;
    await _sb.from('e_learning_progress').upsert({
      'user_id':       user.id,
      'materi_id':     materiId,
      'selesai':       true,
      'last_accessed': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,materi_id');
  }

  Future<Set<String>> getAccessedMateriIds() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return {};
      final data = await _sb
          .from('e_learning_progress')
          .select('materi_id, selesai')
          .eq('user_id', user.id);
      return {for (final r in data as List) r['materi_id'] as String};
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, bool>> getProgressMap() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return {};
      final data = await _sb
          .from('e_learning_progress')
          .select('materi_id, selesai')
          .eq('user_id', user.id);
      return {
        for (final r in data as List)
          r['materi_id'] as String: r['selesai'] as bool? ?? false
      };
    } catch (_) {
      return {};
    }
  }

  Stream<Map<String, bool>> streamProgressMap() {
    final user = _sb.auth.currentUser;
    if (user == null) return Stream.value({});
    return _sb
        .from('e_learning_progress')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .asyncMap((_) async => getProgressMap());
  }

  // ── STATISTIK (dashboard pemerintah) ────────────────
  Future<Map<String, dynamic>> getStatistik() async {
    try {
      final totalMateri = await _sb
          .from('e_learning')
          .select('id')
          .eq('aktif', true)
          .eq('arsip', false)
          .count(CountOption.exact);

      final totalProgress = await _sb
          .from('e_learning_progress')
          .select('user_id')
          .count(CountOption.exact);

      final uniqueUsers = await _sb
          .from('e_learning_progress')
          .select('user_id');

      final uniqueCount = (uniqueUsers as List)
          .map((r) => r['user_id'])
          .toSet()
          .length;

      // Materi terpopuler
      String materiTerpopuler = '-';
      try {
        final progressList = await _sb
            .from('e_learning_progress')
            .select('materi_id');
        final Map<String, int> counts = {};
        for (final r in progressList as List) {
          final id = r['materi_id'] as String;
          counts[id] = (counts[id] ?? 0) + 1;
        }
        if (counts.isNotEmpty) {
          final topId = counts.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;
          final materi = await _sb
              .from('e_learning')
              .select('judul')
              .eq('id', topId)
              .maybeSingle();
          materiTerpopuler = materi?['judul']?.toString() ?? '-';
        }
      } catch (_) {}

      return {
        'total_materi':           totalMateri.count,
        'total_akses':            totalProgress.count,
        'total_pengrajin_akses':  uniqueCount,
        'materi_terpopuler':      materiTerpopuler,
      };
    } catch (_) {
      return {
        'total_materi': 0,
        'total_akses': 0,
        'total_pengrajin_akses': 0,
        'materi_terpopuler': '-',
      };
    }
  }

  Stream<Map<String, dynamic>> streamStatistik() {
    return _sb
        .from('e_learning_progress')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => getStatistik());
  }
}
