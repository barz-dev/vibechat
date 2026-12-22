/// "Pilih kontak" ala WhatsApp: cari user (username/email/nama),
/// ketuk untuk membuka DM — atau pilih beberapa anggota untuk grup.
/// Cartoon: ada PANDUAN "tambah kontak" (tidak langsung kosong tanpa info),
/// hasil pencarian disusun rapi A-Z dengan header huruf.
/// Mode pickMode: kembalikan AppUser ke pemanggil (untuk panggilan baru).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/permission_service.dart';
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
  final _focus = FocusNode();
  List<AppUser> _users = [];
  final Set<String> _selected = {};
  bool _loading = false;
  bool _contactsGranted = false;
  bool get _groupMode => !widget.pickMode && _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _checkContacts();
  }

  Future<void> _checkContacts() async {
    try {
      final st = await PermissionService.instance.ensureContacts();
      if (mounted) setState(() => _contactsGranted = st);
    } catch (_) {}
  }

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.length < 2) return;
    setState(() => _loading = true);
    try {
      _users = await ChatService.instance.searchUsers(q);
      _users.sort((a, b) => a.displayName
          .toLowerCase()
          .compareTo(b.displayName.toLowerCase()));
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

  /// Kelompokkan hasil A-Z ala daftar kontak WhatsApp.
  Map<String, List<AppUser>> get _grouped {
    final out = <String, List<AppUser>>{};
    for (final u in _users) {
      final ch = u.displayName.isNotEmpty
          ? u.displayName[0].toUpperCase()
          : '#';
      final key = RegExp(r'[A-Z]').hasMatch(ch) ? ch : '#';
      (out[key] ??= []).add(u);
    }
    final keys = out.keys.toList()..sort();
    return {for (final k in keys) k: out[k]!};
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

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
            focusNode: _focus,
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
              ? const Center(child: NeuLoading(label: 'Mencari kontak...'))
              : _users.isEmpty
                  ? _buildGuidance(dark, fg, fgSec)
                  : _buildGroupedResults(dark, fg, fgSec),
        ),
        // === bar aksi bawah ala WA: chip pilihan grup ===
        if (_groupMode)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: NeuButton(
                label: 'BUAT GRUP (${_selected.length + 1} ANGGOTA)',
                icon: Icons.group_add_rounded,
                variant: NeuVariant.cta,
                height: 46,
                onPressed: _createGroup,
              ),
            ),
          ),
      ]),
    );
  }

  /// Panduan "tambah kontak" ala WA — tidak kosong tanpa penjelasan.
  Widget _buildGuidance(bool dark, Color fg, Color fgSec) {
    return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 24), children: [
      // entri cepat ala WA
      WAListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppTheme.cartoonSky,
          child: const Icon(Icons.person_add_alt_1_rounded,
              color: AppTheme.cartoonNavyText, size: 24),
        ),
        title: const Text('Kontak baru'),
        subtitle: const Text('Cari username / email, ketuk untuk mulai chat'),
        onTap: () => _focus.requestFocus(),
      ),
      WAListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppTheme.cartoonYellow,
          child: const Icon(Icons.group_add_rounded,
              color: AppTheme.cartoonNavyText, size: 24),
        ),
        title: const Text('Grup baru'),
        subtitle: const Text('Cari kontak (min. 2 huruf), long-press untuk memilih anggota'),
        onTap: () => _focus.requestFocus(),
      ),
      const SizedBox(height: 10),
      NeuCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CARA MENAMBAH KONTAK',
              style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: 12,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w800,
                  color: fgSec)),
          const SizedBox(height: 10),
          _step('1', 'Minta username atau email VibeChat temanmu.'),
          const SizedBox(height: 8),
          _step('2', 'Ketik di kolom pencarian di atas (min. 2 huruf).'),
          const SizedBox(height: 8),
          _step('3', 'Ketuk hasilnya — chat langsung terbuka, otomatis tersimpan.'),
          if (!_contactsGranted) ...[
            const SizedBox(height: 12),
            Text(
              'Izin kontak opsional: dipakai agar pencarian & daftar lebih cepat nanti.',
              style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: 12,
                  color: fgSec, height: 1.4),
            ),
            const SizedBox(height: 10),
            NeuButton(
              label: 'IZINKAN AKSES KONTAK',
              icon: Icons.contacts_rounded,
              height: 44,
              fontSize: 12.5,
              variant: NeuVariant.plain,
              onPressed: _checkContacts,
            ),
          ],
        ]),
      ),
      const SizedBox(height: 22),
      EmptyState(
        icon: Icons.person_search_outlined,
        title: 'Belum ada hasil',
        subtitle: 'Ketik minimal 2 huruf (username, nama, atau email) untuk menemukan pengguna',
        actionLabel: 'Tambah kontak',
        onAction: () => _focus.requestFocus(),
      ),
    ]);
  }

  Widget _step(String n, String text) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 22, height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.cartoonYellow,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.cartoonBorder, width: 1.2),
        ),
        child: Text(n,
            style: const TextStyle(
                fontFamily: AppTheme.fontBody,
                fontSize: 11, fontWeight: FontWeight.w800,
                color: AppTheme.cartoonNavyText)),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(text,
            style: TextStyle(
                fontFamily: AppTheme.fontBody, fontSize: 13, height: 1.45)),
      ),
    ]);
  }

  /// Hasil pencarian tersusun A-Z dengan header huruf (ala daftar kontak WA).
  Widget _buildGroupedResults(bool dark, Color fg, Color fgSec) {
    final grouped = _grouped;
    final rows = <Widget>[];
    grouped.forEach((letter, users) {
      rows.add(Container(
        width: double.infinity,
        color: dark ? AppTheme.waPanelDark : AppTheme.cartoonSky,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Text(letter,
            style: const TextStyle(
                fontFamily: AppTheme.fontBody,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.cartoonNavyText)),
      ));
      for (final u in users) {
        final selected = _selected.contains(u.id);
        rows.add(WAListTile(
          leading: Stack(children: [
            VAvatar(base64: u.avatar, name: u.displayName, size: 49),
            if (selected)
              Positioned(
                right: 0, bottom: 0,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppTheme.cartoonBlue,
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
                  fontFamily: AppTheme.fontBody,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: fg)),
          subtitle: Text('@${u.username}',
              style: TextStyle(
                  fontFamily: AppTheme.fontBody,
                  fontSize: 13.5,
                  color: fgSec)),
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
        ));
        rows.add(Divider(
            height: 1,
            indent: 72,
            color: dark ? AppTheme.waDividerDark : AppTheme.waDivider));
      }
    });
    return ListView(children: rows);
  }
}
