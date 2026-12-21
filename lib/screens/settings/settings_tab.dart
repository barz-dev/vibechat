/// Pengaturan ala WhatsApp — full screen: kartu profil di atas (avatar besar,
/// nama, about) lalu daftar menu (Akun, Privasi, Chat, Notifikasi, Penyimpanan
/// & data, Bantuan, dll). Semua item terhubung ke layar fungsional.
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

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        // ===== kartu profil ala WA =====
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            child: Row(children: [
              VAvatar(base64: user?.avatar, name: user?.displayName, size: 64),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(user?.displayName ?? '-',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w500,
                        color: fg)),
                const SizedBox(height: 2),
                Text(user?.about == null || (user?.about ?? '').isEmpty
                        ? 'Tersedia'
                        : user!.about,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, color: fgSec)),
                if (auth.isBusiness) ...[
                  const SizedBox(height: 6),
                  const NeuBadge(label: 'AKUN BISNIS'),
                ],
              ])),
            ]),
          ),
        ),
        Divider(color: dark ? AppTheme.waDividerDark : AppTheme.waDivider),
        // ===== menu utama =====
        _Tile(
            icon: Icons.key_outlined,
            label: 'Akun',
            sub: 'Notifikasi keamanan, ganti nomor, hapus akun',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const PermissionsScreen()))),
        _Tile(
            icon: Icons.lock_outline,
            label: 'Privasi',
            sub: 'Kontak diblokir, centang biru, last seen',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BlockedUsersScreen()))),
        _Tile(
            icon: Icons.chat_bubble_outline,
            label: 'Chat',
            sub: 'Tema, wallpaper, riwayat chat',
            onTap: () => _comingSoon(context, 'Pengaturan Chat')),
        _Tile(
            icon: Icons.notifications_outlined,
            label: 'Notifikasi',
            sub: 'Nada pesan, grup, dan panggilan',
            onTap: () => _comingSoon(context, 'Notifikasi')),
        _Tile(
            icon: Icons.backup_outlined,
            label: 'Penyimpanan & data',
            sub: 'Backup terenkripsi + Google Drive',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BackupScreen()))),
        _Tile(
            icon: Icons.system_update_alt,
            label: 'Pembaruan aplikasi',
            sub: _version.isEmpty
                ? 'Scan otomatis rilis baru'
                : 'v$_version · scan otomatis rilis baru',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const UpdateScreen()))),
        _Tile(
            icon: auth.isBusiness ? Icons.storefront : Icons.store_outlined,
            label: auth.isBusiness ? 'Profil bisnisku' : 'Daftar akun bisnis',
            sub: auth.isBusiness
                ? 'Akun bisnis terverifikasi owner'
                : 'Ajukan usaha, tunggu verifikasi owner',
            onTap: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BusinessScreen()));
              if (context.mounted) {
                final r = await ApiClient.instance.businessMy();
                context.read<AuthService>().setBusiness(
                    (r['business'] ?? {}) as Map<String, dynamic>);
              }
            }),
        if (auth.isOwner)
          _Tile(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Owner Panel',
              sub: 'Statistik, user, bisnis, broadcast, maintenance',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OwnerScreen()))),
        _Tile(
            icon: Icons.help_outline,
            label: 'Bantuan & tentang',
            sub: _version.isEmpty
                ? 'Pusat bantuan, kontak kami'
                : 'v$_version · com.barz.vibechat',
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
        _Tile(
            icon: Icons.person_add_alt_outlined,
            label: 'Undang teman',
            sub: 'Ajak temanmu pakai VibeChat',
            onTap: () => _comingSoon(context, 'Undang teman')),
        Divider(color: dark ? AppTheme.waDividerDark : AppTheme.waDivider),
        _Tile(
            icon: Icons.logout,
            label: 'Keluar',
            danger: true,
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
                            backgroundColor: AppTheme.waRed),
                        child: const Text('Keluar')),
                  ],
                ),
              );
              if (ok == true) {
                await auth.logout();
              }
            }),
        const SizedBox(height: 12),
        Center(child: Text('from BARZ',
            style: TextStyle(fontSize: 11.5, color: fgSec))),
      ]),
    );
  }

  void _comingSoon(BuildContext context, String what) {
    showSnack(context, 'Menu "$what" lengkap menyusul di pembaruan berikutnya');
  }
}

/// Menu tile gaya WA: ikon lingkaran abu + label + sub.
class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap,
      this.sub, this.danger = false});
  final IconData icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 1),
      leading: Icon(icon,
          size: 24,
          color: danger ? AppTheme.waRed : (dark ? AppTheme.waGreen : AppTheme.waTeal)),
      title: Text(label,
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: danger ? AppTheme.waRed : fg)),
      subtitle: sub != null
          ? Text(sub!,
              style: TextStyle(fontSize: 13, color: fgSec))
          : null,
      onTap: onTap,
    );
  }
}
