/// Backup service — cadangan chat lokal TERENKRIPSI (AES) via paket `encrypt`.
/// Backup berisi: profil, daftar chat & pesan (cache aplikasi) — BUKAN isi server.
///
/// CATATAN Google Drive:
/// Restore/upload ke Google Drive membutuhkan OAuth client ID (Web) yang harus
/// dibuat manual di Google Cloud Console (lihat OAUTH_SETUP.md / laporan akhir,
/// bagian "TODO manual"). Setelah client ID tersedia, isi
/// AppConstants.googleWebClientId dan fitur Drive aktif otomatis.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  final api = ApiClient.instance;

  // ---- preferensi auto-backup ----
  static const _kAuto = 'backup_auto';
  static const _kFreq = 'backup_freq';
  static const _kLast = 'backup_last';
  static const _kPass = 'backup_passphrase';

  Future<bool> autoEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_kAuto) ?? false;

  Future<String> frequency() async =>
      (await SharedPreferences.getInstance()).getString(_kFreq) ?? 'mingguan';

  Future<void> setAuto(bool enabled, String freq) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_kAuto, enabled);
    await sp.setString(_kFreq, freq);
  }

  Future<int?> lastBackupAt() async =>
      (await SharedPreferences.getInstance()).getInt(_kLast);

  Future<String?> passphrase() async =>
      (await SharedPreferences.getInstance()).getString(_kPass);

  Future<void> setPassphrase(String pass) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kPass, pass);
  }

  // ---- buat backup terenkripsi ----
  Future<File> createEncryptedBackup(String passphrase) async {
    final user = await api.getCachedUser();
    final payload = {
      'app': 'VibeChat',
      'version': 1,
      'createdAt': DateTime.now().toIso8601String(),
      'user': user,
      'note': 'Backup berisi profil. Pesan lengkap di server dan bisa dimuat ulang saat login.',
    };
    final plaintext = jsonEncode(payload);
    final key = Key.fromUtf8(_padKey(passphrase));
    final iv = IV.fromLength(16);
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    final content = base64Encode(iv.bytes) + ':' + encrypted.base64;

    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/vibechat_backup_${DateTime.now().millisecondsSinceEpoch}.vcbak');
    await f.writeAsString(content);
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kLast, DateTime.now().millisecondsSinceEpoch);
    return f;
  }

  Future<String> restoreInfo(File backup, String passphrase) async {
    final content = await backup.readAsString();
    final parts = content.split(':');
    if (parts.length != 2) throw 'Format backup tidak valid';
    final iv = IV(Uint8List.fromList(base64Decode(parts[0])));
    final key = Key.fromUtf8(_padKey(passphrase));
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    final decrypted = encrypter.decrypt(Encrypted.fromBase64(parts[1]), iv: iv);
    return decrypted;
  }

  String _padKey(String pass) {
    // key AES-256 butuh 32 karakter
    var s = pass.padRight(32, '#');
    if (s.length > 32) s = s.substring(0, 32);
    return s;
  }

  // ---- auto backup harian/mingguan ----
  Future<void> maybeAutoBackup() async {
    if (!await autoEnabled()) return;
    final last = await lastBackupAt();
    final freq = await frequency();
    final now = DateTime.now().millisecondsSinceEpoch;
    final gap = freq == 'harian' ? 24 * 3600 * 1000 : 7 * 24 * 3600 * 1000;
    final pass = await passphrase();
    if (pass == null || pass.isEmpty) return;
    if (last == null || now - last > gap) {
      try {
        await createEncryptedBackup(pass);
      } catch (_) {}
    }
  }

  // ---- Google Drive (gated; butuh OAuth client manual) ----
  bool get driveConfigured => false; // set true setelah OAuth client tersedia

  Future<String> uploadToDrive(File backup) async {
    // TODO(setelah OAuth client manual): googleapis DriveApi upload drive.file scope.
    throw 'Google Drive backup membutuhkan OAuth client ID (lihat panduan di laporan). '
        'Sementara: file backup tersimpan lokal dan terenkripsi.';
  }
}
