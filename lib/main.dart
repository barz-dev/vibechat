/// VibeChat — aplikasi chat lengkap ala WhatsApp.
/// Bootstrap: Firebase → FCM → Provider → AuthGate → HomeShell.
/// Keamanan: semua secret ada di backend; app hanya pegang JWT di Secure Storage.
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'services/auth_service.dart';
import 'services/backup_service.dart';
import 'services/chat_service.dart';
import 'services/fcm_service.dart';
import 'services/status_channel_service.dart';
import 'services/update_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';

final _notifPlugin = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // init notifikasi lokal (untuk FCM foreground)
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  await _notifPlugin.initialize(const InitializationSettings(android: androidInit));
  _notifPlugin.getNotificationAppLaunchDetails().then((d) {
    final payload = d?.notificationResponse?.payload;
    if (d?.didNotificationLaunchApp == true && payload != null && payload.contains('chatId')) {
      FcmService.pendingLaunchPayload = payload;
    }
  });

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
  bool _fcmReady = false;

  @override
  void initState() {
    super.initState();
    _initAfterAuth();
  }

  Future<void> _initAfterAuth() async {
    final auth = context.read<AuthService>();
    // tunggu auth bootstrap selesai
    while (!auth.initialized) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    if (!auth.isLoggedIn) return;
    // FCM (Firebase init di dalamnya)
    try {
      await FcmService.instance.init();
      if (mounted) setState(() => _fcmReady = true);
    } catch (_) {
      // FCM gagal (tanpa Play Services?) — app tetap jalan tanpa push
      if (mounted) setState(() => _fcmReady = true);
    }
    // auto-backup bila dijadwalkan
    try {
      await BackupService.instance.maybeAutoBackup();
    } catch (_) {}
    // auto-update: cek rilis baru (banner + notifikasi)
    try {
      await UpdateService.instance.init();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.initialized) {
      return const Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.chat_bubble_rounded, size: 64, color: AppTheme.brand),
            SizedBox(height: 16),
            Text('VibeChat', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 20),
            CircularProgressIndicator(),
          ]),
        ),
      );
    }
    if (auth.isLoggedIn && !_fcmReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.isLoggedIn ? const HomeShell() : const LoginScreen();
  }
}
