import 'dart:math';

import '../models/order.dart';

class CourierResiSpec {
  const CourierResiSpec({
    required this.courierCode,
    required this.prefixTag,
    required this.numericDigits,
    required this.suffixDigits,
    required this.formatLabel,
  });

  final String courierCode;
  final String prefixTag;
  final int numericDigits;
  final int suffixDigits;
  final String formatLabel;
}

/// Generator nomor resi otomatis berdasarkan kategori produk dan format kurir.
class TrackingGenerator {
  static final Random _random = Random();

  static const Set<String> categoryPrefixes = {
    'LP',
    'PC',
    'HP',
    'AU',
    'ST',
    'AK',
    'WR',
    'EL',
  };

  static final RegExp generatedAwbPattern = RegExp(
    r'^(LP|PC|HP|AU|ST|AK|WR|EL)-[A-Z0-9]+-[A-Z0-9]+$',
  );

  static bool isGeneratedSandboxAwb(String awb) {
    return generatedAwbPattern.hasMatch(awb.trim().toUpperCase());
  }

  static String resolveCategoryCode({
    String? categoryName,
    List<OrderItemSnapshot> items = const [],
  }) {
    final normalizedCat = (categoryName ?? '').trim().toLowerCase();
    if (normalizedCat.isNotEmpty) {
      if (normalizedCat.contains('laptop') ||
          normalizedCat.contains('komputer')) {
        return 'LP';
      }
      if (normalizedCat.contains('komponen')) return 'PC';
      if (normalizedCat.contains('smartphone') ||
          normalizedCat.contains('tablet')) {
        return 'HP';
      }
      if (normalizedCat.contains('audio')) return 'AU';
      if (normalizedCat.contains('penyimpanan')) return 'ST';
      if (normalizedCat.contains('aksesori') ||
          normalizedCat.contains('jaringan')) {
        return 'AK';
      }
      if (normalizedCat.contains('wearable') || normalizedCat.contains('vr')) {
        return 'WR';
      }
    }

    final firstSample = items.isNotEmpty
        ? '${items.first.name} ${items.first.slug}'.toLowerCase()
        : '';
    if (firstSample.contains('laptop') ||
        firstSample.contains('corebook') ||
        firstSample.contains('titan') ||
        firstSample.contains('notebook') ||
        firstSample.contains('mini pc') ||
        firstSample.contains('desktop') ||
        firstSample.contains('monitor')) {
      return 'LP';
    }
    if (firstSample.contains('ram') ||
        firstSample.contains('ddr') ||
        firstSample.contains('motherboard') ||
        firstSample.contains('graphics') ||
        firstSample.contains('vortex') ||
        firstSample.contains('cooler') ||
        firstSample.contains('power supply') ||
        firstSample.contains('processor') ||
        firstSample.contains('cube case')) {
      return 'PC';
    }
    if (firstSample.contains('phone') ||
        firstSample.contains('fold') ||
        firstSample.contains('tablet') ||
        firstSample.contains('tabnote') ||
        firstSample.contains('reader')) {
      return 'HP';
    }
    if (firstSample.contains('speaker') ||
        firstSample.contains('headphone') ||
        firstSample.contains('pulse') ||
        firstSample.contains('buds') ||
        firstSample.contains('earphone') ||
        firstSample.contains('soundbar') ||
        firstSample.contains('microphone') ||
        firstSample.contains('turntable')) {
      return 'AU';
    }
    if (firstSample.contains('ssd') ||
        firstSample.contains('hard drive') ||
        firstSample.contains('flash') ||
        firstSample.contains('sd card') ||
        firstSample.contains('nas') ||
        firstSample.contains('enclosure')) {
      return 'ST';
    }
    if (firstSample.contains('keyboard') ||
        firstSample.contains('keydeck') ||
        firstSample.contains('mouse') ||
        firstSample.contains('charger') ||
        firstSample.contains('hub') ||
        firstSample.contains('dock') ||
        firstSample.contains('webcam') ||
        firstSample.contains('viewcam') ||
        firstSample.contains('router') ||
        firstSample.contains('wifi') ||
        firstSample.contains('controller')) {
      return 'AK';
    }
    if (firstSample.contains('watch') ||
        firstSample.contains('band') ||
        firstSample.contains('vr') ||
        firstSample.contains('visor')) {
      return 'WR';
    }

    return 'EL';
  }

  static CourierResiSpec specForCourier(String courierCode) {
    final courier = ShippingCourier.fromCode(courierCode);
    switch (courier) {
      case ShippingCourier.jne:
        return const CourierResiSpec(
          courierCode: 'jne',
          prefixTag: 'JNE',
          numericDigits: 6,
          suffixDigits: 4,
          formatLabel: 'JNE (13 kar kode: JNE + 6 digit + 4 digit)',
        );
      case ShippingCourier.jnt:
        return const CourierResiSpec(
          courierCode: 'jnt',
          prefixTag: 'JP',
          numericDigits: 7,
          suffixDigits: 3,
          formatLabel: 'J&T (12 kar kode: JP + 7 digit + 3 digit)',
        );
      case ShippingCourier.sicepat:
        return const CourierResiSpec(
          courierCode: 'sicepat',
          prefixTag: '00',
          numericDigits: 7,
          suffixDigits: 3,
          formatLabel: 'SiCepat (12 digit kode: 00 + 7 digit + 3 digit)',
        );
      case ShippingCourier.anteraja:
        return const CourierResiSpec(
          courierCode: 'anteraja',
          prefixTag: '1000',
          numericDigits: 6,
          suffixDigits: 4,
          formatLabel: 'AnterAja (14 digit kode: 1000 + 6 digit + 4 digit)',
        );
      case ShippingCourier.pos:
        return const CourierResiSpec(
          courierCode: 'pos',
          prefixTag: 'P',
          numericDigits: 7,
          suffixDigits: 3,
          formatLabel: 'POS Indonesia (11 kar kode: P + 7 digit + 3 digit)',
        );
      case ShippingCourier.tiki:
        return const CourierResiSpec(
          courierCode: 'tiki',
          prefixTag: '030',
          numericDigits: 5,
          suffixDigits: 4,
          formatLabel: 'TIKI (12 digit kode: 030 + 5 digit + 4 digit)',
        );
      case ShippingCourier.ninja:
        return const CourierResiSpec(
          courierCode: 'ninja',
          prefixTag: 'NLID',
          numericDigits: 5,
          suffixDigits: 4,
          formatLabel: 'Ninja Xpress (13 kar kode: NLID + 5 digit + 4 digit)',
        );
      case ShippingCourier.ide:
        return const CourierResiSpec(
          courierCode: 'ide',
          prefixTag: 'IDX',
          numericDigits: 6,
          suffixDigits: 3,
          formatLabel: 'ID Express (12 kar kode: IDX + 6 digit + 3 digit)',
        );
    }
  }

  static String _randomDigits(int count) {
    final buffer = StringBuffer();
    for (var i = 0; i < count; i++) {
      buffer.write(_random.nextInt(10));
    }
    return buffer.toString();
  }

  static String generate({
    required String courierCode,
    String? categoryName,
    List<OrderItemSnapshot> items = const [],
  }) {
    final catCode = resolveCategoryCode(
      categoryName: categoryName,
      items: items,
    );
    final spec = specForCourier(courierCode);
    final middle = '${spec.prefixTag}${_randomDigits(spec.numericDigits)}';
    final suffix = _randomDigits(spec.suffixDigits);
    return '$catCode-$middle-$suffix';
  }
}
