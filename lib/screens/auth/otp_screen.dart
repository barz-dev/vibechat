/// Layar OTP 6 digit — verifikasi email (setelah daftar) ATAU reset password.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

enum OtpMode { verify, reset }

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.email,
    required this.mode,
    this.pendingToken,
    this.pendingUser,
  });
  final String email;
  final OtpMode mode;
  final String? pendingToken;
  final Map<String, dynamic>? pendingUser;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  bool _loading = false;
  bool _resending = false;
  int _countdown = 45;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdown = 45;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown <= 0) {
        t.cancel();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await ApiClient.instance.sendOtp(widget.email, reset: widget.mode == OtpMode.reset);
      if (mounted) showSnack(context, 'Kode OTP baru dikirim ke ${widget.email}');
      _startCountdown();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal kirim ulang: $e', error: true);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      showSnack(context, 'Masukkan 6 digit kode OTP', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final api = ApiClient.instance;
      final res = await api.verifyOtp(widget.email, code, reset: widget.mode == OtpMode.reset);
      if (!mounted) return;
      if (widget.mode == OtpMode.verify) {
        final token = (res['token'] ?? widget.pendingToken ?? '') as String;
        final user = (res['user'] ?? widget.pendingUser ?? {}) as Map<String, dynamic>;
        if (token.isNotEmpty) {
          await context.read<AuthService>().setSession(token, user);
          await context.read<AuthService>().refreshProfile();
        }
        // AuthGate otomatis masuk HomeShell
        if (context.read<AuthService>().isLoggedIn && mounted) {
          Navigator.popUntil(context, (r) => r.isFirst);
        }
      } else {
        // reset: lanjut isi sandi baru
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => _NewPasswordScreen(email: widget.email, code: code),
        ));
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, 'Verifikasi gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerify = widget.mode == OtpMode.verify;
    return Scaffold(
      appBar: AppBar(title: Text(isVerify ? 'Verifikasi Email' : 'Reset Kata Sandi')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.mark_email_read_outlined, size: 72, color: AppTheme.brand),
              const SizedBox(height: 16),
              Text('Masukkan kode OTP yang dikirim ke\n${widget.email}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
              TextFormField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(counterText: '', hintText: '······'),
                onChanged: (v) { if (v.length == 6) _verify(); },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loading ? null : _verify,
                child: _loading
                    ? const SizedBox(height: 22, width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Verifikasi'),
              ),
              const SizedBox(height: 12),
              Center(
                child: _countdown > 0
                    ? Text('Kirim ulang dalam $_countdown detik',
                        style: TextStyle(color: Colors.grey.shade600))
                    : TextButton(
                        onPressed: _resending ? null : _resend,
                        child: _resending
                            ? const SizedBox(height: 18, width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Kirim ulang kode OTP'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Isi kata sandi baru setelah OTP reset terverifikasi.
class _NewPasswordScreen extends StatefulWidget {
  const _NewPasswordScreen({required this.email, required this.code});
  final String email;
  final String code;

  @override
  State<_NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<_NewPasswordScreen> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  Future<void> _save() async {
    if (_pass.text.length < 8) {
      showSnack(context, 'Kata sandi minimal 8 karakter', error: true);
      return;
    }
    if (_pass.text != _confirm.text) {
      showSnack(context, 'Konfirmasi tidak sama', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.instance.resetPassword(
        email: widget.email, code: widget.code, newPassword: _pass.text);
      if (!mounted) return;
      showSnack(context, 'Kata sandi berhasil diubah. Silakan login.');
      Navigator.popUntil(context, (r) => r.isFirst);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kata Sandi Baru')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Kata sandi baru (min 8)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Ulangi kata sandi baru'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(height: 22, width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
