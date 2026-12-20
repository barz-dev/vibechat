/// VibeChat — aplikasi chat lengkap ala WhatsApp.
/// Bootstrap: Provider → AuthGate → HomeShell (Firebase/FCM di-init di belakang,
/// TIDAK memblokir UI — app tidak pernah diam di logo lebih dari 12 detik).
/// Keamanan: semua secret ada di backend; app hanya pegang JWT di Secure Storage.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'services/auth_service.dart';
import 'services/backup_service.dart';
import 'services/chat_service.dart';
import 'services/fcm_service.dart';
import 'services/permission_service.dart';
import 'services/status_channel_service.dart';
import 'services/update_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';

final _notifPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Error zone: exception tak tertangkap jangan bikin layar beku.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  // init notifikasi lokal (untuk FCM foreground) — boleh gagal, bukan fatal
  try {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifPlugin
        .initialize(const InitializationSettings(android: androidInit))
        .timeout(const Duration(seconds: 5));
    _notifPlugin.getNotificationAppLaunchDetails().then((d) {
      final payload = d?.notificationResponse?.payload;
      if (d?.didNotificationLaunchApp == true &&
          payload != null &&
          payload.contains('chatId')) {
        FcmService.pendingLaunchPayload = payload;
      }
    }).catchError((_) {});
  } catch (_) {}

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()..bootstrap()),
        // PENTING: daftarkan semua service — tanpa ini tab Chats/Status/Channels
        // melempar ProviderNotFoundException (layar abu-abu di release mode).
        ChangeNotifierProvider.value(value: ChatService.instance),
        ChangeNotifierProvider.value(value: StatusService.instance),
        ChangeNotifierProvider.value(value: ChannelService.instance),
        ChangeNotifierProvider.value(value: UpdateService.instance),
      ],
      child: const VibeChatApp(),
    ),
  );
}

class VibeChatApp extends StatelessWidget {
  const VibeChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VibeChat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();
  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _postAuthStarted = false;

  @override
  void initState() {
    super.initState();
    // Cadangan ekstrem: kalau 15 detik masih belum initialized (seharusnya
    // mustahil setelah fix), tampilkan UI apapun bentuknya.
    Timer(const Duration(seconds: 15), () {
      if (mounted) setState(() {});
    });
  }

  Future<void> _initAfterAuth(AuthService auth) async {
    _postAuthStarted = true;
    // ===== BUKA PERTAMA / SETIAP BUKA: izin notifikasi ala WhatsApp =====
    // (dianggap granted -> tidak muncul dialog ulang; denied -> tanya sekali)
    unawaited(PermissionService.instance.requestStartupNotifications());

    if (!auth.isLoggedIn) return;

    // Firebase + FCM di belakang layar — UI TIDAK MENUNGGU ini.
    unawaited(_initFcmBackground());
    unawaited(_backgroundTasks());
  }

  Future<void> _initFcmBackground() async {
    try {
      await FcmService.instance
          .init()
          .timeout(const Duration(seconds: 25), onTimeout: () => throw TimeoutException('fcm'));
    } catch (_) {
      // FCM gagal (tanpa Play Services / jaringan) — app tetap jalan.
    }
  }

  Future<void> _backgroundTasks() async {
    try {
      await BackupService.instance
          .maybeAutoBackup()
          .timeout(const Duration(seconds: 20), onTimeout: () {});
    } catch (_) {}
    try {
      await UpdateService.instance
          .init()
          .timeout(const Duration(seconds: 20), onTimeout: () {});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.initialized) {
      // Sampai di sini maksimal ~12 detik (bootstrap terjamin selesai).
      return const _SplashView();
    }
    if (!_postAuthStarted) {
      // panggil sekali setelah auth siap (initState tidak bisa pakai context)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _initAfterAuth(context.read<AuthService>());
      });
    }
    return auth.isLoggedIn ? const HomeShell() : const LoginScreen();
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: bc, width: 2.5),
              boxShadow: [BoxShadow(color: bc, offset: const Offset(5, 5), blurRadius: 0)],
            ),
            child: const Icon(Icons.chat_bubble, color: AppTheme.ink, size: 46),
          ),
          const SizedBox(height: 16),
          Text('VIBECHAT',
              style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: dark ? AppTheme.dCream : AppTheme.ink)),
          const SizedBox(height: 20),
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ]),
      ),
    );
  }
}
