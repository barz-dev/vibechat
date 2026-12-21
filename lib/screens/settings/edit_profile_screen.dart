/// Profil (edit) ala WhatsApp:
/// - Ketuk avatar -> viewer foto full-screen dengan tombol Kamera/Galeri di bawah.
/// - Nama & About diedit inline dengan ikon di kiri (persis WA).
/// - Simpan lewat tombol centang di appbar.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/media_service.dart';
import '../../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _about;
  String _avatar = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthService>().user;
    _name = TextEditingController(text: user?.name ?? '');
    _about = TextEditingController(text: user?.about ?? '');
    _avatar = user?.avatar ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    super.dispose();
  }

  /// Pilih foto (kamera/galeri) lalu kompres ala WA.
  Future<void> _pickAvatar({required bool camera}) async {
    final x = await MediaService.instance.pickImage(camera: camera);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 160 * 1024) {
      if (mounted) {
        showSnack(context, 'Foto terlalu besar, pilih foto lebih kecil', error: true);
      }
      return;
    }
    setState(() => _avatar = base64Encode(bytes));
    if (mounted) showSnack(context, 'Foto siap — ketuk centang untuk menyimpan');
  }

  /// Sheet pilihan ala WA saat mengganti foto profil.
  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: AppTheme.waTeal),
            title: const Text('Kamera'),
            onTap: () {
              Navigator.pop(ctx);
              _pickAvatar(camera: true);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_outlined, color: AppTheme.waTeal),
            title: const Text('Galeri'),
            onTap: () {
              Navigator.pop(ctx);
              _pickAvatar(camera: false);
            },
          ),
        ]),
      ),
    );
  }

  /// Viewer foto full-screen (gaya WA) + tombol kamera/galeri di bawah.
  void _viewAvatar() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Column(children: [
          Expanded(
            child: Center(
              child: _avatar.isNotEmpty
                  ? Image.memory(
                      const Base64Decoder().convert(
                          _avatar.contains(',') ? _avatar.split(',').last : _avatar),
                      fit: BoxFit.contain,
                    )
                  : VAvatar(name: _name.text.isEmpty ? 'V' : _name.text, size: 220),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                Column(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.grey.shade900,
                    child: IconButton(
                      icon: const Icon(Icons.photo_camera, color: Colors.white, size: 22),
                      onPressed: () {
                        Navigator.pop(context);
                        _pickAvatar(camera: true);
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('Kamera',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
                Column(children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.grey.shade900,
                    child: IconButton(
                      icon: const Icon(Icons.photo_library, color: Colors.white, size: 22),
                      onPressed: () {
                        Navigator.pop(context);
                        _pickAvatar(camera: false);
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('Galeri',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    ));
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      showSnack(context, 'Nama tidak boleh kosong', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiClient.instance.profileUpdate(
        name: _name.text.trim(),
        about: _about.text.trim(),
        avatar: _avatar,
      );
      if (mounted) {
        await context.read<AuthService>().refreshProfile();
        showSnack(context, 'Profil tersimpan');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal simpan: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Simpan profil',
            icon: _saving
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: AppTheme.waTeal))
                : const Icon(Icons.check_rounded, color: AppTheme.waTeal, size: 26),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: GestureDetector(
              onTap: _viewAvatar,
              child: Stack(children: [
                VAvatar(base64: _avatar, name: _name.text, size: 130),
                Positioned(
                  right: 2, bottom: 2,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: dark ? AppTheme.waTeal : AppTheme.waGreen,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: dark ? AppTheme.dBg : Colors.white, width: 2.5),
                    ),
                    child: const Icon(Icons.photo_camera,
                        size: 17, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 30),
          // ===== nama (ala WA: ikon + field, garis bawah) =====
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Icon(Icons.person_outline, size: 24, color: AppTheme.waTeal),
            const SizedBox(width: 18),
            Expanded(
              child: TextField(
                controller: _name,
                style: TextStyle(fontSize: 16, color: fg),
                decoration: InputDecoration(
                  hintText: 'Nama tampilan',
                  isDense: true,
                  filled: false,
                  border: UnderlineInputBorder(
                      borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                  focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.waTeal, width: 1.6)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Text('Ini bukan nama pengguna atau PIN Anda. Nama ini akan '
                'terlihat oleh kontak VibeChat Anda.',
                style: TextStyle(fontSize: 12, color: fgSec)),
          ),
          const SizedBox(height: 24),
          // ===== about =====
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Icon(Icons.info_outline, size: 24, color: AppTheme.waTeal),
            const SizedBox(width: 18),
            Expanded(
              child: TextField(
                controller: _about,
                maxLength: 140,
                style: TextStyle(fontSize: 16, color: fg),
                decoration: InputDecoration(
                  hintText: 'About (bio singkat)',
                  isDense: true,
                  filled: false,
                  counterText: '',
                  border: UnderlineInputBorder(
                      borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                  focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppTheme.waTeal, width: 1.6)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          // ===== username (read-only, seperti nomor HP di WA) =====
          Row(children: [
            Icon(Icons.alternate_email, size: 24, color: AppTheme.waTeal),
            const SizedBox(width: 18),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('@${context.read<AuthService>().user?.username ?? ''}',
                  style: TextStyle(fontSize: 16, color: fg)),
              const SizedBox(height: 2),
              Text('Nama pengguna Anda',
                  style: TextStyle(fontSize: 12, color: fgSec)),
            ])),
          ]),
        ]),
      ),
    );
  }
}
