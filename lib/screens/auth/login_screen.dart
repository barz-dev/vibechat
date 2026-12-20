/// Layar login — NEOBRUTALISM.
/// Email + password (JWT dari backend VibeChat).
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
    final bc = dark ? AppTheme.dBorder : AppTheme.ink;
    final fg = dark ? AppTheme.dCream : AppTheme.ink;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // === hero ===
                  Center(
                    child: Container(
                      width: 96, height: 96,
                      decoration: BoxDecoration(
                        color: AppTheme.accent,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: bc, width: 2.5),
                        boxShadow: [
                          BoxShadow(color: bc, offset: const Offset(5, 5), blurRadius: 0),
                        ],
                      ),
                      child: const Icon(Icons.chat_bubble,
                          color: AppTheme.ink, size: 46),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('VIBECHAT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: AppTheme.fontBody,
                          fontSize: 34, fontWeight: FontWeight.w700,
                          letterSpacing: 1.5, color: fg)),
                  const SizedBox(height: 4),
                  Text('CHAT · TELEPON · SEMUA SERU',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: AppTheme.fontMono,
                          fontSize: 12, fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: fg.withOpacity(0.55))),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                        hintText: 'Email', prefixIcon: Icon(Icons.alternate_email)),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email tidak valid' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      hintText: 'Kata sandi',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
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
                  const SizedBox(height: 8),
                  _loading
                      ? const NeuLoading()
                      : NeuButton(
                          label: 'MASUK',
                          icon: Icons.login,
                          onPressed: _login,
                        ),
                  const SizedBox(height: 12),
                  NeuButton(
                    label: 'DAFTAR AKUN BARU',
                    icon: Icons.person_add_alt,
                    variant: NeuVariant.plain,
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const RegisterScreen(),
                    )),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Divider(color: fg.withOpacity(0.2))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('amankan bareng',
                          style: TextStyle(
                              fontFamily: AppTheme.fontMono, fontSize: 11,
                              color: fg.withOpacity(0.45))),
                    ),
                    Expanded(child: Divider(color: fg.withOpacity(0.2))),
                  ]),
                  const SizedBox(height: 12),
                  Center(child: NeuBadge(label: 'JWT + OTP + BCRYPT', bg: AppTheme.accent)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
