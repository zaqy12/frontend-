import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import '../services/api_client.dart';

/// Halaman login. Akun pengujian ditampilkan agar mudah dipresentasikan.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  bool _autoFilled = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      await context.read<AuthProvider>().login(
            email: _emailController.text,
            password: _passwordController.text,
          );
      if (!mounted) return;
      AppSnack.success(context, 'Selamat datang kembali!');
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _fillDemo(String email, String password) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = password;
      _autoFilled = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl,
                AppSpacing.xl + bottomInset),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        child: const Icon(Icons.cake_rounded, size: 34, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Masuk ke SweetCake',
                      textAlign: TextAlign.center,
                      style: AppTheme.heading(size: 26),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Kelola pesanan kue dan pantau stok toko Anda.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: 'Email',
                      controller: _emailController,
                      hint: 'nama@email.com',
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: _validateEmail,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PasswordField(
                      label: 'Password',
                      controller: _passwordController,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (value) =>
                          (value == null || value.isEmpty) ? 'Password wajib diisi' : null,
                      autofillHints: const [AutofillHints.password],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Masuk'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Belum punya akun?',
                            style: Theme.of(context).textTheme.bodyMedium),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => Navigator.of(context).pushNamed('/register'),
                          child: const Text('Daftar sekarang'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _demoAccounts(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[\w.+\-]+@[\w\-]+\.[\w.\-]+$').hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  Widget _demoAccounts() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.key_outlined, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'Akun pengujian',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _demoRow('Admin', 'admin@sweetcake.test', 'Admin123!'),
          const SizedBox(height: 6),
          _demoRow('Pelanggan', 'budi@sweetcake.test', 'User1234!'),
          if (_autoFilled) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Kredensial sudah diisi — tekan "Masuk".',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _demoRow(String role, String email, String password) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$role · $email',
            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : () => _fillDemo(email, password),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 30),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Isi', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}
