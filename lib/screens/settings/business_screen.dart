/// Layar Bisnis — daftar akun bisnis ala WhatsApp Business.
/// Alur: isi identitas usaha (logo, nama, kategori, alamat, jam buka, email,
/// website, deskripsi) -> masuk DAFTAR TUNGGU -> owner verifikasi di Owner
/// Panel -> disetujui: profil bisnis aktif; ditolak: bisa ajukan ulang.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/permission_service.dart';
import '../../widgets/common.dart';

class BusinessScreen extends StatefulWidget {
  const BusinessScreen({super.key});
  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  bool _loading = true;
  Map<String, dynamic>? _app; // pengajuan terakhir: {status, ...}
  Map<String, dynamic>? _biz; // profil bisnis approved (dari backend)

  final _name = TextEditingController();
  final _category = TextEditingController();
  final _address = TextEditingController();
  final _hours = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _desc = TextEditingController();
  String _logoB64 = '';
  bool _submitting = false;

  static const categories = [
    'Toko / Retail', 'Kuliner / Makanan', 'Jasa', 'Fashion', 'Elektronik',
    'Kecantikan', 'Otomotif', 'Properti', 'Pendidikan', 'Kesehatan',
    'Kerajinan', 'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _category, _address, _hours, _email, _website, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.instance.businessMy();
      _app = (r['application'] ?? {}) as Map<String, dynamic>;
      _biz = (r['business'] ?? {}) as Map<String, dynamic>;
    } catch (_) {
      _app = null;
      _biz = null;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickLogo() async {
    final ok = await PermissionService.instance.ensurePhotos();
    if (!ok && mounted) {
      showSnack(context, 'Izin galeri dibutuhkan untuk logo bisnis', error: true);
      return;
    }
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 70, maxWidth: 512, maxHeight: 512,
      );
      if (x == null) return;
      Uint8List bytes;
      if (await File(x.path).length() > 130 * 1024) {
        final x2 = await ImagePicker().pickImage(
          source: ImageSource.gallery, imageQuality: 50, maxWidth: 320, maxHeight: 320,
        );
        if (x2 == null) return;
        bytes = await File(x2.path).readAsBytes();
      } else {
        bytes = await File(x.path).readAsBytes();
      }
      if (bytes.lengthInBytes > 140 * 1024) {
        if (mounted) showSnack(context, 'Logo terlalu besar — pakai gambar lebih kecil', error: true);
        return;
      }
      setState(() => _logoB64 = base64Encode(bytes));
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal memuat logo: $e', error: true);
    }
  }

  Future<void> _submit() async {
    if (_name.text.trim().length < 3) {
      showSnack(context, 'Nama usaha minimal 3 karakter', error: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      await ApiClient.instance.businessApply({
        'businessName': _name.text.trim(),
        'category': _category.text.trim().isEmpty ? 'Lainnya' : _category.text.trim(),
        'address': _address.text.trim(),
        'hours': _hours.text.trim(),
        'email': _email.text.trim(),
        'website': _website.text.trim(),
        'description': _desc.text.trim(),
        'logo': _logoB64,
      });
      if (!mounted) return;
      showSnack(context, 'Pengajuan terkirim — menunggu verifikasi owner');
      await context.read<AuthService>().refreshProfile();
      _load();
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_biz != null && (_biz!['businessName'] ?? '') != '') {
      body = _profileView(bc, fg, dark);
    } else if (_app != null && _app!['status'] == 'pending') {
      body = _waitingView(bc, fg, dark);
    } else {
      body = _formView(bc, fg, dark);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Bisnis')),
      body: RefreshIndicator(onRefresh: _load, child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: body,
      )),
    );
  }

  // ================= status: MENUNGGU VERIFIKASI =================
  Widget _waitingView(Color bc, Color fg, bool dark) {
    final app = _app!;
    return Column(children: [
      const SizedBox(height: 24),
      Container(
        width: 96, height: 96,
        decoration: BoxDecoration(
          color: AppTheme.accent, borderRadius: BorderRadius.circular(22),
          border: Border.all(color: bc, width: 2.5),
          boxShadow: [BoxShadow(color: bc, offset: const Offset(5, 5), blurRadius: 0)],
        ),
        child: const Icon(Icons.hourglass_top, size: 46, color: AppTheme.ink),
      ),
      const SizedBox(height: 18),
      Text('MENUNGGU VERIFIKASI',
          style: TextStyle(fontFamily: AppTheme.fontMono, fontSize: 13,
              fontWeight: FontWeight.w700, letterSpacing: 1.2, color: fg)),
      const SizedBox(height: 8),
      Text('Pengajuan "${app['businessName'] ?? ''}" sudah masuk daftar tunggu.\n'
          'Owner akan memverifikasi identitas usahamu.',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 14,
              color: fg.withOpacity(0.7))),
      const SizedBox(height: 20),
      NeuCard(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Nama usaha', app['businessName'], fg),
          _row('Kategori', app['category'], fg),
          _row('Diajukan', _fmtDate(app['createdAt']), fg),
        ],
      )),
      const SizedBox(height: 12),
      Center(child: NeuBadge(label: 'STATUS: DAFTAR TUNGGU', bg: AppTheme.accent)),
    ]);
  }

  // ================= status: APPROVED =================
  Widget _profileView(Color bc, Color fg, bool dark) {
    final b = _biz!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 8),
      Center(child: Stack(children: [
        Container(
          width: 104, height: 104,
          decoration: BoxDecoration(
            color: AppTheme.success.withOpacity(0.12),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: bc, width: 2.5),
            boxShadow: [BoxShadow(color: bc, offset: const Offset(5, 5), blurRadius: 0)],
          ),
          child: (b['logo'] ?? '') != ''
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Image.memory(base64Decode(b['logo'] as String),
                      width: 104, height: 104, fit: BoxFit.cover))
              : const Icon(Icons.storefront, size: 48, color: AppTheme.ink),
        ),
        Positioned(right: -4, bottom: -4,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppTheme.success, shape: BoxShape.circle,
              border: Border.all(color: bc, width: 2),
            ),
            child: const Icon(Icons.verified, size: 16, color: Colors.white),
          )),
      ])),
      const SizedBox(height: 14),
      Center(child: Text((b['businessName'] ?? '') as String,
          style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 20,
              fontWeight: FontWeight.w700, color: fg))),
      const SizedBox(height: 4),
      Center(child: NeuBadge(label: 'AKUN BISNIS TERVERIFIKASI', bg: AppTheme.success)),
      const SizedBox(height: 20),
      NeuCard(padding: const EdgeInsets.all(14), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Kategori', b['category'], fg),
          _row('Alamat', b['address'], fg),
          _row('Jam buka', b['hours'], fg),
          _row('Email', b['email'], fg),
          _row('Website', b['website'], fg),
          _row('Deskripsi', b['description'], fg),
          _row('Disetujui', _fmtDate(b['approvedAt']), fg),
        ],
      )),
      const SizedBox(height: 12),
      Text('Profil bisnismu tampil saat orang lain melihat profilmu.',
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12.5,
              color: fg.withOpacity(0.5))),
    ]);
  }

  // ================= status: BELUM AJUKAN / DITOLAK =================
  Widget _formView(Color bc, Color fg, bool dark) {
    final rejected = _app != null && _app!['status'] == 'rejected';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (rejected) ...[
        NeuCard(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const IconBox(icon: Icons.cancel_outlined, bg: AppTheme.dangerSoft, size: 42),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Pengajuan sebelumnya DITOLAK',
                  style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 14,
                      fontWeight: FontWeight.w700, color: fg)),
              const SizedBox(height: 3),
              Text('Catatan owner: ${_app!['note'] ?? '-'}',
                  style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12,
                      color: fg.withOpacity(0.6))),
              const SizedBox(height: 3),
              Text('Kamu bisa mengajukan ulang di bawah.',
                  style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12,
                      color: fg.withOpacity(0.6))),
            ])),
          ]),
        ),
        const SizedBox(height: 16),
      ],
      Text('IDENTITAS USAHA',
          style: TextStyle(fontFamily: AppTheme.fontMono, fontSize: 12,
              fontWeight: FontWeight.w700, letterSpacing: 1.2, color: fg)),
      const SizedBox(height: 4),
      Text('Lengkapi data usahamu. Owner akan memverifikasi sebelum akun bisnis aktif.',
          style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 12.5,
              color: fg.withOpacity(0.55))),
      const SizedBox(height: 16),

      // logo
      Center(child: GestureDetector(
        onTap: _pickLogo,
        child: Container(
          width: 96, height: 96,
          decoration: BoxDecoration(
            color: _logoB64.isEmpty ? AppTheme.creamSoft : null,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: bc, width: 2.5),
            boxShadow: [BoxShadow(color: bc, offset: const Offset(5, 5), blurRadius: 0)],
          ),
          child: _logoB64.isEmpty
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_a_photo, size: 30, color: AppTheme.ink),
                  const SizedBox(height: 4),
                  Text('LOGO', style: TextStyle(fontFamily: AppTheme.fontMono,
                      fontSize: 10, fontWeight: FontWeight.w700, color: fg.withOpacity(0.6))),
                ])
              : ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Image.memory(base64Decode(_logoB64),
                      width: 96, height: 96, fit: BoxFit.cover)),
        ),
      )),
      const SizedBox(height: 16),

      TextField(controller: _name,
          decoration: const InputDecoration(labelText: 'Nama usaha *', hintText: 'Toko Barokah')),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: null,
        decoration: const InputDecoration(labelText: 'Kategori usaha'),
        hint: const Text('Pilih kategori'),
        items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) => _category.text = v ?? '',
      ),
      const SizedBox(height: 10),
      TextField(controller: _address,
          decoration: const InputDecoration(labelText: 'Alamat usaha', hintText: 'Jl. Merdeka No. 10, Jakarta')),
      const SizedBox(height: 10),
      TextField(controller: _hours,
          decoration: const InputDecoration(labelText: 'Jam buka', hintText: 'Senin-Sabtu 08.00-17.00')),
      const SizedBox(height: 10),
      TextField(controller: _email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email usaha', hintText: 'usaha@email.com')),
      const SizedBox(height: 10),
      TextField(controller: _website, keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Website', hintText: 'https://...')),
      const SizedBox(height: 10),
      TextField(controller: _desc, maxLines: 3,
          decoration: const InputDecoration(labelText: 'Deskripsi usaha', hintText: 'Ceritakan singkat tentang usahamu')),
      const SizedBox(height: 20),
      _submitting
          ? const NeuLoading()
          : NeuButton(label: 'KIRIM PENGAJUAN', icon: Icons.storefront, onPressed: _submit),
      const SizedBox(height: 10),
      Center(child: NeuBadge(label: 'DAFTAR TUNGGU OWNER', bg: AppTheme.accent)),
    ]);
  }

  Widget _row(String label, dynamic value, Color fg) {
    final v = (value ?? '') as String;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 100, child: Text(label,
            style: TextStyle(fontFamily: AppTheme.fontMono, fontSize: 11.5,
                color: fg.withOpacity(0.5)))),
        Expanded(child: Text(v.isEmpty ? '-' : v,
            style: TextStyle(fontFamily: AppTheme.fontBody, fontSize: 13.5, color: fg))),
      ]),
    );
  }

  String _fmtDate(dynamic ts) {
    final n = ts is int ? ts : int.tryParse('$ts') ?? 0;
    if (n <= 0) return '-';
    final d = DateTime.fromMillisecondsSinceEpoch(n);
    return '${d.day}/${d.month}/${d.year}';
  }
}
