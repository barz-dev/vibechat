/// Tab Chats — daftar percakapan 1-1 & grup dengan unread badge (neobrutalism).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';

class ChatsTab extends StatelessWidget {
  const ChatsTab({super.key});

  static Route chatRoute(Chat chat) => MaterialPageRoute(
      builder: (_) => ChatScreen(chatId: chat.id, chat: chat));

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('VibeChat'),
        actions: [
          IconButton(
            tooltip: 'Cari pengguna',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const NewChatScreen(searchOnly: true))),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => svc.refreshChats(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const NewChatScreen())),
        child: const Icon(Icons.chat_bubble),
      ),
      body: RefreshIndicator(
        color: AppTheme.ink,
        onRefresh: svc.refreshChats,
        child: svc.chats.isEmpty
            ? ListView(children: const [
                SizedBox(height: 140),
                EmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'Belum ada chat',
                  subtitle: 'Mulai percakapan dengan tombol kuning di bawah',
                ),
              ])
            : ListView.separated(
                itemCount: svc.chats.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, indent: 74, color: Theme.of(context)
                        .colorScheme.onSurface.withOpacity(0.12)),
                itemBuilder: (context, i) {
                  final chat = svc.chats[i];
                  return _ChatTile(chat: chat);
                },
              ),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat});
  final Chat chat;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    final me = context.watch<AuthService>().user!.id;
    // identitas tampilan
    String name;
    String avatar;
    if (chat.isGroup) {
      name = chat.name.isEmpty ? 'Grup' : chat.name;
      avatar = chat.avatar;
    } else {
      final otherId = chat.members.firstWhere((m) => m != me, orElse: () => '');
      final other = chat.memberInfo[otherId] as Map<String, dynamic>?;
      name = (other?['name'] ?? other?['username'] ?? 'Pengguna') as String;
      avatar = (other?['avatar'] ?? '') as String;
    }
    final last = chat.lastMsg;
    final preview = last == null
        ? 'Belum ada pesan'
        : last['kind'] == 'text'
            ? (last['text'] ?? '') as String
            : switch ((last['kind'] ?? '') as String) {
                'image' => 'Foto', 'voice' => 'Pesan suara', 'video' => 'Video',
                'file' => 'Berkas', 'system' => (last['text'] ?? '') as String,
                _ => 'Pesan',
              };
    final senderPrefix = chat.isGroup && last != null
        ? '${(last['senderName'] ?? '') as String}: ' : '';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: VAvatar(base64: avatar, name: name, size: 52),
      title: Text(name,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Row(children: [
        Expanded(
          child: Text('$senderPrefix$preview',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: chat.unread > 0
                      ? Theme.of(context).colorScheme.onSurface.withOpacity(0.8)
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13.5)),
        ),
      ]),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(timeAgo(chat.lastMsgAt),
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 5),
          if (chat.unread > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.dBorder
                        : AppTheme.ink, width: 1.8),
              ),
              child: Text('${chat.unread > 99 ? '99+' : chat.unread}',
                  style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFamily: AppTheme.fontMono)),
            ),
        ],
      ),
      onTap: () async {
        final full = await _loadFull(context, chat.id);
        if (!context.mounted) return;
        await Navigator.push(context, MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: chat.id, chat: full ?? chat),
        ));
        svc.refreshChats();
      },
      onLongPress: () async {
        // hapus DM: tidak dihapus permanen di v1; keluar grup di Info Grup
      },
    );
  }

  Future<Chat?> _loadFull(BuildContext context, String chatId) async {
    try {
      final r = await ApiClient.instance.chatsGet(chatId);
      return Chat.fromJson((r['chat'] ?? {}) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
