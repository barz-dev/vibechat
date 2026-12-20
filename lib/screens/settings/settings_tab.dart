/// Tab Pengaturan: profil, backup, blokir, owner panel, logout.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../owner/owner_screen.dart';
import 'backup_screen.dart';
import 'blocked_users_screen.dart';
import 'edit_profile_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan',
          style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(children: [
        // profil
        InkWell(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(children: [
              VAvatar(base64: user?.avatar, name: user?.displayName, size: 62),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user?.displayName ?? '-',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('@${user?.username ?? ''}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                Text('ketuk untuk mengubah profil',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11.5)),
              ])),
            ]),
          ),
        ),
        const Divider(),
        _Tile(icon: Icons.backup_outlined, label: 'Backup & Restore',
            sub: 'Backup terenkripsi + Google Drive',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BackupScreen()))),
        _Tile(icon: Icons.block_outlined, label: 'Kontak diblokir',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BlockedUsersScreen()))),
        if (auth.isOwner)
          _Tile(icon: Icons.admin_panel_settings_outlined, label: 'Owner Panel',
              sub: 'Statistik, user, broadcast, maintenance',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OwnerScreen()))),
        _Tile(icon: Icons.info_outline, label: 'Tentang VibeChat',
            sub: 'v1.0.0 · com.barz.vibechat',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'VibeChat',
                applicationVersion: '1.0.0',
                children: const [
                  Text('Chat 1-1 & grup, call WebRTC, status 24 jam, channel, '
                      'backup terenkripsi, owner panel.'),
                ],
              );
            }),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Keluar', style: TextStyle(color: Colors.red)),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Keluar akun?'),
                content: const Text('Kamu perlu login lagi untuk masuk.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Keluar')),
                ],
              ),
            );
            if (ok == true) {
              await auth.logout();
            }
          },
        ),
        const SizedBox(height: 20),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, this.sub, required this.onTap});
  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.brand),
      title: Text(label),
      subtitle: sub != null
          ? Text(sub!, style: TextStyle(color: Colors.grey.shade600, fontSize: 12))
          : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
