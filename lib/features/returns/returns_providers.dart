import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/return_claim.dart';
import '../../repositories/repository_providers.dart';
import '../auth/auth_providers.dart';

/// Mengaktifkan sinkronisasi realtime `return_claims` saat admin login.
final returnRealtimeSyncProvider = Provider<void>((ref) {
  if (!ref.watch(useSupabaseBackendProvider)) return;
  final isAuthenticated =
      ref.watch(authProvider.select((s) => s.isAuthenticated));
  if (!isAuthenticated) return;

  final client = ref.watch(supabaseClientProvider);
  final pendingIds = <String>{};
  Timer? debounceTimer;
  var disposed = false;

  final channel = client
      .channel('admin-returns-sync')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'return_claims',
        callback: (payload) {
          if (disposed) return;
          final claimId =
              (payload.newRecord['id'] ?? payload.oldRecord['id'])?.toString();
          if (claimId != null && claimId.isNotEmpty) {
            pendingIds.add(claimId);
          }
          debounceTimer?.cancel();
          debounceTimer = Timer(const Duration(milliseconds: 140), () {
            if (disposed) return;
            ref.invalidate(returnClaimsProvider);
            final ids = pendingIds.toList();
            pendingIds.clear();
            for (final id in ids) {
              ref.invalidate(returnDetailProvider(id));
            }
          });
        },
      )
      .subscribe((status, [error]) {
        if (error != null) {
          debugPrint('[returnRealtimeSyncProvider] $status: $error');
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

final returnClaimsProvider =
    FutureProvider.autoDispose<List<ReturnClaim>>((ref) async {
  return ref.watch(returnRepositoryProvider).getClaims();
});

final openReturnsCountProvider = Provider.autoDispose<int>((ref) {
  final claims = ref.watch(returnClaimsProvider).valueOrNull ?? const [];
  return claims.where((c) => c.isOpen).length;
});

final returnDetailProvider =
    FutureProvider.autoDispose.family<ReturnClaim?, String>((ref, id) async {
  return ref.watch(returnRepositoryProvider).getClaimById(id);
});

class ReturnActionsController {
  ReturnActionsController(this._ref);

  final Ref _ref;

  void _invalidate(String id) {
    _ref.invalidate(returnClaimsProvider);
    _ref.invalidate(returnDetailProvider(id));
  }

  Future<ReturnClaim> approveClaim(
    String id, {
    required String adminNote,
  }) async {
    final updated = await _ref
        .read(returnRepositoryProvider)
        .approveClaim(id, adminNote: adminNote);
    _invalidate(id);
    return updated;
  }

  Future<ReturnClaim> rejectClaim(
    String id, {
    required String adminNote,
  }) async {
    final updated = await _ref
        .read(returnRepositoryProvider)
        .rejectClaim(id, adminNote: adminNote);
    _invalidate(id);
    return updated;
  }

  Future<ReturnClaim> markReceivedForInspection(
    String id, {
    String? adminNote,
  }) async {
    final updated = await _ref
        .read(returnRepositoryProvider)
        .markReceivedForInspection(id, adminNote: adminNote);
    _invalidate(id);
    return updated;
  }

  Future<ReturnClaim> shipReplacement(
    String id, {
    required String courierCode,
    required String trackingNumber,
    String? adminNote,
  }) async {
    final updated = await _ref.read(returnRepositoryProvider).shipReplacement(
          id,
          courierCode: courierCode,
          trackingNumber: trackingNumber,
          adminNote: adminNote,
        );
    _invalidate(id);
    return updated;
  }

  Future<ReturnClaim> completeClaim(
    String id, {
    int? refundAmount,
    String? adminNote,
    bool isManualRefund = false,
  }) async {
    final updated = await _ref.read(returnRepositoryProvider).completeClaim(
          id,
          refundAmount: refundAmount,
          adminNote: adminNote,
          isManualRefund: isManualRefund,
        );
    _invalidate(id);
    return updated;
  }

  Future<ReturnClaim> processMidtransRefund(
    String id, {
    required int amount,
    String? reason,
  }) async {
    final updated = await _ref.read(returnRepositoryProvider).processMidtransRefund(
          id,
          amount: amount,
          reason: reason,
        );
    _invalidate(id);
    return updated;
  }
}

final returnActionsProvider = Provider<ReturnActionsController>((ref) {
  return ReturnActionsController(ref);
});
