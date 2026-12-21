/// Service auth: sesi JWT + state user global (Provider).
/// JWT disimpan di Flutter Secure Storage (encrypted). Tidak ada secret lain di app.
///
/// FIX STUCK SPLASH: bootstrap() DIJAMIN selalu selesai dalam <= 12 detik
/// apapun yang terjadi (storage error, jaringan mati, backend down).
/// Sebelumnya kalau flutter_secure_storage melempar PlatformException,
/// `initialized` tidak pernah jadi true -> aplikasi diam di logo tanpa FC.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';

class AuthService extends ChangeNotifier {
  AppUser? user;
  bool initialized = false;
  bool maintenanceMode = false;
  String? lastError; // diagnostik (tidak fatal)

  final _api = ApiClient.instance;

  Future<void> bootstrap() async {
    try {
      await _bootstrapInner().timeout(
        const Duration(seconds: 12),
        onTimeout: () => lastError = 'startup_timeout',
      );
    } catch (e) {
      lastError = 'startup_error: $e';
    } finally {
      // PALING PENTING: apapun hasilnya, jangan biarkan app diam di logo.
      if (!initialized) {
        initialized = true;
        notifyListeners();
      }
    }
  }

  Future<void> _bootstrapInner() async {
    // 1) Baca sesi cache. Kalau secure storage error -> anggap belum login.
    String? token;
    Map<String, dynamic>? cached;
    try {
      cached = await _api.getCachedUser().timeout(const Duration(seconds: 5));
    } catch (_) {
      cached = null;
    }
    try {
      token = await _api.getToken().timeout(const Duration(seconds: 5));
    } catch (_) {
      token = null;
    }

    if (token != null && cached != null) {
      try {
        user = AppUser.fromJson(cached);
      } catch (_) {
        user = null;
      }
      // validasi ringan token ke server (aturan uang/TURN) — kalau gagal
      // karena offline TetAP pakai sesi cache; 401/403 -> sesi dicabut.
      try {
        await _api.getTurnCredentials().timeout(const Duration(seconds: 10));
      } on ApiException catch (e) {
        if (e.status == 401 || e.status == 403) {
          await _safeClearSession();
          user = null;
        }
      } catch (_) {
        // offline / backend down -> sesi cache tetap dipakai
      }
    } else if (token != null) {
      await _safeClearSession();
      user = null;
    }

    // 2) Cek maintenance (publik) — boleh gagal.
    try {
      final h = await _api.health().timeout(const Duration(seconds: 8));
      maintenanceMode = h['maintenance'] == true;
    } catch (_) {}

    initialized = true;
    notifyListeners();
  }

  Future<void> _safeClearSession() async {
    try {
      await _api.clearSession().timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  bool get isLoggedIn => initialized && user != null;
  bool get isOwner => user?.role == 'owner';
  bool get isBusiness => user?.isBusiness ?? false;

  Future<void> setSession(String token, Map<String, dynamic> userMap) async {
    await _api.saveToken(token);
    await _api.saveUser(userMap);
    user = AppUser.fromJson(userMap);
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      final r = await _api.profileGet();
      final p = (r['profile'] ?? {}) as Map<String, dynamic>;
      if (user != null && p.isNotEmpty) {
        user = AppUser(
          id: user!.id,
          username: (p['username'] ?? user!.username) as String,
          email: user!.email,
          name: (p['name'] ?? user!.name) as String,
          about: (p['about'] ?? '') as String,
          avatar: (p['avatar'] ?? '') as String,
          role: user!.role,
          emailVerified: user!.emailVerified,
          // profil bisnis (bila akun bisnis disetujui owner) dari server;
          // kalau server tidak mengirim, pertahankan nilai cache lama.
          business: p['business'] is Map<String, dynamic>
              ? p['business'] as Map<String, dynamic>
              : user!.business,
        );
        await _api.saveUser(user!.toJson());
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Perbarui data bisnis dari /api/business/my (badge profil, dsb).
  void setBusiness(Map<String, dynamic>? business) {
    if (user == null) return;
    user = AppUser(
      id: user!.id,
      username: user!.username,
      email: user!.email,
      name: user!.name,
      about: user!.about,
      avatar: user!.avatar,
      role: user!.role,
      emailVerified: user!.emailVerified,
      business: business,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _safeClearSession();
    user = null;
    notifyListeners();
  }
}
