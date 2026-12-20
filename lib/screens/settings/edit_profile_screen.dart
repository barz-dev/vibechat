/// Edit profil: nama, about, avatar (foto dikompres jadi base64 kecil).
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

  Future<void> _pickAvatar() async {
    final x = await MediaService.instance.pickImage(camera: false);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 160 * 1024) {
      if (mounted) showSnack(context, 'Foto terlalu besar, pilih foto lebih kecil', error: true);
      return;
    }
    final b64 = base64Encode(bytes);
    setState(() => _avatar = b64);
  }

  Future<void> _save() async {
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
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil'),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('SIMPAN'),
            ),
          ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(children: [
                VAvatar(base64: _avatar, name: _name.text, size: 110),
                Positioned(
                  right: 0, bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.brand,
                    child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
                hintText: 'Nama tampilan', prefixIcon: Icon(Icons.badge_outlined)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _about,
            decoration: const InputDecoration(
                hintText: 'About (bio singkat)', prefixIcon: Icon(Icons.info_outline)),
            maxLines: 2,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(height: 22, width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : const Text('Simpan Profil'),
          ),
        ]),
      ),
    );
  }
}
