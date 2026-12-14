import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'auth_providers.dart';

class AdminProfileScreen extends ConsumerStatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  ConsumerState<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends ConsumerState<AdminProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!(_profileFormKey.currentState?.validate() ?? false) || _savingProfile) {
      return;
    }
    setState(() => _savingProfile = true);
    try {
      await ref.read(authProvider.notifier).updateProfile(
            name: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Profil admin berhasil diperbarui.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          e.toString(),
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false) ||
        _savingPassword) {
      return;
    }
    setState(() => _savingPassword = true);
    try {
      await ref.read(authProvider.notifier).changePassword(
            newPassword: _newPasswordController.text,
          );
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      if (mounted) {
        showGungSnackBar(
          context,
          'Password admin berhasil diubah.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          e.toString(),
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Keluar dari Panel Admin?',
      message:
          'Anda harus masuk kembali menggunakan akun admin untuk mengakses data.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(authProvider).user;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const GungPageHeader(
                title: 'Profil Admin',
                subtitle: 'Kelola akun dan keamanan akses panel',
                showBack: true,
                backButtonKey: Key('admin_profile_back_button'),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    MediaQuery.paddingOf(context).bottom + 28,
                  ),
                  children: [
                    GungBlueGlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: admin?.name ?? 'Admin',
                            size: 52,
                            showCobaltRing: true,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  admin?.name ?? 'Admin',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  admin?.email ?? '-',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  admin != null
                                      ? 'ADMIN · Bergabung ${formatTanggalSingkatID(admin.createdAt)}'
                                      : 'ADMIN',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.cobalt,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GungCard(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _profileFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Informasi Akun',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('admin_profile_name_field'),
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Nama Admin',
                              ),
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Nama wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('admin_profile_phone_field'),
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Nomor Telepon',
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              key: const Key('admin_profile_save_button'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.cobalt,
                              ),
                              onPressed: _savingProfile ? null : _saveProfile,
                              child: Text(
                                _savingProfile
                                    ? 'Menyimpan...'
                                    : 'Simpan Profil',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GungCard(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _passwordFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Ubah Password',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('admin_new_password_field'),
                              controller: _newPasswordController,
                              obscureText: _obscureNew,
                              decoration: InputDecoration(
                                labelText: 'Password Baru',
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureNew
                                        ? PhosphorIconsRegular.eye
                                        : PhosphorIconsRegular.eyeSlash,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      setState(() => _obscureNew = !_obscureNew),
                                ),
                              ),
                              validator: (v) => (v ?? '').length < 8
                                  ? 'Password minimal 8 karakter.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const Key('admin_confirm_password_field'),
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirm,
                              decoration: InputDecoration(
                                labelText: 'Konfirmasi Password Baru',
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirm
                                        ? PhosphorIconsRegular.eye
                                        : PhosphorIconsRegular.eyeSlash,
                                    size: 18,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  ),
                                ),
                              ),
                              validator: (v) =>
                                  v != _newPasswordController.text
                                      ? 'Konfirmasi password tidak cocok.'
                                      : null,
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton(
                              key: const Key('admin_change_password_button'),
                              onPressed:
                                  _savingPassword ? null : _changePassword,
                              child: Text(
                                _savingPassword
                                    ? 'Memperbarui...'
                                    : 'Perbarui Password',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.statusDanger,
                        side: const BorderSide(
                          color: AppColors.statusDangerBorder,
                        ),
                      ),
                      onPressed: _logout,
                      icon: const Icon(PhosphorIconsRegular.signOut, size: 18),
                      label: const Text('Keluar dari Panel Admin'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
