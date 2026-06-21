import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../services/chat_service.dart';
import '../widgets/chat_widgets.dart';

// ══════════════════════════════════════════════════════════════════
// CHAT ROOM SCREEN
// ══════════════════════════════════════════════════════════════════
class ChatRoomScreen extends StatefulWidget {
  final String  roomId;
  final String  otherName;
  final String? otherFotoUrl;
  final String? produkNama;
  final String? produkFoto;

  const ChatRoomScreen({
    super.key,
    required this.roomId,
    required this.otherName,
    this.otherFotoUrl,
    this.produkNama,
    this.produkFoto,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with WidgetsBindingObserver {
  final _uid        = Supabase.instance.client.auth.currentUser?.id ?? '';
  final _msgCtrl    = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker     = ImagePicker();

  bool    _sending       = false;
  bool    _uploading     = false;
  String? _draftFotoUrl;

  // Polling fallback when Realtime stream stalls
  Timer?  _pollTimer;
  List<Map<String, dynamic>> _cachedMsgs = [];
  bool    _streamFailed  = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ChatService.markAsRead(widget.roomId);
    _startPollFallback();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ChatService.markAsRead(widget.roomId);
    }
  }

  void _startPollFallback() {
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || !_streamFailed) return;
      try {
        final data = await Supabase.instance.client
            .from('chat_messages')
            .select('*')
            .eq('room_id', widget.roomId)
            .order('created_at');
        if (mounted) {
          setState(() => _cachedMsgs = List<Map<String, dynamic>>.from(data as List));
          _scrollToBottom();
        }
      } catch (_) {}
    });
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final max = _scrollCtrl.position.maxScrollExtent;
      if (animated) {
        _scrollCtrl.animateTo(max,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      } else {
        _scrollCtrl.jumpTo(max);
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && _draftFotoUrl == null) return;

    setState(() => _sending = true);
    try {
      await ChatService.sendMessage(
        widget.roomId,
        content: text.isNotEmpty ? text : null,
        fotoUrl: _draftFotoUrl,
      );
      _msgCtrl.clear();
      setState(() => _draftFotoUrl = null);
      ChatService.markAsRead(widget.roomId);
      _scrollToBottom();
    } catch (e) {
      if (mounted) _snack('Gagal mengirim: $e', isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1024,
    );
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final url = await ChatService.uploadFoto(file);
      if (url != null && mounted) {
        setState(() => _draftFotoUrl = url);
      } else if (mounted) {
        _snack('Format tidak didukung (gunakan JPG/PNG/WebP)');
      }
    } catch (e) {
      if (mounted) _snack('Gagal unggah foto: $e', isError: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.plusJakartaSans(fontSize: 13)),
      backgroundColor: isError ? AppColors.red : AppColors.gray900,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      duration: const Duration(seconds: 2),
    ));
  }

  // ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          if (widget.produkNama != null) _ProductContextCard(
            nama: widget.produkNama!,
            fotoUrl: widget.produkFoto,
          ),
          Expanded(child: _buildMsgList()),
          if (_draftFotoUrl != null) _DraftFotoBar(
            fotoUrl: _draftFotoUrl!,
            onRemove: () => setState(() => _draftFotoUrl = null),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      elevation: 0,
      leadingWidth: 36,
      title: Row(
        children: [
          ChatAvatar(name: widget.otherName, fotoUrl: widget.otherFotoUrl, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.otherName, style: GoogleFonts.plusJakartaSans(
                  fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white,
                ), overflow: TextOverflow.ellipsis),
                Text('Chat langsung', style: GoogleFonts.plusJakartaSans(
                  fontSize: 10, color: Colors.white70,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMsgList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: ChatService.streamMessages(widget.roomId),
      builder: (context, snap) {
        if (snap.hasError && !_streamFailed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _streamFailed = true);
          });
        }

        final msgs = snap.hasData ? snap.data! : _cachedMsgs;

        if (snap.hasData && snap.data != _cachedMsgs) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && snap.data != null) {
              _cachedMsgs = snap.data!;
              _scrollToBottom();
              ChatService.markAsRead(widget.roomId);
            }
          });
        }

        if (snap.connectionState == ConnectionState.waiting && msgs.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppColors.green));
        }

        if (msgs.isEmpty) {
          return const ChatEmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Belum ada pesan',
            subtitle: 'Kirim pesan pertama untuk memulai percakapan',
          );
        }

        return ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final msg      = msgs[i];
            final isMine   = msg['sender_id'] == _uid;
            final prevMsg  = i > 0 ? msgs[i - 1] : null;
            final showDate = prevMsg == null ||
                _differentDay(msg['created_at'] as String?, prevMsg['created_at'] as String?);
            final showAvatar = !isMine &&
                (i == msgs.length - 1 || msgs[i + 1]['sender_id'] == _uid);

            return Column(
              children: [
                if (showDate) _DateDivider(iso: msg['created_at'] as String? ?? ''),
                _MessageBubble(
                  msg: msg,
                  isMine: isMine,
                  showAvatar: showAvatar,
                  otherName: widget.otherName,
                  otherFotoUrl: widget.otherFotoUrl,
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildInputBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 8, offset: const Offset(0, -2),
        )],
      ),
      padding: EdgeInsets.fromLTRB(
        8, 8, 8, 8 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Row(
        children: [
          _uploading
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.green)))
              : IconButton(
                  icon: const Icon(Icons.image_outlined, color: AppColors.gray600),
                  onPressed: _pickImage,
                  tooltip: 'Kirim Foto',
                ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6FA),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _msgCtrl,
                maxLines: null,
                textInputAction: TextInputAction.newline,
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray900),
                decoration: InputDecoration(
                  hintText: 'Ketik pesan...',
                  hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppColors.gray400),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _sending ? null : _send,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: _sending ? AppColors.gray200 : AppColors.green,
                shape: BoxShape.circle,
              ),
              child: _sending
                  ? const Center(child: SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  bool _differentDay(String? a, String? b) {
    if (a == null || b == null) return false;
    final da = DateTime.tryParse(a)?.toLocal();
    final db = DateTime.tryParse(b)?.toLocal();
    if (da == null || db == null) return false;
    return da.day != db.day || da.month != db.month || da.year != db.year;
  }
}

