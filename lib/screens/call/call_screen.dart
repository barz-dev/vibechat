/// CallScreen — panggilan WebRTC audio/video 1-1.
/// Outgoing: buat offer + poll sinyal. Incoming: accept + poll offer.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/call_history.dart';
import '../../services/call_service.dart';
import '../../widgets/common.dart';

class CallScreen extends StatefulWidget {
  const CallScreen.outgoing({
    super.key,
    required this.chatId,
    required this.peerName,
    required this.video,
  }) : incomingCallId = null;

  const CallScreen.incoming({
    super.key,
    required String callId,
    required this.peerName,
    required this.video,
  })  : chatId = null,
        incomingCallId = callId;

  final String? chatId;
  final String? incomingCallId;
  final String peerName;
  final bool video;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final CallService _call = CallService.instance;
  String _state = 'menyambung...';
  int _seconds = 0;
  Timer? _tick;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _call.onStateChanged = (s) {
      if (mounted) {
        setState(() {
          _state = switch (s) {
            'ringing' => 'berdering...',
            'active' => 'terhubung',
            'declined' => 'ditolak',
            'ended' => 'selesai',
            _ => s,
          };
        });
      }
      if (s == 'active') {
        _tick = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
      }
      if (s == 'declined' || s == 'ended') {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) Navigator.pop(context);
        });
      }
    };
    _call.onCallEnded = () {
      if (mounted) Navigator.pop(context);
    };

    if (widget.incomingCallId != null) {
      _acceptIncoming();
    } else {
      _startOutgoing();
    }
  }

  Future<void> _acceptIncoming() async {
    try {
      await _call.acceptCall(widget.incomingCallId!, video: widget.video);
      // catat riwayat: panggilan masuk dijawab
      await CallHistory.instance.add(CallEntry(
        uid: '',
        name: widget.peerName,
        video: widget.video,
        outgoing: false,
        missed: false,
        at: DateTime.now().millisecondsSinceEpoch,
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menjawab: $e', error: true);
      Navigator.pop(context);
    }
  }

  Future<void> _startOutgoing() async {
    if (_started) return;
    _started = true;
    try {
      await _call.startCall(chatId: widget.chatId, video: widget.video);
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Panggilan gagal: $e', error: true);
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    // kalau keluar layar tanpa hangup (back), akhiri panggilan
    if (_call.callId != null) {
      _call.hangUp();
    }
    // catat riwayat panggilan keluar (hasil: ditolak = tidak terjawab)
    if (widget.incomingCallId == null && (widget.chatId?.isNotEmpty ?? false)) {
      CallHistory.instance.add(CallEntry(
        uid: '',
        name: widget.peerName,
        video: widget.video,
        outgoing: true,
        missed: _state == 'declined',
        at: DateTime.now().millisecondsSinceEpoch,
      ));
    }
    _call.onStateChanged = null;
    _call.onCallEnded = null;
    super.dispose();
  }

  String _fmt(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0B141A) : const Color(0xFF121B22),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.peerName, style: const TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: AppTheme.brand.withOpacity(0.2),
                  child: Text(widget.peerName.isNotEmpty ? widget.peerName[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 40, color: Colors.white)),
                ),
                const SizedBox(height: 16),
                Text(widget.peerName,
                    style: const TextStyle(color: Colors.white, fontSize: 22,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(_seconds > 0 ? _fmt(_seconds) : _state,
                    style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 24),
                if (widget.video) _videoArea(),
              ]),
            ),
          ),
          _controls(dark),
        ]),
      ),
    );
  }

  Widget _videoArea() {
    return Column(children: [
      Container(
        width: 280, height: 180,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.videocam, size: 44, color: Colors.white24),
      ),
      const SizedBox(height: 12),
      Text('Video ${_state == 'terhubung' ? 'aktif' : 'menunggu'}',
          style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ]);
  }

  Widget _controls(bool dark) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _CtrlBtn(
          icon: _call.micOn ? Icons.mic : Icons.mic_off,
          label: _call.micOn ? 'Mic' : 'Mute',
          onTap: () async {
            await _call.toggleMic();
            if (mounted) setState(() {});
          },
        ),
        if (widget.video)
          _CtrlBtn(
            icon: _call.camOn ? Icons.videocam : Icons.videocam_off,
            label: _call.camOn ? 'Kamera' : 'Off',
            onTap: () async {
              await _call.toggleCam();
              if (mounted) setState(() {});
            },
          ),
        _CtrlBtn(
          icon: _call.speakerOn ? Icons.volume_up : Icons.volume_down,
          label: 'Speaker',
          onTap: () async {
            await _call.toggleSpeaker();
            if (mounted) setState(() {});
          },
        ),
        _CtrlBtn(
          icon: Icons.call_end,
          label: 'Akhiri',
          danger: true,
          filled: true,
          onTap: () async {
            await _call.hangUp();
            if (mounted) Navigator.pop(context);
          },
        ),
      ]),
    );
  }
}

class _CtrlBtn extends StatelessWidget {
  const _CtrlBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
    this.filled = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      IconButton.filledTonal(
        style: IconButton.styleFrom(
          backgroundColor: filled
              ? (danger ? AppTheme.dangerSoft : AppTheme.success)
              : Colors.white.withOpacity(0.15),
        ),
        icon: Icon(icon, color: filled ? Colors.white : Colors.white70, size: 26),
        onPressed: onTap,
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
    ]);
  }
}
