/// Status 24 jam + Channel publik service.
import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import 'media_service.dart';

class StatusService extends ChangeNotifier {
  StatusService._();
  static final StatusService instance = StatusService._();

  final api = ApiClient.instance;
  final media = MediaService.instance;

  List<StatusUser> statuses = [];
  bool loading = false;
  String? error;

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      final raw = await api.statusList();
      statuses = raw.map(StatusUser.fromJson).where((s) => s.items.isNotEmpty).toList();
      error = null;
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  Future<void> postText(String text, String bg) async {
    await api.statusPost({'kind': 'text', 'text': text, 'bg': bg});
    await refresh();
  }

  Future<void> postMedia(String path, String kind, String mime) async {
    final mediaId = await media.uploadMedia(
      chatId: '', kind: kind, path: path, mime: mime, name: '',
    );
    await api.statusPost({'kind': kind, 'mediaId': mediaId, 'mime': mime});
    await refresh();
  }

  Future<void> markViewed(String itemId, String uid) =>
      api.statusView(itemId, uid);

  Future<void> delete(String itemId) async {
    await api.statusDelete(itemId);
    await refresh();
  }
}

class ChannelService extends ChangeNotifier {
  ChannelService._();
  static final ChannelService instance = ChannelService._();

  final api = ApiClient.instance;
  final media = MediaService.instance;

  List<Channel> channels = [];
  bool loading = false;
  String? error;

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      final raw = await api.channelList();
      channels = raw.map(Channel.fromJson).toList();
      error = null;
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    notifyListeners();
  }

  Future<List<ChannelPost>> posts(String channelId) async {
    final raw = await api.channelPosts(channelId);
    return raw.map(ChannelPost.fromJson).toList();
  }

  Future<Channel> create(String name, String handle, String desc) async {
    final r = await api.channelCreate(name, handle, desc);
    await refresh();
    return Channel.fromJson((r['channel'] ?? {}) as Map<String, dynamic>);
  }

  Future<ChannelPost> postText(String channelId, String text) async {
    final r = await api.channelPost({'id': channelId, 'kind': 'text', 'text': text});
    return ChannelPost.fromJson((r['post'] ?? {}) as Map<String, dynamic>);
  }

  Future<ChannelPost> postMedia(String channelId, String path, String kind, String mime) async {
    final mediaId = await media.uploadMedia(
      chatId: '', kind: kind, path: path, mime: mime, name: '',
    );
    final r = await api.channelPost({'id': channelId, 'kind': kind, 'mediaId': mediaId, 'mime': mime});
    return ChannelPost.fromJson((r['post'] ?? {}) as Map<String, dynamic>);
  }

  Future<void> toggleLike(String channelId, String postId) =>
      api.channelLike(channelId, postId);

  Future<void> follow(String channelId) async {
    await api.channelFollow(channelId);
    await refresh();
  }

  Future<void> unfollow(String channelId) async {
    await api.channelUnfollow(channelId);
    await refresh();
  }

  Future<void> deletePost(String channelId, String postId) async {
    await api.channelDeletePost(channelId, postId);
  }
}
