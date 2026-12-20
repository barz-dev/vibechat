/// Tab Pengaturan — profil, backup, blokir, update, owner panel, logout.
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../owner/owner_screen.dart';
import 'backup_screen.dart';
import 'blocked_users_screen.dart';
import 'business_screen.dart';
import 'edit_profile_screen.dart';
import 'permissions_screen.dart';
import 'update_screen.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});
  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform()
        .then((p) { if (mounted) setState(() => _version = p.version); })
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
        // ===== profil =====
        NeuCard(
          padding: const EdgeInsets.all(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            child: Row(children: [
              VAvatar(base64: user?.avatar, name: user?.displayName, size: 60),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(user?.displayName ?? '-',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700,
                        fontFamily: AppTheme.fontBody)),
                Text('@${user?.username ?? ''}',
                    style: TextStyle(
                        fontFamily: AppTheme.fontMono, fontSize: 12.5,
                        color: fg.withOpacity(0.6))),
                if (auth.isBusiness) ...[
                  const SizedBox(height: 4),
                  NeuBadge(label: 'AKUN BISNIS', bg: AppTheme.success),
                ],
                const SizedBox(height: 3),
                Text('ketuk untuk mengubah profil',
                    style: TextStyle(
                        fontFamily: AppTheme.fontBody, fontSize: 11.5,
                        color: fg.withOpacity(0.4))),
              ])),
              Icon(Icons.chevron_right, color: fg.withOpacity(0.5)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        SectionLabel('Akun & data'),
        NeuCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(children: [
            _Tile(icon: Icons.backup_outlined, label: 'Backup & Restore',
                sub: 'Backup terenkripsi + Google Drive',
                iconBg: AppTheme.accent,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const BackupScreen()))),
            Divider(color: fg.withOpacity(0.12)),
            _Tile(icon: Icons.system_update_alt, label: 'Pembaruan aplikasi',
                sub: _version.isEmpty
                    ? 'Scan otomatis rilis baru'
                    : 'v$_version · scan otomatis rilis baru',
                iconBg: AppTheme.purple,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const UpdateScreen()))),
            Divider(color: fg.withOpacity(0.12)),
            _Tile(icon: Icons.block_outlined, label: 'Kontak diblokir',
                iconBg: AppTheme.dangerSoft,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const BlockedUsersScreen()))),
          ]),
        ),
        if (auth.isOwner) ...[
          const SizedBox(height: 16),
          SectionLabel('Owner'),
          NeuCard(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: _Tile(icon: Icons.admin_panel_settings_outlined, label: 'Owner Panel',
                sub: 'Statistik, user, bisnis, broadcast, maintenance',
                iconBg: AppTheme.dangerSoft,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const OwnerScreen()))),
          ),
        ],
        const SizedBox(height: 16),
        SectionLabel('Bisnis & izin'),
        NeuCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(children: [
            _Tile(
                icon: auth.isBusiness ? Icons.storefront : Icons.store_outlined,
                label: auth.isBusiness ? 'Profil bisnisku' : 'Daftar akun bisnis',
                sub: auth.isBusiness
                    ? 'Akun bisnis terverifikasi'
                    : 'Ajukan usaha, tunggu verifikasi owner',
                iconBg: AppTheme.success,
                onTap: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const BusinessScreen()));
                  if (context.mounted) {
                    // segarkan status bisnis di UI
                    final r = await ApiClient.instance.businessMy();
                    context.read<AuthService>().setBusiness(
                        (r['business'] ?? {}) as Map<String, dynamic>);
                  }
                }),
            Divider(color: fg.withOpacity(0.12)),
            _Tile(icon: Icons.verified_user_outlined, label: 'Izin aplikasi',
                sub: 'Notifikasi, kamera, mikrofon, galeri, lokasi',
                iconBg: AppTheme.purple,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PermissionsScreen()))),
          ]),
        ),
        const SizedBox(height: 16),
        SectionLabel('Lainnya'),
        NeuCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(children: [
            _Tile(icon: Icons.info_outline, label: 'Tentang VibeChat',
                sub: _version.isEmpty ? 'com.barz.vibechat' : 'v$_version · com.barz.vibechat',
                iconBg: AppTheme.accent,
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'VibeChat',
                    applicationVersion: _version,
                    children: const [
                      Text('Chat 1-1 & grup, call WebRTC, status 24 jam, '
                          'channel, backup terenkripsi, owner panel.'),
                    ],
                  );
                }),
            Divider(color: fg.withOpacity(0.12)),
            _Tile(icon: Icons.logout, label: 'Keluar', danger: true,
                iconBg: AppTheme.dangerSoft,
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
                            style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.danger),
                            child: const Text('Keluar')),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await auth.logout();
                  }
                }),
          ]),
        ),
        const SizedBox(height: 12),
        Center(child: NeuBadge(label: 'MADE BY BARZ', bg: AppTheme.accent)),
      ]),
    );
  }
}

/// Menu tile neobrutalism: ikon dalam kotak berwarna + label + sub.
class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap,
      this.sub, this.iconBg, this.danger = false});
  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;
  final Color? iconBg;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      leading: IconBox(icon: icon, bg: iconBg, size: 42),
      title: Text(label,
          style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              fontFamily: AppTheme.fontBody,
              color: danger ? AppTheme.dangerSoft : fg)),
      subtitle: sub != null
          ? Text(sub!,
              style: TextStyle(
                  fontFamily: AppTheme.fontBody, fontSize: 12,
                  color: fg.withOpacity(0.5)))
          : null,
      trailing: Icon(Icons.chevron_right, size: 20, color: fg.withOpacity(0.4)),
      onTap: onTap,
    );
  }
}