// ══════════════════════════════════════════════════════════════════
// MESSAGE BUBBLE
// ══════════════════════════════════════════════════════════════════
class _MessageBubble extends StatelessWidget {
  final Map<String, dynamic> msg;
  final bool    isMine;
  final bool    showAvatar;
  final String  otherName;
  final String? otherFotoUrl;
  const _MessageBubble({
    required this.msg, required this.isMine, required this.showAvatar,
    required this.otherName, required this.otherFotoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final content = msg['content']  as String?;
    final foto    = msg['foto_url'] as String?;
    final isRead  = msg['is_read']  as bool? ?? false;
    final time    = _time(msg['created_at'] as String?);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) ...[
            showAvatar
                ? ChatAvatar(name: otherName, fotoUrl: otherFotoUrl, size: 28)
                : const SizedBox(width: 28),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              child: Container(
                padding: foto != null
                    ? const EdgeInsets.all(4)
                    : const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: isMine ? AppColors.green : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft:     const Radius.circular(16),
                    topRight:    const Radius.circular(16),
                    bottomLeft:  Radius.circular(isMine ? 16 : 4),
                    bottomRight: Radius.circular(isMine ? 4  : 16),
                  ),
                  boxShadow: [BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4, offset: const Offset(0, 1),
                  )],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (foto != null) _ChatPhoto(url: foto),
                    if (content != null) ...[
                      if (foto != null) const SizedBox(height: 4),
                      Padding(
                        padding: foto != null
                            ? const EdgeInsets.fromLTRB(8, 0, 8, 4)
                            : EdgeInsets.zero,
                        child: Text(content, style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: isMine ? Colors.white : AppColors.gray900,
                          height: 1.4,
                        )),
                      ),
                    ],
                    Padding(
                      padding: foto != null
                          ? const EdgeInsets.fromLTRB(8, 0, 4, 4)
                          : EdgeInsets.zero,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(time, style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            color: isMine ? Colors.white70 : AppColors.gray400,
                          )),
                          if (isMine) ...[
                            const SizedBox(width: 3),
                            Icon(
                              isRead ? Icons.done_all_rounded : Icons.done_rounded,
                              size: 13,
                              color: isRead ? const Color(0xFF90EE90) : Colors.white60,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isMine) const SizedBox(width: 4),
        ],
      ),
    );
  }

  String _time(String? iso) {
    final dt = DateTime.tryParse(iso ?? '')?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ══════════════════════════════════════════════════════════════════
// HELPER WIDGETS (local to chat_room_screen)
// ══════════════════════════════════════════════════════════════════
class _ChatPhoto extends StatelessWidget {
  final String url;
  const _ChatPhoto({required this.url});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _fullscreen(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          url, width: 220, fit: BoxFit.cover,
          loadingBuilder: (_, child, p) {
            if (p == null) return child;
            return Container(
              width: 220, height: 160, color: AppColors.gray100,
              child: const Center(child: CircularProgressIndicator(
                color: AppColors.green, strokeWidth: 2)),
            );
          },
          errorBuilder: (_, __, ___) => Container(
            width: 220, height: 80, color: AppColors.gray100,
            child: const Center(child: Icon(Icons.broken_image_outlined,
                color: AppColors.gray400, size: 32)),
          ),
        ),
      ),
    );
  }

  void _fullscreen(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black87,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
        body: Center(child: InteractiveViewer(
          maxScale: 5.0,
          child: Image.network(url, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image, color: Colors.white54, size: 64)),
        )),
      ),
    );
  }
}

class _DateDivider extends StatelessWidget {
  final String iso;
  const _DateDivider({required this.iso});

  @override
  Widget build(BuildContext context) {
    final dt  = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return const SizedBox.shrink();
    final now = DateTime.now();
    String label;
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      label = 'Hari ini';
    } else {
      const bln = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
          'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'];
      label = '${dt.day} ${bln[dt.month]} ${dt.year}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.gray200)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.gray100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: GoogleFonts.plusJakartaSans(
              fontSize: 10, color: AppColors.gray600,
            )),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Divider(color: AppColors.gray200)),
        ],
      ),
    );
  }
}

class _ProductContextCard extends StatelessWidget {
  final String  nama;
  final String? fotoUrl;
  const _ProductContextCard({required this.nama, this.fotoUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          if (fotoUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.network(fotoUrl!, width: 36, height: 36, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox()),
            ),
            const SizedBox(width: 10),
          ],
          const Icon(Icons.inventory_2_outlined, size: 14, color: AppColors.green),
          const SizedBox(width: 6),
          Expanded(child: Text(nama, style: GoogleFonts.plusJakartaSans(
            fontSize: 12, color: AppColors.greenDark, fontWeight: FontWeight.w600,
          ), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _DraftFotoBar extends StatelessWidget {
  final String fotoUrl;
  final VoidCallback onRemove;
  const _DraftFotoBar({required this.fotoUrl, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.greenLight,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(fotoUrl, width: 48, height: 48, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox()),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text('Foto siap dikirim', style: GoogleFonts.plusJakartaSans(
            fontSize: 12, color: AppColors.greenDark,
          ))),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.gray600),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
