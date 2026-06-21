import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../services/chat_service.dart';
import '../widgets/chat_widgets.dart';

class ChatInboxScreen extends StatefulWidget {
  const ChatInboxScreen({super.key});

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  late Future<List<Map<String, dynamic>>> _roomsFuture;
  final _uid = Supabase.instance.client.auth.currentUser?.id ?? '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() { _roomsFuture = ChatService.getRooms(); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text('Pesan', style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700, color: Colors.white,
        )),
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _roomsFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.green));
          }
          if (snap.hasError) {
            return ChatErrorState(error: '${snap.error}', onRetry: _reload);
          }

          final rooms = snap.data ?? [];
          if (rooms.isEmpty) {
            return const ChatEmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Belum ada percakapan',
              subtitle: 'Chat dengan penjual dari halaman detail produk',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            color: AppColors.green,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: rooms.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
              itemBuilder: (_, i) => _RoomTile(
                room: rooms[i],
                currentUid: _uid,
                onTap: () => _openRoom(rooms[i]),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openRoom(Map<String, dynamic> room) {
    final isBuyer  = room['buyer_id'] == _uid;
    final otherMap = isBuyer
        ? room['seller'] as Map<String, dynamic>? ?? {}
        : room['buyer']  as Map<String, dynamic>? ?? {};

    final produkMap   = room['produk'] as Map<String, dynamic>?;
    final produkFotos = produkMap?['foto_urls'];
    final produkFoto  = produkFotos is List && produkFotos.isNotEmpty
        ? produkFotos.first as String
        : null;

    Navigator.pushNamed(
      context,
      AppRoutes.chatRoom,
      arguments: {
        'room_id':     room['id'] as String,
        'other_name':  otherMap['nama']    as String? ?? 'Pengguna',
        'other_foto':  otherMap['foto_url'] as String?,
        'produk_nama': produkMap?['nama_produk'] as String?,
        'produk_foto': produkFoto,
      },
    ).then((_) => _reload());
  }
}

// ══════════════════════════════════════════════════════════════════
// ROOM TILE
// ══════════════════════════════════════════════════════════════════
class _RoomTile extends StatelessWidget {
  final Map<String, dynamic> room;
  final String currentUid;
  final VoidCallback onTap;
  const _RoomTile({required this.room, required this.currentUid, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isBuyer  = room['buyer_id'] == currentUid;
    final otherMap = isBuyer
        ? room['seller'] as Map<String, dynamic>? ?? {}
        : room['buyer']  as Map<String, dynamic>? ?? {};

    final name    = otherMap['nama']     as String? ?? 'Pengguna';
    final foto    = otherMap['foto_url'] as String?;
    final lastMsg = room['last_msg']     as String? ?? 'Mulai percakapan...';
    final time    = _formatTime(room['last_msg_at'] as String?);

    final produkMap  = room['produk'] as Map<String, dynamic>?;
    final produkNama = produkMap?['nama_produk'] as String?;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ChatAvatar(name: name, fotoUrl: foto, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(name, style: GoogleFonts.plusJakartaSans(
                        fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gray900,
                      ))),
                      Text(time, style: GoogleFonts.plusJakartaSans(
                        fontSize: 11, color: AppColors.gray400,
                      )),
                    ],
                  ),
                  if (produkNama != null) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.inventory_2_outlined, size: 10, color: AppColors.green),
                      const SizedBox(width: 3),
                      Expanded(child: Text(produkNama, style: GoogleFonts.plusJakartaSans(
                        fontSize: 10, color: AppColors.green, fontWeight: FontWeight.w600,
                      ), overflow: TextOverflow.ellipsis)),
                    ]),
                  ],
                  const SizedBox(height: 3),
                  Text(lastMsg, style: GoogleFonts.plusJakartaSans(
                    fontSize: 12, color: AppColors.gray600,
                  ), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    const bln = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${bln[dt.month]}';
  }
}
