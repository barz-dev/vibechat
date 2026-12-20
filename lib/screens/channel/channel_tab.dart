/// Tab Channels — channel publik: follow, posting, like.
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Channels', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: svc.refresh),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0A7CFF),
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ChannelCreateScreen())),
        child: const Icon(Icons.add),
      ),
      body: svc.loading && svc.channels.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : svc.channels.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.campaign_outlined,
                    title: 'Belum ada channel',
                    subtitle: 'Buat channel untuk mengumumkan sesuatu ke followers',
                  ),
                ])
              : RefreshIndicator(
                  onRefresh: svc.refresh,
                  child: ListView.separated(
                    itemCount: svc.channels.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                    itemBuilder: (context, i) {
                      final c = svc.channels[i];
                      return ListTile(
                        leading: VAvatar(base64: c.avatar, name: c.name, size: 52),
                        title: Row(children: [
                          Flexible(child: Text(c.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600))),
                          if (c.isOwner) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                  color: AppTheme.brand.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Text('MILIKKU',
                                  style: TextStyle(fontSize: 9.5,
                                      color: AppTheme.brand, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ]),
                        subtitle: Text(
                          '${c.handle.isNotEmpty ? '@${c.handle} · ' : ''}${c.followersCount} followers',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5),
                        ),
                        trailing: c.isFollowing
                            ? const Icon(Icons.check_circle, color: Color(0xFF00A884), size: 22)
                            : OutlinedButton(
                                onPressed: () => svc.follow(c.id),
                                child: const Text('Follow',
                                    style: TextStyle(fontSize: 12.5)),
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
