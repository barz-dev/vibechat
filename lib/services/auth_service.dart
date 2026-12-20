/// Service auth: sesi JWT + state user global (Provider).
/// JWT disimpan di Flutter Secure Storage (encrypted). Tidak ada secret lain di app.
import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';

class AuthService extends ChangeNotifier {
  AppUser? user;
  bool initialized = false;
  bool maintenanceMode = false;

  final _api = ApiClient.instance;

  Future<void> bootstrap() async {
    final cached = await _api.getCachedUser();
    final token = await _api.getToken();
    if (token != null && cached != null) {
      user = AppUser.fromJson(cached);
      // validasi token ke server (ringan): /api/turn
      try {
        await _api.getTurnCredentials();
      } on ApiException catch (e) {
        if (e.status == 401 || e.status == 403) {
          await _api.clearSession();
          user = null;
        }
      } catch (_) {
        // offline → tetap pakai sesi cache
      }
    } else if (token != null) {
      await _api.clearSession();
    }
    // cek maintenance (publik)
    try {
      final h = await _api.health();
      maintenanceMode = h['maintenance'] == true;
    } catch (_) {}
    initialized = true;
    notifyListeners();
  }

  bool get isLoggedIn => initialized && user != null;
  bool get isOwner => user?.role == 'owner';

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
        );
        await _api.saveUser(user!.toJson());
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    await _api.clearSession();
    user = null;
    notifyListeners();
  }
}
