/// Chat service — daftar chat, pesan, polling realtime-lite, typing, receipts.
/// Semua via backend (backend-mediated). Client TIDAK akses Firestore langsung.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/models.dart';
import 'media_service.dart';

class ChatService extends ChangeNotifier {
  ChatService._();
  static final ChatService instance = ChatService._();

  final api = ApiClient.instance;
  final media = MediaService.instance;

  List<Chat> chats = [];
  bool loadingChats = false;
  String? chatsError;

  Timer? _chatsTimer;

  // ----- daftar chat (polling) -----
  Future<void> refreshChats() async {
    try {
      final raw = await api.chatsList();
      chats = raw.map(Chat.fromJson).toList();
      chatsError = null;
    } catch (e) {
      chatsError = e.toString();
    }
    notifyListeners();
  }

  void startPolling() {
    _chatsTimer ??= Timer.periodic(AppConstants.chatsPollInterval, (_) {
      refreshChats();
    });
  }

  void stopPolling() {
    _chatsTimer?.cancel();
    _chatsTimer = null;
  }

  // ----- satu chat: pesan + typing -----
  List<Message> messagesOf(String chatId) => _messages[chatId] ?? <Message>[];
  Set<String> typingOf(String chatId) => _typing[chatId] ?? <String>{};
  bool hasMoreOf(String chatId) => _hasMore[chatId] ?? false;

  final Map<String, List<Message>> _messages = {};
  final Map<String, Set<String>> _typing = {};
  final Map<String, bool> _hasMore = {};
  final Map<String, Timer?> _msgTimers = {};
  final Map<String, int> _after = {};
  final Map<String, int> _lastReadSent = {};

  Future<void> openChat(String chatId) async {
    _messages[chatId] ??= <Message>[];
    await _poll(chatId, initial: true);
    _msgTimers[chatId] ??= Timer.periodic(AppConstants.msgPollInterval, (_) => _poll(chatId));
    try {
      await api.receipts(chatId);
    } catch (_) {}
  }

  Future<void> _poll(String chatId, {bool initial = false}) async {
    try {
      final after = initial ? 0 : (_after[chatId] ?? 0);
      final r = await api.messagesList(chatId, after: after, limit: initial ? 50 : 30);
      final list = ((r['messages'] as List<dynamic>?) ?? [])
          .map((e) => Message.fromJson(e as Map<String, dynamic>))
          .toList();
      final typingMap = (r['typing'] as Map<String, dynamic>?) ?? {};
      _typing[chatId] = typingMap.keys.toSet();

      if (initial) {
        _messages[chatId] = list;
        _hasMore[chatId] = list.length >= 50;
      } else if (list.isNotEmpty) {
        final cur = _messages[chatId] ?? <Message>[];
        final ids = cur.map((m) => m.id).toSet();
        cur.addAll(list.where((m) => !ids.contains(m.id)));
        _messages[chatId] = cur..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      }
      final all = _messages[chatId] ?? <Message>[];
      if (all.isNotEmpty) _after[chatId] = all.last.createdAt;
      notifyListeners();
      // tandai terbaca tiap kali ada pesan baru dari orang lain
      if (list.any((m) => true)) {
        final now = DateTime.now().millisecondsSinceEpoch;
        if ((_lastReadSent[chatId] ?? 0) + 4000 < now) {
          _lastReadSent[chatId] = now;
          try { await api.receipts(chatId); } catch (_) {}
        }
      }
    } catch (_) {
      // diam — polling berikutnya coba lagi
    }
  }

  Future<void> loadOlder(String chatId) async {
    // v1: server mengembalikan 50 terbaru; muat lebih lama = paginasi offset
    // (disederhanakan: tidak dimuat, cukup 50 pesan pertama)
  }

  Future<void> closeChat(String chatId) async {
    _msgTimers[chatId]?.cancel();
    _msgTimers[chatId] = null;
    _typing.remove(chatId);
    try { await api.typing(chatId, false); } catch (_) {}
  }

