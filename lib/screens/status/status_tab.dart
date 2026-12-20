/// Tab Status 24 jam ala WhatsApp: ring "mari status", daftar kontak yang punya status.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';
import 'status_post_screen.dart';
import 'status_viewer_screen.dart';

class StatusTab extends StatelessWidget {
  const StatusTab({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<StatusService>();
    final auth = context.watch<AuthService>();
    final mine = svc.statuses.where((s) => s.isMine).toList();
    final others = svc.statuses.where((s) => !s.isMine).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Status', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: svc.refresh),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const StatusPostScreen())),
        child: const Icon(Icons.camera_alt),
      ),
      body: svc.loading && svc.statuses.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : svc.statuses.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.camera_alt_outlined,
                    title: 'Belum ada status',
                    subtitle: 'Bagikan momen hari ini — hilang otomatis dalam 24 jam',
                  ),
                ])
              : ListView(children: [
                  // status saya
                  ListTile(
                    leading: Stack(children: [
                      VAvatar(
                        base64: mine.isNotEmpty ? mine.first.avatar : auth.user?.avatar,
                        name: auth.user?.displayName ?? 'Saya',
                        size: 52,
                      ),
                      if (mine.isEmpty)
                        Positioned(
                          right: 0, bottom: 0,
                          child: CircleAvatar(
                            radius: 10,
                            backgroundColor: const Color(0xFF00A884),
                            child: const Icon(Icons.add, size: 14, color: Colors.white),
                          ),
                        ),
                    ]),
                    title: const Text('Status saya',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(mine.isEmpty
                        ? 'Ketuk untuk menambah status'
                        : '${mine.fold<int>(0, (a, s) => a + s.items.length)} status aktif'),
                    onTap: () {
                      if (mine.isNotEmpty) {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => StatusViewerScreen(
                              statusUsers: mine, initialUser: 0, initialItem: 0)));
                      } else {
                        Navigator.push(context, MaterialPageRoute(
                            builder: (_) => const StatusPostScreen()));
                      }
                    },
                  ),
                  if (others.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: Text('Pembaruan terkini',
                          style: TextStyle(color: Colors.grey.shade600,
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ...others.map((s) => ListTile(
                        leading: _StatusRing(avatar: s.avatar, name: s.name),
                        title: Text(s.name,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(timeAgo(s.items.first.createdAt)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => StatusViewerScreen(
                              statusUsers: others,
                              initialUser: others.indexOf(s),
                              initialItem: 0),
                        )),
                      )),
                ]),
    );
  }
}

class _StatusRing extends StatelessWidget {
  const _StatusRing({required this.avatar, required this.name});
  final String avatar;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF00A884), width: 2.4),
      ),
      child: VAvatar(base64: avatar, name: name, size: 46),
    );
  }
}
