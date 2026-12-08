import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/order.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../chat/chat_providers.dart';
import '../customers/customers_providers.dart';
import 'orders_providers.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
  });

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isSubmitting = false;

  Future<void> _handleNextStatus(Order order) async {
    final nextStatus = order.status.nextAdminStatus;
    if (nextStatus == null) return;

    String? trackingNumber;
    if (order.status.requiresTrackingForNext) {
      trackingNumber = await _showTrackingInputSheet(context, order);
      if (trackingNumber == null) return;
    } else {
      final confirmed = await showConfirmBottomSheet(
        context,
        title: 'Ubah Status Pesanan?',
        message:
            'Ubah status pesanan ${order.orderNumber} dari "${order.status.label}" menjadi "${nextStatus.label}"?',
        confirmLabel: order.status.nextAdminActionLabel ?? 'Lanjutkan',
      );
      if (!confirmed) return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(orderActionsProvider).advanceStatus(
            orderId: order.id,
            trackingNumber: trackingNumber,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Status pesanan diperbarui menjadi ${nextStatus.label}.',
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
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<String?> _showTrackingInputSheet(
    BuildContext context,
    Order order,
  ) {
    return showGungBottomSheet<String>(
      context,
      builder: (_) => _TrackingInputSheet(orderNumber: order.orderNumber),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));
    final currentOrder = orderAsync.valueOrNull;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Detail Pesanan',
                showBack: true,
                actions: [
                  if (currentOrder != null)
                    CircleIconButton(
                      key: const Key('order_chat_button'),
                      icon: PhosphorIconsRegular.chatCircleDots,
                      tooltip: 'Chat pembeli',
                      onPressed: () async {
                        final thread = await ref
                            .read(chatActionsProvider)
                            .openThreadForCustomer(
                              customerId: currentOrder.userId,
                              relatedOrderId: currentOrder.id,
                            );
                        if (context.mounted) {
                          context.push('/chat/${thread.id}');
                        }
                      },
                    ),
                ],
              ),
              Expanded(
                child: orderAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Memuat detail pesanan...',
                  ),
                  error: (error, _) => ErrorStateView(
                    message: error.toString(),
                    onRetry: () =>
                        ref.invalidate(orderDetailProvider(widget.orderId)),
                  ),
                  data: (order) {
                    if (order == null) {
                      return EmptyStateView(
                        icon: PhosphorIconsRegular.receipt,
                        title: 'Pesanan tidak ditemukan',
                        description:
                            'Data pesanan yang dipilih tidak tersedia.',
                      );
                    }

                    final buyerAsync =
                        ref.watch(customerDetailProvider(order.userId));
                    final nextActionLabel = order.status.nextAdminActionLabel;

                    return Column(
                      children: [
                        Expanded(
                          child: RefreshIndicator(
                            color: AppColors.cobalt,
                            onRefresh: () => ref.refresh(
                              orderDetailProvider(widget.orderId).future,
                            ),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                              children: [
                                // Header Ringkas Pesanan
                                _SectionCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              order.orderNumber,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          OrderStatusBadge(status: order.status),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Dibuat pada ${formatTanggalID(order.createdAt)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      if (order.trackingNumber != null &&
                                          order.trackingNumber!.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.cobaltSoft,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                PhosphorIconsRegular.truck,
                                                size: 18,
                                                color: AppColors.cobalt,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'No. Resi: ${order.trackingNumber}',
                                                  style: const TextStyle(
                                                    color: AppColors.cobalt,
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Barang Pesanan
                                _SectionCard(
                                  title: 'Barang (${order.totalItemsCount})',
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < order.items.length;
                                          i++) ...[
                                        if (i > 0) const Divider(height: 22),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ProductImage(
                                              source: order.items[i].image,
                                              width: 56,
                                              height: 56,
                                              borderRadius: 14,
                                              cacheWidth: 180,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    order.items[i].name,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '${order.items[i].quantity} x ${formatRupiah(order.items[i].price)}',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              formatRupiah(
                                                order.items[i].lineTotal,
                                              ),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Pembeli
                                _SectionCard(
                                  title: 'Pembeli',
                                  child: buyerAsync.when(
                                    loading: () => Text(
                                      order.address.recipientName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    error: (_, __) => Text(
                                      order.address.recipientName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                    data: (buyer) => Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          buyer?.name ??
                                              order.address.recipientName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall,
                                        ),
                                        const SizedBox(height: 4),
                                        if (buyer != null)
                                          Text(
                                            '${buyer.email} · ${buyer.phone}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          )
                                        else
                                          Text(
                                            order.address.phone,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Alamat Pengiriman
                                _SectionCard(
                                  title: 'Alamat Pengiriman',
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${order.address.recipientName} (${order.address.phone})',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        order.address.fullAddress,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${order.address.city}, ${order.address.province} ${order.address.postalCode}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      if (order.note.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Text(
                                            'Catatan pembeli: ${order.note}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Rincian Biaya
                                _SectionCard(
                                  title: 'Biaya',
                                  child: Column(
                                    children: [
                                      _CostRow(
                                        label: 'Subtotal Produk',
                                        value: formatRupiah(order.subtotal),
                                      ),
                                      const SizedBox(height: 8),
                                      _CostRow(
                                        label: 'Ongkos Kirim',
                                        value: formatRupiah(order.shippingFee),
                                      ),
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 12),
                                        child: Divider(height: 1),
                                      ),
                                      _CostRow(
                                        label: 'Total Pembayaran',
                                        value: formatRupiah(order.total),
                                        bold: true,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Garis Waktu Status
                                _SectionCard(
                                  title: 'Garis Waktu',
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < order.timeline.length;
                                          i++)
                                        _TimelineItem(
                                          entry: order.timeline[i],
                                          isLast: i == order.timeline.length - 1,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Tombol status berikutnya menempel di bawah
                        if (nextActionLabel != null)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(24),
                              ),
                              border: const Border(
                                top: BorderSide(
                                  color: AppColors.cardBorder,
                                  width: 1.2,
                                ),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 18,
                                  offset: Offset(0, -6),
                                ),
                              ],
                            ),
                            child: SafeArea(
                              top: false,
                              child: FilledButton(
                                key: const Key('order_next_status_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.cobalt,
                                  minimumSize: const Size(double.infinity, 52),
                                ),
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _handleNextStatus(order),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(nextActionLabel),
                              ),
                            ),
                          ),
                      ],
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    this.title,
    required this.child,
  });

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleSmall
        : Theme.of(context).textTheme.bodyMedium;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold ? style : Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Text(
          value,
          style: style?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.entry,
    required this.isLast,
  });

  final OrderTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (entry.status) {
      OrderStatus.menungguPembayaran => AppColors.statusPending,
      OrderStatus.dibayar ||
      OrderStatus.diproses ||
      OrderStatus.dikirim =>
        AppColors.cobalt,
      OrderStatus.selesai => AppColors.statusSuccess,
      OrderStatus.dibatalkan => AppColors.statusDanger,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.status.label,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatTanggalID(entry.timestamp),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                  if (entry.note != null && entry.note!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      entry.note!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingInputSheet extends StatefulWidget {
  const _TrackingInputSheet({required this.orderNumber});

  final String orderNumber;

  @override
  State<_TrackingInputSheet> createState() => _TrackingInputSheetState();
}

class _TrackingInputSheetState extends State<_TrackingInputSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            'Kirim Pesanan & Isi Resi',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Masukkan nomor resi pengiriman untuk pesanan ${widget.orderNumber}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('order_tracking_field'),
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Nomor Resi',
              hintText: 'Contoh: GMEXP-90123456',
            ),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) {
                return 'Nomor resi wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('order_confirm_ship_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cobalt,
                  ),
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      Navigator.of(context).pop(_controller.text.trim());
                    }
                  },
                  child: const Text('Konfirmasi Kirim'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
