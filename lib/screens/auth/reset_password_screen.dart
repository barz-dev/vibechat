/// Lupa kata sandi: minta OTP reset → layar OTP (mode reset).
import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../widgets/common.dart';
import 'otp_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _email = TextEditingController();
  bool _loading = false;

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      showSnack(context, 'Masukkan email yang valid', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await ApiClient.instance.sendOtp(email, reset: true);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => OtpScreen(email: email, mode: OtpMode.reset),
      ));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa Kata Sandi')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Masukkan email akunmu. Kami akan kirim kode OTP 6 digit '
              'untuk mengatur ulang kata sandi.',
              style: TextStyle(color: Colors.grey, fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  hintText: 'Email terdaftar', prefixIcon: Icon(Icons.alternate_email)),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _send,
              child: _loading
                  ? const SizedBox(height: 22, width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : const Text('Kirim OTP Reset'),
            ),
          ],
        ),
      ),
    );
  }
}
