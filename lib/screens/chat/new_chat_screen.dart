/// "Pilih kontak" ala WhatsApp: cari user (username/email/nama),
/// ketuk untuk membuka DM — atau pilih beberapa anggota untuk grup.
/// Mode pickMode: kembalikan AppUser ke pemanggil (untuk panggilan baru).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({
    super.key,
    this.searchOnly = false,
    this.pickMode = false,
    this.onPick,
  });
  final bool searchOnly;
  final bool pickMode;
  final ValueChanged<AppUser>? onPick;

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _q = TextEditingController();
  List<AppUser> _users = [];
  final Set<String> _selected = {};
  bool _loading = false;
  bool get _groupMode => !widget.pickMode && _selected.isNotEmpty;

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
    if (widget.pickMode) {
      Navigator.pop(context, u);
      return;
    }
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
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nama grup (${_selected.length + 1} anggota)'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(hintText: 'Contoh: Sahabat Santai'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    return Scaffold(
      appBar: AppBar(
        title: Text(_groupMode
            ? '${_selected.length} dipilih'
            : widget.pickMode
                ? 'Pilih kontak'
                : 'Pilih kontak'),
        actions: [
          if (_groupMode)
            TextButton(
              onPressed: _createGroup,
              child: const Text('Buat grup'),
            ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: TextField(
            controller: _q,
            onChanged: (v) {
              if (v.trim().length >= 2) _search();
            },
            decoration: InputDecoration(
              hintText: 'Cari username, nama, atau email...',
              prefixIcon: const Icon(Icons.search, size: 22),
              suffixIcon: _q.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        _q.clear();
                        setState(() => _users = []);
                      })
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              isDense: true,
            ),
            onSubmitted: (_) => _search(),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: NeuLoading())
              : _users.isEmpty
                  ? Column(children: [
                      // entri cepat ala WA
                      WAListTile(
                        leading: const CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.waGreen,
                          child: Icon(Icons.group_add_rounded,
                              color: Colors.white, size: 24),
                        ),
                        title: const Text('Grup baru'),
                        subtitle: const Text('Buat grup dengan beberapa kontak'),
                        onTap: _groupMode
                            ? null
                            : () => showSnack(context,
                                'Cari kontak (min. 2 huruf) lalu ketuk untuk memilih anggota'),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 90),
                        child: EmptyState(
                          icon: Icons.person_search_outlined,
                          title: 'Cari pengguna',
                          subtitle: 'Ketik minimal 2 huruf (username, nama, atau email)',
                        ),
                      ),
                    ])
                  : ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 72,
                          color: dark ? AppTheme.waDividerDark : AppTheme.waDivider),
                      itemBuilder: (context, i) {
                        final u = _users[i];
                        final selected = _selected.contains(u.id);
                        return WAListTile(
                          leading: Stack(children: [
                            VAvatar(base64: u.avatar, name: u.displayName, size: 49),
                            if (selected)
                              Positioned(
                                right: 0, bottom: 0,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: AppTheme.waTeal,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: dark ? AppTheme.dBg : Colors.white,
                                        width: 2),
                                  ),
                                  child: const Icon(Icons.check,
                                      size: 12, color: Colors.white),
                                ),
                              ),
                          ]),
                          title: Text(u.displayName,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: fg)),
                          subtitle: Text('@${u.username}',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  color: dark
                                      ? AppTheme.waTextSecDark
                                      : AppTheme.waTextSecLight)),
                          onTap: () async {
                            // ala WA: ketuk kontak = langsung buka chat
                            await _openDm(u);
                          },
                          onLongPress: () {
                            // long-press = pilih anggota untuk grup baru
                            if (widget.pickMode || widget.searchOnly) return;
                            setState(() {
                              if (selected) {
                                _selected.remove(u.id);
                              } else {
                                _selected.add(u.id);
                              }
                            });
                          },
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
