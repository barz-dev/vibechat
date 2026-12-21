/// Konstanta publik VibeChat.
/// ATURAN KEAMANAN: nilai di sini semua IDENTIFIER PUBLIK (URL, project id,
/// Firebase apiKey = identifier publik). TIDAK ADA secret di binary app.
class AppConstants {
  AppConstants._();

  static const String appName = 'VibeChat';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.vibechat.barz.web.id',
  );

  // Firebase — identifier publik (bukan secret); dipakai firebase_core + FCM
  static const String firebaseProjectId = 'vibechat-518216';
  static const String firebaseApiKey = 'AIzaSyB1r-Wc4-AKUvplqq1S9f1tZYS_an5H5eM';
  static const String firebaseAuthDomain = 'vibechat.barz.web.id';
  static const String firebaseStorageBucket = 'vibechat-518216.appspot.com';
  static const String firebaseMessagingSenderId = '394793162820';
  static const String firebaseAndroidAppId =
      '1:394793162820:android:9db6ae0c92f37e0c92c411';

  // Batas-batas
  static const int messageMaxChars = 4096;
  static const int groupMaxMembers = 512;
  static const int mediaMaxBytes = 20 * 1024 * 1024; // 20MB
  static const int mediaChunkBytes = 700 * 1024; // 700KB per chunk
  static const Duration statusTtl = Duration(hours: 24);
  static const Duration otpHint = Duration(minutes: 5);
  static const Duration msgPollInterval = Duration(milliseconds: 2500);
  static const Duration chatsPollInterval = Duration(seconds: 5);
  static const Duration callSignalPollInterval = Duration(milliseconds: 900);

  // Warna brand
  static const int brandBlue = 0xFF0A7CFF;
  static const int brandTeal = 0xFF00A884;

  // === Auto-update (polling GitHub Releases) ===
  static const String githubRepo = 'barz-dev/vibechat';
  // Endpoint backend yang mem-proxy GitHub Releases (tanpa rate limit per-user).
  static const String updatesEndpoint = '$apiBaseUrl/api/updates';
  // Fallback: GitHub API langsung (repo public).
  static const String githubLatestReleaseUrl =
      'https://api.github.com/repos/$githubRepo/releases/latest';
  // Polling berkala saat app terbuka.
  static const Duration updateCheckInterval = Duration(hours: 6);
  static const Duration updateFirstCheckDelay = Duration(seconds: 8);
}
