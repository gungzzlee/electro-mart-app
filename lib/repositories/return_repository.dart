import '../models/order.dart';
import '../models/return_claim.dart';
import 'mock_store.dart';

abstract class ReturnRepository {
  Future<List<ReturnClaim>> getClaims();

  Future<ReturnClaim?> getClaimById(String id);

  Future<ReturnClaim> approveClaim(
    String id, {
    required String adminNote,
  });

  Future<ReturnClaim> rejectClaim(
    String id, {
    required String adminNote,
  });

  Future<ReturnClaim> markReceivedForInspection(
    String id, {
    String? adminNote,
  });

  Future<ReturnClaim> shipReplacement(
    String id, {
    required String courierCode,
    required String trackingNumber,
    String? adminNote,
  });

  Future<ReturnClaim> completeClaim(
    String id, {
    int? refundAmount,
    String? adminNote,
    bool isManualRefund = false,
  });

  Future<ReturnClaim> processMidtransRefund(
    String id, {
    required int amount,
    String? reason,
  });
}

class MockReturnRepository implements ReturnRepository {
  MockReturnRepository(this._store);

  final MockStore _store;

  @override
  Future<List<ReturnClaim>> getClaims() async {
    return List<ReturnClaim>.from(_store.returnClaims)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<ReturnClaim?> getClaimById(String id) async {
    for (final c in _store.returnClaims) {
      if (c.id == id) return c;
    }
    return null;
  }

  ReturnClaim _updateClaim(
    String id,
    ReturnClaim Function(ReturnClaim existing) transform,
  ) {
    final idx = _store.returnClaims.indexWhere((c) => c.id == id);
    if (idx < 0) {
      throw StateError('Pengajuan retur tidak ditemukan.');
    }
    final next = transform(_store.returnClaims[idx]);
    _store.returnClaims[idx] = next;
    return next;
  }

  @override
  Future<ReturnClaim> approveClaim(
    String id, {
    required String adminNote,
  }) async {
    return _updateClaim(
      id,
      (c) => c.copyWith(
        status: ReturnClaimStatus.disetujui,
        adminNote: adminNote.trim(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ReturnClaim> rejectClaim(
    String id, {
    required String adminNote,
  }) async {
    return _updateClaim(
      id,
      (c) => c.copyWith(
        status: ReturnClaimStatus.ditolak,
        adminNote: adminNote.trim(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ReturnClaim> markReceivedForInspection(
    String id, {
    String? adminNote,
  }) async {
    return _updateClaim(
      id,
      (c) => c.copyWith(
        status: ReturnClaimStatus.diterimaDiperiksa,
        adminNote: (adminNote ?? '').trim().isNotEmpty
            ? adminNote!.trim()
            : c.adminNote,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ReturnClaim> shipReplacement(
    String id, {
    required String courierCode,
    required String trackingNumber,
    String? adminNote,
  }) async {
    final courier = ShippingCourier.fromCode(courierCode);
    return _updateClaim(
      id,
      (c) => c.copyWith(
        status: ReturnClaimStatus.penggantiDikirim,
        replacementCourierCode: courier.code,
        replacementCourierName: courier.label,
        replacementTrackingNumber: trackingNumber.trim().toUpperCase(),
        adminNote: (adminNote ?? '').trim().isNotEmpty
            ? adminNote!.trim()
            : c.adminNote,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ReturnClaim> completeClaim(
    String id, {
    int? refundAmount,
    String? adminNote,
    bool isManualRefund = false,
  }) async {
    return _updateClaim(
      id,
      (c) => c.copyWith(
        status: ReturnClaimStatus.selesai,
        refundAmount: refundAmount ?? c.refundAmount,
        refundStatus: isManualRefund ? 'manual' : c.refundStatus,
        refundReference:
            isManualRefund ? 'CLAIM-${c.claimNumber}' : c.refundReference,
        refundedAt: isManualRefund ? DateTime.now() : c.refundedAt,
        adminNote: (adminNote ?? '').trim().isNotEmpty
            ? adminNote!.trim()
            : c.adminNote,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<ReturnClaim> processMidtransRefund(
    String id, {
    required int amount,
    String? reason,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal refund harus lebih dari 0.');
    }
    return _updateClaim(
      id,
      (c) {
        final matchingOrders = _store.orders.where((o) => o.id == c.orderId);
        if (matchingOrders.isNotEmpty) {
          final order = matchingOrders.first;
          if (order.status == OrderStatus.menungguPembayaran ||
              order.status == OrderStatus.dibatalkan) {
            throw StateError('Pesanan belum dibayar atau sudah dibatalkan.');
          }
          if (amount > order.total) {
            throw ArgumentError('Nominal refund melebihi total pembayaran.');
          }
        }
        return c.copyWith(
          status: ReturnClaimStatus.selesai,
          refundAmount: amount,
          refundStatus: 'refunded',
          refundReference: 'CLAIM-${c.claimNumber}',
          refundedAt: DateTime.now(),
          adminNote: reason ?? 'Refund diproses via Midtrans API.',
          updatedAt: DateTime.now(),
        );
      },
    );
  }
}
