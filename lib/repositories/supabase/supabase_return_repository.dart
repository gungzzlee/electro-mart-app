import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_config.dart';
import '../../models/order.dart';
import '../../models/return_claim.dart';
import '../return_repository.dart';

class SupabaseReturnRepository implements ReturnRepository {
  SupabaseReturnRepository(this._client);

  final SupabaseClient _client;

  static const String _selectColumns =
      'id, claim_number, order_id, order_number, user_id, product_id, product_name, product_image, quantity, claimed_items, claim_type, resolution, reason, video_url, evidence_urls, status, return_courier_code, return_courier_name, return_tracking_number, replacement_courier_code, replacement_courier_name, replacement_tracking_number, admin_note, refund_amount, refund_status, refund_reference, refunded_at, warranty_expires_at, created_at, updated_at, profiles:user_id(name)';

  @override
  Future<List<ReturnClaim>> getClaims() async {
    final rows = await _client
        .from('return_claims')
        .select(_selectColumns)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(_mapRow)
        .toList();
  }

  @override
  Future<ReturnClaim?> getClaimById(String id) async {
    final row = await _client
        .from('return_claims')
        .select(_selectColumns)
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> approveClaim(
    String id, {
    required String adminNote,
  }) async {
    final row = await _client
        .from('return_claims')
        .update({
          'status': ReturnClaimStatus.disetujui.label,
          'admin_note': adminNote.trim(),
        })
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> rejectClaim(
    String id, {
    required String adminNote,
  }) async {
    final row = await _client
        .from('return_claims')
        .update({
          'status': ReturnClaimStatus.ditolak.label,
          'admin_note': adminNote.trim(),
        })
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> markReceivedForInspection(
    String id, {
    String? adminNote,
  }) async {
    final payload = <String, dynamic>{
      'status': ReturnClaimStatus.diterimaDiperiksa.label,
    };
    if ((adminNote ?? '').trim().isNotEmpty) {
      payload['admin_note'] = adminNote!.trim();
    }
    final row = await _client
        .from('return_claims')
        .update(payload)
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> shipReplacement(
    String id, {
    required String courierCode,
    required String trackingNumber,
    String? adminNote,
  }) async {
    final awb = trackingNumber.trim().toUpperCase();
    if (awb.length < 5) {
      throw ArgumentError('Nomor resi pengganti minimal 5 karakter.');
    }
    final courier = ShippingCourier.fromCode(courierCode);
    final payload = <String, dynamic>{
      'status': ReturnClaimStatus.penggantiDikirim.label,
      'replacement_courier_code': courier.code,
      'replacement_courier_name': courier.label,
      'replacement_tracking_number': awb,
    };
    if ((adminNote ?? '').trim().isNotEmpty) {
      payload['admin_note'] = adminNote!.trim();
    }
    final row = await _client
        .from('return_claims')
        .update(payload)
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> completeClaim(
    String id, {
    int? refundAmount,
    String? adminNote,
    bool isManualRefund = false,
  }) async {
    final existing = isManualRefund ? await getClaimById(id) : null;
    final payload = <String, dynamic>{
      'status': ReturnClaimStatus.selesai.label,
    };
    if (refundAmount != null && refundAmount >= 0) {
      payload['refund_amount'] = refundAmount;
    }
    if (isManualRefund) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      payload['refund_status'] = 'manual';
      payload['refund_reference'] =
          'CLAIM-${existing?.claimNumber ?? id.substring(0, 8).toUpperCase()}';
      payload['refunded_at'] = nowIso;
    }
    if ((adminNote ?? '').trim().isNotEmpty) {
      payload['admin_note'] = adminNote!.trim();
    }
    final row = await _client
        .from('return_claims')
        .update(payload)
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<ReturnClaim> processMidtransRefund(
    String id, {
    required int amount,
    String? reason,
  }) async {
    final accessToken = _client.auth.currentSession?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError('Sesi admin tidak valid.');
    }

    final uri = Uri.parse('${SupabaseConfig.webApiBaseUrl}/api/payments/midtrans/refund');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      request.write(jsonEncode({
        'claimId': id,
        'amount': amount,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      }));
      final response =
          await request.close().timeout(const Duration(seconds: 25));
      final rawBody =
          await response.transform(utf8.decoder).join().timeout(
                const Duration(seconds: 15),
              );
      Map<String, dynamic>? json;
      try {
        final decoded = jsonDecode(rawBody);
        if (decoded is Map<String, dynamic>) {
          json = decoded;
        }
      } catch (_) {
        json = null;
      }
      final ok =
          response.statusCode >= 200 && response.statusCode < 300 && json?['ok'] == true;
      if (!ok) {
        final msg = (json?['error'] ??
                'Gagal memproses refund Midtrans (HTTP ${response.statusCode}).')
            .toString();
        throw StateError(msg);
      }
    } finally {
      client.close(force: true);
    }

    final updated = await getClaimById(id);
    if (updated == null) {
      throw StateError('Klaim tidak ditemukan setelah pembaruan.');
    }
    return updated;
  }

  ReturnClaim _mapRow(Map<String, dynamic> row) {
    final profile = (row['profiles'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final rawEvidence = (row['evidence_urls'] as List<dynamic>?) ?? const [];
    final rawItems = (row['claimed_items'] as List<dynamic>?) ?? const [];
    final claimedItems = rawItems
        .whereType<Map<String, dynamic>>()
        .map(
          (item) => ClaimedReturnItem(
            productId: (item['productId'] ?? item['product_id'] ?? '').toString(),
            productName:
                (item['productName'] ?? item['product_name'] ?? '').toString(),
            productImage:
                (item['productImage'] ?? item['product_image'] ?? '').toString(),
            unitPrice:
                ((item['unitPrice'] ?? item['unit_price']) as num?)?.toInt() ??
                    0,
            quantity: (item['quantity'] as num?)?.toInt() ?? 1,
          ),
        )
        .where((item) => item.productName.isNotEmpty)
        .toList();

    return ReturnClaim(
      id: row['id'].toString(),
      claimNumber: (row['claim_number'] ?? '').toString(),
      orderId: row['order_id'].toString(),
      orderNumber: (row['order_number'] ?? '').toString(),
      userId: row['user_id'].toString(),
      customerName: (profile['name'] ?? 'Pelanggan').toString(),
      productId: row['product_id']?.toString(),
      productName: (row['product_name'] ?? '').toString(),
      productImage: (row['product_image'] ?? '').toString(),
      quantity: (row['quantity'] as num?)?.toInt() ?? 1,
      claimedItems: claimedItems,
      claimType: ReturnClaimType.fromCode(row['claim_type']?.toString()),
      resolution: ReturnResolution.fromCode(row['resolution']?.toString()),
      reason: (row['reason'] ?? '').toString(),
      videoUrl: row['video_url']?.toString(),
      evidenceUrls: rawEvidence.map((e) => e.toString()).toList(),
      status: ReturnClaimStatus.fromLabel(row['status']?.toString()),
      returnCourierCode: row['return_courier_code']?.toString(),
      returnCourierName: row['return_courier_name']?.toString(),
      returnTrackingNumber: row['return_tracking_number']?.toString(),
      replacementCourierCode: row['replacement_courier_code']?.toString(),
      replacementCourierName: row['replacement_courier_name']?.toString(),
      replacementTrackingNumber: row['replacement_tracking_number']?.toString(),
      adminNote: (row['admin_note'] ?? '').toString(),
      refundAmount: (row['refund_amount'] as num?)?.toInt() ?? 0,
      refundStatus: (row['refund_status'] ?? 'none').toString(),
      refundReference: row['refund_reference']?.toString(),
      refundedAt: DateTime.tryParse((row['refunded_at'] ?? '').toString()),
      warrantyExpiresAt: DateTime.tryParse(
        (row['warranty_expires_at'] ?? '').toString(),
      ),
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((row['updated_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
