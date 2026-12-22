/// PermissionService — alur izin ala WhatsApp:
/// - Saat app pertama dibuka  -> izin NOTIFIKASI (POST_NOTIFICATIONS).
/// - Saat fitur dipakai       -> izin kontekstual (kamera, mic, galeri,
///   lokasi, kontak) diminta TEPAT sebelum dipakai, bukan semua sekaligus.
/// - Pusat izin di Pengaturan -> status semua izin + buka settings.
import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  PermissionService._();
  static final PermissionService instance = PermissionService._();

  bool _startupAsked = false;

  /// Dipanggil di buka pertama (AuthGate). Idempoten: cuma bertanya bila
  /// status denied dan belum permanently denied.
  Future<void> requestStartupNotifications() async {
    if (_startupAsked) return;
    _startupAsked = true;
    try {
      if (!Platform.isAndroid && !Platform.isIOS) return;
      final status = await Permission.notification.status;
      if (status.isDenied || status.isRestricted) {
        await Permission.notification.request();
      }
      // granted / permanentlyDenied / limited -> tidak tanya ulang di sini
    } catch (_) {}
  }

  /// Kamera (kirim foto/video dari kamera, status, video call).
  Future<bool> ensureCamera() => _ensure(Permission.camera);

  /// Mikrofon (voice note, panggilan suara/video).
  Future<bool> ensureMic() => _ensure(Permission.microphone);

  /// Galeri/foto (kirim gambar/video dari galeri, logo bisnis, wallpaper).
  Future<bool> ensurePhotos() => _ensure(Permission.photos);

  /// Penyimpanan (dokumen, file besar) — Android lama butuh storage.
  Future<bool> ensureStorage() async {
    if (!Platform.isAndroid) return true;
    final sdk = await _sdkInt();
    if (sdk >= 33) return true; // READ_MEDIA_* dipakai; picker handle sendiri
    return _ensure(Permission.storage);
  }

  /// Lokasi (kirim titik lokasi / lokasi live).
  Future<bool> ensureLocation() => _ensure(Permission.locationWhenInUse);

  /// Kontak (teman di VibeChat dari kontak HP) — opsional.
  Future<bool> ensureContacts() => _ensure(Permission.contacts);

  /// Izin LATAR BELAKANG utk auto-update (Android: pengecualian optimasi
  /// baterai agar Timer cek update tetap jalan saat app di background).
  /// Tidak melempar; kembalikan status terakhir.
  Future<bool> ensureBackgroundRun() async {
    try {
      if (!Platform.isAndroid) return true;
      if (await Permission.ignoreBatteryOptimizations.isGranted) return true;
      final r = await Permission.ignoreBatteryOptimizations.request();
      return r.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Status izin latar belakang (tanpa meminta).
  Future<bool> isBackgroundAllowed() async {
    try {
      if (!Platform.isAndroid) return true;
      return await Permission.ignoreBatteryOptimizations.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _ensure(Permission p) async {
    try {
      if (!Platform.isAndroid && !Platform.isIOS) return true;
      if (await p.isGranted) return true;
      final r = await p.request();
      return r.isGranted || r.isLimited;
    } catch (_) {
      return false;
    }
  }

  Future<int> _sdkInt() async {
    try {
      if (Platform.isAndroid) {
        // platform version "13" atau "34" -> ambil angka
        final v = Platform.version;
        final m = RegExp(r'(\d+)').firstMatch(v);
        final n = int.tryParse(m?.group(1) ?? '');
        if (n != null) return n >= 13 ? n : 24; // mapping kasar cukup
        return 24;
      }
    } catch (_) {}
    return 24;
  }

  /// Status ringkas semua izin — dipakai layar Pusat Izin.
  Future<Map<Permission, PermissionStatus>> statuses() async {
    const list = [
      Permission.notification,
      Permission.camera,
      Permission.microphone,
      Permission.photos,
      Permission.locationWhenInUse,
      Permission.contacts,
    ];
    final out = <Permission, PermissionStatus>{};
    for (final p in list) {
      try {
        out[p] = await p.status;
      } catch (_) {
        out[p] = PermissionStatus.permanentlyDenied;
      }
    }
    return out;
  }

  /// Buka halaman settings aplikasi (untuk izin permanently denied).
  Future<void> goToSystemSettings() async {
    try {
      await openAppSettings();
    } catch (_) {}
  }
}
