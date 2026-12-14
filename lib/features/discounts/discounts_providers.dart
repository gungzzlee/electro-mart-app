import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/discount_campaign.dart';
import '../../models/voucher.dart';
import '../../repositories/repository_providers.dart';
import '../auth/auth_providers.dart';

/// Mengaktifkan sinkronisasi realtime `discount_campaigns` saat admin login.
final discountRealtimeSyncProvider = Provider<void>((ref) {
  if (!ref.watch(useSupabaseBackendProvider)) return;
  final isAuthenticated =
      ref.watch(authProvider.select((s) => s.isAuthenticated));
  if (!isAuthenticated) return;

  final client = ref.watch(supabaseClientProvider);
  Timer? debounceTimer;
  var disposed = false;

  final channel = client
      .channel('admin-discounts-sync')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'discount_campaigns',
        callback: (_) {
          if (disposed) return;
          debounceTimer?.cancel();
          debounceTimer = Timer(const Duration(milliseconds: 120), () {
            if (!disposed) {
              ref.invalidate(discountCampaignsProvider);
            }
          });
        },
      )
      .subscribe((status, [error]) {
        if (error != null) {
          debugPrint('[discountRealtimeSyncProvider] $status: $error');
        }
      });

  ref.onDispose(() {
    disposed = true;
    debounceTimer?.cancel();
    try {
      client.removeChannel(channel);
    } catch (_) {}
  });
});

class DiscountClockNotifier extends StateNotifier<DateTime> {
  DiscountClockNotifier() : super(DateTime.now()) {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      state = DateTime.now();
    });
  }

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Waktu berjalan per detik secara terpusat untuk timer & status diskon realtime.
final AutoDisposeStateNotifierProvider<DiscountClockNotifier, DateTime>
    discountNowProvider =
    StateNotifierProvider.autoDispose<DiscountClockNotifier, DateTime>(
  (ref) => DiscountClockNotifier(),
);

final discountCampaignsProvider =
    FutureProvider.autoDispose<List<DiscountCampaign>>((ref) async {
  return ref.watch(discountRepositoryProvider).getCampaigns();
});

final vouchersProvider =
    FutureProvider.autoDispose<List<Voucher>>((ref) async {
  return ref.watch(voucherRepositoryProvider).getVouchers();
});

class DiscountActionsController {
  DiscountActionsController(this._ref);

  final Ref _ref;

  Future<DiscountCampaign> createCampaign(DiscountInput input) async {
    final created =
        await _ref.read(discountRepositoryProvider).createCampaign(input);
    _ref.invalidate(discountCampaignsProvider);
    return created;
  }

  Future<DiscountCampaign> updateCampaign(
    String id,
    DiscountInput input,
  ) async {
    final updated = await _ref
        .read(discountRepositoryProvider)
        .updateCampaign(id, input);
    _ref.invalidate(discountCampaignsProvider);
    return updated;
  }

  Future<String?> uploadBannerImage(String localPath) {
    return _ref.read(discountRepositoryProvider).uploadBannerImage(localPath);
  }

  Future<DiscountCampaign> setActive(
    String id, {
    required bool isActive,
  }) async {
    final updated = await _ref
        .read(discountRepositoryProvider)
        .setCampaignActive(id, isActive: isActive);
    _ref.invalidate(discountCampaignsProvider);
    return updated;
  }

  Future<void> deleteCampaign(String id) async {
    await _ref.read(discountRepositoryProvider).deleteCampaign(id);
    _ref.invalidate(discountCampaignsProvider);
  }

  Future<int> broadcastPromo({
    required String title,
    required String message,
    String targetRoute = '/',
  }) {
    return _ref.read(notificationRepositoryProvider).broadcastPromo(
          title: title,
          message: message,
          targetRoute: targetRoute,
        );
  }
}

class VoucherActionsController {
  VoucherActionsController(this._ref);

  final Ref _ref;

  Future<Voucher> createVoucher(VoucherInput input) async {
    final created =
        await _ref.read(voucherRepositoryProvider).createVoucher(input);
    _ref.invalidate(vouchersProvider);
    return created;
  }

  Future<Voucher> updateVoucher(String id, VoucherInput input) async {
    final updated = await _ref
        .read(voucherRepositoryProvider)
        .updateVoucher(id, input);
    _ref.invalidate(vouchersProvider);
    return updated;
  }

  Future<Voucher> setActive(String id, {required bool isActive}) async {
    final updated = await _ref
        .read(voucherRepositoryProvider)
        .setVoucherActive(id, isActive: isActive);
    _ref.invalidate(vouchersProvider);
    return updated;
  }

  Future<void> deleteVoucher(String id) async {
    await _ref.read(voucherRepositoryProvider).deleteVoucher(id);
    _ref.invalidate(vouchersProvider);
  }
}

final discountActionsProvider = Provider<DiscountActionsController>((ref) {
  return DiscountActionsController(ref);
});

final voucherActionsProvider = Provider<VoucherActionsController>((ref) {
  return VoucherActionsController(ref);
});
