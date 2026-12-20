/// Tab Channels — channel publik: follow, posting, like (neobrutalism).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../services/auth_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';
import 'channel_create_screen.dart';
import 'channel_detail_screen.dart';

class ChannelTab extends StatelessWidget {
  const ChannelTab({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChannelService>();
    final auth = context.watch<AuthService>();

    if (svc.loading && svc.channels.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Channels')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ChannelCreateScreen())),
          child: const Icon(Icons.add),
        ),
        body: const Center(child: NeuLoading()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Channels'),
        actions: [
          IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh),
              onPressed: svc.refresh),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ChannelCreateScreen())),
        child: const Icon(Icons.add),
      ),
      body: svc.channels.isEmpty
          ? ListView(children: const [
              SizedBox(height: 140),
              EmptyState(
                icon: Icons.campaign_outlined,
                title: 'Belum ada channel',
                subtitle: 'Buat channel untuk mengumumkan sesuatu ke followers',
              ),
            ])
          : RefreshIndicator(
              color: AppTheme.ink,
              onRefresh: svc.refresh,
              child: ListView.separated(
                itemCount: svc.channels.length,
                separatorBuilder: (_, __) => Divider(
                    height: 1, indent: 74,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.12)),
                itemBuilder: (context, i) {
                  final c = svc.channels[i];
                  final bc = Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dBorder : AppTheme.ink;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: VAvatar(base64: c.avatar, name: c.name, size: 52),
                    title: Row(children: [
                      Flexible(child: Text(c.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (c.isOwner) ...[
                        const SizedBox(width: 6),
                        NeuBadge(label: 'MILIKKU', bg: AppTheme.accent),
                      ],
                    ]),
                    subtitle: Text(
                      '${c.handle.isNotEmpty ? '@${c.handle} · ' : ''}${c.followersCount} followers',
                    ),
                    trailing: c.isFollowing
                        ? Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppTheme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: bc, width: 2),
                            ),
                            child: const Icon(Icons.check, size: 16, color: AppTheme.ink),
                          )
                        : GestureDetector(
                            onTap: () => svc.follow(c.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: AppTheme.ink,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: bc, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                      color: AppTheme.accent,
                                      offset: const Offset(2, 2), blurRadius: 0),
                                ],
                              ),
                              child: const Text('FOLLOW',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontFamily: AppTheme.fontMono,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                          ),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => ChannelDetailScreen(channelId: c.id)));
                    },
                  );
                },
              ),
            ),
    );
  }
}
