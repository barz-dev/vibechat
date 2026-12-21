/// Backup & Restore — backup terenkripsi (AES-CBC) + status Google Drive.
/// Auto-backup harian/mingguan opsional.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../services/backup_service.dart';
import '../../widgets/common.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _pass = TextEditingController();
  bool _auto = false;
  String _freq = 'mingguan';
  int? _last;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final svc = BackupService.instance;
    _auto = await svc.autoEnabled();
    _freq = await svc.frequency();
    _last = await svc.lastBackupAt();
    final pass = await svc.passphrase();
    if (pass != null) _pass.text = pass;
    if (mounted) setState(() {});
  }

  Future<void> _backupNow() async {
    if (_pass.text.length < 8) {
      showSnack(context, 'Passphrase minimal 8 karakter', error: true);
      return;
    }
    setState(() => _working = true);
    try {
      await BackupService.instance.setPassphrase(_pass.text);
      final f = await BackupService.instance.createEncryptedBackup(_pass.text);
      if (!mounted) return;
      showSnack(context, 'Backup tersimpan: ${f.path.split('/').last}');
      _loadPrefs();
    } catch (e) {
      if (mounted) showSnack(context, 'Backup gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restore() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom, allowedExtensions: ['vcbak', 'txt'],
      );
      if (res == null || res.files.isEmpty) return;
      final f = File(res.files.first.path!);
      final info = await BackupService.instance.restoreInfo(f, _pass.text);
      if (!mounted) return;
      showDialog(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Backup valid'),
        content: Text('Isi backup (terenkripsi berhasil dibuka):\n\n$info'),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Restore gagal (passphrase salah?): $e', error: true);
    }
  }

  Future<void> _driveNote() async {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Google Drive Backup'),
      content: const Text(
        'Backup lokal sudah TERENKRIPSI (AES). Upload otomatis ke Google Drive '
        'membutuhkan langkah manual sekali: buat OAuth client ID di Google Cloud '
        'Console (panduan lengkap ada di laporan setelah build — bagian TODO manual). '
        'Setelah itu fitur Drive akan aktif otomatis.',
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Mengerti')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: _working
          ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Membuat backup terenkripsi...'),
            ]))
          : ListView(children: [
              // status
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF00A884).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF00A884).withOpacity(0.25)),
                ),
                child: Row(children: [
                  const Icon(Icons.cloud_done_outlined, color: Color(0xFF00A884), size: 34),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Backup terakhir',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(_last == null
                        ? 'Belum pernah backup'
                        : '${_lastFmt()} · terenkripsi AES',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5)),
                  ])),
                ]),
              ),
              // passphrase
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _pass,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Passphrase enkripsi (min 8 karakter)',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FilledButton.icon(
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('Backup Sekarang'),
                    onPressed: _backupNow,
                  ),
                )),
                Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore'),
                    onPressed: _restore,
                  ),
                )),
              ]),
              // auto backup
              const Divider(height: 32),
              SwitchListTile(
                title: const Text('Auto-backup'),
                subtitle: const Text('Otomatis sesuai jadwal saat aplikasi dibuka'),
                value: _auto,
                onChanged: (v) async {
                  await BackupService.instance.setAuto(v, _freq);
                  setState(() => _auto = v);
                },
              ),
              if (_auto)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'harian', label: Text('Harian')),
                      ButtonSegment(value: 'mingguan', label: Text('Mingguan')),
                    ],
                    selected: {_freq},
                    onSelectionChanged: (s) async {
                      await BackupService.instance.setAuto(_auto, s.first);
                      setState(() => _freq = s.first);
                    },
                  ),
                ),
              const Divider(height: 32),
              ListTile(
                leading: Icon(
                    BackupService.instance.driveConfigured
                        ? Icons.cloud_upload_outlined
                        : Icons.cloud_off_outlined,
                    color: BackupService.instance.driveConfigured
                        ? const Color(0xFF00A884) : Colors.grey),
                title: const Text('Google Drive'),
                subtitle: const Text(
                    'Upload backup terenkripsi ke Drive (butuh OAuth client — ketuk untuk info)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _driveNote,
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Catatan keamanan: file backup dienkripsi dengan passphrase-mu '
                  '(AES-CBC 256). Tanpa passphrase, isi backup tidak bisa dibaca '
                  'oleh siapa pun — termasuk kami.',
                  style: TextStyle(color: Colors.grey, fontSize: 12.5),
                ),
              ),
            ]),
    );
  }

  String _lastFmt() {
    final d = DateTime.fromMillisecondsSinceEpoch(_last!);
    return '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
