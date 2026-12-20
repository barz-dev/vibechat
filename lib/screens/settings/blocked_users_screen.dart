/// Daftar kontak diblokir (unblock).
import 'package:flutter/material.dart';

import '../../services/chat_service.dart';
import '../../widgets/common.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<Map<String, dynamic>> _blocks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _blocks = await ChatService.instance.blockedUsers();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _unblock(String uid) async {
    try {
      await ChatService.instance.unblock(uid);
      if (mounted) showSnack(context, 'Blokir dihapus');
      _load();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kontak Diblokir')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _blocks.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 120),
                  EmptyState(icon: Icons.block_outlined,
                      title: 'Tidak ada kontak diblokir'),
                ])
              : ListView.separated(
                  itemCount: _blocks.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final b = _blocks[i];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person_off)),
                      title: Text('User ${b['uid'] ?? ''}',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade800)),
                      trailing: TextButton(
                        onPressed: () => _unblock(b['uid'] as String),
                        child: const Text('Buka blokir'),
                      ),
                    );
                  },
                ),
    );
  }
}
