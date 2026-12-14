import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/widgets/async_state_view.dart';
import '../../models/admin_notification.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'notifications_providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(unreadNotificationsCountProvider);
    ref.invalidate(notificationsListProvider);
    await ref.read(notificationsListProvider.future);
  }

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    await ref.read(notificationActionsProvider).markAllAsRead();
    if (context.mounted) {
      showGungSnackBar(
        context,
        'Semua notifikasi ditandai sudah dibaca.',
        type: GungSnackBarType.success,
      );
    }
  }

  Future<void> _openBroadcastSheet(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var sending = false;

    final sentCount = await showGungBottomSheet<int>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Broadcast Promo ke Pelanggan',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kirim notifikasi pengumuman atau promo ke seluruh akun pembeli aktif.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Judul Pengumuman',
                  hintText: 'Contoh: Flash Sale Akhir Pekan!',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Judul wajib diisi.' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Isi Pesan Promo',
                  hintText: 'Nikmati potongan ekstra hingga Rp 150.000...',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Pesan wajib diisi.' : null,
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
                              if (!(formKey.currentState?.validate() ?? false)) {
                                return;
                              }
                              setSheetState(() => sending = true);
                              try {
                                final count = await ref
                                    .read(notificationActionsProvider)
                                    .broadcastPromo(
                                      title: titleCtrl.text.trim(),
                                      message: msgCtrl.text.trim(),
                                    );
                                if (ctx.mounted) {
                                  Navigator.of(ctx).pop(count);
                                }
                              } catch (e) {
                                if (ctx.mounted) {
                                  showGungSnackBar(
                                    ctx,
                                    'Gagal mengirim broadcast: $e',
                                    type: GungSnackBarType.error,
                                  );
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setSheetState(() => sending = false);
                                }
                              }
                            },
                      child: Text(sending ? 'Mengirim...' : 'Kirim Broadcast'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    msgCtrl.dispose();
    if (sentCount != null && context.mounted) {
      showGungSnackBar(
        context,
        'Broadcast terkirim ke $sentCount pelanggan aktif.',
        type: GungSnackBarType.success,
      );
    }
  }

  bool _isToday(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    if (_isToday(dt)) {
      return DateFormat('HH:mm').format(local);
    }
    return DateFormat('d MMM, HH:mm', 'id_ID').format(local);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationsRealtimeSyncProvider);
    final notificationsAsync = ref.watch(notificationsListProvider);
    final unreadCount =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Notifikasi',
                subtitle: unreadCount > 0
                    ? '$unreadCount belum dibaca'
                    : 'Semua sudah dibaca',
                showBack: true,
                backButtonKey: const Key('notifications_back_button'),
                actions: [
                  CircleIconButton(
                    key: const Key('notifications_broadcast_button'),
                    icon: PhosphorIconsRegular.megaphone,
                    tooltip: 'Broadcast Promo',
                    onPressed: () => _openBroadcastSheet(context, ref),
                  ),
                  const SizedBox(width: 8),
                  CircleIconButton(
                    key: const Key('notifications_mark_all_read'),
                    icon: PhosphorIconsRegular.checks,
                    tooltip: 'Tandai semua dibaca',
                    isActive: unreadCount > 0,
                    onPressed: unreadCount > 0
                        ? () => _markAllRead(context, ref)
                        : null,
                  ),
                ],
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: () => _refresh(ref),
                  child: notificationsAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(message: 'Memuat notifikasi...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: () => _refresh(ref),
                        ),
                      ],
                    ),
                    data: (notifications) {
                      if (notifications.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            EmptyStateView(
                              icon: PhosphorIconsRegular.bell,
                              title: 'Belum ada notifikasi',
                              description:
                                  'Pembaruan pesanan, chat, stok, dan pelanggan baru akan tampil di sini.',
                            ),
                          ],
                        );
                      }

                      final todayList = notifications
                          .where((n) => _isToday(n.createdAt))
                          .toList();
                      final earlierList = notifications
                          .where((n) => !_isToday(n.createdAt))
                          .toList();

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        children: [
                          if (unreadCount > 0) ...[
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () => _markAllRead(context, ref),
                                icon: Icon(
                                  PhosphorIconsRegular.checks,
                                  size: 16,
                                ),
                                label: const Text('Tandai semua dibaca'),
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          if (todayList.isNotEmpty) ...[
                            Text(
                              'Hari ini',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < todayList.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _NotificationCard(
                                notification: todayList[i],
                                timeLabel: _formatTime(todayList[i].createdAt),
                                onTap: () async {
                                  await ref
                                      .read(notificationActionsProvider)
                                      .markAsRead(todayList[i].id);
                                  if (context.mounted) {
                                    final rawTarget = todayList[i].targetRoute;
                                    final target =
                                        rawTarget == '/' ? '/dashboard' : rawTarget;
                                    if (target.startsWith('/chat') ||
                                        target.startsWith('/retur')) {
                                      context.push(target);
                                    } else {
                                      context.go(target);
                                    }
                                  }
                                },
                              ),
                            ],
                          ],
                          if (earlierList.isNotEmpty) ...[
                            SizedBox(height: todayList.isNotEmpty ? 20 : 4),
                            Text(
                              'Sebelumnya',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 10),
                            for (var i = 0; i < earlierList.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _NotificationCard(
                                notification: earlierList[i],
                                timeLabel:
                                    _formatTime(earlierList[i].createdAt),
                                onTap: () async {
                                  await ref
                                      .read(notificationActionsProvider)
                                      .markAsRead(earlierList[i].id);
                                  if (context.mounted) {
                                    final rawTarget = earlierList[i].targetRoute;
                                    final target =
                                        rawTarget == '/' ? '/dashboard' : rawTarget;
                                    if (target.startsWith('/chat') ||
                                        target.startsWith('/retur')) {
                                      context.push(target);
                                    } else {
                                      context.go(target);
                                    }
                                  }
                                },
                              ),
                            ],
                          ],
                        ],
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

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.timeLabel,
    required this.onTap,
  });

  final AdminNotification notification;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = _styleForType(notification.type);
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: style.bg,
            shape: BoxShape.circle,
          ),
          child: Icon(style.icon, color: style.color, size: 19),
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
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: notification.isRead
                                ? FontWeight.w400
                                : FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!notification.isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.cobalt,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                notification.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Text(
                '$timeLabel · ${notification.type.label}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
              ),
            ],
          ),
        ),
      ],
    );

    if (!notification.isRead) {
      return GungBlueGlassCard(
        key: Key('notif_card_${notification.id}'),
        padding: const EdgeInsets.all(15),
        onTap: onTap,
        child: content,
      );
    }

    return GungCard(
      key: Key('notif_card_${notification.id}'),
      padding: const EdgeInsets.all(15),
      opacity: 0.74,
      onTap: onTap,
      child: content,
    );
  }

  ({IconData icon, Color color, Color bg}) _styleForType(
    NotificationType type,
  ) {
    switch (type) {
      case NotificationType.orderNew:
        return (
          icon: PhosphorIconsRegular.receipt,
          color: AppColors.cobalt,
          bg: AppColors.cobaltSoft,
        );
      case NotificationType.orderPaid:
        return (
          icon: PhosphorIconsRegular.wallet,
          color: AppColors.statusSuccess,
          bg: AppColors.statusSuccessBg,
        );
      case NotificationType.orderCancelled:
        return (
          icon: PhosphorIconsRegular.xCircle,
          color: AppColors.statusDanger,
          bg: AppColors.statusDangerBg,
        );
      case NotificationType.chatNew:
        return (
          icon: PhosphorIconsRegular.chatCircleDots,
          color: AppColors.cobalt,
          bg: AppColors.cobaltSoft,
        );
      case NotificationType.stockLow:
        return (
          icon: PhosphorIconsRegular.warning,
          color: AppColors.statusPending,
          bg: AppColors.statusPendingBg,
        );
      case NotificationType.customerNew:
        return (
          icon: PhosphorIconsRegular.userPlus,
          color: AppColors.cobalt,
          bg: AppColors.cobaltSoft,
        );
      case NotificationType.returnNew:
        return (
          icon: PhosphorIconsRegular.arrowCounterClockwise,
          color: AppColors.statusPending,
          bg: AppColors.statusPendingBg,
        );
      case NotificationType.promoBroadcast:
        return (
          icon: PhosphorIconsRegular.megaphone,
          color: AppColors.cobalt,
          bg: AppColors.cobaltSoft,
        );
    }
  }
}
