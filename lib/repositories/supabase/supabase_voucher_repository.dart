import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/voucher.dart';
import '../voucher_repository.dart';

class SupabaseVoucherRepository implements VoucherRepository {
  SupabaseVoucherRepository(this._client);

  final SupabaseClient _client;

  static const String _columns =
      'id, code, title, description, discount_type, discount_value, max_discount, min_subtotal, quota, used_count, starts_at, ends_at, is_active';

  Voucher _mapRow(Map<String, dynamic> row) {
    return Voucher(
      id: row['id'].toString(),
      code: (row['code'] ?? '').toString().toUpperCase(),
      title: (row['title'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      discountType: VoucherDiscountType.fromCode(row['discount_type']?.toString()),
      discountValue: (row['discount_value'] as num?)?.toInt() ?? 0,
      maxDiscount: (row['max_discount'] as num?)?.toInt(),
      minSubtotal: (row['min_subtotal'] as num?)?.toInt() ?? 0,
      quota: (row['quota'] as num?)?.toInt(),
      usedCount: (row['used_count'] as num?)?.toInt() ?? 0,
      startsAt: DateTime.tryParse((row['starts_at'] ?? '').toString()) ?? DateTime.now(),
      endsAt: DateTime.tryParse((row['ends_at'] ?? '').toString()) ??
          DateTime.now().add(const Duration(days: 7)),
      isActive: row['is_active'] == true,
    );
  }

  @override
  Future<List<Voucher>> getVouchers() async {
    final rows = await _client
        .from('vouchers')
        .select(_columns)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(_mapRow)
        .toList();
  }

  @override
  Future<Voucher> createVoucher(VoucherInput input) async {
    final code = input.code.trim().toUpperCase();
    if (code.length < 3) {
      throw ArgumentError('Kode voucher minimal 3 karakter.');
    }
    final title = input.title.trim();
    if (title.isEmpty) {
      throw ArgumentError('Judul voucher wajib diisi.');
    }
    if (input.discountValue <= 0) {
      throw ArgumentError('Nilai potongan voucher harus lebih dari 0.');
    }
    if (input.discountType == VoucherDiscountType.percent &&
        input.discountValue > 100) {
      throw ArgumentError('Persentase voucher maksimal 100%.');
    }
    if (input.minSubtotal < 0) {
      throw ArgumentError('Minimal belanja tidak boleh negatif.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Tanggal berakhir harus setelah tanggal mulai.');
    }

    final row = await _client
        .from('vouchers')
        .insert({
          'code': code,
          'title': title,
          'description': input.description.trim(),
          'discount_type': input.discountType.code,
          'discount_value': input.discountValue,
          'max_discount': input.maxDiscount,
          'min_subtotal': input.minSubtotal,
          'quota': input.quota,
          'starts_at': input.startsAt.toUtc().toIso8601String(),
          'ends_at': input.endsAt.toUtc().toIso8601String(),
          'is_active': input.isActive,
        })
        .select(_columns)
        .single();

    return _mapRow(row);
  }

  @override
  Future<Voucher> updateVoucher(String id, VoucherInput input) async {
    final code = input.code.trim().toUpperCase();
    if (code.length < 3) {
      throw ArgumentError('Kode voucher minimal 3 karakter.');
    }
    final title = input.title.trim();
    if (title.isEmpty) {
      throw ArgumentError('Judul voucher wajib diisi.');
    }
    if (input.discountValue <= 0) {
      throw ArgumentError('Nilai potongan voucher harus lebih dari 0.');
    }
    if (input.discountType == VoucherDiscountType.percent &&
        input.discountValue > 100) {
      throw ArgumentError('Persentase voucher maksimal 100%.');
    }
    if (input.minSubtotal < 0) {
      throw ArgumentError('Minimal belanja tidak boleh negatif.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Tanggal berakhir harus setelah tanggal mulai.');
    }

    final row = await _client
        .from('vouchers')
        .update({
          'code': code,
          'title': title,
          'description': input.description.trim(),
          'discount_type': input.discountType.code,
          'discount_value': input.discountValue,
          'max_discount': input.maxDiscount,
          'min_subtotal': input.minSubtotal,
          'quota': input.quota,
          'starts_at': input.startsAt.toUtc().toIso8601String(),
          'ends_at': input.endsAt.toUtc().toIso8601String(),
          'is_active': input.isActive,
        })
        .eq('id', id)
        .select(_columns)
        .single();

    return _mapRow(row);
  }

  @override
  Future<Voucher> setVoucherActive(String id, {required bool isActive}) async {
    final row = await _client
        .from('vouchers')
        .update({'is_active': isActive})
        .eq('id', id)
        .select(_columns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<void> deleteVoucher(String id) async {
    await _client.from('vouchers').delete().eq('id', id);
  }
}
