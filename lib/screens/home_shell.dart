/// HomeShell — klona layout WhatsApp:
/// AppBar global (judul + kamera/cari/menu) + bottom nav 4 tab TANPA label
/// (Chats, Updates, Komunitas, Panggilan) + FAB hijau yang berubah per tab.
/// Pengaturan dibuka dari menu ⋮ seperti WhatsApp asli.
/// Incoming call dari FCM di-overlay di sini (gaya WA).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/call_service.dart';
import '../services/call_history.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/fcm_service.dart';
import '../services/status_channel_service.dart';
import '../widgets/common.dart';
import 'chat/chat_screen.dart';
import 'chat/chats_tab.dart';
import 'chat/new_chat_screen.dart';
import 'calls/communities_tab.dart';
import 'calls/calls_tab.dart';
import 'status/updates_tab.dart';
import 'settings/settings_tab.dart';
import 'settings/update_screen.dart';
import 'status/status_post_screen.dart';
import 'call/call_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  StreamSubscription? _openChatSub;

  static const _titles = ['VibeChat', 'Pembaruan', 'Komunitas', 'Panggilan'];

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

  void _openSettings() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  /// Pilih kontak lalu mulai panggilan (voice/video) seperti FAB WA di tab Panggilan.
  Future<void> _pickAndCall(bool video) async {
    final user = await Navigator.push<AppUser>(
      context,
      MaterialPageRoute(
          builder: (_) => NewChatScreen(searchOnly: true, pickMode: true)),
    );
    if (user == null || !mounted) return;
    try {
      final chat = await ChatService.instance.openDm(user.id);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => CallScreen.outgoing(
            chatId: chat.id, peerName: user.displayName, video: video),
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Tidak bisa memulai panggilan: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (auth.maintenanceMode && !auth.isOwner) {
      return const _MaintenanceScaffold();
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    final List<Widget> actions = switch (_tab) {
      0 => [
          IconButton(
              tooltip: 'Cari pengguna',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen(searchOnly: true)))),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'settings') _openSettings();
              if (v == 'newgroup') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NewChatScreen()));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'newgroup', child: Text('Grup baru')),
              PopupMenuItem(value: 'settings', child: Text('Pengaturan')),
            ],
          ),
        ],
      1 => [
          IconButton(
              tooltip: 'Status baru',
              icon: const Icon(Icons.camera_alt_outlined),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const StatusPostScreen()))),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'settings') _openSettings();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'settings', child: Text('Pengaturan')),
            ],
          ),
        ],
      2 => [
          IconButton(
              tooltip: 'Grup baru',
              icon: const Icon(Icons.group_add_outlined),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen()))),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'settings') _openSettings();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'settings', child: Text('Pengaturan')),
            ],
          ),
        ],
      _ => [
          IconButton(
              tooltip: 'Cari pengguna',
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen(searchOnly: true)))),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'settings') _openSettings();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'settings', child: Text('Pengaturan')),
            ],
          ),
        ],
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab]),
        actions: actions,
      ),
      body: Column(children: [
        // banner "update tersedia" (muncul saat ada rilis baru di GitHub)
        const UpdateBanner(),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: const [
              ChatsTab(),
              UpdatesTab(),
              CommunitiesTab(),
              CallsTab(),
            ],
          ),
        ),
      ]),
      floatingActionButton: _fab(context),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _tab,
        onTap: (i) {
          setState(() => _tab = i);
          if (i == 0) ChatService.instance.refreshChats();
          if (i == 1) {
            StatusService.instance.refresh();
            ChannelService.instance.refresh();
          }
        },
        backgroundColor: dark ? const Color(0xFF1F2C34) : Colors.white,
        selectedIconTheme: const IconThemeData(size: 27),
        unselectedIconTheme: IconThemeData(
            size: 25, color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight),
        selectedLabelStyle: const TextStyle(height: 0),
        unselectedLabelStyle: const TextStyle(height: 0),
        showSelectedLabels: false,
        showUnselectedLabels: false,
        selectedItemColor: dark ? AppTheme.waGreen : AppTheme.waTeal,
        items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              activeIcon: const Icon(Icons.chat_bubble_rounded),
              label: 'Chats'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.donut_large_outlined),
              activeIcon: const Icon(Icons.donut_large),
              label: 'Updates'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.group_outlined),
              activeIcon: const Icon(Icons.group_rounded),
              label: 'Komunitas'),
          BottomNavigationBarItem(
              icon: const Icon(Icons.call_outlined),
              activeIcon: const Icon(Icons.call),
              label: 'Panggilan'),
        ],
      ),
    );
  }

  Widget? _fab(BuildContext context) {
    switch (_tab) {
      case 0:
        return FloatingActionButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NewChatScreen())),
          child: const Icon(Icons.chat_rounded),
        );
      case 1:
        return FloatingActionButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const StatusPostScreen())),
          child: const Icon(Icons.camera_alt_rounded),
        );
      case 2:
        return FloatingActionButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NewChatScreen())),
          child: const Icon(Icons.group_add_rounded),
        );
      case 3:
        return FloatingActionButton(
          onPressed: () => _pickAndCall(false),
          child: const Icon(Icons.add_call),
        );
    }
    return null;
  }
}

class _MaintenanceScaffold extends StatelessWidget {
  const _MaintenanceScaffold();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: AppTheme.waTeal.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.engineering, size: 46, color: AppTheme.waTeal),
            ),
            const SizedBox(height: 20),
            Text('Sedang dalam pemeliharaan',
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

/// Dialog panggilan masuk gaya WA: avatar + nama + 2 tombol lingkaran besar.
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
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      backgroundColor: dark ? const Color(0xFF233138) : Colors.white,
      title: Column(children: [
        VAvatar(name: callerName, size: 72),
        const SizedBox(height: 14),
        Text('Panggilan ${video ? 'video' : 'suara'} masuk',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13,
                color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight)),
        const SizedBox(height: 3),
        Text(callerName,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 19,
                color: dark ? AppTheme.dCream : AppTheme.ink)),
      ]),
      titleTextStyle: const TextStyle(height: 1.0),
      contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actionsPadding: const EdgeInsets.only(bottom: 18, left: 16, right: 16),
      actions: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Column(children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.waRed,
              child: IconButton(
                icon: const Icon(Icons.call_end, color: Colors.white, size: 26),
                onPressed: () async {
                  Navigator.pop(context);
                  await CallService.instance.declineCall(callId);
                  await CallHistory.instance.add(CallEntry(
                    uid: '',
                    name: callerName,
                    video: video,
                    outgoing: false,
                    missed: true,
                    at: DateTime.now().millisecondsSinceEpoch,
                  ));
                },
              ),
            ),
            const SizedBox(height: 6),
            Text('Tolak', style: TextStyle(
                fontSize: 12.5,
                color: dark ? AppTheme.dCream : AppTheme.ink)),
          ]),
          Column(children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppTheme.waTeal,
              child: IconButton(
                icon: Icon(video ? Icons.videocam : Icons.call,
                    color: Colors.white, size: 26),
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CallScreen.incoming(
                        callId: callId, video: video, peerName: callerName),
                  ));
                },
              ),
            ),
            const SizedBox(height: 6),
            Text('Jawab', style: TextStyle(
                fontSize: 12.5,
                color: dark ? AppTheme.dCream : AppTheme.ink)),
          ]),
        ]),
      ],
    );
  }
}
