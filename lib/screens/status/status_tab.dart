/// Tab Status 24 jam ala WhatsApp — neobrutalism.
/// DEFENSIF: tidak pernah mengakses .items.first tanpa cek (penyebab
/// layar abu-abu saat ada entri status tanpa item).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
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

    if (svc.loading && svc.statuses.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Status')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const StatusPostScreen())),
          child: const Icon(Icons.camera_alt),
        ),
        body: const Center(child: NeuLoading()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Status'),
        actions: [
          IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh),
              onPressed: svc.refresh),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const StatusPostScreen())),
        child: const Icon(Icons.camera_alt),
      ),
      body: RefreshIndicator(
        color: AppTheme.ink,
        onRefresh: svc.refresh,
        child: svc.statuses.isEmpty
            ? ListView(children: const [
                SizedBox(height: 140),
                EmptyState(
                  icon: Icons.camera_alt_outlined,
                  title: 'Belum ada status',
                  subtitle: 'Bagikan momen hari ini — hilang otomatis dalam 24 jam',
                ),
              ])
            : ListView(children: [
                // ===== status saya =====
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Stack(children: [
                    VAvatar(
                      base64: mine.isNotEmpty ? mine.first.avatar : auth.user?.avatar,
                      name: auth.user?.displayName ?? 'Saya',
                      size: 54,
                    ),
                    if (mine.isEmpty)
                      Positioned(
                        right: -2, bottom: -2,
                        child: Container(
                          width: 22, height: 22,
                          decoration: BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Theme.of(context).brightness == Brightness.dark
                                    ? AppTheme.dBorder
                                    : AppTheme.ink, width: 2),
                          ),
                          child: const Icon(Icons.add, size: 13, color: AppTheme.ink),
                        ),
                      ),
                  ]),
                  title: const Text('Status saya'),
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
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: SectionLabel('Pembaruan terkini'),
                  ),
                // ===== status orang lain =====
                ...others.map((s) {
                  final first = s.items.isNotEmpty ? s.items.first : null;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: _StatusRing(avatar: s.avatar, name: s.name),
                    title: Text(s.name),
                    subtitle: Text(first == null
                        ? 'status'
                        : timeAgo(first.createdAt)),
                    onTap: first == null ? null : () => Navigator.push(context,
                        MaterialPageRoute(
                          builder: (_) => StatusViewerScreen(
                              statusUsers: others,
                              initialUser: others.indexOf(s),
                              initialItem: 0),
                        )),
                  );
                }),
                const SizedBox(height: 12),
              ]),
      ),
    );
  }
}

class _StatusRing extends StatelessWidget {
  const _StatusRing({required this.avatar, required this.name});
  final String avatar;
  final String name;

  @override
  Widget build(BuildContext context) {
    final bc = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.dBorder
        : AppTheme.ink;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.accent, width: 2.6),
        boxShadow: [
          BoxShadow(color: bc, offset: const Offset(1.5, 1.5), blurRadius: 0),
        ],
      ),
      child: VAvatar(base64: avatar, name: name, size: 46),
    );
  }
}
