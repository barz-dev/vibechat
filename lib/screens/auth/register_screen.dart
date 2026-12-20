/// Layar daftar: username (live-check), email, nama, password.
/// Setelah daftar → OTP verifikasi email.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../widgets/common.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  // ketersediaan username (debounce)
  Timer? _checkTimer;
  bool? _available;
  String? _checkHint;

  @override
  void dispose() {
    _checkTimer?.cancel();
    super.dispose();
  }

  void _onUsernameChanged(String v) {
    _checkTimer?.cancel();
    _available = null;
    _checkHint = null;
    _checkTimer = Timer(const Duration(milliseconds: 500), () async {
      final u = v.trim().toLowerCase();
      if (u.length < 3) return;
      try {
        final r = await ApiClient.instance.checkUsername(u);
        if (!mounted) return;
        setState(() {
          _available = r['available'] == true;
          _checkHint = _available == false ? ((r['message'] ?? 'Username tidak tersedia') as String) : null;
        });
      } catch (_) {}
    });
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final api = ApiClient.instance;
      final res = await api.register(
        username: _username.text.trim().toLowerCase(),
        email: _email.text.trim(),
        password: _password.text,
        name: _name.text.trim(),
      );
      if (!mounted) return;
      // simpan token sementara? OTP screen akan verify & dapat token baru
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => OtpScreen(
          email: _email.text.trim(),
          mode: OtpMode.verify,
          pendingToken: (res['token'] ?? '') as String,
          pendingUser: (res['user'] ?? {}) as Map<String, dynamic>,
        ),
      ));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, 'Pendaftaran gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _username,
                  decoration: InputDecoration(
                    hintText: 'Username (huruf kecil/angka/underscore)',
                    prefixIcon: const Icon(Icons.person_outline),
                    suffixIcon: _available == null
                        ? null
                        : Icon(
                            _available! ? Icons.check_circle : Icons.cancel,
                            color: _available! ? Colors.green : Colors.red,
                          ),
                  ),
                  onChanged: _onUsernameChanged,
                  validator: (v) =>
                      (v == null || v.length < 3 || v.contains(' '))
                          ? 'Username 3-20 karakter tanpa spasi' : null,
                ),
                if (_checkHint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 8),
                    child: Text(_checkHint!,
                        style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                      hintText: 'Nama tampilan', prefixIcon: Icon(Icons.badge_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      hintText: 'Email (untuk OTP & reset sandi)',
                      prefixIcon: Icon(Icons.alternate_email)),
                  validator: (v) => (v == null || !v.contains('@') || !v.contains('.'))
                      ? 'Email tidak valid' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    hintText: 'Kata sandi (min 8 karakter)',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 8)
                      ? 'Minimal 8 karakter' : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _loading ? null : _register,
                  child: _loading
                      ? const SizedBox(height: 22, width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('Daftar'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Setelah mendaftar, kamu akan menerima kode OTP 6 digit via email untuk verifikasi. '
                  'Kode berlaku 5 menit.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
