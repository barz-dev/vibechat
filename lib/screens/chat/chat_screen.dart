/// ChatScreen — layar percakapan 1-1 & grup ala WhatsApp.
/// Fitur: teks, foto (kamera/galeri), video, voice note, reply, forward, pin,
/// bintang, hapus-untuk-semua, typing indicator, blokir (DM), call 1-1.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/media_service.dart';
import '../../widgets/common.dart';
import '../call/call_screen.dart';
import 'group_info_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chatId, required this.chat});
  final String chatId;
  final Chat chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _media = MediaService.instance;
  bool _sending = false;
  bool _isTyping = false;
  bool _recording = false;
  Message? _replyTo;
  final List<String> _pinned = [];
  final Map<String, bool> _starred = {};

  String _title = '';
  String _avatar = '';

  String get chatId => widget.chatId;
  Chat get chat => widget.chat;
  bool get isGroup => chat.isGroup;

  late String _me;

  @override
  void initState() {
    super.initState();
    _me = context.read<AuthService>().user!.id;
    _computeTitle();
    ChatService.instance.openChat(chatId);
    _input.addListener(() {
      final typing = _input.text.isNotEmpty;
      if (typing != _isTyping) {
        _isTyping = typing;
        ChatService.instance.setTyping(chatId, typing);
      }
    });
  }

  void _computeTitle() {
    if (isGroup) {
      _title = chat.name.isEmpty ? 'Grup' : chat.name;
      _avatar = chat.avatar;
    } else {
      final otherId = chat.members.firstWhere((m) => m != _me, orElse: () => '');
      final other = (chat.memberInfo[otherId] ?? {}) as Map<String, dynamic>;
      _title = (other['name'] ?? other['username'] ?? 'Pengguna') as String;
      _avatar = (other['avatar'] ?? '') as String;
    }
  }

  String _memberName(Chat c, String me) {
    final otherId = c.members.firstWhere((m) => m != me, orElse: () => '');
    final other = (c.memberInfo[otherId] ?? {}) as Map<String, dynamic>;
    return (other['name'] ?? other['username'] ?? 'Pengguna') as String;
  }

  @override
  void dispose() {
    ChatService.instance.closeChat(chatId);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    setState(() => _sending = true);
    try {
      await ChatService.instance.sendText(chatId, text, replyTo: _replyTo);
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal kirim: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAndSend(bool camera) async {
    final x = await _media.pickImage(camera: camera);
    if (x == null) return;
    await _uploadAndSend(x.path, 'image', 'image/jpeg');
  }

  Future<void> _pickVideo() async {
    final x = await _media.pickVideo();
    if (x == null) return;
    await _uploadAndSend(x.path, 'video', 'video/mp4');
  }

  Future<void> _pickDocument() async {
    try {
      final x = await _media.pickDocument();
      if (x == null) return;
      await _uploadAndSend(x.path, 'file', 'application/octet-stream');
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal ambil berkas: $e', error: true);
    }
  }

  /// Sheet lampiran gaya WhatsApp (ikon lingkaran berwarna).
  void _showAttachmentSheet() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget item(IconData icon, Color color, String label, VoidCallback onTap) {
      return InkWell(
        onTap: () {
          Navigator.pop(context);
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 11.5,
                    color: dark ? AppTheme.dCream : AppTheme.ink)),
          ]),
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              item(Icons.insert_drive_file_rounded, const Color(0xFF7F66DC),
                  'Dokumen', _pickDocument),
              item(Icons.photo_camera_rounded, const Color(0xFFE54173),
                  'Kamera', () => _pickAndSend(true)),
              item(Icons.photo_rounded, const Color(0xFF28A8C8),
                  'Galeri', () => _pickAndSend(false)),
            ]),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              item(Icons.headphones_rounded, const Color(0xFFFD9D44),
                  'Audio', () => showSnack(context, 'Rekam voice note dari ikon mic')),
              item(Icons.location_on_rounded, const Color(0xFF1FAB63),
                  'Lokasi', () => showSnack(context, 'Bagikan lokasi: ketik alamat dulu di chat')),
              item(Icons.poll_rounded, const Color(0xFF2E8DE1),
                  'Polling', () => showSnack(context, 'Polling akan hadir di pembaruan berikutnya')),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _uploadAndSend(String path, String kind, String mime,
      {int duration = 0}) async {
    setState(() => _sending = true);
    try {
      await ChatService.instance.sendMedia(
        chatId, kind, path,
        mime: mime, text: _input.text.trim(), duration: duration,
        replyTo: _replyTo,
      );
      _input.clear();
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal kirim media: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startVoice() async {
    final ok = await _media.hasMicPermission;
    if (!ok) {
      if (mounted) showSnack(context, 'Izin mikrofon dibutuhkan untuk voice note', error: true);
      return;
    }
    await _media.startRecording();
    if (mounted) setState(() => _recording = true);
  }

  Future<void> _stopVoice({bool cancel = false}) async {
    if (cancel) {
      await _media.cancelRecording();
    } else {
      final r = await _media.stopRecording();
      if (r != null) {
        await _uploadAndSend(r.$1, 'voice', 'audio/aac', duration: r.$2);
      }
    }
    if (mounted) setState(() => _recording = false);
  }

  void _showActions(Message m) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.reply),
            title: const Text('Balas (Reply)'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _replyTo = m);
            },
          ),
          ListTile(
            leading: Icon(_starred[m.id] == true ? Icons.star : Icons.star_border),
            title: Text(_starred[m.id] == true ? 'Hapus bintang' : 'Beri bintang'),
            onTap: () {
              Navigator.pop(context);
              setState(() => _starred[m.id] = !(_starred[m.id] ?? false));
            },
          ),
          ListTile(
            leading: const Icon(Icons.push_pin_outlined),
            title: const Text('Pin pesan'),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                _pinned.add('${m.senderName}: ${_previewText(m)}');
              });
            },
          ),
          ListTile(
            leading: const Icon(Icons.forward),
            title: const Text('Forward'),
            onTap: () async {
              Navigator.pop(context);
              await _forward(m);
            },
          ),
          if (m.senderId == _me && !m.deletedForAll)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Hapus untuk semua', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                try {
                  await ChatService.instance.deleteForAll(chatId, m.id);
                } catch (e) {
                  if (mounted) showSnack(context, '$e', error: true);
                }
              },
            ),
        ]),
      ),
    );
  }

  String _previewText(Message m) {
    if (m.deletedForAll) return 'Pesan dihapus';
    return m.isMedia
        ? switch (m.kind) {
            'image' => 'Foto', 'voice' => 'Pesan suara',
            'video' => 'Video', _ => 'Berkas' }
        : m.text;
  }

  Future<void> _forward(Message m) async {
    final chats = ChatService.instance.chats;
    if (!mounted) return;
    final target = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Teruskan ke:', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ...chats.map((c) => ListTile(
                leading: VAvatar(base64: c.isGroup ? c.avatar : null, name: c.isGroup ? c.name : _memberName(c, _me)),
                title: Text(c.isGroup ? c.name : _memberName(c, _me)),
                onTap: () => Navigator.pop(context, c.id),
              )),
        ]),
      ),
    );
    if (target != null) {
      try {
        if (m.isMedia) {
          final f = await _media.cachedLocal(m.mediaId) ??
              await _media.downloadMedia(m.mediaId, mime: m.mime);
          await ChatService.instance.sendMedia(target, m.kind, f.path,
              mime: m.mime, name: m.name, duration: m.duration);
        } else {
          await ChatService.instance.sendText(target, m.text, forwarded: true);
        }
        if (mounted) showSnack(context, 'Pesan diteruskan');
      } catch (e) {
        if (mounted) showSnack(context, 'Forward gagal: $e', error: true);
      }
    }
  }

  Future<void> _startCall({required bool video}) async {
    if (isGroup) {
      showSnack(context, 'Panggilan grup segera hadir — untuk sekarang panggil 1-1');
      return;
    }
    final otherId = chat.members.firstWhere((m) => m != _me, orElse: () => '');
    if (otherId.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CallScreen.outgoing(chatId: chatId, peerName: _title, video: video),
    ));
  }

  Future<void> _blockOther() async {
    final otherId = chat.members.firstWhere((m) => m != _me, orElse: () => '');
    try {
      await ChatService.instance.block(otherId);
      if (mounted) showSnack(context, 'Kontak diblokir');
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    final msgs = svc.messagesOf(chatId);
    final typing = svc.typingOf(chatId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: isGroup
              ? () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => GroupInfoScreen(chat: chat)))
              : null,
          child: Row(children: [
            VAvatar(base64: _avatar, name: _title, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_title, style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                      fontFamily: AppTheme.fontBody)),
                  Text(
                    typing.isNotEmpty
                        ? '${isGroup ? "${typing.length} orang " : ""}sedang mengetik...'
                        : isGroup ? '${chat.members.length} anggota' : 'online',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12, fontFamily: AppTheme.fontMono),
                  ),
                ],
              ),
            ),
          ]),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.videocam),
              onPressed: () => _startCall(video: true)),
          IconButton(icon: const Icon(Icons.call),
              onPressed: () => _startCall(video: false)),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'block') _blockOther();
              if (v == 'info') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => GroupInfoScreen(chat: chat)));
              }
            },
            itemBuilder: (_) => [
              if (!isGroup)
                const PopupMenuItem(
                    value: 'block',
                    child: ListTile(
                        leading: Icon(Icons.block, color: Colors.red),
                        title: Text('Blokir kontak',
                            style: TextStyle(color: Colors.red)))),
              PopupMenuItem(
                  value: 'info',
                  child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(isGroup ? 'Info grup' : 'Info kontak'))),
            ],
          ),
        ],
      ),
      body: Column(children: [
        if (_pinned.isNotEmpty)
          Container(
            width: double.infinity,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.waGreenDeep
                : AppTheme.waGreenSoft,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Icon(Icons.push_pin, size: 16,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.waGreenSoft
                      : AppTheme.waGreenDeep),
              const SizedBox(width: 8),
              Expanded(child: Text(_pinned.last,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.waGreenSoft
                          : AppTheme.waGreenDeep))),
              IconButton(
                icon: Icon(Icons.close, size: 16,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.waGreenSoft
                        : AppTheme.waGreenDeep),
                onPressed: () => setState(() => _pinned.clear()),
              ),
            ]),
          ),
        Expanded(
          child: Container(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.waChatBgDark
                : AppTheme.waChatBgLight,
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              itemCount: msgs.length,
              itemBuilder: (context, i) => MessageBubble(
                msg: msgs[i],
                isMine: msgs[i].senderId == _me || msgs[i].senderId == 'me',
                isGroup: isGroup,
                starred: _starred[msgs[i].id] == true,
                onLongPress: () => _showActions(msgs[i]),
              ),
            ),
          ),
        ),
        InputBar(
          controller: _input,
          sending: _sending,
          recording: _recording,
          replyTo: _replyTo,
          onSend: _sendText,
          onPickImage: () => _pickAndSend(false),
          onCamera: () => _pickAndSend(true),
          onVideo: _pickVideo,
          onAttach: _showAttachmentSheet,
          onStartVoice: _startVoice,
          onStopVoice: () => _stopVoice(),
          onCancelVoice: () => _stopVoice(cancel: true),
          onCancelReply: () => setState(() => _replyTo = null),
        ),
      ]),
    );
  }
}

