import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_user.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../chat/chat_providers.dart';
import 'customers_providers.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
  });

  final String customerId;

  @override
  ConsumerState<CustomerDetailScreen> createState() =>
      _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  bool _isUpdating = false;

  Future<void> _refresh() async {
    ref.invalidate(customerAddressesProvider(widget.customerId));
    ref.invalidate(customerOrdersProvider(widget.customerId));
    ref.invalidate(customerDetailProvider(widget.customerId));
    await ref.read(customerDetailProvider(widget.customerId).future);
  }

  Future<void> _toggleStatus(CustomerProfile customer) async {
    final nextActive = !customer.isActive;
    final confirmed = await showConfirmBottomSheet(
      context,
      title: nextActive ? 'Aktifkan Pelanggan?' : 'Nonaktifkan Pelanggan?',
      message: nextActive
          ? 'Akun ${customer.name} akan diaktifkan kembali dan dapat masuk ke toko.'
          : 'Akun ${customer.name} akan dinonaktifkan sehingga tidak dapat bertransaksi sementara.',
      confirmLabel: nextActive ? 'Aktifkan' : 'Nonaktifkan',
      isDestructive: !nextActive,
    );
    if (!confirmed) return;

    setState(() => _isUpdating = true);
    try {
      await ref.read(customerActionsProvider).setCustomerActive(
            customerId: customer.id,
            isActive: nextActive,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          nextActive
              ? 'Pelanggan ${customer.name} diaktifkan.'
              : 'Pelanggan ${customer.name} dinonaktifkan.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memperbarui status pelanggan: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerAsync = ref.watch(customerDetailProvider(widget.customerId));
    final addressesAsync =
        ref.watch(customerAddressesProvider(widget.customerId));
    final ordersAsync = ref.watch(customerOrdersProvider(widget.customerId));

    final currentCustomer = customerAsync.valueOrNull;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Detail Pelanggan',
                showBack: true,
                actions: [
                  if (currentCustomer != null)
                    CircleIconButton(
                      key: const Key('customer_chat_button'),
                      icon: PhosphorIconsRegular.chatCircleDots,
                      tooltip: 'Chat pelanggan',
                      onPressed: _isUpdating
                          ? null
                          : () async {
                              setState(() => _isUpdating = true);
                              try {
                                final thread = await ref
                                    .read(chatActionsProvider)
                                    .openThreadForCustomer(
                                      customerId: currentCustomer.id,
                                    );
                                if (context.mounted) {
                                  context.push('/chat/${thread.id}');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  showGungSnackBar(
                                    context,
                                    'Gagal membuka chat: $e',
                                    type: GungSnackBarType.error,
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _isUpdating = false);
                                }
                              }
                            },
                    ),
                ],
              ),
              Expanded(
                child: customerAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Memuat profil pelanggan...',
                    variant: LoadingSkeletonVariant.detail,
                  ),
                  error: (error, _) => ErrorStateView(
                    message: error.toString(),
                    onRetry: _refresh,
                  ),
                  data: (customer) {
                    if (customer == null) {
                      return EmptyStateView(
                        icon: PhosphorIconsRegular.userMinus,
                        title: 'Pelanggan tidak ditemukan',
                        description:
                            'Data pelanggan yang dipilih tidak tersedia.',
                      );
                    }

                    return RefreshIndicator(
                      color: AppColors.cobalt,
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        children: [
                          // Kontak & Status Akun
                          _DetailSectionCard(
                            title: 'Kontak',
                            trailing: CustomerStatusBadge(
                              isActive: customer.isActive,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    UserAvatar(
                                      name: customer.name,
                                      avatarUrl: customer.avatarUrl,
                                      size: 48,
                                      showCobaltRing: true,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        customer.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _InfoRow(
                                  icon: PhosphorIconsRegular.envelope,
                                  text: customer.email,
                                ),
                                const SizedBox(height: 8),
                                _InfoRow(
                                  icon: PhosphorIconsRegular.phone,
                                  text: customer.phone,
                                ),
                                const SizedBox(height: 8),
                                _InfoRow(
                                  icon: PhosphorIconsRegular.calendarBlank,
                                  text:
                                      'Bergabung ${formatTanggalSingkatID(customer.createdAt)}',
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: customer.isActive
                                      ? OutlinedButton.icon(
                                          key: const Key(
                                            'customer_toggle_status_button',
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AppColors.statusDanger,
                                            side: const BorderSide(
                                              color:
                                                  AppColors.statusDangerBorder,
                                            ),
                                          ),
                                          onPressed: _isUpdating
                                              ? null
                                              : () => _toggleStatus(customer),
                                          icon: Icon(
                                            PhosphorIconsRegular.prohibit,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Nonaktifkan Pelanggan',
                                          ),
                                        )
                                      : FilledButton.icon(
                                          key: const Key(
                                            'customer_toggle_status_button',
                                          ),
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                AppColors.activeBlack,
                                          ),
                                          onPressed: _isUpdating
                                              ? null
                                              : () => _toggleStatus(customer),
                                          icon: Icon(
                                            PhosphorIconsRegular.checkCircle,
                                            size: 18,
                                          ),
                                          label:
                                              const Text('Aktifkan Pelanggan'),
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Alamat Tersimpan
                          _DetailSectionCard(
                            title: 'Alamat',
                            child: addressesAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: LinearProgressIndicator(
                                  color: AppColors.cobalt,
                                ),
                              ),
                              error: (error, _) => Text(
                                error.toString(),
                                style: const TextStyle(
                                  color: AppColors.statusDanger,
                                ),
                              ),
                              data: (addresses) {
                                if (addresses.isEmpty) {
                                  return Text(
                                    'Pelanggan belum menambahkan alamat pengiriman.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  );
                                }

                                return Column(
                                  children: [
                                    for (var i = 0;
                                        i < addresses.length;
                                        i++) ...[
                                      if (i > 0) const Divider(height: 22),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  addresses[i].recipientName,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleSmall,
                                                ),
                                              ),
                                              if (addresses[i].isPrimary)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.cobaltSoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'Utama',
                                                    style: TextStyle(
                                                      color: AppColors.cobalt,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            addresses[i].phone,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            addresses[i].fullAddress,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${addresses[i].city}, ${addresses[i].province} ${addresses[i].postalCode}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Riwayat Pesanan
                          _DetailSectionCard(
                            title: 'Riwayat Pesanan',
                            child: ordersAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: LinearProgressIndicator(
                                  color: AppColors.cobalt,
                                ),
                              ),
                              error: (error, _) => Text(
                                error.toString(),
                                style: const TextStyle(
                                  color: AppColors.statusDanger,
                                ),
                              ),
                              data: (orders) {
                                if (orders.isEmpty) {
                                  return Text(
                                    'Pelanggan ini belum memiliki riwayat pesanan.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  );
                                }

                                return Column(
                                  children: [
                                    for (var i = 0; i < orders.length; i++) ...[
                                      if (i > 0) const Divider(height: 18),
                                      InkWell(
                                        onTap: () => context.push(
                                          '/pesanan/${orders[i].id}',
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      orders[i].orderNumber,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleSmall
                                                          ?.copyWith(
                                                        fontFeatures: const [
                                                          FontFeature
                                                              .tabularFigures(),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  OrderStatusBadge(
                                                    status: orders[i].status,
                                                    compact: true,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '${formatTanggalID(orders[i].createdAt)} · ${orders[i].totalItemsCount} barang',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    formatRupiah(
                                                      orders[i].total,
                                                    ),
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.title,
    this.trailing,
    required this.child,
  });

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
