/// Tab Updates ala WhatsApp — gabungan STATUS (24 jam) + CHANNELS
/// dalam satu daftar scroll (persis tab Pembaruan WA 2024).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';
import 'status_post_screen.dart';
import 'status_viewer_screen.dart';
import '../channel/channel_create_screen.dart';
import '../channel/channel_detail_screen.dart';

class UpdatesTab extends StatelessWidget {
  const UpdatesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<StatusService>();
    final channel = context.watch<ChannelService>();
    final auth = context.watch<AuthService>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

    final mine = status.statuses.where((s) => s.isMine).toList();
    final others = status.statuses.where((s) => !s.isMine).toList();

    if (status.loading && status.statuses.isEmpty) {
      return const Center(child: NeuLoading());
    }

    return RefreshIndicator(
      color: AppTheme.waTeal,
      onRefresh: () async {
        await status.refresh();
        await channel.refresh();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // =================== STATUS ===================
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Text('Status',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: fg)),
          ),
          // status saya
          WAListTile(
            leading: Stack(children: [
              VAvatar(
                base64: mine.isNotEmpty ? mine.first.avatar : auth.user?.avatar,
                name: auth.user?.displayName ?? 'Saya',
                size: 52,
              ),
              if (mine.isEmpty)
                Positioned(
                  right: -2, bottom: -2,
                  child: Container(
                    width: 21, height: 21,
                    decoration: BoxDecoration(
                      color: AppTheme.waTeal,
                      shape: BoxShape.circle,
                      border: Border.all(color: dark ? AppTheme.dBg : Colors.white, width: 2.2),
                    ),
                    child: const Icon(Icons.add, size: 13, color: Colors.white),
                  ),
                ),
            ]),
            title: Text('Status saya',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: fg)),
            subtitle: Text(mine.isEmpty
                ? 'Ketuk untuk menambahkan pembaruan status'
                : '${mine.fold<int>(0, (a, s) => a + s.items.length)} pembaruan · ${timeAgo(mine.first.items.isNotEmpty ? mine.first.items.first.createdAt : 0)}'),
            onTap: () {
              if (mine.isNotEmpty) {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => StatusViewerScreen(
                      statusUsers: mine, initialUser: 0, initialItem: 0),
                ));
              } else {
                Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const StatusPostScreen()));
              }
            },
          ),
          if (others.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
              child: Text('Pembaruan terkini',
                  style: TextStyle(fontSize: 13.5, color: fgSec)),
            ),
          ...others.map((s) {
            final first = s.items.isNotEmpty ? s.items.first : null;
            return WAListTile(
              leading: _StatusRing(avatar: s.avatar, name: s.name),
              title: Text(s.name,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: fg)),
              subtitle: Text(first == null ? 'status' : timeAgo(first.createdAt)),
              onTap: first == null
                  ? null
                  : () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => StatusViewerScreen(
                            statusUsers: others,
                            initialUser: others.indexOf(s),
                            initialItem: 0),
                      )),
            );
          }),
          if (others.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Text('Status dari kontakmu akan muncul di sini (hilang dalam 24 jam)',
                  style: TextStyle(fontSize: 12.5, color: fgSec)),
            ),

          const SizedBox(height: 14),
          // =================== CHANNELS ===================
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
            child: Text('Channel',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: fg)),
          ),
          WAListTile(
            leading: CircleAvatar(
              radius: 26,
              backgroundColor: dark ? AppTheme.dSurface : AppTheme.waSearchLight,
              child: const Icon(Icons.add, color: AppTheme.waTeal, size: 26),
            ),
            title: Text('Temukan channel',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: fg)),
            subtitle: const Text('Tetap terhubung dengan topik yang kamu suka'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ChannelCreateScreen())),
          ),
          if (channel.loading && channel.channels.isEmpty)
            const Padding(padding: EdgeInsets.all(28), child: NeuLoading())
          else
            ...channel.channels.map((c) {
              return WAListTile(
                leading: VAvatar(base64: c.avatar, name: c.name, size: 49),
                title: Row(children: [
                  Flexible(child: Text(c.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500, color: fg))),
                  if (c.isOwner) ...[
                    const SizedBox(width: 6),
                    const NeuBadge(label: 'Milikku'),
                  ],
                ]),
                subtitle: Text(
                  '${c.handle.isNotEmpty ? '@${c.handle} · ' : ''}${c.followersCount} followers',
                ),
                trailing: c.isFollowing
                    ? Icon(Icons.check_circle, color: AppTheme.waTeal, size: 24)
                    : TextButton(
                        onPressed: () => channel.follow(c.id),
                        child: const Text('Ikuti'),
                      ),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ChannelDetailScreen(channelId: c.id),
                  ));
                },
              );
            }),
          if (channel.channels.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Text('Belum ada channel — buat channel pertamamu',
                  style: TextStyle(fontSize: 12.5, color: fgSec)),
            ),
        ],
      ),
    );
  }
}

/// Ring hijau di avatar status (gaya WA).
class _StatusRing extends StatelessWidget {
  const _StatusRing({required this.avatar, required this.name});
  final String avatar;
  final String name;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(2.6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.waTeal, width: 2.4),
      ),
      child: VAvatar(base64: avatar, name: name, size: 44),
    );
  }
}
