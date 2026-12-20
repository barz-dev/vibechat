/// Mulai chat baru: cari user (username/email/nama), buka DM, atau buat grup.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key, this.searchOnly = false});
  final bool searchOnly;

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _q = TextEditingController();
  List<AppUser> _users = [];
  final Set<String> _selected = {};
  bool _loading = false;
  bool get _groupMode => _selected.isNotEmpty;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.length < 2) return;
    setState(() => _loading = true);
    try {
      _users = await ChatService.instance.searchUsers(q);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, 'Pencarian gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openDm(AppUser u) async {
    try {
      final chat = await ChatService.instance.openDm(u.id);
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chat.id, chat: chat),
      ));
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }

  Future<void> _createGroup() async {
    final me = context.read<AuthService>().user!;
    // dialog nama grup
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nama grup (${_selected.length + 1} anggota)'),
        content: TextField(controller: nameCtrl,
            decoration: const InputDecoration(hintText: 'Contoh: Sahabat Santai')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
              child: const Text('Buat')),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      final chat = await ChatService.instance.createGroup(
          name, [..._selected, me.id]);
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chat.id, chat: chat),
      ));
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal buat grup: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_groupMode ? '${_selected.length} dipilih' : 'Mulai chat'),
        actions: [
          if (_groupMode)
            TextButton(
              onPressed: _createGroup,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('BUAT GRUP'),
            ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _q,
            decoration: InputDecoration(
              hintText: 'Cari username, nama, atau email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _search),
            ),
            onSubmitted: (_) => _search(),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _users.isEmpty
                  ? EmptyState(
                      icon: Icons.person_search,
                      title: 'Cari pengguna',
                      subtitle: 'Ketik minimal 2 huruf lalu tekan cari',
                    )
                  : ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final u = _users[i];
                        final selected = _selected.contains(u.id);
                        return ListTile(
                          leading: Stack(children: [
                            VAvatar(base64: u.avatar, name: u.displayName, size: 48),
                            if (selected)
                              const Positioned(
                                right: 0, bottom: 0,
                                child: Icon(Icons.check_circle,
                                    color: Color(0xFF00A884), size: 20),
                              ),
                          ]),
                          title: Text(u.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('@${u.username}'),
                          onTap: () async {
                            if (widget.searchOnly) {
                              await _openDm(u);
                              return;
                            }
                            setState(() {
                              if (selected) {
                                _selected.remove(u.id);
                              } else {
                                _selected.add(u.id);
                              }
                            });
                          },
                          onLongPress: () => _openDm(u),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
