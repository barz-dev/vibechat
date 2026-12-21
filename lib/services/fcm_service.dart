/// FCM service: init Firebase, minta izin notifikasi, registrasi device token
/// ke backend, dan route notifikasi foreground/background.
/// Data payload: {type: 'message'|'call'|'broadcast', chatId, callId, ...}
///
/// FIX STUCK SPLASH: setiap langkah diberi timeout + try/catch sendiri.
/// Tidak ada langkah yang bisa menggantung lebih dari ~15 detik, jadi
/// pemanggil init() TIDAK PERNAH menggantung tanpa batas.
import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/api_client.dart';
import '../core/constants.dart';

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  /// Payload notifikasi yang membuka app dari cold-start (dibaca HomeShell).
  static String? pendingLaunchPayload;

  bool _initialized = false;

  final api = ApiClient.instance;
  final plugin = FlutterLocalNotificationsPlugin();

  // Callback saat notifikasi data "message" dibuka → buka chat
  void Function(String chatId)? onOpenChat;
  // Callback saat ada incoming call (app foreground)
  void Function(String callId, String callType, String callerName)? onIncomingCall;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true; // cegah init dobel (re-entrancy)

    // 1) Firebase core — timeout keras, gagal = tanpa push (bukan crash)
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AppConstants.firebaseApiKey,
        appId: AppConstants.firebaseAndroidAppId,
        messagingSenderId: AppConstants.firebaseMessagingSenderId,
        projectId: AppConstants.firebaseProjectId,
        storageBucket: AppConstants.firebaseStorageBucket,
        authDomain: AppConstants.firebaseAuthDomain,
      ),
    ).timeout(const Duration(seconds: 15));

    // 2) Plugin notifikasi lokal
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      await plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: (r) {
          handleNotificationTapPayload(r.payload);
        },
      ).timeout(const Duration(seconds: 8));
    } catch (_) {}

    // 3) Listener FCM
    final fcm = FirebaseMessaging.instance;
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onOpenedApp);

    // 4) izin (dialog sistem) — timeout & aman: user yang belum jawab
    //    tidak boleh menggantung UI (ini dijalankan di background task)
    try {
      await fcm
          .requestPermission(alert: true, badge: true, sound: true, criticalAlert: true)
          .timeout(const Duration(seconds: 15));
    } catch (_) {}

    // 5) cold start message — timeout pendek
    try {
      final initial =
          await fcm.getInitialMessage().timeout(const Duration(seconds: 10));
      if (initial != null) _route(initial.data);
    } catch (_) {}

    // 6) token — timeout; ulang saat refresh
    await registerToken();
    fcm.onTokenRefresh.listen((_) => registerToken());
  }

  Future<void> registerToken() async {
    try {
      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 15));
      if (token != null && token.isNotEmpty) {
        await api.fcmRegister(token).timeout(const Duration(seconds: 15));
      }
    } catch (_) {
      // dibiarkan — akan dicoba ulang saat token refresh
    }
  }

  void _showLocalNotification(String title, String body, Map<String, dynamic> data) {
    const androidDetails = AndroidNotificationDetails(
      'vibechat_messages', 'Pesan VibeChat',
      channelDescription: 'Notifikasi pesan dan panggilan',
      importance: Importance.max,
      priority: Priority.high,
      fullScreenIntent: true,
    );
    plugin.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title, body,
      const NotificationDetails(android: androidDetails),
      payload: jsonEncode(data),
    );
  }

  void _onForegroundMessage(RemoteMessage msg) {
    final data = msg.data;
    final type = (data['type'] ?? '') as String;
    if (type == 'call') {
      onIncomingCall?.call(
        (data['callId'] ?? '') as String,
        (data['callType'] ?? 'audio') as String,
        (data['callerName'] ?? 'Panggilan masuk') as String,
      );
      _showLocalNotification(
        (data['callerName'] ?? 'Panggilan masuk') as String,
        'Panggilan ${(data['callType'] ?? 'audio') == 'video' ? 'video' : 'suara'} masuk — buka aplikasi',
        data,
      );
    } else if (type == 'message') {
      _showLocalNotification(
        (data['senderName'] ?? 'Pesan baru') as String,
        (data['preview'] ?? '') as String,
        data,
      );
    }
  }

  void _onOpenedApp(RemoteMessage msg) => _route(msg.data);

  void handleNotificationTapPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final chatId = RegExp(r'"chatId":"([^"]+)"').firstMatch(payload)?.group(1);
    if (chatId != null && chatId.isNotEmpty) onOpenChat?.call(chatId);
  }

  void _route(Map<String, dynamic> data) {
    final type = (data['type'] ?? '') as String;
    final chatId = (data['chatId'] ?? '') as String;
    if (type == 'message' && chatId.isNotEmpty) {
      onOpenChat?.call(chatId);
    } else if (type == 'call') {
      onIncomingCall?.call(
        (data['callId'] ?? '') as String,
        (data['callType'] ?? 'audio') as String,
        (data['callerName'] ?? 'Panggilan masuk') as String,
      );
    }
  }
}
