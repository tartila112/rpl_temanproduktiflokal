import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _sb = Supabase.instance.client;

class ChatService {
  static String get _uid => _sb.auth.currentUser!.id;

  // ── GET OR CREATE ROOM ────────────────────────────────
  /// Creates a new room or returns an existing one for (current user, seller).
  /// If produkId is provided, updates the room's product context.
  static Future<String> getOrCreateRoom(
    String sellerUserId, {
    String? produkId,
  }) async {
    // Buyer cannot open a chat with themselves
    if (sellerUserId == _uid) throw Exception('Tidak bisa chat dengan diri sendiri');

    final existing = await _sb
        .from('chat_rooms')
        .select('id')
        .eq('buyer_id', _uid)
        .eq('seller_id', sellerUserId)
        .maybeSingle();

    if (existing != null) {
      final roomId = existing['id'] as String;
      if (produkId != null) {
        await _sb.from('chat_rooms')
            .update({'produk_id': produkId})
            .eq('id', roomId);
      }
      return roomId;
    }

    final result = await _sb.from('chat_rooms').insert({
      'buyer_id':  _uid,
      'seller_id': sellerUserId,
      if (produkId != null) 'produk_id': produkId,
    }).select('id').single();

    return result['id'] as String;
  }

  // ── GET ALL ROOMS FOR CURRENT USER ───────────────────
  static Future<List<Map<String, dynamic>>> getRooms() async {
    final data = await _sb.from('chat_rooms').select('''
      id, last_msg, last_msg_at, buyer_id, seller_id,
      buyer:users!buyer_id(id, nama, foto_url),
      seller:users!seller_id(id, nama, foto_url),
      produk(id, nama_produk, foto_urls)
    ''')
    .or('buyer_id.eq.$_uid,seller_id.eq.$_uid')
    .order('last_msg_at', ascending: false);

    return List<Map<String, dynamic>>.from(data as List);
  }

  // ── STREAM MESSAGES (real-time via Supabase Realtime) ─
  static Stream<List<Map<String, dynamic>>> streamMessages(String roomId) {
    return _sb.from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at');
  }

  // ── SEND A MESSAGE ────────────────────────────────────
  static Future<void> sendMessage(
    String roomId, {
    String? content,
    String? fotoUrl,
  }) async {
    if ((content?.trim().isEmpty ?? true) && fotoUrl == null) return;

    final trimmed = content?.trim();
    final preview = trimmed != null
        ? (trimmed.length > 50 ? '${trimmed.substring(0, 50)}…' : trimmed)
        : '📷 Foto';

    await _sb.from('chat_messages').insert({
      'room_id':   roomId,
      'sender_id': _uid,
      if (trimmed  != null && trimmed.isNotEmpty) 'content':  trimmed,
      if (fotoUrl  != null) 'foto_url': fotoUrl,
    });

    await _sb.from('chat_rooms').update({
      'last_msg':    preview,
      'last_msg_at': DateTime.now().toIso8601String(),
    }).eq('id', roomId);
  }

  // ── MARK AS READ ──────────────────────────────────────
  static Future<void> markAsRead(String roomId) async {
    try {
      await _sb.from('chat_messages')
          .update({'is_read': true})
          .eq('room_id', roomId)
          .neq('sender_id', _uid)
          .eq('is_read', false);
    } catch (_) {}
  }

  // ── UNREAD COUNT (for badge) ──────────────────────────
  static Future<int> totalUnread() async {
    try {
      final rooms = await _sb.from('chat_rooms')
          .select('id')
          .or('buyer_id.eq.$_uid,seller_id.eq.$_uid');
      final ids = (rooms as List).map((r) => r['id'] as String).toList();
      if (ids.isEmpty) return 0;

      final msgs = await _sb.from('chat_messages')
          .select('id')
          .inFilter('room_id', ids)
          .neq('sender_id', _uid)
          .eq('is_read', false);
      return (msgs as List).length;
    } catch (_) {
      return 0;
    }
  }

  // ── UPLOAD PHOTO ──────────────────────────────────────
  static Future<String?> uploadFoto(XFile file) async {
    final ext = file.name.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(ext)) return null;
    final mime = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
    final path = '$_uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    try {
      await _sb.storage.from('chat-foto').uploadBinary(
        path, await file.readAsBytes(),
        fileOptions: FileOptions(contentType: mime, upsert: true),
      );
      return _sb.storage.from('chat-foto').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }
}
