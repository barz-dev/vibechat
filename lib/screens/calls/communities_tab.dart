/// Tab Komunitas — gaya WA: kartu "Komunitas baru" + daftar grup milikmu.
/// Grup yang ada ditampilkan sebagai anggota komunitas (proxy, fungsional).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import '../chat/chat_screen.dart';
import '../chat/new_chat_screen.dart';

class CommunitiesTab extends StatelessWidget {
  const CommunitiesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    final groups = svc.chats.where((c) => c.isGroup).toList();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

    return RefreshIndicator(
      color: AppTheme.waTeal,
      onRefresh: svc.refreshChats,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ===== kartu komunitas baru =====
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: InkWell(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen())),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: dark ? AppTheme.dSurface : AppTheme.waSearchLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: AppTheme.waTeal,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.groups_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Komunitas baru',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600,
                              color: dark ? AppTheme.dCream : AppTheme.ink)),
                      const SizedBox(height: 2),
                      Text('Bikin grup dan satukan anggota dalam satu komunitas',
                          style: TextStyle(fontSize: 12.5, color: fgSec)),
                    ],
                  )),
                ]),
              ),
            ),
          ),
          if (groups.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 110),
              child: EmptyState(
                icon: Icons.groups_outlined,
                title: 'Belum ada grup',
                subtitle: 'Grup yang kamu buat atau ikuti muncul di sini',
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Text('Grup kamu',
                  style: TextStyle(fontSize: 13.5, color: fgSec)),
            ),
            ...groups.map((Chat chat) {
              final unread = chat.unread > 0;
              return WAListTile(
                leading: VAvatar(base64: chat.avatar,
                    name: chat.name.isEmpty ? 'G' : chat.name, size: 49),
                title: Text(chat.name.isEmpty ? 'Grup' : chat.name),
                subtitle: Text(
                    '${chat.members.length} anggota · ${timeAgo(chat.lastMsgAt)}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (unread)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: dark ? AppTheme.waTeal : AppTheme.waGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('${chat.unread > 99 ? '99+' : chat.unread}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
                onTap: () async {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ChatScreen(chatId: chat.id, chat: chat),
                  ));
                },
              );
            }),
          ],
        ],
      ),
    );
  }
}
