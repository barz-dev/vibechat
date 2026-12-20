/// Pembaruan Aplikasi — UI auto-update VibeChat.
/// - UpdateBanner: kartu kuning di atas tab Chats saat ada versi baru.
/// - UpdateScreen: halaman "Pembaruan Aplikasi" (cek manual, changelog, unduh, install).
/// - UpdateSheet: bottom sheet unduh dengan progress bar.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/update_service.dart';
import '../../widgets/common.dart';

/// Banner "update tersedia" untuk HomeShell.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final upd = context.watch<UpdateService>();
    if (upd.available == null || upd.dismissed) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: NeuCard(
        color: AppTheme.accent,
        shadowOff: 3,
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                color: AppTheme.ink,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: bc, width: 2),
              ),
              child: const Icon(Icons.system_update_alt, size: 18, color: AppTheme.accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('UPDATE ${upd.available!.tag.toUpperCase()} TERSEDIA!',
                    style: const TextStyle(
                        fontFamily: AppTheme.fontMono,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink)),
                Text('Versi baru lebih cepat & lebih stabil',
                    style: TextStyle(
                        fontFamily: AppTheme.fontBody,
                        fontSize: 12,
                        color: AppTheme.ink.withOpacity(0.7))),
              ]),
            ),
            GestureDetector(
              onTap: upd.dismissBanner,
              child: Icon(Icons.close, size: 20, color: AppTheme.ink.withOpacity(0.6)),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: NeuButton(
                label: 'PERBARUI SEKARANG',
                variant: NeuVariant.dark,
                height: 42,
                fontSize: 12.5,
                expand: false,
                onPressed: () => showUpdateSheet(context),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Bottom sheet: catatan rilis + tombol unduh + progress.
Future<void> showUpdateSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _UpdateSheet(),
  );
}

