/// ChatScreen — layar percakapan 1-1 & grup ala WhatsApp.
/// Fitur: teks, foto (kamera/galeri), video, voice note, reply, forward, pin,
/// bintang, hapus-untuk-semua, typing indicator, blokir (DM), call 1-1.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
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
            color: AppTheme.accent,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              const Icon(Icons.push_pin, size: 16, color: AppTheme.ink),
              const SizedBox(width: 8),
              Expanded(child: Text(_pinned.last,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppTheme.ink,
                      fontFamily: AppTheme.fontBody))),
              IconButton(
                icon: const Icon(Icons.close, size: 16, color: AppTheme.ink),
                onPressed: () => setState(() => _pinned.clear()),
              ),
            ]),
          ),
        Expanded(
          child: Container(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF0B141A)
                : const Color(0xFFECE5DD),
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

  String _previewText(Message m) {
    if (m.deletedForAll) return 'Pesan dihapus';
    return m.isMedia
        ? switch (m.kind) {
            'image' => 'Foto', 'voice' => 'Pesan suara',
            'video' => 'Video', _ => 'Berkas' }
        : m.text;
  }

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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.dSurface
                  : AppTheme.ink,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dBorder
                      : AppTheme.ink, width: 2),
              boxShadow: [
                BoxShadow(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.black
                        : AppTheme.ink.withOpacity(0.35),
                    offset: const Offset(2, 2), blurRadius: 0),
              ]),
          child: Text(msg.text, textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dCream
                      : Colors.white,
                  fontSize: 12, fontFamily: AppTheme.fontMono)),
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
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dBorder
                      : AppTheme.ink, width: 1.6)),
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
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(widget.isMine ? 14 : 3),
              bottomRight: Radius.circular(widget.isMine ? 3 : 14),
            ),
            border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.dBorder
                    : AppTheme.ink, width: 1.6),
            boxShadow: [
              BoxShadow(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.black
                      : AppTheme.ink,
                  offset: const Offset(2, 2), blurRadius: 0),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isGroup && !widget.isMine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(msg.senderName,
                      style: const TextStyle(color: AppTheme.accentDark,
                          fontSize: 11.5, fontWeight: FontWeight.w700,
                          fontFamily: AppTheme.fontMono)),
                ),
              if (msg.replyTo != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppTheme.accentDark, width: 1.4)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((msg.replyTo!['senderName'] ?? '') as String,
                        style: const TextStyle(color: AppTheme.accentDark,
                            fontSize: 11, fontWeight: FontWeight.w700)),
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
                  const Icon(Icons.star, size: 12, color: AppTheme.accentDark),
                if (widget.starred) const SizedBox(width: 3),
                if (msg.forwarded)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text('diteruskan',
                        style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ),
                Text(clockOf(msg.createdAt),
                    style: TextStyle(fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                if (widget.isMine) ...[
                  const SizedBox(width: 3),
                  Icon(msg.pending ? Icons.schedule : Icons.done_all,
                      size: 13,
                      color: msg.pending
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : AppTheme.success),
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
  final VoidCallback onStartVoice;
  final VoidCallback onStopVoice;
  final VoidCallback onCancelVoice;
  final VoidCallback onCancelReply;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dSurface
                      : AppTheme.creamSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.dBorder
                          : AppTheme.ink, width: 1.6)),
              child: Row(children: [
                Container(width: 3, height: 32, color: AppTheme.accentDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Membalas ${replyTo!.senderName}',
                        style: const TextStyle(color: AppTheme.accentDark,
                            fontWeight: FontWeight.w700, fontSize: 12,
                            fontFamily: AppTheme.fontMono)),
                    Text(replyTo!.isMedia ? 'Media' : replyTo!.text,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5)),
                  ]),
                ),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onCancelReply),
              ]),
            ),
          Row(children: [
            if (recording) ...[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                      color: AppTheme.dangerSoft.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.dBorder
                              : AppTheme.ink, width: 2)),
                  child: Row(children: [
                    const Icon(Icons.mic, color: AppTheme.dangerSoft),
                    const SizedBox(width: 8),
                    const Text('Merekam...', style: TextStyle(
                        color: AppTheme.dangerSoft,
                        fontFamily: AppTheme.fontMono, fontSize: 13)),
                    const Spacer(),
                    IconButton(onPressed: onCancelVoice,
                        icon: const Icon(Icons.delete_outline, color: AppTheme.dangerSoft)),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              _SendOrb(
                icon: Icons.send,
                onPressed: onStopVoice,
              ),
            ] else ...[
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: 'Tulis pesan...',
                    prefixIcon: PopupMenuButton<String>(
                      icon: const Icon(Icons.attach_file),
                      onSelected: (v) {
                        if (v == 'image') onPickImage();
                        if (v == 'camera') onCamera();
                        if (v == 'video') onVideo();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'image', child: ListTile(
                            leading: Icon(Icons.image_outlined),
                            title: Text('Foto dari galeri'))),
                        PopupMenuItem(value: 'camera', child: ListTile(
                            leading: Icon(Icons.photo_camera_outlined),
                            title: Text('Foto dari kamera'))),
                        PopupMenuItem(value: 'video', child: ListTile(
                            leading: Icon(Icons.videocam_outlined),
                            title: Text('Video'))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, v, _) {
                  final hasText = v.text.trim().isNotEmpty;
                  return _SendOrb(
                    icon: hasText || sending ? Icons.send : Icons.mic,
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

/// Tombol bulat kuning neobrutalism (send / mic).
class _SendOrb extends StatelessWidget {
  const _SendOrb({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Container(
      width: 52, height: 52,
      decoration: BoxDecoration(
        color: AppTheme.accent,
        shape: BoxShape.circle,
        border: Border.all(color: bc, width: 2),
        boxShadow: [BoxShadow(color: bc, offset: const Offset(3, 3), blurRadius: 0)],
      ),
      child: IconButton(
        icon: Icon(icon, color: AppTheme.ink),
        onPressed: onPressed,
      ),
    );
  }
}
