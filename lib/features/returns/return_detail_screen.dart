import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formatters.dart';
import '../../core/tracking_generator.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/order.dart';
import '../../models/return_claim.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../chat/chat_providers.dart';
import 'returns_providers.dart';

class ReturnDetailScreen extends ConsumerStatefulWidget {
  const ReturnDetailScreen({
    super.key,
    required this.claimId,
  });

  final String claimId;

  @override
  ConsumerState<ReturnDetailScreen> createState() => _ReturnDetailScreenState();
}

class _ReturnDetailScreenState extends ConsumerState<ReturnDetailScreen> {
  bool _submitting = false;

  Future<void> _openApproveSheet(ReturnClaim claim) async {
    final controller = TextEditingController(
      text:
          'Retur disetujui. Silakan kirim unit ke Gudang GUNG MART (Jl. Sudirman No. 88, Jakarta Selatan) dengan kemasan aman, lalu input nomor resi di halaman pesanan.',
    );

    final confirmed = await showGungBottomSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Setujui Pengajuan Retur?',
            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tulis alamat pengembalian dan instruksi packing untuk pembeli.',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Instruksi / Alamat Retur',
            ),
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
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Setujui Retur'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final note = controller.text.trim();
    controller.dispose();
    if (confirmed != true) return;
    if (note.isEmpty) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Masukkan instruksi / alamat retur terlebih dahulu.',
          type: GungSnackBarType.error,
        );
      }
      return;
    }

    await _runAction(
      () => ref
          .read(returnActionsProvider)
          .approveClaim(claim.id, adminNote: note),
      'Pengajuan retur disetujui. Pembeli diberi tahu untuk mengirim barang.',
    );
  }

  Future<void> _openRejectSheet(ReturnClaim claim) async {
    final controller = TextEditingController();
    final confirmed = await showGungBottomSheet<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tolak Pengajuan Klaim?',
            style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Jelaskan alasan penolakan dengan jelas kepada pelanggan.',
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Alasan Penolakan',
              hintText: 'Contoh: Segel garansi rusak atau melewati batas waktu...',
            ),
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
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.statusDanger,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Tolak Klaim'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final note = controller.text.trim();
    controller.dispose();
    if (confirmed != true) return;
    if (note.isEmpty) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Masukkan alasan penolakan terlebih dahulu.',
          type: GungSnackBarType.error,
        );
      }
      return;
    }

    await _runAction(
      () =>
          ref.read(returnActionsProvider).rejectClaim(claim.id, adminNote: note),
      'Pengajuan klaim ditolak.',
    );
  }

  String _generateReplacementAwb(String courierCode, ReturnClaim claim) {
    return TrackingGenerator.generate(
      courierCode: courierCode,
      items: [
        OrderItemSnapshot(
          productId: claim.productId ?? '',
          slug: slugify(claim.productName),
          name: claim.productName,
          price: 0,
          image: claim.productImage,
          quantity: claim.quantity,
        ),
      ],
    );
  }

  Future<void> _openShipReplacementSheet(ReturnClaim claim) async {
    var selectedCourier = ShippingCourier.jne;
    final awbController = TextEditingController(
      text: _generateReplacementAwb(selectedCourier.code, claim),
    );
    final noteController = TextEditingController(
      text: 'Unit pengganti / hasil servis telah dikirim ke alamat Anda.',
    );

    final confirmed = await showGungBottomSheet<bool>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Kirim Unit Pengganti / Servis',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ShippingCourier>(
              initialValue: selectedCourier,
              decoration: const InputDecoration(labelText: 'Ekspedisi'),
              items: [
                for (final c in ShippingCourier.values)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (next) {
                if (next == null) return;
                setSheetState(() {
                  selectedCourier = next;
                  awbController.text = _generateReplacementAwb(next.code, claim);
                });
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: awbController,
              decoration: InputDecoration(
                labelText: 'Nomor Resi Pengganti',
                suffixIcon: IconButton(
                  tooltip: 'Buat resi baru',
                  icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
                  onPressed: () {
                    awbController.text =
                        _generateReplacementAwb(selectedCourier.code, claim);
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan Pengiriman'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Kirim Unit Pengganti'),
            ),
          ],
        ),
      ),
    );

    final awb = awbController.text.trim();
    final note = noteController.text.trim();
    awbController.dispose();
    noteController.dispose();

    if (confirmed != true) return;
    if (awb.length < 5) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Nomor resi pengganti minimal 5 karakter.',
          type: GungSnackBarType.error,
        );
      }
      return;
    }

    await _runAction(
      () => ref.read(returnActionsProvider).shipReplacement(
            claim.id,
            courierCode: selectedCourier.code,
            trackingNumber: awb,
            adminNote: note,
          ),
      'Resi unit pengganti berhasil dikirim ke pembeli.',
    );
  }

  Future<void> _runAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await action();
      if (mounted) {
        showGungSnackBar(
          context,
          successMessage,
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memproses: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(returnRealtimeSyncProvider);
    final claimAsync = ref.watch(returnDetailProvider(widget.claimId));

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: claimAsync.when(
            loading: () => const Column(
              children: [
                GungPageHeader(title: 'Detail Retur', showBack: true),
                Expanded(
                  child: LoadingStateView(
                    message: 'Memuat detail klaim...',
                    variant: LoadingSkeletonVariant.detail,
                  ),
                ),
              ],
            ),
            error: (e, _) => Column(
              children: [
                const GungPageHeader(title: 'Detail Retur', showBack: true),
                Expanded(
                  child: ErrorStateView(
                    message: e.toString(),
                    onRetry: () =>
                        ref.invalidate(returnDetailProvider(widget.claimId)),
                  ),
                ),
              ],
            ),
            data: (claim) {
              if (claim == null) {
                return const Column(
                  children: [
                    GungPageHeader(title: 'Detail Retur', showBack: true),
                    Expanded(
                      child: EmptyStateView(
                        icon: PhosphorIconsRegular.arrowCounterClockwise,
                        title: 'Pengajuan tidak ditemukan',
                        description: 'Data retur atau garansi tidak tersedia.',
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  GungPageHeader(
                    title: claim.claimNumber,
                    subtitle: '${claim.claimType.label} · ${claim.status.label}',
                    showBack: true,
                    actions: [
                      CircleIconButton(
                        icon: PhosphorIconsRegular.chatCircleDots,
                        tooltip: 'Chat Pelanggan',
                        onPressed: _submitting
                            ? null
                            : () async {
                                setState(() => _submitting = true);
                                try {
                                  final thread = await ref
                                      .read(chatActionsProvider)
                                      .openThreadForCustomer(
                                        customerId: claim.userId,
                                        relatedOrderId: claim.orderId,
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
                                    setState(() => _submitting = false);
                                  }
                                }
                              },
                      ),
                    ],
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.cobalt,
                      onRefresh: () async {
                        ref.invalidate(returnDetailProvider(widget.claimId));
                        await ref.read(
                          returnDetailProvider(widget.claimId).future,
                        );
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                      children: [
                        // Daftar Produk yang Diklaim & Pesanan
                        GungBlueGlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${claim.customerName} · ${claim.effectiveItems.length} produk (${claim.quantity} unit)',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => context.push(
                                      '/pesanan/${claim.orderId}',
                                    ),
                                    child: Text(
                                      'Lihat ${claim.orderNumber} →',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.cobalt,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (var i = 0;
                                  i < claim.effectiveItems.length;
                                  i++) ...[
                                if (i > 0) const Divider(height: 14),
                                Row(
                                  children: [
                                    ProductImage(
                                      source:
                                          claim.effectiveItems[i].productImage,
                                      width: 48,
                                      height: 48,
                                      borderRadius: 12,
                                      cacheWidth: 160,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            claim.effectiveItems[i].productName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            '${claim.effectiveItems[i].quantity} unit'
                                            '${claim.effectiveItems[i].unitPrice > 0 ? ' · ${formatRupiah(claim.effectiveItems[i].unitPrice)}' : ''}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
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

                        // Detail Keluhan & Solusi
                        GungBlueGlassCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Keluhan & Solusi Diminta',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Jenis: ${claim.claimType.label}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                'Solusi: ${claim.resolution.label}'
                                '${claim.refundAmount > 0 ? ' (${formatRupiah(claim.refundAmount)})' : ''}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.cobalt,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              if (claim.warrantyExpiresAt != null)
                                Text(
                                  'Masa garansi s.d. ${formatTanggalSingkatID(claim.warrantyExpiresAt!)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              const SizedBox(height: 10),
                              Text(
                                claim.reason,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (claim.videoUrl != null &&
                                  claim.videoUrl!.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.cobaltSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.cobaltBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        PhosphorIconsFill.videoCamera,
                                        color: AppColors.cobalt,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Video Unboxing Pembeli',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.cobalt,
                                                  ),
                                            ),
                                            Text(
                                              'Ketuk untuk memutar video bukti',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      FilledButton(
                                        onPressed: () async {
                                          final uri = Uri.tryParse(
                                            claim.videoUrl ?? '',
                                          );
                                          if (uri == null || !uri.hasScheme) {
                                            if (context.mounted) {
                                              showGungSnackBar(
                                                context,
                                                'Tautan video bukti tidak valid.',
                                                type: GungSnackBarType.error,
                                              );
                                            }
                                            return;
                                          }
                                          try {
                                            final canOpen = await canLaunchUrl(uri);
                                            if (!canOpen) {
                                              if (context.mounted) {
                                                showGungSnackBar(
                                                  context,
                                                  'Tidak ada aplikasi untuk memutar video.',
                                                  type: GungSnackBarType.error,
                                                );
                                              }
                                              return;
                                            }
                                            await launchUrl(
                                              uri,
                                              mode: LaunchMode.externalApplication,
                                            );
                                          } catch (e) {
                                            if (context.mounted) {
                                              showGungSnackBar(
                                                context,
                                                'Gagal memutar video: $e',
                                                type: GungSnackBarType.error,
                                              );
                                            }
                                          }
                                        },
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.cobalt,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                        ),
                                        child: const Text('Putar'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (claim.evidenceUrls.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  'Foto Pendukung (${claim.evidenceUrls.length})',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 84,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: claim.evidenceUrls.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (_, idx) => ProductImage(
                                      source: claim.evidenceUrls[idx],
                                      width: 84,
                                      height: 84,
                                      borderRadius: 12,
                                      cacheWidth: 240,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Info Resi Retur & Pengganti
                        if (claim.returnTrackingNumber != null ||
                            claim.replacementTrackingNumber != null ||
                            claim.adminNote.isNotEmpty ||
                            (claim.resolution == ReturnResolution.refund &&
                                claim.refundStatus != 'none'))
                          GungBlueGlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Logistik, Refund & Catatan Admin',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                if (claim.resolution ==
                                        ReturnResolution.refund &&
                                    claim.refundStatus != 'none') ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: claim.refundStatus == 'refunded'
                                          ? AppColors.statusSuccessBg
                                          : AppColors.statusPendingBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      claim.refundStatus == 'refunded'
                                          ? 'Refund Otomatis Midtrans Berhasil (${formatRupiah(claim.refundAmount)})${claim.refundReference != null ? ' · Ref: ${claim.refundReference}' : ''}'
                                          : 'Status Refund: ${claim.refundStatus}${claim.refundReference != null ? ' · Ref: ${claim.refundReference}' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color:
                                                claim.refundStatus == 'refunded'
                                                    ? AppColors.statusSuccess
                                                    : AppColors.statusPending,
                                          ),
                                    ),
                                  ),
                                ],
                                if (claim.adminNote.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    claim.adminNote,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                if (claim.returnTrackingNumber != null) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Resi Retur Pembeli: ${claim.returnCourierName ?? '-'} · ${claim.returnTrackingNumber}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                                if (claim.replacementTrackingNumber != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Resi Unit Pengganti: ${claim.replacementCourierName ?? '-'} · ${claim.replacementTrackingNumber}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.statusSuccess,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                      ),
                    ),
                  ),

                  // Action Bar Bawah sesuai status
                  if (claim.isOpen)
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        border: const Border(
                          top: BorderSide(color: AppColors.cardBorder),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: _buildActionButtons(claim),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(ReturnClaim claim) {
    switch (claim.status) {
      case ReturnClaimStatus.diajukan:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting ? null : () => _openRejectSheet(claim),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.statusDanger,
                  side: const BorderSide(color: AppColors.statusDangerBorder),
                ),
                child: const Text('Tolak'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _submitting ? null : () => _openApproveSheet(claim),
                child: const Text('Setujui Retur'),
              ),
            ),
          ],
        );

      case ReturnClaimStatus.disetujui:
      case ReturnClaimStatus.barangDikirimPembeli:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submitting
                ? null
                : () => _runAction(
                      () => ref
                          .read(returnActionsProvider)
                          .markReceivedForInspection(claim.id),
                      'Barang retur ditandai diterima & sedang diperiksa.',
                    ),
            child: const Text('Tandai Barang Retur Diterima'),
          ),
        );

      case ReturnClaimStatus.diterimaDiperiksa:
        if (claim.resolution == ReturnResolution.refund) {
          return Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => _runAction(
                            () => ref.read(returnActionsProvider).completeClaim(
                                  claim.id,
                                  isManualRefund: true,
                                  adminNote:
                                      'Pengembalian dana sebesar ${formatRupiah(claim.refundAmount)} telah diproses via transfer manual.',
                                ),
                            'Refund manual berhasil diselesaikan.',
                          ),
                  child: const Text('Manual'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _submitting
                      ? null
                      : () => _runAction(
                            () => ref
                                .read(returnActionsProvider)
                                .processMidtransRefund(
                                  claim.id,
                                  amount: claim.refundAmount,
                                  reason: claim.reason,
                                ),
                            'Refund otomatis Midtrans berhasil diproses.',
                          ),
                  child: Text(
                    'Auto-Refund (${formatRupiah(claim.refundAmount)})',
                  ),
                ),
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => _runAction(
                          () => ref.read(returnActionsProvider).completeClaim(
                                claim.id,
                                adminNote: 'Klaim garansi selesai diproses.',
                              ),
                          'Klaim selesai tanpa kirim ulang.',
                        ),
                child: const Text('Selesaikan'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _submitting
                    ? null
                    : () => _openShipReplacementSheet(claim),
                child: const Text('Kirim Pengganti'),
              ),
            ),
          ],
        );

      case ReturnClaimStatus.penggantiDikirim:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submitting
                ? null
                : () => _runAction(
                      () => ref.read(returnActionsProvider).completeClaim(
                            claim.id,
                            adminNote: 'Unit pengganti telah selesai diterima.',
                          ),
                      'Pengajuan retur & garansi ditandai selesai.',
                    ),
            child: const Text('Tandai Retur Selesai'),
          ),
        );

      case ReturnClaimStatus.selesai:
      case ReturnClaimStatus.ditolak:
        return const SizedBox.shrink();
    }
  }
}