/// Bubble pesan (stateful supaya tombol play voice punya state).
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    super.key,
    required this.msg,
    required this.isMine,
    required this.isGroup,
    required this.starred,
    required this.onLongPress,
  });
  final Message msg;
  final bool isMine;
  final bool isGroup;
  final bool starred;
  final VoidCallback onLongPress;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  bool _playing = false;

  Future<void> _toggleVoice() async {
    final svc = MediaService.instance;
    if (_playing) {
      await svc.stopVoice();
      if (mounted) setState(() => _playing = false);
    } else {
      final f = await svc.cachedLocal(widget.msg.mediaId) ??
          await svc.downloadMedia(widget.msg.mediaId, mime: widget.msg.mime);
      await svc.playVoice(f.path);
      if (mounted) setState(() => _playing = true);
    }
  }

  Future<void> _openMedia() async {
    final svc = MediaService.instance;
    final f = await svc.cachedLocal(widget.msg.mediaId) ??
        await svc.downloadMedia(widget.msg.mediaId, mime: widget.msg.mime);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent,
            iconTheme: const IconThemeData(color: Colors.white)),
        body: Center(child: Image.file(f, fit: BoxFit.contain)),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.msg;
    if (msg.kind == 'system') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF182229)
                  : Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: AppTheme.shadowLight(off: 1)),
          child: Text(msg.text, textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.waTextSecDark
                      : AppTheme.waTextSecLight,
                  fontSize: 12)),
        ),
      );
    }
    if (msg.deletedForAll) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.bubbleInDark
                  : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dBorder
                      : AppTheme.cartoonBorder,
                  width: 1.2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.block, size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text('Pesan ini telah dihapus',
                style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.5)),
          ]),
        ),
      );
    }
    return Align(
      alignment: widget.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: widget.onLongPress,
        onTap: msg.isMedia ? _openMedia : null,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          decoration: BoxDecoration(
            color: widget.isMine
                ? (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.bubbleOutDark
                    : AppTheme.bubbleOutLight)
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.bubbleInDark
                    : AppTheme.bubbleInLight),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: Radius.circular(widget.isMine ? 12 : 3),
              bottomRight: Radius.circular(widget.isMine ? 3 : 12),
            ),
            border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.dBorder
                    : AppTheme.cartoonBorder,
                width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isGroup && !widget.isMine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(msg.senderName,
                      style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.waGreen
                              : AppTheme.waTealDeep,
                          fontSize: 12, fontWeight: FontWeight.w600))),
              if (msg.replyTo != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(6),
                      border: Border(
                          left: BorderSide(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? AppTheme.waGreen
                                  : AppTheme.waTealDeep,
                              width: 3))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((msg.replyTo!['senderName'] ?? '') as String,
                        style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.waGreen
                                : AppTheme.waTealDeep,
                            fontSize: 11.5, fontWeight: FontWeight.w600)),
                    Text((msg.replyTo!['preview'] ?? '') as String,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ]),
                ),
              _content(context),
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (widget.starred)
                  Icon(Icons.star, size: 12,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.waGreen
                          : AppTheme.waTealDeep),
                if (widget.starred) const SizedBox(width: 3),
                if (msg.forwarded)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text('diteruskan',
                        style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ),
                Text(clockOf(msg.createdAt),
                    style: TextStyle(fontSize: 10.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                if (widget.isMine) ...[
                  const SizedBox(width: 3),
                  Icon(msg.pending ? Icons.schedule : Icons.done_all,
                      size: 13,
                      color: msg.pending
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : AppTheme.waTickBlue),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final msg = widget.msg;
    switch (msg.kind) {
      case 'image':
        return FutureBuilder<Uint8List?>(
          future: _loadBytes(),
          builder: (context, snap) {
            if (snap.hasData) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(snap.data!,
                    width: 220, height: 200, fit: BoxFit.cover, gaplessPlayback: true),
              );
            }
            return const SizedBox(width: 220, height: 160,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
          },
        );
      case 'voice':
        return Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            onPressed: _toggleVoice,
          ),
          Text('${msg.duration}s',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 6),
          const Icon(Icons.graphic_eq, size: 18, color: Colors.grey),
        ]);
      case 'video':
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 120, height: 90,
            decoration: BoxDecoration(
                color: Colors.black26, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.play_circle_fill, size: 40, color: Colors.white),
          ),
          const SizedBox(width: 6),
          const Text('Video', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
        ]);
      case 'file':
        return Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.insert_drive_file_outlined, size: 26, color: Colors.blue),
          const SizedBox(width: 8),
          Flexible(child: Text(msg.name.isEmpty ? 'berkas' : msg.name,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13))),
          const SizedBox(width: 6),
          Text('${(msg.size / 1024).toStringAsFixed(0)}KB',
              style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600)),
        ]);
      default:
        return Text(msg.text, style: const TextStyle(fontSize: 14.5, height: 1.3));
    }
  }

  Future<Uint8List?> _loadBytes() async {
    final svc = MediaService.instance;
    File? f = await svc.cachedLocal(widget.msg.mediaId);
    f ??= await svc.downloadMedia(widget.msg.mediaId, mime: widget.msg.mime);
    return f.readAsBytes();
  }
}

