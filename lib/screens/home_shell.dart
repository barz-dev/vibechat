/// HomeShell — 4 tab: Chats, Status, Channels, Settings.
/// Incoming call dari FCM di-overlay di sini.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/call_service.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/fcm_service.dart';
import '../services/status_channel_service.dart';
import '../widgets/common.dart';
import 'chat/chat_screen.dart';
import 'chat/chats_tab.dart';
import 'channel/channel_tab.dart';
import 'settings/settings_tab.dart';
import 'settings/update_screen.dart';
import 'status/status_tab.dart';
import 'call/call_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  StreamSubscription? _openChatSub;

  @override
  void initState() {
    super.initState();
    ChatService.instance.refreshChats();
    ChatService.instance.startPolling();

    // payload notifikasi dari cold-start
    final pending = FcmService.pendingLaunchPayload;
    if (pending != null) {
      FcmService.pendingLaunchPayload = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FcmService.instance.handleNotificationTapPayload(pending);
      });
    }

    final fcm = FcmService.instance;
    fcm.onOpenChat = (chatId) {
      final chat = ChatService.instance.chats
          .where((c) => c.id == chatId)
          .toList()
          .firstOrNull;
      if (chat != null && mounted) {
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: chat.id, chat: chat),
        ));
      }
    };
    fcm.onIncomingCall = (callId, callType, callerName) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _IncomingCallDialog(
            callId: callId, video: callType == 'video', callerName: callerName),
      );
    };
  }

  @override
  void dispose() {
    ChatService.instance.stopPolling();
    _openChatSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (auth.maintenanceMode && !auth.isOwner) {
      return const _MaintenanceScaffold();
    }
    return Scaffold(
      body: Column(children: [
        // banner "update tersedia" (muncul saat ada rilis baru di GitHub)
        const UpdateBanner(),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: const [
              ChatsTab(),
              StatusTab(),
              ChannelTab(),
              SettingsTab(),
            ],
          ),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 0) ChatService.instance.refreshChats();
          if (i == 1) StatusService.instance.refresh();
          if (i == 2) ChannelService.instance.refresh();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.camera_alt_outlined), selectedIcon: Icon(Icons.camera_alt), label: 'Status'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Channels'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Pengaturan'),
        ],
      ),
    );
  }
}

class _MaintenanceScaffold extends StatelessWidget {
  const _MaintenanceScaffold();
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 92, height: 92,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: bc, width: 2),
                boxShadow: [BoxShadow(color: bc, offset: const Offset(4, 4), blurRadius: 0)],
              ),
              child: const Icon(Icons.engineering, size: 46, color: AppTheme.ink),
            ),
            const SizedBox(height: 20),
            Text('SEDANG DALAM PEMELIHARAAN',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('VibeChat sedang diperbarui sebentar. Coba lagi nanti ya.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
          ]),
        ),
      ),
    );
  }
}

class _IncomingCallDialog extends StatelessWidget {
  const _IncomingCallDialog({
    required this.callId,
    required this.video,
    required this.callerName,
  });
  final String callId;
  final bool video;
  final String callerName;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: bc, width: 2),
      ),
      title: Column(children: [
        Container(
          width: 66, height: 66,
          decoration: BoxDecoration(
            color: AppTheme.accent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: bc, width: 2),
            boxShadow: [BoxShadow(color: bc, offset: const Offset(3, 3), blurRadius: 0)],
          ),
          child: Icon(video ? Icons.videocam : Icons.call, size: 32, color: AppTheme.ink),
        ),
        const SizedBox(height: 12),
        Text('Panggilan ${video ? 'video' : 'suara'} masuk',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: AppTheme.fontMono,
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 2),
        Text(callerName,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: AppTheme.fontBody,
                fontWeight: FontWeight.w700, fontSize: 18)),
      ]),
      titleTextStyle: const TextStyle(height: 1.0),
      contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actionsPadding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
      actions: [
        Row(children: [
          Expanded(
            child: NeuButton(
              label: 'TOLAK',
              variant: NeuVariant.danger,
              height: 46,
              icon: Icons.call_end,
              onPressed: () async {
                Navigator.pop(context);
                await CallService.instance.declineCall(callId);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: NeuButton(
              label: 'JAWAB',
              variant: NeuVariant.success,
              height: 46,
              icon: video ? Icons.videocam : Icons.call,
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => CallScreen.incoming(
                      callId: callId, video: video, peerName: callerName),
                ));
              },
            ),
          ),
        ]),
      ],
    );
  }
}