  Future<void> setTyping(String chatId, bool typing) async {
    try { await api.typing(chatId, typing); } catch (_) {}
  }

  // ----- kirim pesan -----
  Future<Message> sendText(String chatId, String text,
      {Message? replyTo, bool forwarded = false}) async {
    final pending = Message(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      senderId: 'me', kind: 'text', text: text,
      replyTo: replyTo == null
          ? null
          : {'id': replyTo.id, 'senderName': replyTo.senderName, 'preview': _preview(replyTo)},
      forwarded: forwarded,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      pending: true,
    );
    _messages[chatId] = [...(messagesOf(chatId)), pending];
    notifyListeners();
    try {
      await api.messagesSend({
        'chatId': chatId,
        'kind': 'text',
        'text': text,
        if (replyTo != null)
          'replyTo': {'id': replyTo.id, 'senderName': replyTo.senderName, 'preview': _preview(replyTo)},
        'forwarded': forwarded,
      });
      final sent = Message(
        id: 's_${DateTime.now().millisecondsSinceEpoch}',
        senderId: 'me', kind: 'text', text: text,
        replyTo: pending.replyTo, forwarded: forwarded,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      final cur = [...messagesOf(chatId)]..removeWhere((m) => m.id == pending.id);
      _messages[chatId] = cur;
      notifyListeners();
      await _poll(chatId);
      return sent;
    } catch (e) {
      pending.failed = true;
      pending.pending = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> sendMedia(
    String chatId,
    String kind,
    String path, {
    String mime = 'application/octet-stream',
    String text = '',
    String name = '',
    int duration = 0,
    Message? replyTo,
    void Function(int, int)? onProgress,
  }) async {
    final mediaId = await media.uploadMedia(
      chatId: chatId, kind: kind, path: path, mime: mime,
      name: name, duration: duration, onProgress: onProgress,
    );
    await api.messagesSend({
      'chatId': chatId,
      'kind': kind,
      'text': text,
      'mediaId': mediaId,
      if (replyTo != null)
        'replyTo': {'id': replyTo.id, 'senderName': replyTo.senderName, 'preview': _preview(replyTo)},
    });
    await _poll(chatId);
  }

  Future<void> deleteForAll(String chatId, String msgId) async {
    await api.messagesDelete(chatId, msgId);
    await _poll(chatId);
  }

  String _preview(Message m) {
    if (m.deletedForAll) return 'Pesan dihapus';
    switch (m.kind) {
      case 'image': return 'Foto';
      case 'voice': return 'Pesan suara';
      case 'video': return 'Video';
      case 'file': return 'Berkas: ${m.name}';
      default: return m.text;
    }
  }

  // ----- profil & pengguna -----
  Future<List<AppUser>> searchUsers(String q) async {
    final raw = await api.usersSearch(q);
    return raw.map(AppUser.fromJson).toList();
  }

  Future<Chat> openDm(String uid) async {
    final r = await api.chatsCreateDm(uid);
    return Chat.fromJson((r['chat'] ?? {}) as Map<String, dynamic>);
  }

  Future<Chat> createGroup(String name, List<String> members) async {
    final r = await api.chatsCreateGroup(name, members);
    return Chat.fromJson((r['chat'] ?? {}) as Map<String, dynamic>);
  }

  Future<void> leaveGroup(String chatId, String uid) async {
    await api.chatsRemoveMember(chatId, uid);
    await refreshChats();
  }

  Future<void> removeMember(String chatId, String uid) =>
      api.chatsRemoveMember(chatId, uid);

  Future<void> addMembers(String chatId, List<String> uids) =>
      api.chatsAddMembers(chatId, uids);

  // ----- blokir -----
  Future<void> block(String uid) => api.blockAdd(uid);
  Future<void> unblock(String uid) => api.blockRemove(uid);
  Future<List<Map<String, dynamic>>> blockedUsers() => api.blocksList();
}
