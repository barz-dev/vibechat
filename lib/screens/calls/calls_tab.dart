/// Tab Panggilan — riwayat panggilan ala WhatsApp:
/// kartu tautan panggilan di atas, daftar riwayat di bawah.
/// Riwayat disimpan lokal (CallHistory); tombol telpon di tiap baris
/// langsung memanggil ulang.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/call_history.dart';
import '../../services/chat_service.dart';
import '../../widgets/common.dart';
import '../../models/models.dart';
import '../chat/new_chat_screen.dart';
import '../call/call_screen.dart';

class CallsTab extends StatefulWidget {
  const CallsTab({super.key});
  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> {
  List<CallEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await CallHistory.instance.load();
    if (mounted) {
      setState(() {
        _entries = list.toList();
        _loading = false;
      });
    }
  }

  Future<void> _callUser(bool video) async {
    final user = await Navigator.push<AppUser>(
      context,
      MaterialPageRoute(builder: (_) => NewChatScreen(searchOnly: true, pickMode: true)),
    );
    if (user == null || !mounted) return;
    try {
      final chat = await ChatService.instance.openDm(user.id);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => CallScreen.outgoing(
            chatId: chat.id, peerName: user.displayName, video: video),
      ));
      await CallHistory.instance.add(CallEntry(
        uid: user.id,
        name: user.displayName,
        video: video,
        outgoing: true,
        missed: false,
        at: DateTime.now().millisecondsSinceEpoch,
      ));
      _load();
    } catch (e) {
      if (mounted) showSnack(context, 'Tidak bisa memulai panggilan: $e', error: true);
    }
  }

  Future<void> _redial(CallEntry e, bool video) async {
    if (e.uid.isEmpty) {
      showSnack(context, 'Nomor tidak dikenal — pilih kontak untuk menelepon');
      await _callUser(video);
      return;
    }
    try {
      final chat = await ChatService.instance.openDm(e.uid);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) =>
            CallScreen.outgoing(chatId: chat.id, peerName: e.name, video: video),
      ));
    } catch (err) {
      if (mounted) showSnack(context, 'Tidak bisa memulai panggilan: $err', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;
    final svc = context.watch<ChatService>();

    return RefreshIndicator(
      color: AppTheme.waTeal,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ===== kartu tautan panggilan (ala WA: bikin link kayak Zoom) =====
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Panggilan favorit', style: TextStyle(fontSize: 13.5, color: fgSec)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _LinkCard(
                  icon: Icons.link,
                  label: 'Buat tautan panggilan',
                  sub: 'Bagikan tautan untuk panggilanmu',
                  onTap: () => showSnack(context,
                      'Tautan panggilan grup belum tersedia — pakai panggilan 1-1'),
                )),
                const SizedBox(width: 10),
                Expanded(child: _LinkCard(
                  icon: Icons.phone,
                  label: 'Panggil suara',
                  sub: 'Telepon kontak',
                  onTap: () => _callUser(false),
                )),
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Text('Terbaru', style: TextStyle(fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: dark ? AppTheme.dCream : AppTheme.ink)),
                const Spacer(),
                if (_entries.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await CallHistory.instance.clear();
                      _load();
                    },
                    child: const Text('Bersihkan'),
                  ),
              ]),
            ]),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: NeuLoading(),
            )
          else if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 110),
              child: EmptyState(
                icon: Icons.call_outlined,
                title: 'Belum ada panggilan',
                subtitle: svc.chats.isEmpty
                    ? 'Mulai panggilan suara atau video lewat tombol hijau'
                    : 'Bisa juga telepon lewat tombol telpon di dalam chat',
              ),
            )
          else
            ..._entries.map((e) => WAListTile(
                  leading: VAvatar(name: e.name, size: 49),
                  title: Text(e.name),
                  subtitle: Row(children: [
                    Icon(
                      e.missed
                          ? Icons.call_received
                          : (e.outgoing ? Icons.call_made : Icons.call_received),
                      size: 14,
                      color: e.missed
                          ? AppTheme.waRed
                          : AppTheme.waTeal,
                    ),
                    const SizedBox(width: 6),
                    Text('${timeAgo(e.at)} · ${e.video ? 'video' : 'suara'}'
                        '${e.missed ? ' (tidak terjawab)' : ''}'),
                  ]),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: Icon(Icons.phone_outlined,
                          color: AppTheme.waTeal, size: 22),
                      onPressed: () => _redial(e, false),
                    ),
                    IconButton(
                      icon: Icon(Icons.videocam_outlined,
                          color: AppTheme.waTeal, size: 22),
                      onPressed: () => _redial(e, true),
                    ),
                  ]),
                )),
        ],
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.icon, required this.label, required this.sub, required this.onTap});
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dark ? AppTheme.dSurface : AppTheme.waSearchLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppTheme.waTeal, size: 22),
          const SizedBox(height: 8),
          Text(label,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: dark ? AppTheme.dCream : AppTheme.ink)),
          const SizedBox(height: 2),
          Text(sub,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5,
                  color: dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight)),
        ]),
      ),
    );
  }
}
