/// Posting status: teks berwarna / foto / video.
import 'package:flutter/material.dart';

import '../../services/media_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';

class StatusPostScreen extends StatefulWidget {
  const StatusPostScreen({super.key});
  @override
  State<StatusPostScreen> createState() => _StatusPostScreenState();
}

class _StatusPostScreenState extends State<StatusPostScreen> {
  final _text = TextEditingController();
  final _media = MediaService.instance;
  final _colors = const [
    Color(0xFF00A884), Color(0xFF0A7CFF), Color(0xFF7C3AED),
    Color(0xFFE11D48), Color(0xFFF59E0B), Color(0xFF0F766E),
  ];
  int _bgIndex = 0;
  bool _sending = false;

  Future<void> _sendText() async {
    if (_text.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await StatusService.instance.postText(_text.text.trim(), 'color$_bgIndex');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal posting: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendMedia(bool camera) async {
    setState(() => _sending = true);
    try {
      final x = await _media.pickImage(camera: camera);
      if (x == null) { setState(() => _sending = false); return; }
      await StatusService.instance.postMedia(x.path, 'image', 'image/jpeg');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal posting: $e', error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status baru'),
        actions: [
          if (_text.text.trim().isNotEmpty)
            IconButton(
              icon: const Icon(Icons.send),
              onPressed: _sending ? null : _sendText,
            ),
        ],
      ),
      body: _sending
          ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Mengunggah status...'),
            ]))
          : Column(children: [
              Expanded(
                child: Container(
                  color: _colors[_bgIndex],
                  padding: const EdgeInsets.all(28),
                  alignment: Alignment.center,
                  child: TextField(
                    controller: _text,
                    maxLines: null,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 22, fontWeight: FontWeight.w500),
                    decoration: const InputDecoration(
                        hintText: 'Ketik status...',
                        hintStyle: TextStyle(color: Colors.white54),
                        border: InputBorder.none, filled: false),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // pilih warna
                    Row(children: _colors
                        .asMap()
                        .entries
                        .map((e) => GestureDetector(
                              onTap: () => setState(() => _bgIndex = e.key),
                              child: Container(
                                width: 26, height: 26, margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: e.value,
                                  shape: BoxShape.circle,
                                  border: _bgIndex == e.key
                                      ? Border.all(width: 2.5, color: Colors.black87)
                                      : null,
                                ),
                              ),
                            ))
                        .toList()),
                    // pilih foto
                    Row(children: [
                      IconButton.outlined(
                        icon: const Icon(Icons.image),
                        onPressed: _sending ? null : () => _sendMedia(false),
                      ),
                      IconButton.outlined(
                        icon: const Icon(Icons.photo_camera),
                        onPressed: _sending ? null : () => _sendMedia(true),
                      ),
                    ]),
                  ],
                ),
              ),
            ]),
    );
  }
}
