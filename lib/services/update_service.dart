/// UpdateService — AUTO-UPDATE VibeChat.
/// Polling GitHub Releases repo `barz-dev/vibechat`:
///   1) coba endpoint backend /api/updates (proxy, tanpa rate-limit per user)
///   2) fallback: GitHub API langsung (repo public)
/// Versi baru terdeteksi → banner di home + notifikasi lokal sekali per versi.
/// Bisa langsung unduh APK (progress bar) lalu buka installer.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

class UpdateInfo {
  UpdateInfo({
    required this.version,
    required this.tag,
    required this.name,
    required this.notes,
    required this.apkUrl,
    this.sizeBytes = 0,
    this.publishedAt = 0,
  });

  final String version; // "1.1.0"
  final String tag; // "v1.1.0"
  final String name;
  final String notes;
  final String apkUrl;
  final int sizeBytes;
  final int publishedAt;

  static UpdateInfo? fromJson(Map<String, dynamic> j) {
    final v = (j['version'] ?? '').toString();
    final url = (j['apkUrl'] ?? '').toString();
    if (v.isEmpty || url.isEmpty) return null;
    return UpdateInfo(
      version: v,
      tag: (j['tag'] ?? 'v$v').toString(),
      name: (j['name'] ?? 'VibeChat v$v').toString(),
      notes: (j['notes'] ?? '').toString(),
      apkUrl: url,
      sizeBytes: int.tryParse('${j['sizeBytes'] ?? 0}') ?? 0,
      publishedAt: int.tryParse('${j['publishedAt'] ?? 0}') ?? 0,
    );
  }
}

enum UpdatePhase { idle, checking, downloading, readyToInstall, error }

class UpdateService extends ChangeNotifier {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  String currentVersion = '0.0.0';
  int currentBuild = 0;
  UpdateInfo? available; // null = versi terbaru
  UpdatePhase phase = UpdatePhase.idle;
  String? error;
  double progress = 0; // 0..1 saat download
  String downloadedPath = '';
  bool dismissed = false; // user tutup banner utk versi ini
  Timer? _timer;
  bool _started = false;

