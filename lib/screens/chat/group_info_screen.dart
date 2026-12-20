/// Info grup / info kontak: anggota, tambah/keluar anggota, ubah nama, call.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  const GroupInfoScreen({super.key, required this.chat});
  final Chat chat;

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  late Chat _chat;
  bool _loading = false;
  late String _me;

  @override
  void initState() {
    super.initState();
    _chat = widget.chat;
    _me = context.read<AuthService>().user!.id;
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.instance.chatsGet(_chat.id);
      if (mounted) {
        setState(() {
          _chat = Chat.fromJson((r['chat'] ?? {}) as Map<String, dynamic>);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _nameOf(String uid) {
    final m = (_chat.memberInfo[uid] ?? {}) as Map<String, dynamic>;
    return (m['name'] ?? m['username'] ?? 'Pengguna') as String;
  }

  Future<void> _addMembers() async {
    // pilih user baru
    final current = _chat.members.toSet();
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _UserPicker(exclude: current),
    );
    if (result != null && result.isNotEmpty) {
      try {
        await ChatService.instance.addMembers(_chat.id, result);
        if (mounted) showSnack(context, 'Anggota ditambahkan');
        _reload();
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  Future<void> _removeMember(String uid) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluarkan anggota?'),
        content: Text('${_nameOf(uid)} tidak akan bisa membaca grup lagi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluarkan')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ChatService.instance.removeMember(_chat.id, uid);
        if (mounted) showSnack(context, 'Anggota dikeluarkan');
        _reload();
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  Future<void> _leaveGroup() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar grup?'),
        content: const Text('Kamu akan berhenti menerima pesan dari grup ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ChatService.instance.leaveGroup(_chat.id, _me);
        if (!mounted) return;
        Navigator.of(context).popUntil((r) => r.isFirst);
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  Future<void> _rename() async {
    final ctrl = TextEditingController(text: _chat.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah nama grup'),
        content: TextField(controller: ctrl,
            decoration: const InputDecoration(hintText: 'Nama grup')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      try {
        await ApiClient.instance.chatsUpdate(_chat.id, name: name);
        if (mounted) showSnack(context, 'Nama grup diubah');
        _reload();
      } catch (e) {
        if (mounted) showSnack(context, '$e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _chat.createdBy == _me;
    final dmOtherId = !_chat.isGroup
        ? _chat.members.firstWhere((m) => m != _me, orElse: () => '')
        : '';

    return Scaffold(
      appBar: AppBar(title: Text(_chat.isGroup ? 'Info Grup' : 'Info Kontak')),
      body: _loading && _chat.members.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(children: [
              const SizedBox(height: 20),
              Center(
                child: VAvatar(
                    base64: _chat.isGroup ? _chat.avatar : ((_chat.memberInfo[dmOtherId] ?? {})['avatar'] ?? '') as String,
                    name: _chat.isGroup ? _chat.name : _nameOf(dmOtherId),
                    size: 96),
              ),
              const SizedBox(height: 12),
              Center(child: Text(
                  _chat.isGroup ? _chat.name : _nameOf(dmOtherId),
                  style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      fontWeight: FontWeight.bold))),
              if (!_chat.isGroup)
                Center(child: Text('@${(_chat.memberInfo[dmOtherId] ?? {})['username'] ?? ''}',
                    style: TextStyle(color: Colors.grey.shade600))),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ActionIcon(icon: Icons.chat, label: 'Pesan', onTap: () {
                    Navigator.pushReplacement(context, MaterialPageRoute(
                      builder: (_) => ChatScreen(chatId: _chat.id, chat: _chat)));
                  }),
                  _ActionIcon(icon: Icons.call, label: 'Panggilan', onTap: () {
                    showSnack(context, 'Panggilan grup segera hadir');
                  }),
                  if (isAdmin && _chat.isGroup)
                    _ActionIcon(icon: Icons.edit, label: 'Rename', onTap: _rename),
                ],
              ),
              const Divider(height: 32),
              if (_chat.isGroup) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('${_chat.members.length} Anggota',
                      style: TextStyle(
                          color: const Color(0xFF00A884),
                          fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                ..._chat.members.map((uid) {
                  final isMe = uid == _me;
                  return ListTile(
                    leading: VAvatar(
                        base64: ((_chat.memberInfo[uid] ?? {})['avatar'] ?? '') as String,
                        name: _nameOf(uid), size: 42),
                    title: Text(_nameOf(uid) + (isMe ? ' (kamu)' : ''),
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: uid == _chat.createdBy
                        ? const Text('Admin grup', style: TextStyle(fontSize: 12, color: Colors.orange))
                        : null,
                    trailing: (isAdmin && !isMe && uid != _chat.createdBy)
                        ? IconButton(
                            icon: const Icon(Icons.person_remove_outlined,
                                color: Colors.red),
                            onPressed: () => _removeMember(uid))
                        : null,
                  );
                }),
                if (isAdmin)
                  ListTile(
                    leading: const CircleAvatar(
                        child: Icon(Icons.person_add, size: 20)),
                    title: const Text('Tambah anggota'),
                    onTap: _addMembers,
                  ),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Keluar grup', style: TextStyle(color: Colors.red)),
                  onTap: _leaveGroup,
                ),
              ],
            ]),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        IconButton.filledTonal(
          style: IconButton.styleFrom(backgroundColor: AppTheme.brand.withOpacity(0.12)),
          icon: Icon(icon, color: AppTheme.brand),
          onPressed: onTap,
        ),
        Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
      ]),
    );
  }
}

/// Pilih beberapa user (exclude yang sudah jadi anggota).
class _UserPicker extends StatefulWidget {
  const _UserPicker({required this.exclude});
  final Set<String> exclude;

  @override
  State<_UserPicker> createState() => _UserPickerState();
}

class _UserPickerState extends State<_UserPicker> {
  final _q = TextEditingController();
  List<AppUser> _users = [];
  final Set<String> _selected = {};
  bool _loading = false;

  Future<void> _search() async {
    if (_q.text.trim().length < 2) return;
    setState(() => _loading = true);
    try {
      _users = await ChatService.instance.searchUsers(_q.text.trim());
      _users.removeWhere((u) => widget.exclude.contains(u.id));
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _q,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Cari username/email...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _search),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    children: _users.map((u) => CheckboxListTile(
                      value: _selected.contains(u.id),
                      onChanged: (v) => setState(() {
                        v == true
                            ? _selected.add(u.id)
                            : _selected.remove(u.id);
                      }),
                      secondary: VAvatar(base64: u.avatar, name: u.displayName),
                      title: Text(u.displayName),
                      subtitle: Text('@${u.username}'),
                    )).toList(),
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, _selected.toList()),
                child: Text('Tambahkan ${_selected.length} anggota'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
