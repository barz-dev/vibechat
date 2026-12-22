/// Layar login — gaya UI WhatsApp: logo chat hijau di atas, judul besar,
/// field bergaris bawah, tombol hijau "Masuk", tautan daftar.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';

import '../../core/api_client.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import 'otp_screen.dart';
import 'reset_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final api = ApiClient.instance;
      final res = await api.login(email: _email.text.trim(), password: _password.text);
      if (!mounted) return;
      if (res['emailVerified'] == false) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => OtpScreen(email: _email.text.trim(), mode: OtpMode.verify),
        ));
        return;
      }
      await context.read<AuthService>().setSession(
            res['token'] as String,
            (res['user'] ?? {}) as Map<String, dynamic>,
          );
      await context.read<AuthService>().refreshProfile();
    } on ApiException catch (e) {
      if (e.status == 403 && e.code == 'email_unverified' && mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => OtpScreen(email: _email.text.trim(), mode: OtpMode.verify),
        ));
        return;
      }
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, 'Login gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;
    final fgSec = dark ? AppTheme.waTextSecDark : AppTheme.waTextSecLight;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // === logo Cartoon: gelembung chat kuning + border navy ===
                  Center(
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: AppTheme.cartoonYellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.cartoonBorder, width: 1.5),
                        boxShadow: AppTheme.shadowLight(off: 4),
                      ),
                      child: const Icon(Icons.chat_rounded,
                          color: AppTheme.cartoonNavyText, size: 46),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('VibeChat',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w800,
                          color: fg)),
                  const SizedBox(height: 6),
                  Text('Masuk untuk mulai mengobrol',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: fgSec)),
                  const SizedBox(height: 34),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    style: TextStyle(fontSize: 16, color: fg),
                    decoration: InputDecoration(
                        hintText: 'Email',
                        filled: false,
                        border: UnderlineInputBorder(
                            borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                        focusedBorder: const UnderlineInputBorder(
                            borderSide: BorderSide(color: AppTheme.waTeal, width: 1.6))),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email tidak valid' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    style: TextStyle(fontSize: 16, color: fg),
                    decoration: InputDecoration(
                      hintText: 'Kata sandi',
                      filled: false,
                      border: UnderlineInputBorder(
                          borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: fgSec.withOpacity(0.4))),
                      focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.waTeal, width: 1.6)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off,
                            color: fgSec),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? 'Minimal 8 karakter' : null,
                    onFieldSubmitted: (_) => _login(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const ResetPasswordScreen(),
                      )),
                      child: const Text('Lupa kata sandi?'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _loading
                      ? const NeuLoading()
                      : NeuButton(
                          label: 'Masuk',
                          onPressed: _login,
                        ),
                  const SizedBox(height: 14),
                  NeuButton(
                    label: 'DAFTAR AKUN BARU',
                    variant: NeuVariant.cta,
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const RegisterScreen(),
                    )),
                  ),
                  const SizedBox(height: 26),
                  Row(children: [
                    Expanded(child: Divider(color: fgSec.withOpacity(0.35))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('Diamankan dengan JWT + OTP',
                          style: TextStyle(fontSize: 11.5, color: fgSec)),
                    ),
                    Expanded(child: Divider(color: fgSec.withOpacity(0.35))),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