  final _notif = FlutterLocalNotificationsPlugin();
  static const _channelId = 'vibechat_updates';
  static const _channelName = 'Pembaruan VibeChat';

  Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      final p = await PackageInfo.fromPlatform();
      currentVersion = p.version;
      currentBuild = int.tryParse(p.buildNumber) ?? 0;
    } catch (_) {}
    _channelInit();
    // cek pertama setelah delay pendek, lalu polling berkala
    Timer(const Duration(seconds: 3), () {
      check(manual: false, notify: true);
    });
    _timer?.cancel();
    _timer = Timer.periodic(AppConstants.updateCheckInterval, (_) {
      check(manual: false, notify: true);
    });
  }

  Future<void> _channelInit() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _notif.initialize(const InitializationSettings(android: android));
      await _notif
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _notif
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
              _channelId, _channelName,
              description: 'Notifikasi ketika ada versi VibeChat baru',
              importance: Importance.defaultImportance));
    } catch (_) {}
  }

  /// Bandingkan semver sederhana: 1.2.10 > 1.2.9.
  static bool isNewer(String remote, String current) {
    List<int> parse(String v) {
      final c = v.trim().replaceFirst(RegExp(r'^v'), '').split(RegExp(r'[+\-]')).first;
      return c.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    }

    final a = parse(remote);
    final b = parse(current);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x > y) return true;
      if (x < y) return false;
    }
    return false;
  }

  /// Cek rilis terbaru. Backend dulu, fallback GitHub langsung.
  Future<void> check({bool manual = false, bool notify = false}) async {
    if (phase == UpdatePhase.checking || phase == UpdatePhase.downloading) return;
    phase = UpdatePhase.checking;
    error = null;
    if (manual) notifyListeners();
    try {
      final info = await _fetchRemote();
      if (info != null && isNewer(info.version, currentVersion)) {
        final prevNotified = (await SharedPreferences.getInstance())
                .getString('upd_notified') ??
            '';
        available = info;
        dismissed = info.version == (await SharedPreferences.getInstance())
                .getString('upd_dismissed');
        if (notify && info.version != prevNotified) {
          await _showNotification(info);
          await (await SharedPreferences.getInstance())
              .setString('upd_notified', info.version);
        }
      } else if (manual) {
        available = null;
      }
      phase = UpdatePhase.idle;
    } catch (e) {
      // jangan ganggu UX utk cek otomatis; error tampil saat manual
      error = _friendly(e);
      phase = UpdatePhase.idle;
    }
    notifyListeners();
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('SocketException') || s.contains('Failed host')) {
      return 'Tidak ada koneksi internet';
    }
    if (s.contains('429') || s.contains('rate limit')) {
      return 'Terlalu sering dicek — coba beberapa menit lagi';
    }
    return 'Gagal mengecek update';
  }

  Future<UpdateInfo?> _fetchRemote() async {
    // 1) backend proxy
    try {
      final r = await http
          .get(Uri.parse(AppConstants.updatesEndpoint))
          .timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        final body = jsonDecode(r.body);
        final info = UpdateInfo.fromJson(
            (body['update'] ?? body) as Map<String, dynamic>);
        if (info != null) return info;
      }
    } catch (_) {
      // lanjut fallback
    }
    // 2) GitHub API langsung
    final r2 = await http
        .get(Uri.parse(AppConstants.githubLatestReleaseUrl), headers: {
      'Accept': 'application/vnd.github+json',
    }).timeout(const Duration(seconds: 15));
    if (r2.statusCode != 200) {
      throw Exception('github ${r2.statusCode}');
    }
    final j = jsonDecode(r2.body) as Map<String, dynamic>;
    String apkUrl = '';
    int size = 0;
    for (final a in (j['assets'] as List? ?? [])) {
      final name = (a['name'] ?? '').toString().toLowerCase();
      if (name.endsWith('.apk')) {
        apkUrl = (a['browser_download_url'] ?? '').toString();
        size = (a['size'] ?? 0) as int;
        break;
      }
    }
    final tag = (j['tag_name'] ?? '').toString();
    return UpdateInfo(
      version: tag.replaceFirst(RegExp(r'^v'), ''),
      tag: tag,
      name: (j['name'] ?? tag).toString(),
      notes: (j['body'] ?? '').toString(),
      apkUrl: apkUrl,
      sizeBytes: size,
      publishedAt: DateTime.tryParse('${j['published_at'] ?? ''}')
              ?.millisecondsSinceEpoch ??
          0,
    );
  }

  Future<void> _showNotification(UpdateInfo info) async {
    try {
      await _notif.show(
        9001,
        'Update VibeChat tersedia!',
        'Versi baru ${info.tag} sudah rilis — ketuk untuk memperbarui.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Notifikasi ketika ada versi VibeChat baru',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: 'update',
      );
    } catch (_) {}
  }

  Future<void> dismissBanner() async {
    dismissed = true;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString('upd_dismissed', available?.version ?? '');
  }
  /// Unduh APK dengan progress; selesai → phase readyToInstall.
  Future<void> download() async {
    if (available == null) return;
    if (phase == UpdatePhase.downloading) return;
    phase = UpdatePhase.downloading;
    progress = 0;
    error = null;
    notifyListeners();
    try {
      final dir = await _downloadDir();
      final file = File('${dir.path}/${available!.tag}_VibeChat.apk');
      final req = http.Request('GET', Uri.parse(available!.apkUrl));
      final resp = await http.Client().send(req).timeout(const Duration(seconds: 30));
      final total = resp.contentLength ?? available!.sizeBytes;
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in resp.stream) {
        received += chunk.length;
        sink.add(chunk);
        if (total > 0) {
          progress = (received / total).clamp(0.0, 1.0);
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      downloadedPath = file.path;
      phase = UpdatePhase.readyToInstall;
      progress = 1;
    } catch (e) {
      phase = UpdatePhase.error;
      error = 'Unduhan gagal — periksa koneksi lalu coba lagi';
    }
    notifyListeners();
  }

  Future<Directory> _downloadDir() async {
    try {
      final ext = await getExternalStorageDirectory(); // app-specific, tanpa izin
      if (ext != null) {
        final d = Directory('${ext.path}/updates');
        if (!d.existsSync()) d.createSync(recursive: true);
        return d;
      }
    } catch (_) {}
    return getTemporaryDirectory();
  }

  /// Buka APK → Android menampilkan dialog install (perlu izin sumber tak dikenal).
  Future<void> install() async {
    if (downloadedPath.isEmpty) return;
    try {
      final res = await OpenFilex.open(downloadedPath,
          type: 'application/vnd.android.package-archive');
      if (res.type != ResultType.done) {
        error = 'Izinkan "Install aplikasi tidak dikenal" untuk VibeChat di pengaturan';
        phase = UpdatePhase.readyToInstall;
        notifyListeners();
      }
    } catch (_) {
      error = 'Gagal membuka installer';
      notifyListeners();
    }
  }

  void resetError() {
    if (error != null) {
      error = null;
      if (phase == UpdatePhase.error) phase = UpdatePhase.idle;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