/// Bar input: reply preview, attachment, voice record, send.
/// Bar input gaya WhatsApp: pill input di atas wallpaper + ikon lampiran
/// (membuka sheet lampiran WA) + ikon kamera + tombol mic/send hijau bulat.
class InputBar extends StatelessWidget {
  const InputBar({
    super.key,
    required this.controller,
    required this.sending,
    required this.recording,
    required this.replyTo,
    required this.onSend,
    required this.onPickImage,
    required this.onCamera,
    required this.onVideo,
    required this.onAttach,
    required this.onStartVoice,
    required this.onStopVoice,
    required this.onCancelVoice,
    required this.onCancelReply,
  });

  final TextEditingController controller;
  final bool sending;
  final bool recording;
  final Message? replyTo;
  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onCamera;
  final VoidCallback onVideo;
  final VoidCallback onAttach;
  final VoidCallback onStartVoice;
  final VoidCallback onStopVoice;
  final VoidCallback onCancelVoice;
  final VoidCallback onCancelReply;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2E33) : const Color(0xFFF0F0F0),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Container(
                  width: 4,
                  height: 36,
                  decoration: BoxDecoration(
                    color: dark ? AppTheme.waGreen : AppTheme.waTealDeep,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Membalas ${replyTo!.senderName}',
                        style: TextStyle(
                            color: dark ? AppTheme.waGreen : AppTheme.waTealDeep,
                            fontWeight: FontWeight.w600, fontSize: 12.5)),
                    Text(replyTo!.isMedia ? 'Media' : replyTo!.text,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight)),
                  ]),
                ),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onCancelReply),
              ]),
            ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (recording) ...[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                      color: dark ? AppTheme.waInputDark : Colors.white,
                      borderRadius: BorderRadius.circular(26)),
                  child: Row(children: [
                    const Icon(Icons.mic, color: AppTheme.waTeal, size: 22),
                    const SizedBox(width: 10),
                    Text('Merekam...', style: TextStyle(
                        color: dark ? AppTheme.dCream : AppTheme.ink, fontSize: 14)),
                    const Spacer(),
                    GestureDetector(
                        onTap: onCancelVoice,
                        child: Icon(Icons.delete_outline,
                            color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight)),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
              _SendOrb(icon: Icons.send, onPressed: onStopVoice),
            ] else ...[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: dark ? AppTheme.waInputDark : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(children: [
                    IconButton(
                      icon: Icon(Icons.attach_file_rounded,
                          color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight,
                          size: 24),
                      onPressed: onAttach,
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        maxLines: 4,
                        minLines: 1,
                        textInputAction: TextInputAction.newline,
                        style: TextStyle(
                            fontSize: 15,
                            color: dark ? AppTheme.dCream : AppTheme.ink),
                        decoration: InputDecoration(
                          hintText: 'Pesan',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          hintStyle: TextStyle(
                              color: dark
                                  ? AppTheme.waTextSecDark
                                  : AppTheme.waTextSecLight),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.camera_alt_rounded,
                          color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight,
                          size: 24),
                      onPressed: onCamera,
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, v, _) {
                  final hasText = v.text.trim().isNotEmpty;
                  return _SendOrb(
                    icon: hasText || sending ? Icons.send_rounded : Icons.mic,
                    onPressed: sending ? null : (hasText ? onSend : onStartVoice),
                  );
                },
              ),
            ],
          ]),
        ]),
      ),
    );
  }
}

/// Tombol bulat hijau (send / mic) gaya WhatsApp.
class _SendOrb extends StatelessWidget {
  const _SendOrb({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: dark ? AppTheme.waTeal : AppTheme.waGreen,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 22),
        onPressed: onPressed,
      ),
    );
  }
}
