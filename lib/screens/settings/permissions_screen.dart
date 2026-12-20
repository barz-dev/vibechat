/// Pusat Izin — mirip WhatsApp: status semua izin, minta ulang, buka settings.
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme.dart';
import '../../services/permission_service.dart';
import '../../widgets/common.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});
  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  Map<Permission, PermissionStatus> _status = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await PermissionService.instance.statuses();
    if (mounted) setState(() => _status = s);
  }

  Future<void> _request(Permission p) async {
    await p.request();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    const items = [
      (Permission.notification, 'Notifikasi', 'Pesan, panggilan masuk, dan update', Icons.notifications_active_outlined, AppTheme.accent),
      (Permission.camera, 'Kamera', 'Foto, video, dan panggilan video', Icons.photo_camera_outlined, AppTheme.purple),
      (Permission.microphone, 'Mikrofon', 'Voice note dan panggilan suara', Icons.mic_none_outlined, AppTheme.success),
      (Permission.photos, 'Foto & Video', 'Kirim media dari galeri', Icons.image_outlined, AppTheme.dangerSoft),
      (Permission.locationWhenInUse, 'Lokasi', 'Kirim titik lokasi di chat', Icons.location_on_outlined, AppTheme.brand),
      (Permission.contacts, 'Kontak', 'Cari teman dari kontak HP', Icons.contacts_outlined, AppTheme.noteYellow),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Izin aplikasi')),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
        NeuCard(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const IconBox(icon: Icons.verified_user_outlined, bg: AppTheme.accent, size: 44),
            const SizedBox(width: 12),
            Expanded(child: Text(
                'VibeChat hanya meminta izin saat fiturnya kamu pakai — sama seperti WhatsApp. Notifikasi diminta saat app pertama dibuka.',
                style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12.5, color: fg.withOpacity(0.7)))),
          ]),
        ),
        const SizedBox(height: 16),
        NeuCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(color: fg.withOpacity(0.12)),
              _buildTile(items[i], fg, dark),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        NeuButton(
          label: 'BUKA PENGATURAN SISTEM',
          icon: Icons.settings,
          variant: NeuVariant.plain,
          onPressed: () => PermissionService.instance.goToSystemSettings(),
        ),
      ]),
    );
  }

  Widget _buildTile(
      (Permission, String, String, IconData, Color) item, Color fg, bool dark) {
    final (p, title, sub, icon, bg) = item;
    final st = _status[p];
    final granted = st == PermissionStatus.granted || st == PermissionStatus.limited;
    final permanent = st == PermissionStatus.permanentlyDenied;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      leading: IconBox(icon: icon, bg: bg, size: 42),
      title: Text(title,
          style: TextStyle(
              fontSize: 15.5, fontWeight: FontWeight.w600,
              fontFamily: AppTheme.fontBody, color: fg)),
      subtitle: Text(sub,
          style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12,
              color: fg.withOpacity(0.5))),
      trailing: granted
          ? Chip(
              label: const Text('AKTIF',
                  style: TextStyle(fontFamily: AppTheme.fontMono,
                      fontSize: 10.5, fontWeight: FontWeight.w700)),
              backgroundColor: AppTheme.success.withOpacity(0.16),
              side: BorderSide(color: AppTheme.success, width: 1.5),
              visualDensity: VisualDensity.compact,
            )
          : TextButton(
              onPressed: permanent
                  ? () => PermissionService.instance.goToSystemSettings()
                  : () => _request(p),
              child: Text(permanent ? 'BUKA SETELAN' : 'IZINKAN',
                  style: const TextStyle(fontFamily: AppTheme.fontMono,
                      fontSize: 11.5, fontWeight: FontWeight.w700))),
    );
  }
}