class _UpdateSheet extends StatelessWidget {
  const _UpdateSheet();
  @override
  Widget build(BuildContext context) {
    final upd = context.watch<UpdateService>();
    final info = upd.available;
    if (info == null) return const SizedBox(height: 120);
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.dBorder
                  : AppTheme.ink, width: 2),
          boxShadow: [
            BoxShadow(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.black
                    : AppTheme.ink,
                offset: const Offset(5, 5), blurRadius: 0),
          ],
        ),
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const IconBox(icon: Icons.rocket_launch, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('VibeChat ${info.tag}',
                      style: Theme.of(context).textTheme.titleLarge),
                  Text(_size(info.sizeBytes),
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            if (info.notes.trim().isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Text(info.notes.trim(),
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
            const SizedBox(height: 16),
            if (upd.phase == UpdatePhase.downloading) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(children: [
                  Container(height: 22, color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.dBg : AppTheme.creamSoft),
                  FractionallySizedBox(
                    widthFactor: upd.progress.clamp(0.02, 1.0),
                    child: Container(height: 22, color: AppTheme.accent),
                  ),
                  Positioned.fill(
                    child: Center(
                      child: Text('${(upd.progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              fontFamily: AppTheme.fontMono,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 6),
              Text('Mengunduh APK… jangan tutup aplikasi',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
            ],
            if (upd.error != null) ...[
              Text(upd.error!,
                  style: const TextStyle(
                      color: AppTheme.danger,
                      fontFamily: AppTheme.fontMono, fontSize: 12.5)),
              const SizedBox(height: 12),
            ],
            if (upd.phase == UpdatePhase.readyToInstall)
              NeuButton(
                label: 'INSTALL SEKARANG',
                icon: Icons.install_mobile,
                variant: NeuVariant.success,
                onPressed: () async {
                  await upd.install();
                },
              )
            else if (upd.phase != UpdatePhase.downloading)
              NeuButton(
                label: upd.phase == UpdatePhase.checking
                    ? 'MENGECEK…'
                    : 'UNDUH APK (${_size(info.sizeBytes)})',
                icon: Icons.download,
                onPressed: upd.phase == UpdatePhase.checking
                    ? null
                    : () async {
                        await upd.download();
                      },
              ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Center(
                child: Text('nanti saja',
                    style: TextStyle(
                        fontFamily: AppTheme.fontMono, fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

String _size(int b) {
  if (b <= 0) return 'APK';
  if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
  return '${(b / 1024 / 1024).toStringAsFixed(1)} MB';
}

/// Halaman "Pembaruan Aplikasi" (dari Pengaturan).
class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final upd = context.watch<UpdateService>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final isNew = upd.available != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Pembaruan aplikasi')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        NeuCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: dark ? AppTheme.dBorder : AppTheme.ink, width: 2),
                ),
                child: const Icon(Icons.chat_bubble, size: 28, color: AppTheme.ink),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('VibeChat', style: Theme.of(context).textTheme.titleLarge),
                Text('v${upd.currentVersion}',
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _Stat(
                label: 'TERPASANG',
                value: 'v${upd.currentVersion}',
                color: isNew ? AppTheme.dangerSoft : AppTheme.success,
              ),
              const SizedBox(width: 10),
              _Stat(
                label: 'TERBARU',
                value: isNew ? upd.available!.tag : 'v${upd.currentVersion}',
                color: isNew ? AppTheme.success : fg.withOpacity(0.7),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Icon(isNew ? Icons.system_update_alt : Icons.verified,
                  size: 18,
                  color: isNew ? AppTheme.success : AppTheme.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isNew
                      ? 'Versi baru ${upd.available!.tag} tersedia!'
                      : 'Kamu memakai versi terbaru',
                  style: TextStyle(
                      fontFamily: AppTheme.fontMono, fontSize: 13,
                      fontWeight: FontWeight.w600, color: fg),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            if (isNew)
              NeuButton(
                label: 'LIHAT & PERBARUI',
                icon: Icons.rocket_launch,
                onPressed: () => showUpdateSheet(context),
              ),
            if (!isNew)
              NeuButton(
                label: upd.phase == UpdatePhase.checking
                    ? 'MENGECEK…'
                    : 'CEK UPDATE SEKARANG',
                icon: Icons.refresh,
                variant: NeuVariant.plain,
                onPressed: upd.phase == UpdatePhase.checking
                    ? null
                    : () => upd.check(manual: true, notify: true),
              ),
            if (upd.error != null) ...[
              const SizedBox(height: 10),
              Text(upd.error!,
                  style: const TextStyle(
                      color: AppTheme.danger,
                      fontFamily: AppTheme.fontMono, fontSize: 12.5)),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        SectionLabel('cara kerja pembaruan'),
        NeuCard(
          color: dark ? AppTheme.dSurface : AppTheme.noteYellow,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
            _HowTo(
                icon: Icons.radar,
                text: 'VibeChat otomatis memindai rilis baru setiap 6 jam dan saat aplikasi dibuka.'),
            SizedBox(height: 10),
            _HowTo(
                icon: Icons.notifications_active,
                text: 'Ketika ada versi baru, kamu dapat notifikasi + banner di halaman Chats.'),
            SizedBox(height: 10),
            _HowTo(
                icon: Icons.download,
                text: 'Unduh APK langsung dari GitHub Releases, lalu install satu ketukan.'),
          ]),
        ),
        const SizedBox(height: 8),
        const Text('Sumber rilis: github.com/barz-dev/vibechat',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: AppTheme.fontMono, fontSize: 11.5)),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark ? AppTheme.dBg : AppTheme.creamSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: dark ? AppTheme.dBorder : AppTheme.ink, width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 9.5,
                  letterSpacing: 1,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 15,
                  fontWeight: FontWeight.w700, color: color)),
        ]),
      ),
    );
  }
}

class _HowTo extends StatelessWidget {
  const _HowTo({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.dCream : AppTheme.ink;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: AppTheme.ink),
      const SizedBox(width: 10),
      Expanded(
          child: Text(text,
              style: TextStyle(
                  fontFamily: AppTheme.fontBody, fontSize: 12.8,
                  color: fg.withOpacity(0.85), height: 1.45))),
    ]);
  }
}
