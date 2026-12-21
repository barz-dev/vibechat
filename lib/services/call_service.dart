/// Call service — WebRTC 1-1 (audio/video) via signaling backend (polling).
/// TURN credentials dari /api/turn (Cloudflare TURN ber-TTL pendek).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/models.dart';
import 'permission_service.dart';

class CallService {
  CallService._();
  static final CallService instance = CallService._();

  final api = ApiClient.instance;

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  Timer? _signalTimer;
  Timer? _ringTimer;
  String? _callId;
  bool _isCaller = false;
  bool _videoCall = false;
  int _lastSignalAt = 0;
  bool _ending = false;

  // streams untuk UI
  MediaStream? get localStream => _localStream;
  MediaStream? get remoteStream => _remoteStream;
  MediaStream? _remoteStream;

  bool micOn = true;
  bool camOn = true;
  bool speakerOn = true;

  // Callback UI
  void Function(MediaStream? s)? onLocalStream;
  void Function(MediaStream? s)? onRemoteStream;
  void Function(String state)? onStateChanged; // ringing|active|ended|declined
  void Function()? onCallEnded;

  String? get callId => _callId;
  bool get isCaller => _isCaller;
  bool get isVideo => _videoCall;

  Future<void> _ensurePermissions() async {
    // Izin ala WhatsApp: mic (suara) + kamera (video call) diminta saat call.
    try {
      await PermissionService.instance.ensureMic();
      if (_videoCall) await PermissionService.instance.ensureCamera();
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _turnConfig() async {
    try {
      final r = await api.getTurnCredentials();
      return r;
    } catch (_) {
      return {'ok': false, 'iceServers': []};
    }
  }

  Future<void> _createPeer() async {
    await _ensurePermissions();
    final turn = await _turnConfig();
    final iceServers = <Map<String, dynamic>>[];
    for (final s in ((turn['iceServers'] as List<dynamic>?) ?? [])) {
      final m = (s as Map<String, dynamic>);
      iceServers.add({
        'urls': m['urls'],
        if (m['username'] != null) 'username': m['username'],
        if (m['credential'] != null) 'credential': m['credential'],
      });
    }
    if (iceServers.isEmpty) iceServers.add({'urls': 'stun:stun.l.google.com:19302'});

    _pc = await createPeerConnection({'iceServers': iceServers, 'sdpSemantics': 'unified-plan'});

    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': _videoCall
          ? {'facingMode': 'user', 'width': 1280, 'height': 720}
          : false,
    });
    for (final track in _localStream!.getTracks()) {
      await _pc!.addTrack(track, _localStream!);
    }
    onLocalStream?.call(_localStream);

    _pc!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        onRemoteStream?.call(_remoteStream);
      }
    };
    _pc!.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        api.callSignal(_callId!, 'ice', payload: {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        }).catchError((_) {});
      }
    };
    _pc!.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _finish();
      }
    };
  }

  void _startSignalPolling() {
    _signalTimer?.cancel();
    _signalTimer = Timer.periodic(AppConstants.callSignalPollInterval, (_) async {
      if (_callId == null) return;
      try {
        final r = await api.callSignals(_callId!, after: _lastSignalAt);
        final state = (r['state'] ?? '') as String;
        if (state == 'declined' || state == 'ended') {
          _finish(state);
          return;
        }
        final sigs = ((r['signals'] as List<dynamic>?) ?? []);
        for (final s in sigs) {
          final m = (s as Map<String, dynamic>);
          final at = (m['at'] ?? 0) as int;
          if (at > _lastSignalAt) _lastSignalAt = at;
          await _handleSignal(m);
        }
      } catch (_) {}
    });
  }

  Future<void> _handleSignal(Map<String, dynamic> s) async {
    final type = s['type'] as String?;
    final payload = (s['payload'] ?? {}) as Map<String, dynamic>;
    switch (type) {
      case 'offer':
        await _pc!.setRemoteDescription(
            RTCSessionDescription(payload['sdp'] as String, payload['type'] as String? ?? 'offer'));
        final answer = await _pc!.createAnswer();
        await _pc!.setLocalDescription(answer);
        await api.callSignal(_callId!, 'answer',
            to: s['from'] as String?,
            payload: {'sdp': answer.sdp, 'type': answer.type});
        break;
      case 'answer':
        if (_pc!.signalingState == RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
          await _pc!.setRemoteDescription(
              RTCSessionDescription(payload['sdp'] as String, payload['type'] as String? ?? 'answer'));
        }
        break;
      case 'ice':
        if (payload['candidate'] != null) {
          await _pc!.addCandidate(RTCIceCandidate(
            payload['candidate'] as String,
            payload['sdpMid'] as String?,
            (payload['sdpMLineIndex'] ?? 0) as int,
          ));
        }
        break;
      case 'bye':
        _finish();
        break;
      case 'mute':
        break;
    }
  }

  // ============ Pemanggil ============
  Future<String> startCall({String? uid, String? chatId, required bool video}) async {
    _videoCall = video;
    _isCaller = true;
    _ending = false;
    final r = await api.callStart(uid: uid, chatId: chatId, type: video ? 'video' : 'audio');
    _callId = (r['callId'] ?? '') as String;
    await _createPeer();
    _startSignalPolling();
    // buat offer SEKARANG (callee akan set remote saat accept)
    final offer = await _pc!.createOffer({'offerToReceiveAudio': 1, 'offerToReceiveVideo': video ? 1 : 0});
    await _pc!.setLocalDescription(offer);
    await api.callSignal(_callId!, 'offer', payload: {'sdp': offer.sdp, 'type': offer.type});
    onStateChanged?.call('ringing');
    // auto-end kalau tidak dijawab 45 detik
    _ringTimer = Timer(const Duration(seconds: 45), () async {
      if (_callId != null) {
        try { await api.callEnd(_callId!, reason: 'timeout'); } catch (_) {}
        _finish('ended');
      }
    });
    return _callId!;
  }

  // ============ Penerima ============
  Future<void> acceptCall(String callId, {required bool video}) async {
    _callId = callId;
    _videoCall = video;
    _isCaller = false;
    _ending = false;
    await api.callAccept(callId);
    await _createPeer();
    _startSignalPolling();
    onStateChanged?.call('active');
    // offer dari caller sudah di-poll oleh _handleSignal
  }

  Future<void> declineCall(String callId) async {
    try { await api.callDecline(callId); } catch (_) {}
    _finish('declined');
  }

  // ============ Kontrol ============
  Future<void> toggleMic() async {
    micOn = !micOn;
    _localStream?.getAudioTracks().forEach((t) => t.enabled = micOn);
    onLocalStream?.call(_localStream);
  }

  Future<void> toggleCam() async {
    camOn = !camOn;
    _localStream?.getVideoTracks().forEach((t) => t.enabled = camOn);
    onLocalStream?.call(_localStream);
  }

  Future<void> toggleSpeaker() async {
    speakerOn = !speakerOn;
    await Helper.setSpeakerphoneOn(speakerOn);
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isNotEmpty) {
      await Helper.switchCamera(tracks.first);
    }
  }

  Future<void> hangUp() async {
    if (_callId != null && !_ending) {
      _ending = true;
      try { await api.callSignal(_callId!, 'bye', payload: {}); } catch (_) {}
      try { await api.callEnd(_callId!); } catch (_) {}
    }
    _finish('ended');
  }

  void _finish([String? state]) {
    if (state != null && (state == 'declined' || state == 'ended')) {
      onStateChanged?.call(state);
    }
    _signalTimer?.cancel();
    _ringTimer?.cancel();
    try { _pc?.close(); } catch (_) {}
    try { _localStream?.getTracks().forEach((t) => t.stop()); } catch (_) {}
    _pc = null;
    _localStream = null;
    _remoteStream = null;
    _callId = null;
    _lastSignalAt = 0;
    _ending = false;
    onLocalStream?.call(null);
    onRemoteStream?.call(null);
    onCallEnded?.call();
  }
}
