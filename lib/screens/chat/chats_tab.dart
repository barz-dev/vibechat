/// Tab Chats — daftar percakapan klona WhatsApp:
/// bar pencarian pill, filter chips (Semua/Belum dibaca/Favorit/Grup),
/// baris chat (avatar, preview, waktu, centang, badge hijau), pull-refresh.
/// AppBar disediakan HomeShell (judul VibeChat + ikon) seperti WA.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme.dart';
import '../../core/api_client.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  static Route chatRoute(Chat chat) => MaterialPageRoute(
      builder: (_) => ChatScreen(chatId: chat.id, chat: chat));

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

enum _Filter { all, unread, fav, group }

class _ChatsTabState extends State<ChatsTab> {
  _Filter _filter = _Filter.all;
  bool _searchMode = false;
  final _searchCtrl = TextEditingController();
  Set<String> _favs = {};

  @override
  void initState() {
    super.initState();
    _loadFavs();
  }

  Future<void> _loadFavs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString('vibechat_fav_chats');
      if (raw != null && mounted) {
        setState(() => _favs = Set<String>.from(
            (jsonDecode(raw) as List<dynamic>).map((e) => e as String)));
      }
    } catch (_) {}
  }

  Future<void> _toggleFav(String chatId) async {
    setState(() {
      if (_favs.contains(chatId)) {
        _favs.remove(chatId);
      } else {
        _favs.add(chatId);
      }
    });
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('vibechat_fav_chats', jsonEncode(_favs.toList()));
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    final me = context.watch<AuthService>().user!.id;
    final dark = Theme.of(context).brightness == Brightness.dark;

    List<Chat> chats = svc.chats;
    // filter search lokal
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      chats = chats.where((c) {
        final name = c.isGroup
            ? c.name
            : ((c.memberInfo[c.members.firstWhere((m) => m != me, orElse: () => '')]
                        ?['name'] as String?) ??
                    '');
        return name.toLowerCase().contains(q);
      }).toList();
    }
    switch (_filter) {
      case _Filter.unread:
        chats = chats.where((c) => c.unread > 0).toList();
        break;
      case _Filter.fav:
        chats = chats.where((c) => _favs.contains(c.id)).toList();
        break;
      case _Filter.group:
        chats = chats.where((c) => c.isGroup).toList();
        break;
      case _Filter.all:
        break;
    }

    return GestureDetector(
      onTap: () {
        if (_searchMode && _searchCtrl.text.isEmpty) {
          setState(() => _searchMode = false);
        }
      },
      child: Column(children: [
        // ===== bar pencarian pill (ala WA) =====
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          child: _searchMode
              ? TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari percakapan...',
                    prefixIcon: const Icon(Icons.search, size: 22),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchMode = false);
                      },
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    isDense: true,
                  ),
                )
              : InkWell(
                  onTap: () => setState(() => _searchMode = true),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(
                      color: dark ? AppTheme.waSearchDark : AppTheme.waSearchLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(children: [
                      Icon(Icons.search,
                          size: 22,
                          color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight),
                      const SizedBox(width: 10),
                      Text('Cari',
                          style: TextStyle(
                              fontSize: 14.5,
                              color: dark
                                  ? AppTheme.waTextSecDark
                                  : AppTheme.waTextSecLight)),
                    ]),
                  ),
                ),
        ),
        // ===== filter chips =====
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _chip(_Filter.all, 'Semua', svc.chats.length),
              _chip(_Filter.unread, 'Belum dibaca',
                  svc.chats.where((c) => c.unread > 0).length),
              _chip(_Filter.fav, 'Favorit', _favs.length),
              _chip(_Filter.group, 'Grup',
                  svc.chats.where((c) => c.isGroup).length),
            ],
          ),
        ),
        // ===== daftar chat =====
        Expanded(
          child: RefreshIndicator(
            color: AppTheme.waTeal,
            onRefresh: svc.refreshChats,
            child: chats.isEmpty
                ? ListView(children: [
                    const SizedBox(height: 120),
                    EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Belum ada chat',
                      subtitle: 'Mulai percakapan baru lewat tombol kuning di bawah, atau tambah kontak dulu',
                      actionLabel: 'Tambah kontak',
                      onAction: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const NewChatScreen())),
                    ),
                  ])
                : ListView.separated(
                    itemCount: chats.length,
                    separatorBuilder: (_, __) => Divider(
                        height: 1,
                        indent: 72,
                        color: dark ? AppTheme.waDividerDark : AppTheme.waDivider),
                    itemBuilder: (context, i) {
                      final chat = chats[i];
                      return _ChatTile(
                        chat: chat,
                        me: me,
                        isFav: _favs.contains(chat.id),
                        onToggleFav: () => _toggleFav(chat.id),
                      );
                    },
                  ),
          ),
        ),
      ]),
    );
  }

  Widget _chip(_Filter f, String label, int count) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selected = _filter == f;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = f),
        labelStyle: TextStyle(
            fontFamily: AppTheme.fontBody,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? (dark ? AppTheme.cartoonSky : AppTheme.cartoonNavyText)
                : (dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight)),
        backgroundColor: dark ? AppTheme.waChipUnselDark : AppTheme.waChipUnselLight,
        selectedColor: dark ? AppTheme.waChipSelDark : AppTheme.waChipSelLight,
        side: BorderSide(color: dark ? AppTheme.dBorder : AppTheme.cartoonBorder, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    required this.chat,
    required this.me,
    required this.isFav,
    required this.onToggleFav,
  });
  final Chat chat;
  final String me;
  final bool isFav;
  final VoidCallback onToggleFav;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<ChatService>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    // identitas tampilan
    String name;
    String avatar;
    if (chat.isGroup) {
      name = chat.name.isEmpty ? 'Grup' : chat.name;
      avatar = chat.avatar;
    } else {
      final otherId = chat.members.firstWhere((m) => m != me, orElse: () => '');
      final other = chat.memberInfo[otherId] as Map<String, dynamic>?;
      name = (other?['name'] ?? other?['username'] ?? 'Pengguna') as String;
      avatar = (other?['avatar'] ?? '') as String;
    }
    final last = chat.lastMsg;
    final preview = last == null
        ? 'Belum ada pesan'
        : switch ((last['kind'] ?? '') as String) {
            'image' => '📷 Foto',
            'voice' => '🎤 Pesan suara',
            'video' => '🎬 Video',
            'file' => '📄 Berkas',
            _ => (last['text'] ?? '') as String,
          };
    final senderPrefix = chat.isGroup && last != null && last['kind'] != 'system'
        ? '${(last['senderName'] ?? '') as String}: '
        : '';

    return WAListTile(
      leading: VAvatar(base64: avatar, name: name, size: 49),
      title: Text(name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: dark ? AppTheme.dCream : AppTheme.ink)),
      subtitle: Row(children: [
        Expanded(
          child: Text('$senderPrefix$preview',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: chat.unread > 0
                      ? (dark ? AppTheme.dCream : AppTheme.ink)
                      : (dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight),
                  fontSize: 13.5)),
        ),
      ]),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(timeAgo(chat.lastMsgAt),
              style: TextStyle(
                  fontSize: 11.5,
                  color: chat.unread > 0
                      ? AppTheme.waTeal
                      : (dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight))),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            if (chat.unread == 0 && isFav)
              Icon(Icons.star, size: 14,
                  color: dark ? AppTheme.waGreen : AppTheme.waTeal),
            if (chat.unread > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppTheme.cartoonYellow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.cartoonBorder, width: 1.2),
                ),
                child: Text('${chat.unread > 99 ? '99+' : chat.unread}',
                    style: const TextStyle(
                        color: AppTheme.cartoonNavyText,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ),
          ]),
        ],
      ),
      onTap: () async {
        final full = await _loadFull(context, chat.id);
        if (!context.mounted) return;
        await Navigator.push(context, MaterialPageRoute(
          builder: (_) => ChatScreen(chatId: chat.id, chat: full ?? chat),
        ));
        svc.refreshChats();
      },
      onLongPress: () async {
        final act = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(name, style: const TextStyle(fontSize: 17)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'fav'),
                child: Text(isFav ? 'Hapus dari favorit' : 'Tandai favorit'),
              ),
            ],
          ),
        );
        if (act == 'fav') onToggleFav();
      },
    );
  }

  Future<Chat?> _loadFull(BuildContext context, String chatId) async {
    try {
      final r = await ApiClient.instance.chatsGet(chatId);
      return Chat.fromJson((r['chat'] ?? {}) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
