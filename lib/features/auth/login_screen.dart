import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/gung_mart_logo.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(authProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
  }

  Future<void> _openForgotPasswordSheet() async {
    final resetEmailCtrl =
        TextEditingController(text: _emailController.text.trim());
    var sending = false;

    final sentEmail = await showGungBottomSheet<String>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Lupa Password Admin',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Masukkan email akun admin Anda untuk menerima tautan reset password.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Admin',
                hintText: 'admin@gungmart.id',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        sending ? null : () => Navigator.of(ctx).pop(),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.cobalt,
                    ),
                    onPressed: sending
                        ? null
                        : () async {
                            setSheetState(() => sending = true);
                            try {
                              final target = resetEmailCtrl.text.trim();
                              await ref
                                  .read(authProvider.notifier)
                                  .requestPasswordReset(email: target);
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop(target);
                              }
                            } catch (e) {
                              if (ctx.mounted) {
                                showGungSnackBar(
                                  ctx,
                                  e.toString(),
                                  type: GungSnackBarType.error,
                                );
                              }
                            } finally {
                              if (ctx.mounted) {
                                setSheetState(() => sending = false);
                              }
                            }
                          },
                    child: Text(sending ? 'Mengirim...' : 'Kirim Tautan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    resetEmailCtrl.dispose();
    if (sentEmail != null && mounted) {
      showGungSnackBar(
        context,
        'Jika akun terdaftar, tautan reset telah dikirim ke $sentEmail.',
        type: GungSnackBarType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: GungMartLogo(
                        markSize: 32,
                        showAdminBadge: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Masuk ke Panel Admin',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.7,
                              ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kelola pesanan, stok produk, kategori, dan akun pelanggan dalam satu tempat.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 13.5,
                          ),
                    ),
                    const SizedBox(height: 22),
                    GungCard(
                      padding: const EdgeInsets.all(22),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (authState.errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.statusDangerBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.statusDangerBorder,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.warning,
                                      color: AppColors.statusDanger,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        authState.errorMessage!,
                                        style: const TextStyle(
                                          color: AppColors.statusDanger,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            Text(
                              'Email Admin',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const Key('login_email_field'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) =>
                                  ref.read(authProvider.notifier).clearError(),
                              decoration: InputDecoration(
                                hintText: 'admin@gungmart.id',
                                prefixIcon: Icon(
                                  PhosphorIconsRegular.envelope,
                                  size: 19,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              validator: (value) {
                                final trimmed = (value ?? '').trim();
                                if (trimmed.isEmpty) {
                                  return 'Email wajib diisi.';
                                }
                                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(trimmed)) {
                                  return 'Format email tidak valid.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Password',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const Key('login_password_field'),
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              onChanged: (_) =>
                                  ref.read(authProvider.notifier).clearError(),
                              decoration: InputDecoration(
                                hintText: 'Masukkan password admin',
                                prefixIcon: Icon(
                                  PhosphorIconsRegular.lock,
                                  size: 19,
                                  color: AppColors.textSecondary,
                                ),
                                suffixIcon: IconButton(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan password'
                                      : 'Sembunyikan password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? PhosphorIconsRegular.eye
                                        : PhosphorIconsRegular.eyeSlash,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              validator: (value) {
                                if ((value ?? '').isEmpty) {
                                  return 'Password wajib diisi.';
                                }
                                return null;
                              },
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                key: const Key('login_forgot_password_button'),
                                onPressed: authState.isLoading
                                    ? null
                                    : _openForgotPasswordSheet,
                                child: const Text('Lupa Password?'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton(
                              key: const Key('login_submit_button'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.activeBlack,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 52),
                              ),
                              onPressed: authState.isLoading ? null : _submit,
                              child: authState.isLoading
                                  ? const InlineShimmerPill(
                                      width: 72,
                                      height: 12,
                                    )
                                  : const Text('Masuk'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Akses terbatas untuk akun role ADMIN. Tidak tersedia pendaftaran akun baru.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
