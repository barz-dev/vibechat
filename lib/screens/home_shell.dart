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
import 'chat/chat_screen.dart';
import 'chat/chats_tab.dart';
import 'channel/channel_tab.dart';
import 'settings/settings_tab.dart';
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
      body: IndexedStack(
        index: _tab,
        children: const [
          ChatsTab(),
          StatusTab(),
          ChannelTab(),
          SettingsTab(),
        ],
      ),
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
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.engineering, size: 72, color: Colors.orange),
          const SizedBox(height: 16),
          Text('Sedang dalam pemeliharaan',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('VibeChat sedang diperbarui. Coba lagi nanti.'),
        ]),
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
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const CircleAvatar(
        backgroundColor: Color(0xFFE8F5E9),
        child: Icon(Icons.call, color: Color(0xFF00A884)),
      ),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Panggilan ${video ? 'video' : 'suara'} masuk',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const SizedBox(height: 4),
        Text(callerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      ]),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: Colors.red.shade100),
          onPressed: () async {
            Navigator.pop(context);
            await CallService.instance.declineCall(callId);
          },
          icon: const Icon(Icons.call_end, color: Colors.red),
        ),
        IconButton.filled(
          style: IconButton.styleFrom(backgroundColor: const Color(0xFF00A884)),
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => CallScreen.incoming(
                  callId: callId, video: video, peerName: callerName),
            ));
          },
          icon: Icon(video ? Icons.videocam : Icons.call, color: Colors.white),
        ),
      ],
    );
  }
}
