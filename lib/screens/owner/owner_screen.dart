/// Owner Panel — hanya owner (role divalidasi SERVER, bukan di app).
/// Statistik, kelola user (disable/enable), broadcast, maintenance mode.
import 'package:flutter/material.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../widgets/common.dart';

class OwnerScreen extends StatefulWidget {
  const OwnerScreen({super.key});
  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> {
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _users = [];
  bool _maintenance = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final api = ApiClient.instance;
    try {
      _stats = (await api.ownerStats())['stats'] as Map<String, dynamic>;
    } catch (_) {}
    try {
      final r = await api.ownerUsers(limit: 50);
      _users = ((r['users'] as List<dynamic>?) ?? [])
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (_) {}
    try {
      _maintenance = await api.ownerMaintenanceEnabled();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleMaintenance() async {
    final next = !_maintenance;
    try {
      await ApiClient.instance.ownerSetMaintenance(next);
      setState(() => _maintenance = next);
      showSnack(context, 'Maintenance ${next ? 'AKTIF' : 'NONAKTIF'}');
    } catch (e) {
      showSnack(context, '$e', error: true);
    }
  }

  Future<void> _toggleDisable(Map<String, dynamic> u) async {
    final next = !(u['disabled'] == true);
    try {
      await ApiClient.instance.ownerSetUserDisabled(u['id'] as String, next);
      showSnack(context, next ? 'Akun dinonaktifkan' : 'Akun diaktifkan');
      _load();
    } catch (e) {
      showSnack(context, '$e', error: true);
    }
  }

  Future<void> _broadcast() async {
    final title = TextEditingController();
    final message = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Broadcast ke semua user'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(hintText: 'Judul')),
          const SizedBox(height: 8),
          TextField(controller: message,
              decoration: const InputDecoration(hintText: 'Isi pesan'),
              maxLines: 4),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiClient.instance.ownerBroadcast(title.text.trim(), message.text.trim());
        if (mounted) showSnack(context, 'Broadcast terkirim');
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Panel')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(children: [
                // stats
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 10, runSpacing: 10,
                    children: [
                      _StatCard(label: 'Total User', value: '${_stats?['totalUsers'] ?? 0}'),
                      _StatCard(label: 'Terverifikasi', value: '${_stats?['verifiedUsers'] ?? 0}'),
                      _StatCard(label: 'Aktif 24 jam', value: '${_stats?['active24h'] ?? 0}'),
                      _StatCard(label: 'Aktif 7 hari', value: '${_stats?['active7d'] ?? 0}'),
                      _StatCard(label: 'User baru 7 hari', value: '${_stats?['newUsers7d'] ?? 0}'),
                      _StatCard(label: 'Broadcast', value: '${_stats?['broadcasts'] ?? 0}'),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(_maintenance
                      ? Icons.engineering
                      : Icons.engineering_outlined,
                      color: _maintenance ? Colors.orange : null),
                  title: const Text('Mode maintenance'),
                  subtitle: const Text('Aplikasi dibekukan untuk user biasa'),
                  trailing: Switch(
                    value: _maintenance,
                    onChanged: (_) => _toggleMaintenance(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: const Text('Kirim broadcast'),
                  subtitle: const Text('Pengumuman ke semua pengguna'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _broadcast,
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text('PENGGUNA (${_users.length})',
                      style: TextStyle(color: Colors.grey.shade600,
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                ..._users.map((u) => ListTile(
                      leading: CircleAvatar(
                        child: Text(((u['name'] ?? '?') as String).isNotEmpty
                            ? (u['name'] as String)[0].toUpperCase()
                            : '?'),
                      ),
                      title: Text('${u['name'] ?? ''} (@${u['username'] ?? ''})'),
                      subtitle: Text(
                          '${u['email'] ?? ''} · ${u['role'] == 'owner' ? 'OWNER' : 'user'}'
                          '${u['disabled'] == true ? ' · NONAKTIF' : ''}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600)),
                      trailing: u['role'] == 'owner'
                          ? const Icon(Icons.star, color: Colors.orange)
                          : Switch(
                              value: u['disabled'] != true,
                              onChanged: (_) => _toggleDisable(u),
                            ),
                    )),
              ]),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: (MediaQuery.of(context).size.width - 52) / 2,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.brand.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.brand.withOpacity(0.15)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(
            fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.brand)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
      ]),
    );
  }
}
