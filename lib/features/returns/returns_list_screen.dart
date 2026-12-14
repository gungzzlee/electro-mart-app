import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/report_exporter.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/return_claim.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'returns_providers.dart';

enum _ReturnFilterTab {
  all('Semua'),
  waiting('Menunggu'),
  inProgress('Diproses'),
  done('Selesai'),
  rejected('Ditolak');

  const _ReturnFilterTab(this.label);
  final String label;
}

class ReturnsListScreen extends ConsumerStatefulWidget {
  const ReturnsListScreen({super.key});

  @override
  ConsumerState<ReturnsListScreen> createState() => _ReturnsListScreenState();
}

class _ReturnsListScreenState extends ConsumerState<ReturnsListScreen> {
  _ReturnFilterTab _filter = _ReturnFilterTab.all;
  bool _isExporting = false;

  Future<void> _exportClaims(List<ReturnClaim> list, {required bool asPdf}) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
      final bytes = asPdf
          ? ReportExporter.buildReturnsReportPdf(list)
          : ReportExporter.buildReturnsReportCsv(list);
      final saved = await ReportExporter.saveAndShareFile(
        bytes: bytes,
        fileName: asPdf
            ? 'laporan_retur_gungmart_$stamp.pdf'
            : 'laporan_retur_gungmart_$stamp.csv',
        mimeType: asPdf ? 'application/pdf' : 'text/csv',
      );
      if (mounted) {
        showGungSnackBar(
          context,
          'Rekap retur ${asPdf ? 'PDF' : 'CSV'} disimpan ($saved).',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal mengekspor rekap retur: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(returnClaimsProvider);
    await ref.read(returnClaimsProvider.future);
  }

  List<ReturnClaim> _applyFilter(List<ReturnClaim> all) {
    return all.where((c) {
      switch (_filter) {
        case _ReturnFilterTab.all:
          return true;
        case _ReturnFilterTab.waiting:
          return c.status == ReturnClaimStatus.diajukan;
        case _ReturnFilterTab.inProgress:
          return c.status == ReturnClaimStatus.disetujui ||
              c.status == ReturnClaimStatus.barangDikirimPembeli ||
              c.status == ReturnClaimStatus.diterimaDiperiksa ||
              c.status == ReturnClaimStatus.penggantiDikirim;
        case _ReturnFilterTab.done:
          return c.status == ReturnClaimStatus.selesai;
        case _ReturnFilterTab.rejected:
          return c.status == ReturnClaimStatus.ditolak;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(returnRealtimeSyncProvider);
    final claimsAsync = ref.watch(returnClaimsProvider);

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const GungPageHeader(
                title: 'Retur & Garansi',
                subtitle: 'Pengembalian barang rusak & klaim garansi',
                showBack: true,
                backButtonKey: Key('returns_back_button'),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final tab in _ReturnFilterTab.values) ...[
                      FilterCapsuleChip(
                        label: tab.label,
                        selected: _filter == tab,
                        onTap: () => setState(() => _filter = tab),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (claimsAsync.valueOrNull != null &&
                  claimsAsync.valueOrNull!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Rekap Retur (${claimsAsync.valueOrNull!.length} klaim)',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () => _exportClaims(
                                  claimsAsync.valueOrNull ?? const [],
                                  asPdf: false,
                                ),
                        icon: const Icon(PhosphorIconsRegular.fileCsv, size: 15),
                        label: const Text('CSV'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _isExporting
                            ? null
                            : () => _exportClaims(
                                  claimsAsync.valueOrNull ?? const [],
                                  asPdf: true,
                                ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.cobalt,
                        ),
                        icon: const Icon(PhosphorIconsRegular.filePdf, size: 15),
                        label: Text(_isExporting ? '...' : 'PDF'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: _refresh,
                  child: claimsAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(
                          message: 'Memuat pengajuan retur & garansi...',
                        ),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: _refresh,
                        ),
                      ],
                    ),
                    data: (claims) {
                      final filtered = _applyFilter(claims);
                      if (filtered.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          children: const [
                            SizedBox(height: 80),
                            EmptyStateView(
                              icon: PhosphorIconsRegular.arrowCounterClockwise,
                              title: 'Belum ada pengajuan retur',
                              description:
                                  'Pengajuan barang rusak atau klaim garansi dari pembeli akan muncul di sini.',
                            ),
                          ],
                        );
                      }

                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 28,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final claim = filtered[index];
                          return _ReturnClaimTile(
                            claim: claim,
                            onTap: () => context.push('/retur/${claim.id}'),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReturnClaimTile extends StatelessWidget {
  const _ReturnClaimTile({
    required this.claim,
    required this.onTap,
  });

  final ReturnClaim claim;
  final VoidCallback onTap;

  (Color bg, Color text, Color border) _statusStyle(ReturnClaimStatus s) {
    switch (s) {
      case ReturnClaimStatus.diajukan:
        return (
          AppColors.statusPendingBg,
          AppColors.statusPending,
          AppColors.statusPendingBorder,
        );
      case ReturnClaimStatus.disetujui:
      case ReturnClaimStatus.barangDikirimPembeli:
      case ReturnClaimStatus.diterimaDiperiksa:
      case ReturnClaimStatus.penggantiDikirim:
        return (
          AppColors.cobaltSoft,
          AppColors.cobalt,
          AppColors.cobaltBorder,
        );
      case ReturnClaimStatus.selesai:
        return (
          AppColors.statusSuccessBg,
          AppColors.statusSuccess,
          AppColors.statusSuccessBorder,
        );
      case ReturnClaimStatus.ditolak:
        return (
          AppColors.statusDangerBg,
          AppColors.statusDanger,
          AppColors.statusDangerBorder,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, text, border) = _statusStyle(claim.status);

    return GungBlueGlassCard(
      key: Key('return_claim_${claim.id}'),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductImage(
            source: claim.productImage,
            width: 56,
            height: 56,
            borderRadius: 14,
            cacheWidth: 160,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        claim.claimNumber,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        claim.status.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  claim.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${claim.customerName} · ${claim.orderNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        claim.claimType.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cobaltSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        claim.resolution.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.cobalt,
                        ),
                      ),
                    ),
                    if (claim.videoUrl != null && claim.videoUrl!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusSuccessBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Video Unboxing',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusSuccess,
                          ),
                        ),
                      ),
                    Text(
                      formatTanggalSingkatID(claim.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
