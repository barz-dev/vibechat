/// Buat channel baru.
import 'package:flutter/material.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../services/status_channel_service.dart';
import '../../widgets/common.dart';

class ChannelCreateScreen extends StatefulWidget {
  const ChannelCreateScreen({super.key});
  @override
  State<ChannelCreateScreen> createState() => _ChannelCreateScreenState();
}

class _ChannelCreateScreenState extends State<ChannelCreateScreen> {
  final _name = TextEditingController();
  final _handle = TextEditingController();
  final _desc = TextEditingController();
  bool _loading = false;
  bool? _handleOk;

  Future<void> _checkHandle() async {
    final h = _handle.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (h.length < 3) { setState(() => _handleOk = null); return; }
    // cek lewat list channel (handle unik divalidasi server saat create)
    try {
      final chans = await ApiClient.instance.channelList();
      final taken = chans.any((c) => (c['handle'] ?? '') == h);
      setState(() => _handleOk = !taken);
    } catch (_) {}
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showSnack(context, 'Nama channel wajib diisi', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ChannelService.instance.create(
          name, _handle.text.trim().toLowerCase(), _desc.text.trim());
      if (mounted) {
        showSnack(context, 'Channel "$name" dibuat');
        Navigator.pop(context);
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Channel')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.campaign, size: 64, color: AppTheme.brand),
          const SizedBox(height: 8),
          const Text(
            'Channel untuk pengumuman satu-arah. Followers bisa membaca & menyukai, '
            'hanya kamu (owner) yang bisa posting.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
                hintText: 'Nama channel', prefixIcon: Icon(Icons.campaign_outlined)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _handle,
            decoration: InputDecoration(
              hintText: '@handle (opsional, a-z 0-9 _)',
              prefixIcon: const Icon(Icons.alternate_email),
              suffixIcon: _handleOk == null
                  ? null
                  : Icon(_handleOk! ? Icons.check_circle : Icons.cancel,
                      color: _handleOk! ? Colors.green : Colors.red),
            ),
            onChanged: (_) => _checkHandle(),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            decoration: const InputDecoration(
                hintText: 'Deskripsi singkat (opsional)'),
            maxLines: 3,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _loading ? null : _create,
            child: _loading
                ? const SizedBox(height: 22, width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : const Text('Buat Channel'),
          ),
        ]),
      ),
    );
  }
}
