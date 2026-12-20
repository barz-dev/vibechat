/// Layar login: email + password (JWT dari backend VibeChat).
/// Google Sign-In muncul hanya bila OAuth client sudah dikonfigurasi (TODO manual).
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
        // verifikasi email dulu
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
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppTheme.brand.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chat_bubble_rounded,
                        color: AppTheme.brand, size: 56),
                  ),
                  const SizedBox(height: 16),
                  Text('VibeChat',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                            fontWeight: FontWeight.bold, color: AppTheme.brand)),
                  const SizedBox(height: 4),
                  Text('Chat. Telepon. Semua seru.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600)),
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
                  FilledButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const SizedBox(height: 22, width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                        : const Text('Masuk'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const RegisterScreen(),
                    )),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: const Text('Daftar akun baru'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
