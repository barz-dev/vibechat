/// Penampil status full-screen (tap kanan/kiri, penanda 24 jam, hapus status sendiri).
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/media_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';

class StatusViewerScreen extends StatefulWidget {
  const StatusViewerScreen({
    super.key,
    required this.statusUsers,
    required this.initialUser,
    required this.initialItem,
  });
  final List<StatusUser> statusUsers;
  final int initialUser;
  final int initialItem;

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> {
  late int _user;
  late int _item;
  bool _loadingBytes = false;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    _item = widget.initialItem;
    _markViewed();
  }

  StatusUser get su => widget.statusUsers[_user];
  StatusItem get item => su.items[_item];

  Future<void> _markViewed() async {
    if (!su.isMine) {
      try {
        await StatusService.instance.markViewed(item.id, su.uid);
      } catch (_) {}
    }
  }

  void _next() {
    if (_item < su.items.length - 1) {
      setState(() => _item++);
      _markViewed();
    } else if (_user < widget.statusUsers.length - 1) {
      setState(() { _user++; _item = 0; });
      _markViewed();
    } else {
      Navigator.pop(context);
    }
  }

  void _prev() {
    if (_item > 0) {
      setState(() => _item--);
    } else if (_user > 0) {
      setState(() { _user--; _item = 0; });
    }
  }

  Future<void> _deleteMine() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus status?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await StatusService.instance.delete(item.id);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isText = item.kind == 'text';
    final bgColors = {
      'color0': const Color(0xFF00A884), 'color1': const Color(0xFF0A7CFF),
      'color2': const Color(0xFF7C3AED), 'color3': const Color(0xFFE11D48),
      'color4': const Color(0xFFF59E0B), 'color5': const Color(0xFF0F766E),
    };

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapUp: (d) {
          final w = MediaQuery.of(context).size.width;
          d.localPosition.dx < w / 2 ? _prev() : _next();
        },
        child: SafeArea(
          child: Column(children: [
            // header
            Row(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: VAvatar(base64: su.avatar, name: su.name, size: 40),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(su.name, style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
                  Text(timeAgo(item.createdAt),
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ),
              if (su.isMine)
                IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white),
                    onPressed: _deleteMine),
              IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context)),
            ]),
            // progress bar 24 jam
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: List.generate(
                  su.items.length,
                  (i) => Expanded(
                    child: Container(
                      height: 3, margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= _item ? Colors.white : Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: isText
                  ? Container(
                      color: bgColors[item.bg] ?? const Color(0xFF0A7CFF),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(32),
                      child: Text(item.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 26,
                              fontWeight: FontWeight.w500, height: 1.4)),
                    )
                  : Center(
                      child: _loadingBytes
                          ? const CircularProgressIndicator(color: Colors.white)
                          : FutureBuilder<Uint8List?>(
                              future: _loadMedia(),
                              builder: (context, snap) {
                                if (snap.hasData && snap.data != null) {
                                  return InteractiveViewer(
                                      child: Image.memory(snap.data!, fit: BoxFit.contain));
                                }
                                return const SizedBox(width: 60, height: 60,
                                    child: CircularProgressIndicator(color: Colors.white));
                              },
                            ),
                    ),
            ),
            Text('Ketuk kiri/kanan untuk navigasi',
                style: TextStyle(color: Colors.white24, fontSize: 11)),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }

  Future<Uint8List?> _loadMedia() async {
    _loadingBytes = true;
    try {
      final f = await MediaService.instance.downloadMedia(item.mediaId, mime: item.mime);
      return f.readAsBytesSync();
    } catch (_) {
      return null;
    } finally {
      _loadingBytes = false;
    }
  }
}
