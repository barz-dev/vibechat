/// REST client untuk backend VibeChat (Vercel Functions).
/// Menyimpan JWT di Flutter Secure Storage; menyuntikkan Authorization header.
/// Semua secret tetap di server — client hanya pegang JWT + identifier publik.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'constants.dart';

class ApiException implements Exception {
  ApiException(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _tokenKey = 'vibechat_jwt';
  static const _userKey = 'vibechat_user';

  String? _cachedToken;
  Map<String, dynamic>? _cachedUser;

  Future<String?> getToken() async {
    _cachedToken ??= await _storage.read(key: _tokenKey);
    return _cachedToken;
  }

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> saveUser(Map<String, dynamic> user) async {
    _cachedUser = user;
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  Future<Map<String, dynamic>?> getCachedUser() async {
    if (_cachedUser != null) return _cachedUser;
    final raw = await _storage.read(key: _userKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _cachedUser = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    return _cachedUser;
  }

  Future<void> clearSession() async {
    _cachedToken = null;
    _cachedUser = null;
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(AppConstants.apiBaseUrl);
    return base.replace(
      path: path,
      queryParameters: query == null ? null : {...base.queryParameters, ...query},
    );
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    int retries = 1,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    final payload = body == null ? null : jsonEncode(body);

    http.Response res;
    var attempt = 0;
    while (true) {
      try {
        final req = http.Request(method, _uri(path, query))
          ..headers.addAll(headers);
        if (payload != null) req.body = payload;
        final streamed = await req.send().timeout(timeout);
        res = await http.Response.fromStream(streamed).timeout(timeout);
        break;
      } on TimeoutException {
        if (attempt++ >= retries) {
          throw ApiException(0, 'timeout', 'Koneksi ke server gagal (timeout)');
        }
      } on http.ClientException {
        if (attempt++ >= retries) {
          throw ApiException(0, 'network', 'Tidak ada koneksi ke server');
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }

    Map<String, dynamic> data;
    try {
      data = res.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(res.body) as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(res.statusCode, 'bad_response', 'Balasan server tidak valid');
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    throw ApiException(
      res.statusCode,
      (data['error'] as String?) ?? 'http_${res.statusCode}',
      (data['message'] as String?) ?? 'Terjadi kesalahan (${res.statusCode})',
    );
  }

  // ======== Auth ========

  Future<Map<String, dynamic>> checkUsername(String username) =>
      request('GET', '/api/auth/check-username',
          query: {'u': username}, auth: false);

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
    required String name,
  }) =>
      request('POST', '/api/auth/register', body: {
        'username': username,
        'email': email,
        'password': password,
        'name': name,
      }, auth: false);

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) =>
      request('POST', '/api/auth/login',
          body: {'email': email, 'password': password}, auth: false);

  Future<void> sendOtp(String email, {bool reset = false}) =>
      request('POST', '/api/auth/otp-send',
          body: {'email': email, 'purpose': reset ? 'reset' : 'verify'},
          auth: false);

  Future<Map<String, dynamic>> verifyOtp(String email, String code,
      {bool reset = false}) =>
      request('POST', '/api/auth/otp-verify',
          body: {'email': email, 'code': code, 'purpose': reset ? 'reset' : 'verify'},
          auth: false);

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      request('POST', '/api/auth/reset-password', body: {
        'email': email,
        'code': code,
        'newPassword': newPassword,
      }, auth: false);

  Future<Map<String, dynamic>> getTurnCredentials() =>
      request('POST', '/api/turn', body: {});

  // ======== Chat ========

  Future<Map<String, dynamic>> profileGet({String? uid}) =>
      request('POST', '/api/chat/profile-get', body: {'uid': uid});

  Future<Map<String, dynamic>> profileUpdate({
    String? name,
    String? about,
    String? avatar,
  }) =>
      request('POST', '/api/chat/profile-update',
          body: {'name': name, 'about': about, 'avatar': avatar});

  Future<List<Map<String, dynamic>>> usersSearch(String q) async {
    final r = await request('POST', '/api/chat/users-search', body: {'q': q});
    return ((r['users'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<List<Map<String, dynamic>>> chatsList() async {
    final r = await request('POST', '/api/chat/chats-list', body: {});
    return ((r['chats'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<Map<String, dynamic>> chatsCreateDm(String uid) =>
      request('POST', '/api/chat/chats-create-dm', body: {'uid': uid});

  Future<Map<String, dynamic>> chatsCreateGroup(
          String name, List<String> members) =>
      request('POST', '/api/chat/chats-create-group',
          body: {'name': name, 'members': members});

  Future<Map<String, dynamic>> chatsGet(String chatId) =>
      request('POST', '/api/chat/chats-get', body: {'chatId': chatId});

  Future<void> chatsUpdate(String chatId,
          {String? name, String? avatar}) =>
      request('POST', '/api/chat/chats-update',
          body: {'chatId': chatId, 'name': name, 'avatar': avatar});

  Future<List<String>> chatsAddMembers(String chatId, List<String> members) async {
    final r = await request('POST', '/api/chat/chats-add-members',
        body: {'chatId': chatId, 'members': members});
    return ((r['members'] as List<dynamic>?) ?? [])
        .map((e) => e as String)
        .toList();
  }

  Future<List<String>> chatsRemoveMember(String chatId, String uid) async {
    final r = await request('POST', '/api/chat/chats-remove-member',
        body: {'chatId': chatId, 'uid': uid});
    return ((r['members'] as List<dynamic>?) ?? [])
        .map((e) => e as String)
        .toList();
  }

  Future<Map<String, dynamic>> messagesList(String chatId,
      {int after = 0, int limit = 50}) =>
      request('POST', '/api/chat/messages-list',
          body: {'chatId': chatId, 'after': after, 'limit': limit});

  Future<void> messagesSend(Map<String, dynamic> msg) =>
      request('POST', '/api/chat/messages-send', body: msg);

  Future<void> messagesDelete(String chatId, String msgId) =>
      request('POST', '/api/chat/messages-delete',
          body: {'chatId': chatId, 'msgId': msgId});

  Future<void> receipts(String chatId) =>
      request('POST', '/api/chat/receipts', body: {'chatId': chatId});

  Future<void> typing(String chatId, bool state) =>
      request('POST', '/api/chat/typing',
          body: {'chatId': chatId, 'state': state});

  Future<String> mediaInit({
    required String chatId,
    required String kind,
    required String mime,
    required int size,
    required String name,
    required int chunkCount,
    int duration = 0,
  }) async {
    final r = await request('POST', '/api/chat/media-init', body: {
      'chatId': chatId,
      'kind': kind,
      'mime': mime,
      'size': size,
      'name': name,
      'chunkCount': chunkCount,
      'duration': duration,
    });
    return (r['mediaId'] ?? '') as String;
  }

  Future<bool> mediaChunk(String mediaId, int index, String dataB64) async {
    final r = await request('POST', '/api/chat/media-chunk', body: {
      'mediaId': mediaId,
      'index': index,
      'data': dataB64,
    });
    return r['done'] == true;
  }

  Future<Map<String, dynamic>> mediaMeta(String id) =>
      request('POST', '/api/chat/media-meta', body: {'id': id});

  Future<String> mediaChunkGet(String id, int index) async {
    final r = await request('POST', '/api/chat/media-chunk-get',
        body: {'id': id, 'index': index});
    return (r['data'] ?? '') as String;
  }

  Future<List<Map<String, dynamic>>> blocksList() async {
    final r = await request('POST', '/api/chat/blocks-list', body: {});
    return ((r['blocks'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<void> blockAdd(String uid) =>
      request('POST', '/api/chat/block-add', body: {'uid': uid});

  Future<void> blockRemove(String uid) =>
      request('POST', '/api/chat/block-remove', body: {'uid': uid});

  // ======== Status ========

  Future<Map<String, dynamic>> statusPost(Map<String, dynamic> body) =>
      request('POST', '/api/status/post', body: body);

  Future<List<Map<String, dynamic>>> statusList() async {
    final r = await request('POST', '/api/status/list', body: {});
    return ((r['statuses'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<void> statusView(String itemId, String uid) =>
      request('POST', '/api/status/view', body: {'itemId': itemId, 'uid': uid});

  Future<List<Map<String, dynamic>>> statusViewers(String itemId, String uid) async {
    final r = await request('POST', '/api/status/viewers',
        body: {'itemId': itemId, 'uid': uid});
    return ((r['viewers'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<void> statusDelete(String itemId) =>
      request('POST', '/api/status/delete', body: {'itemId': itemId});

  Future<List<Map<String, dynamic>>> statusMy() async {
    final r = await request('POST', '/api/status/my', body: {});
    return ((r['items'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  // ======== Channel ========

  Future<List<Map<String, dynamic>>> channelList() async {
    final r = await request('POST', '/api/channel/list', body: {});
    return ((r['channels'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<Map<String, dynamic>> channelCreate(
          String name, String handle, String desc) =>
      request('POST', '/api/channel/create',
          body: {'name': name, 'handle': handle, 'desc': desc});

  Future<Map<String, dynamic>> channelInfo(String id) =>
      request('POST', '/api/channel/info', body: {'id': id});

  Future<List<Map<String, dynamic>>> channelPosts(String id) async {
    final r = await request('POST', '/api/channel/posts', body: {'id': id});
    return ((r['posts'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<Map<String, dynamic>> channelPost(Map<String, dynamic> body) =>
      request('POST', '/api/channel/post', body: body);

  Future<Map<String, dynamic>> channelLike(String id, String postId) =>
      request('POST', '/api/channel/like', body: {'id': id, 'postId': postId});

  Future<void> channelFollow(String id) =>
      request('POST', '/api/channel/follow', body: {'id': id});

  Future<void> channelUnfollow(String id) =>
      request('POST', '/api/channel/unfollow', body: {'id': id});

  Future<List<Map<String, dynamic>>> channelMyFollowing() async {
    final r = await request('POST', '/api/channel/my-following', body: {});
    return ((r['channels'] as List<dynamic>?) ?? [])
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  Future<void> channelDeletePost(String id, String postId) =>
      request('POST', '/api/channel/delete-post',
          body: {'id': id, 'postId': postId});

  Future<void> channelDelete(String id) =>
      request('POST', '/api/channel/delete', body: {'id': id});

  // ======== Call ========

  Future<Map<String, dynamic>> callStart({String? uid, String? chatId, required String type}) =>
      request('POST', '/api/call/start',
          body: {'uid': uid, 'chatId': chatId, 'type': type});

  Future<void> callAccept(String callId) =>
      request('POST', '/api/call/accept', body: {'callId': callId});

  Future<void> callDecline(String callId) =>
      request('POST', '/api/call/decline', body: {'callId': callId});

  Future<void> callEnd(String callId, {String reason = 'hangup'}) =>
      request('POST', '/api/call/end', body: {'callId': callId, 'reason': reason});

  Future<Map<String, dynamic>> callState(String callId) =>
      request('POST', '/api/call/state', body: {'callId': callId});

  Future<void> callSignal(String callId, String signalType,
          {String? to, Map<String, dynamic>? payload}) =>
      request('POST', '/api/call/signal', body: {
        'callId': callId,
        'signalType': signalType,
        'to': to,
        'payload': payload ?? {},
      });

  Future<Map<String, dynamic>> callSignals(String callId, {int after = 0}) =>
      request('POST', '/api/call/signals', body: {'callId': callId, 'after': after});

  // ======== FCM device token ========

  Future<void> fcmRegister(String token, {String platform = 'android'}) =>
      request('POST', '/api/fcm/register', body: {'token': token, 'platform': platform});

  Future<void> fcmUnregister(String token) =>
      request('POST', '/api/fcm/unregister', body: {'token': token});

  // ======== Owner ========

  Future<Map<String, dynamic>> ownerStats() => request('GET', '/api/owner/stats');

  Future<Map<String, dynamic>> ownerUsers({int page = 1, int limit = 20, String? query}) =>
      request('GET', '/api/owner/users', query: {
        'page': '$page',
        'limit': '$limit',
        if (query != null && query.isNotEmpty) 'query': query,
      });

  Future<void> ownerSetUserDisabled(String userId, bool disabled) =>
      request('PATCH', '/api/owner/users',
          body: {'userId': userId, 'disabled': disabled});

  Future<bool> ownerMaintenanceEnabled() async {
    final r = await request('GET', '/api/owner/maintenance');
    return r['enabled'] == true;
  }

  Future<void> ownerSetMaintenance(bool enabled) =>
      request('POST', '/api/owner/maintenance', body: {'enabled': enabled});

  Future<List<dynamic>> ownerBroadcasts() async {
    final r = await request('GET', '/api/owner/broadcast');
    return (r['items'] as List<dynamic>?) ?? [];
  }

  Future<void> ownerBroadcast(String title, String message) =>
      request('POST', '/api/owner/broadcast',
          body: {'title': title, 'message': message});

  // ======== Bisnis (daftar tunggu, diverifikasi owner) ========

  /// Daftar akun bisnis. body: businessName, category, logo, address, hours,
  /// email, website, description. Menunggu verifikasi owner.
  Future<Map<String, dynamic>> businessApply(Map<String, dynamic> body) =>
      request('POST', '/api/business/apply', body: body);

  /// Status pengajuan bisnis milik user ini.
  Future<Map<String, dynamic>> businessMy() =>
      request('GET', '/api/business/my');

  /// Owner: daftar pengajuan (?status=pending|approved|rejected|all)
  Future<Map<String, dynamic>> ownerBusinessList({String status = 'pending'}) =>
      request('GET', '/api/owner/business', query: {'status': status});

  /// Owner: putuskan pengajuan. decision = approve | reject
  Future<Map<String, dynamic>> ownerBusinessDecide(
          String id, String decision, String note) =>
      request('POST', '/api/owner/business',
          body: {'id': id, 'decision': decision, 'note': note});

  Future<Map<String, dynamic>> health() =>
      request('GET', '/api/health', auth: false);
}
