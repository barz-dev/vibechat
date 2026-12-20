/// Detail channel: feed post + like + posting (owner) + follow/unfollow.
import 'dart:io';

import 'package:flutter/material.dart';
import '../../core/theme.dart';

import '../../models/models.dart';
import '../../services/media_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';

class ChannelDetailScreen extends StatefulWidget {
  const ChannelDetailScreen({super.key, required this.channelId});
  final String channelId;

  @override
  State<ChannelDetailScreen> createState() => _ChannelDetailScreenState();
}

class _ChannelDetailScreenState extends State<ChannelDetailScreen> {
  Channel? _channel;
  List<ChannelPost> _posts = [];
  bool _loading = true;
  bool _sending = false;
  final _postCtrl = TextEditingController();
  final _media = MediaService.instance;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final svc = ChannelService.instance;
      final info = await svc.api.channelInfo(widget.channelId);
      _channel = Channel.fromJson((info['channel'] ?? {}) as Map<String, dynamic>);
      _posts = await svc.posts(widget.channelId);
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _like(ChannelPost p) async {
    try {
      await ChannelService.instance.toggleLike(widget.channelId, p.id);
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  Future<void> _postText() async {
    if (_postCtrl.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await ChannelService.instance.postText(widget.channelId, _postCtrl.text.trim());
      _postCtrl.clear();
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _postImage() async {
    setState(() => _sending = true);
    try {
      final x = await _media.pickImage();
      if (x != null) {
        await ChannelService.instance.postMedia(
            widget.channelId, x.path, 'image', 'image/jpeg');
        _reload();
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _channel;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: c == null
            ? const Text('...')
            : Row(children: [
                VAvatar(base64: c.avatar, name: c.name, size: 36),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
                  Text('${c.followersCount} followers',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ])),
              ]),
        actions: [
          if (c != null && !c.isOwner)
            IconButton(
              icon: Icon(c.isFollowing ? Icons.notifications_off_outlined : Icons.notifications_on_outlined),
              onPressed: () async {
                try {
                  c.isFollowing
                      ? await ChannelService.instance.unfollow(c.id)
                      : await ChannelService.instance.follow(c.id);
                  _reload();
                } catch (e) {
                  if (mounted) showSnack(context, '$e', error: true);
                }
              },
            ),
        ],
      ),
      body: _loading && _posts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Expanded(
                child: _posts.isEmpty
                    ? ListView(children: const [
                        SizedBox(height: 120),
                        EmptyState(icon: Icons.campaign_outlined,
                            title: 'Belum ada post',
                            subtitle: 'Pengumuman akan tampil di sini'),
                      ])
                    : ListView.separated(
                        itemCount: _posts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) => _PostCard(
                          post: _posts[i],
                          isOwner: c?.isOwner ?? false,
                          onLike: () => _like(_posts[i]),
                          onImage: () => _openImage(_posts[i]),
                        ),
                      ),
              ),
              if (c?.isOwner ?? false)
                SafeArea(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Row(children: [
                      IconButton(
                          icon: const Icon(Icons.image_outlined),
                          onPressed: _sending ? null : _postImage),
                      Expanded(
                        child: TextField(
                          controller: _postCtrl,
                          decoration: const InputDecoration(hintText: 'Tulis pengumuman...'),
                          maxLines: 2, minLines: 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppTheme.brand,
                        child: IconButton(
                            icon: const Icon(Icons.send, color: Colors.white, size: 20),
                            onPressed: _sending ? null : _postText),
                      ),
                    ]),
                  ),
                ),
            ]),
    );
  }

  Future<void> _openImage(ChannelPost p) async {
    try {
      final f = await _media.cachedLocal(p.mediaId) ??
          await _media.downloadMedia(p.mediaId, mime: p.mime);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.transparent),
          body: Center(child: Image.file(f)),
        ),
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal memuat: $e', error: true);
    }
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.isOwner,
    required this.onLike,
    required this.onImage,
  });
  final ChannelPost post;
  final bool isOwner;
  final VoidCallback onLike;
  final VoidCallback onImage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          VAvatar(base64: null, name: post.authorName, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(timeAgo(post.createdAt),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        if (post.kind == 'image')
          FutureBuilder<File?>(
            future: _load(),
            builder: (context, snap) {
              if (snap.hasData) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(snap.data!, fit: BoxFit.cover,
                      width: double.infinity, height: 220),
                );
              }
              return const SizedBox(width: double.infinity, height: 160,
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
            },
          ),
        if (post.text.isNotEmpty)
          Text(post.text, style: const TextStyle(fontSize: 14.5, height: 1.4)),
        const SizedBox(height: 8),
        Row(children: [
          TextButton.icon(
            onPressed: onLike,
            icon: Icon(post.likedByMe ? Icons.thumb_up : Icons.thumb_up_alt_outlined,
                size: 18,
                color: post.likedByMe ? const Color(0xFF0A7CFF) : null),
            label: Text('${post.likesCount}'),
          ),
          const Spacer(),
          Text('${post.likesCount} suka',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ]),
      ]),
    );
  }

  Future<File?> _load() async {
    final svc = MediaService.instance;
    final cached = await svc.cachedLocal(post.mediaId);
    return cached ?? await svc.downloadMedia(post.mediaId, mime: post.mime);
  }
}
