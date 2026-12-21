/// Media service: pilih/kompres gambar, rekam voice note, upload & download
/// media via backend (chunked base64 → Firestore). Tidak ada akses Storage langsung.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import 'permission_service.dart';

class MediaService {
  MediaService._();
  static final MediaService instance = MediaService._();

  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();

  // ---------- Pilih media ----------
  Future<XFile?> pickImage({bool camera = false}) async {
    // Izin kontekstual ala WhatsApp: kamera/galeri diminta saat dipakai.
    if (camera) {
      final ok = await PermissionService.instance.ensureCamera();
      if (!ok) return null;
    }
    return _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 72,
      maxWidth: 1440,
    );
  }

  Future<XFile?> pickVideo() async {
    return _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 1));
  }

  /// Pilih dokumen (aliran file umum ala lampiran WA).
  Future<XFile?> pickDocument() async {
    final r = await FilePicker.platform.pickFiles(withData: false);
    if (r == null || r.files.isEmpty) return null;
    final p = r.files.single.path;
    if (p == null) return null;
    return XFile(p);
  }

  Future<XFile?> takeVideo() async {
    final ok = await PermissionService.instance.ensureCamera();
    if (!ok) return null;
    return _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(minutes: 1));
  }

  Future<int> fileSize(String path) async {
    final f = File(path);
    return f.length();
  }

  // ---------- Upload chunked ----------
  Future<String> uploadMedia({
    required String chatId,
    required String kind, // image|voice|video|file
    required String path,
    required String mime,
    String name = '',
    int duration = 0,
    void Function(int sent, int total)? onProgress,
  }) async {
    final api = ApiClient.instance;
    final file = File(path);
    final bytes = await file.readAsBytes();
    final size = bytes.length;
    if (size > AppConstants.mediaMaxBytes) {
      throw 'Ukuran media maksimal ${(AppConstants.mediaMaxBytes / 1024 / 1024).round()} MB';
    }
    final chunks = <Uint8List>[];
    for (var i = 0; i < bytes.length; i += AppConstants.mediaChunkBytes) {
      chunks.add(Uint8List.sublistView(
          bytes, i, (i + AppConstants.mediaChunkBytes) > bytes.length ? bytes.length : i + AppConstants.mediaChunkBytes));
    }
    final mediaId = await api.mediaInit(
      chatId: chatId,
      kind: kind,
      mime: mime,
      size: size,
      name: name.isNotEmpty ? name : path.split('/').last,
      chunkCount: chunks.length,
      duration: duration,
    );
    for (var i = 0; i < chunks.length; i++) {
      await api.mediaChunk(mediaId, i, base64Encode(chunks[i]));
      onProgress?.call(i + 1, chunks.length);
    }
    return mediaId;
  }

  // ---------- Download chunked → file lokal ----------
  Future<File> downloadMedia(String mediaId, {String? mime, String? name}) async {
    final api = ApiClient.instance;
    final meta = await api.mediaMeta(mediaId);
    final m = (meta['media'] ?? {}) as Map<String, dynamic>;
    final chunkCount = (m['chunkCount'] ?? 1) as int;
    final realMime = mime ?? (m['mime'] ?? 'application/octet-stream') as String;
    final fileName = name ?? (m['name'] ?? mediaId) as String;

    final buffer = BytesBuilder();
    for (var i = 0; i < chunkCount; i++) {
      final data = await api.mediaChunkGet(mediaId, i);
      buffer.add(base64Decode(data));
    }
    final ext = _extFromMime(realMime, fileName);
    final dir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory('${dir.path}/media');
    if (!await mediaDir.exists()) await mediaDir.create(recursive: true);
    final f = File('${mediaDir.path}/$mediaId$ext');
    await f.writeAsBytes(buffer.takeBytes());
    return f;
  }

  // Cache file lokal supaya tidak diunduh ulang
  Future<File?> cachedLocal(String mediaId) async {
    final dir = await getApplicationDocumentsDirectory();
    for (final ext in _exts) {
      final f = File('${dir.path}/media/$mediaId$ext');
      if (await f.exists()) return f;
    }
    return null;
  }

  static const _exts = ['.jpg', '.png', '.webp', '.mp4', '.m4a', '.aac', '.mp3', '.bin', '.webm', '.pdf'];

  String _extFromMime(String mime, String fileName) {
    if (fileName.contains('.')) {
      final e = fileName.substring(fileName.lastIndexOf('.'));
      if (e.length <= 6) return e;
    }
    const map = {
      'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp',
      'video/mp4': '.mp4', 'video/webm': '.webm',
      'audio/aac': '.m4a', 'audio/mp4': '.m4a', 'audio/mpeg': '.mp3', 'audio/webm': '.webm',
      'application/pdf': '.pdf',
    };
    return map[mime] ?? '.bin';
  }

  // ---------- Voice note ----------
  Future<bool> get hasMicPermission => _recorder.hasPermission();

  Future<void> startRecording() async {
    if (await _recorder.isRecording()) return;
    // Izin mikrofon diminta saat user pertama kali merekam (ala WhatsApp).
    final mic = await PermissionService.instance.ensureMic();
    if (!mic) return;
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 48000, numChannels: 1, sampleRate: 24000),
      path: '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
  }

  Future<(String path, int seconds)?> stopRecording() async {
    if (!await _recorder.isRecording()) return null;
    final r = await _recorder.stop();
    if (r == null) return null;
    final f = File(r);
    final sec = (f.lengthSync() / 12000).ceil(); // ~12KB/s pada 48kbps aac
    return (r, sec < 1 ? 1 : sec);
  }

  Future<void> cancelRecording() async {
    if (await _recorder.isRecording()) await _recorder.cancel();
  }

  // ---------- Audio player (voice note) ----------
  final AudioPlayer player = AudioPlayer();

  Future<void> playVoice(String path) async {
    await player.setFilePath(path);
    await player.play();
  }

  Future<void> stopVoice() async {
    await player.stop();
  }
}

/// Ambil media bytes (dari cache atau backend) sebagai Uint8List untuk widget.
Future<Uint8List?> loadMediaBytes(String mediaId, {String? mime}) async {
  try {
    final svc = MediaService.instance;
    File? f = await svc.cachedLocal(mediaId);
    f ??= await svc.downloadMedia(mediaId, mime: mime);
    return f.readAsBytesSync();
  } catch (_) {
    return null;
  }
}
