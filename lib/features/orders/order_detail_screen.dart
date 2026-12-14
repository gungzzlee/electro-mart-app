import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/report_exporter.dart';
import '../../core/tracking_generator.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/order.dart';
import '../../repositories/repository_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../chat/chat_providers.dart';
import '../customers/customers_providers.dart';
import '../returns/returns_providers.dart';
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

class _TrackingInputResult {
  const _TrackingInputResult({
    required this.courierCode,
    required this.trackingNumber,
  });

  final String courierCode;
  final String trackingNumber;
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isSubmitting = false;

  Future<void> _handleNextStatus(Order order) async {
    final nextStatus = order.status.nextAdminStatus;
    if (nextStatus == null) return;

    _TrackingInputResult? trackingInput;
    if (order.status.requiresTrackingForNext) {
      trackingInput = await _showTrackingInputSheet(context, order);
      if (trackingInput == null) return;
    } else {
      final confirmed = await showConfirmBottomSheet(
        context,
        title: 'Ubah Status Pesanan?',
        message:
            'Ubah status pesanan ${order.orderNumber} dari "${order.status.label}" menjadi "${nextStatus.label}"?',
        confirmLabel: order.status.nextAdminActionLabel ?? 'Lanjutkan',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(orderActionsProvider).advanceStatus(
            orderId: order.id,
            trackingNumber: trackingInput?.trackingNumber,
            courierCode: trackingInput?.courierCode,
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

  Future<void> _handleConfirmPayment(Order order) async {
    final noteCtrl = TextEditingController(
      text: 'Pembayaran telah diverifikasi secara manual oleh admin.',
    );
    final confirmed = await showGungBottomSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Verifikasi Pembayaran?',
            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Konfirmasi pembayaran ${order.orderNumber} (${formatRupiah(order.total)}) agar pesanan masuk ke tahap Dibayar dan stok produk dipotong.',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Catatan Verifikasi'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.cobalt),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Konfirmasi Lunas'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(orderActionsProvider).confirmPayment(
            orderId: order.id,
            note: note.isNotEmpty
                ? note
                : 'Pembayaran dikonfirmasi manual oleh admin.',
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Pembayaran ${order.orderNumber} berhasil diverifikasi.',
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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleCancelOrder(Order order) async {
    final reasonCtrl = TextEditingController(
      text: 'Dibatalkan oleh admin toko.',
    );
    final confirmed = await showGungBottomSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Batalkan Pesanan ${order.orderNumber}?',
            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            order.status == OrderStatus.menungguPembayaran
                ? 'Pesanan belum dibayar dan kuota voucher (jika ada) akan dikembalikan.'
                : 'Stok item produk dan kuota voucher akan dikembalikan otomatis.',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Alasan Pembatalan'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Kembali'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.statusDanger,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Batalkan Pesanan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed != true || !mounted) return;
    if (reason.isEmpty) {
      showGungSnackBar(
        context,
        'Alasan pembatalan wajib diisi.',
        type: GungSnackBarType.error,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(orderActionsProvider).cancelOrder(
            orderId: order.id,
            reason: reason,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Pesanan ${order.orderNumber} berhasil dibatalkan.',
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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleEditTracking(Order order) async {
    final result = await _showTrackingInputSheet(
      context,
      order,
      isEditing: true,
    );
    if (result == null || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(orderActionsProvider).updateShippingTracking(
            orderId: order.id,
            courierCode: result.courierCode,
            trackingNumber: result.trackingNumber,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Kurir dan nomor resi berhasil diperbarui.',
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

  Future<_TrackingInputResult?> _showTrackingInputSheet(
    BuildContext context,
    Order order, {
    bool isEditing = false,
  }) async {
    String? productCategory;
    if (order.items.isNotEmpty) {
      final firstId = order.items.first.productId;
      if (firstId.isNotEmpty) {
        try {
          final product =
              await ref.read(productRepositoryProvider).getProductById(firstId);
          productCategory = product?.category;
        } catch (_) {
          productCategory = null;
        }
      }
    }

    if (!context.mounted) return null;
    return showGungBottomSheet<_TrackingInputResult>(
      context,
      minHeightFactor: 0.0,
      maxHeightFactor: 0.68,
      builder: (_) => _TrackingInputSheet(
        orderNumber: order.orderNumber,
        items: order.items,
        productCategory: productCategory,
        initialCourierCode: order.courierCode,
        initialTrackingNumber: order.trackingNumber,
        isEditing: isEditing,
      ),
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
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() => _isSubmitting = true);
                              try {
                                final thread = await ref
                                    .read(chatActionsProvider)
                                    .openThreadForCustomer(
                                      customerId: currentOrder.userId,
                                      relatedOrderId: currentOrder.id,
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
                                  setState(() => _isSubmitting = false);
                                }
                              }
                            },
                    ),
                ],
              ),
              Expanded(
                child: orderAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Memuat detail pesanan...',
                    variant: LoadingSkeletonVariant.detail,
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
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      ShippingCourier.labelForCode(
                                                        order.courierCode,
                                                        fallback:
                                                            order.courierName,
                                                      ),
                                                      style: const TextStyle(
                                                        color:
                                                            AppColors.textMuted,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontSize: 11.5,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      'No. Resi: ${order.trackingNumber}',
                                                      style: const TextStyle(
                                                        color: AppColors.cobalt,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (order.status ==
                                                  OrderStatus.dikirim)
                                                TextButton(
                                                  key: const Key(
                                                    'order_edit_tracking_button',
                                                  ),
                                                  onPressed: _isSubmitting
                                                      ? null
                                                      : () =>
                                                          _handleEditTracking(
                                                            order,
                                                          ),
                                                  style: TextButton.styleFrom(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                    minimumSize: Size.zero,
                                                    tapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                  ),
                                                  child: const Text(
                                                    'Ubah',
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w600,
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
                                if (order.trackingNumber != null &&
                                    order.trackingNumber!.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  _ShipmentTrackingSection(order: order),
                                ],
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
                                        label: order.courierService != null
                                            ? 'Ongkir (${order.courierService})'
                                            : 'Ongkos Kirim',
                                        value: formatRupiah(order.shippingFee),
                                      ),
                                      if (order.voucherDiscount > 0) ...[
                                        const SizedBox(height: 8),
                                        _CostRow(
                                          label:
                                              'Voucher (${order.voucherCode ?? 'PROMO'})',
                                          value:
                                              '-${formatRupiah(order.voucherDiscount)}',
                                        ),
                                      ],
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
                                      const SizedBox(height: 10),
                                      _CostRow(
                                        label: 'Metode Pembayaran',
                                        value: (order.paymentMethod ?? '')
                                                .trim()
                                                .isNotEmpty
                                            ? order.paymentMethod!
                                            : '-',
                                      ),
                                      const SizedBox(height: 6),
                                      _CostRow(
                                        label: 'Status Gateway',
                                        value: order.paymentStatus,
                                      ),
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: _isSubmitting
                                              ? null
                                              : () async {
                                                  setState(
                                                    () => _isSubmitting = true,
                                                  );
                                                  try {
                                                    final bytes = ReportExporter
                                                        .buildOrderInvoicePdf(
                                                      order,
                                                    );
                                                    final saved =
                                                        await ReportExporter
                                                            .saveAndShareFile(
                                                      bytes: bytes,
                                                      fileName:
                                                          'Invoice-${order.orderNumber}.pdf',
                                                      mimeType:
                                                          'application/pdf',
                                                    );
                                                    if (context.mounted) {
                                                      showGungSnackBar(
                                                        context,
                                                        'Invoice PDF disimpan ($saved).',
                                                        type: GungSnackBarType
                                                            .success,
                                                      );
                                                    }
                                                  } catch (e) {
                                                    if (context.mounted) {
                                                      showGungSnackBar(
                                                        context,
                                                        'Gagal menyimpan invoice: $e',
                                                        type: GungSnackBarType
                                                            .error,
                                                      );
                                                    }
                                                  } finally {
                                                    if (mounted) {
                                                      setState(
                                                        () =>
                                                            _isSubmitting = false,
                                                      );
                                                    }
                                                  }
                                                },
                                          icon: const Icon(
                                            PhosphorIconsRegular.filePdf,
                                            size: 16,
                                          ),
                                          label: const Text('Unduh Invoice PDF'),
                                        ),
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

                                ...(() {
                                  final allClaims = ref
                                          .watch(returnClaimsProvider)
                                          .valueOrNull ??
                                      const [];
                                  final orderClaims = allClaims
                                      .where((c) => c.orderId == order.id)
                                      .toList();
                                  if (orderClaims.isEmpty) {
                                    return const <Widget>[];
                                  }
                                  return <Widget>[
                                    const SizedBox(height: 12),
                                    _SectionCard(
                                      title:
                                          'Retur & Garansi (${orderClaims.length})',
                                      child: Column(
                                        children: [
                                          for (var i = 0;
                                              i < orderClaims.length;
                                              i++) ...[
                                            if (i > 0)
                                              const Divider(height: 16),
                                            InkWell(
                                              onTap: () => context.push(
                                                '/retur/${orderClaims[i].id}',
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          '${orderClaims[i].claimNumber} · ${orderClaims[i].status.label}',
                                                          style: Theme.of(
                                                            context,
                                                          )
                                                              .textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: AppColors
                                                                    .cobalt,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Text(
                                                          '${orderClaims[i].productName} · ${orderClaims[i].resolution.label}',
                                                          style: Theme.of(
                                                            context,
                                                          )
                                                              .textTheme
                                                              .bodySmall,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const Icon(
                                                    PhosphorIconsRegular
                                                        .caretRight,
                                                    size: 16,
                                                    color: AppColors.textMuted,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ];
                                })(),
                              ],
                            ),
                          ),
                        ),

                        // Tombol aksi admin (status berikutnya / verifikasi bayar / batalkan)
                        if (nextActionLabel != null ||
                            order.canAdminConfirmPayment ||
                            order.canAdminCancel)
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
                              child: Row(
                                children: [
                                  if (order.canAdminCancel) ...[
                                    Expanded(
                                      flex: 2,
                                      child: OutlinedButton(
                                        key: const Key('order_cancel_button'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              AppColors.statusDanger,
                                          side: const BorderSide(
                                            color: AppColors.statusDangerBorder,
                                          ),
                                          minimumSize:
                                              const Size(double.infinity, 52),
                                        ),
                                        onPressed: _isSubmitting
                                            ? null
                                            : () => _handleCancelOrder(order),
                                        child: const Text('Batalkan'),
                                      ),
                                    ),
                                    if (nextActionLabel != null ||
                                        order.canAdminConfirmPayment)
                                      const SizedBox(width: 10),
                                  ],
                                  if (order.canAdminConfirmPayment)
                                    Expanded(
                                      flex: 3,
                                      child: FilledButton(
                                        key: const Key(
                                          'order_confirm_payment_button',
                                        ),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.cobalt,
                                          minimumSize:
                                              const Size(double.infinity, 52),
                                        ),
                                        onPressed: _isSubmitting
                                            ? null
                                            : () =>
                                                _handleConfirmPayment(order),
                                        child: _isSubmitting
                                            ? const InlineShimmerPill(
                                                width: 84,
                                                height: 12,
                                              )
                                            : const Text('Verifikasi Bayar'),
                                      ),
                                    )
                                  else if (nextActionLabel != null)
                                    Expanded(
                                      flex: 3,
                                      child: FilledButton(
                                        key: const Key(
                                          'order_next_status_button',
                                        ),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.cobalt,
                                          minimumSize:
                                              const Size(double.infinity, 52),
                                        ),
                                        onPressed: _isSubmitting
                                            ? null
                                            : () => _handleNextStatus(order),
                                        child: _isSubmitting
                                            ? const InlineShimmerPill(
                                                width: 84,
                                                height: 12,
                                              )
                                            : Text(nextActionLabel),
                                      ),
                                    ),
                                ],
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

class _ShipmentTrackingSection extends ConsumerWidget {
  const _ShipmentTrackingSection({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackingAsync = ref.watch(shipmentTrackingProvider(order.id));

    return GungCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lacak Pengiriman',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              IconButton(
                key: const Key('order_refresh_tracking_button'),
                tooltip: 'Muat ulang pelacakan',
                onPressed: () =>
                    ref.read(orderActionsProvider).refreshTracking(order),
                icon: const Icon(
                  PhosphorIconsRegular.arrowsClockwise,
                  size: 18,
                  color: AppColors.cobalt,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          trackingAsync.when(
            loading: () => const TrackingShimmerSkeleton(),
            error: (error, _) => Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.statusDangerBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    error.toString().replaceFirst('Bad state: ', ''),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.statusDanger,
                        ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () =>
                        ref.read(orderActionsProvider).refreshTracking(order),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
            data: (tracking) {
              if (tracking == null) {
                return const SizedBox.shrink();
              }

              final statusColor = tracking.isDelivered
                  ? AppColors.statusSuccess
                  : AppColors.cobalt;
              final statusBg = tracking.isDelivered
                  ? AppColors.statusSuccessBg
                  : AppColors.cobaltSoft;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tracking.status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tracking.isSandbox
                              ? 'Pelacakan Kurir'
                              : (tracking.cached
                                  ? 'Terbaru (Cache)'
                                  : 'Pelacakan Live'),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${tracking.origin} → ${tracking.destination}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < tracking.events.length; i++)
                    _TrackingCheckpointRow(
                      event: tracking.events[i],
                      isFirst: i == 0,
                      isLast: i == tracking.events.length - 1,
                      highlightColor: statusColor,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TrackingCheckpointRow extends StatelessWidget {
  const _TrackingCheckpointRow({
    required this.event,
    required this.isFirst,
    required this.isLast,
    required this.highlightColor,
  });

  final ShipmentTrackingEvent event;
  final bool isFirst;
  final bool isLast;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: BoxDecoration(
                    color: isFirst ? highlightColor : AppColors.border,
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
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              isFirst ? FontWeight.w600 : FontWeight.w400,
                          fontSize: 13,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.location.isNotEmpty
                        ? '${event.date} · ${event.location}'
                        : event.date,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                  ),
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
  const _TrackingInputSheet({
    required this.orderNumber,
    this.items = const [],
    this.productCategory,
    this.initialCourierCode,
    this.initialTrackingNumber,
    this.isEditing = false,
  });

  final String orderNumber;
  final List<OrderItemSnapshot> items;
  final String? productCategory;
  final String? initialCourierCode;
  final String? initialTrackingNumber;
  final bool isEditing;

  @override
  State<_TrackingInputSheet> createState() => _TrackingInputSheetState();
}

class _TrackingInputSheetState extends State<_TrackingInputSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  late String _selectedCourierCode;

  String _generateForCourier(String courierCode) {
    return TrackingGenerator.generate(
      courierCode: courierCode,
      categoryName: widget.productCategory,
      items: widget.items,
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedCourierCode =
        ShippingCourier.fromCode(widget.initialCourierCode).code;
    final initial = (widget.initialTrackingNumber ?? '').trim();
    _controller = TextEditingController(
      text: initial.isNotEmpty
          ? initial
          : _generateForCourier(_selectedCourierCode),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryCode = TrackingGenerator.resolveCategoryCode(
      categoryName: widget.productCategory,
      items: widget.items,
    );
    final courierSpec = TrackingGenerator.specForCourier(_selectedCourierCode);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            widget.isEditing
                ? 'Ubah Kurir & Nomor Resi'
                : 'Kirim Pesanan & Isi Resi',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pilih ekspedisi untuk menghasilkan nomor resi otomatis sesuai kategori produk ($categoryCode) dan format kurir.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('order_courier_dropdown'),
            initialValue: _selectedCourierCode,
            decoration: const InputDecoration(
              labelText: 'Kurir Ekspedisi',
            ),
            items: [
              for (final courier in ShippingCourier.values)
                DropdownMenuItem<String>(
                  value: courier.code,
                  child: Text(courier.label),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedCourierCode = value;
                  final currentText = _controller.text.trim();
                  if (!widget.isEditing ||
                      currentText.isEmpty ||
                      TrackingGenerator.isGeneratedSandboxAwb(currentText)) {
                    _controller.text = _generateForCourier(value);
                  }
                });
              }
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('order_tracking_field'),
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Nomor Resi',
              hintText: 'Contoh: LP-JNE123456-7890',
              helperText: 'Format: $categoryCode · ${courierSpec.formatLabel}',
              helperMaxLines: 2,
              suffixIcon: IconButton(
                key: const Key('order_generate_tracking_button'),
                tooltip: 'Generate ulang nomor resi',
                icon: const Icon(
                  PhosphorIconsRegular.arrowsClockwise,
                  size: 18,
                ),
                onPressed: () {
                  setState(() {
                    _controller.text =
                        _generateForCourier(_selectedCourierCode);
                  });
                },
              ),
            ),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) {
                return 'Nomor resi wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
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
                      Navigator.of(context).pop(
                        _TrackingInputResult(
                          courierCode: _selectedCourierCode,
                          trackingNumber: _controller.text.trim().toUpperCase(),
                        ),
                      );
                    }
                  },
                  child: Text(
                    widget.isEditing ? 'Simpan Resi' : 'Konfirmasi Kirim',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
