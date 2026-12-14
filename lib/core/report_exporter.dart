import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/order.dart';
import '../models/return_claim.dart';
import 'formatters.dart';

class ReportExporter {
  static const MethodChannel _channel = MethodChannel('gung_mart_admin/files');

  static String _csvCell(Object? value) {
    final raw = (value ?? '').toString();
    final escaped = raw.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String _moneyAscii(int amount) {
    return formatRupiah(amount).replaceAll('\u00A0', ' ');
  }

  static String _asciiDate(DateTime dt) {
    return DateFormat('dd MMM yyyy HH:mm').format(dt.toLocal());
  }

  static Uint8List buildSalesReportCsv(List<Order> orders) {
    final buf = StringBuffer();
    buf.writeln(
      [
        'Nomor Pesanan',
        'Tanggal',
        'Penerima',
        'Kota',
        'Status',
        'Jumlah Item',
        'Subtotal',
        'Ongkir',
        'Voucher',
        'Potongan Voucher',
        'Total',
        'Kurir',
        'Resi',
      ].map(_csvCell).join(','),
    );

    for (final order in orders) {
      buf.writeln(
        [
          order.orderNumber,
          _asciiDate(order.createdAt),
          order.address.recipientName,
          order.address.city,
          order.status.label,
          order.totalItemsCount,
          order.subtotal,
          order.shippingFee,
          order.voucherCode ?? '',
          order.voucherDiscount,
          order.total,
          order.courierName ?? '',
          order.trackingNumber ?? '',
        ].map(_csvCell).join(','),
      );
    }

    // UTF-8 BOM agar Excel langsung membaca karakter & kolom CSV dengan benar
    final bom = <int>[0xEF, 0xBB, 0xBF];
    final body = utf8.encode(buf.toString());
    return Uint8List.fromList([...bom, ...body]);
  }

  static Uint8List buildReturnsReportCsv(List<ReturnClaim> claims) {
    final buf = StringBuffer();
    buf.writeln(
      [
        'Nomor Klaim',
        'Nomor Pesanan',
        'Tanggal Ajuan',
        'Pelanggan',
        'Tipe',
        'Resolusi',
        'Produk',
        'Qty',
        'Status',
        'Nominal Refund',
        'Status Refund Gateway',
        'Ref Refund',
        'Resi Pengganti',
      ].map(_csvCell).join(','),
    );

    for (final c in claims) {
      buf.writeln(
        [
          c.claimNumber,
          c.orderNumber,
          _asciiDate(c.createdAt),
          c.customerName,
          c.claimType.label,
          c.resolution.label,
          c.productName,
          c.quantity,
          c.status.label,
          c.refundAmount,
          c.refundStatus,
          c.refundReference ?? '',
          c.replacementTrackingNumber ?? '',
        ].map(_csvCell).join(','),
      );
    }

    final bom = <int>[0xEF, 0xBB, 0xBF];
    final body = utf8.encode(buf.toString());
    return Uint8List.fromList([...bom, ...body]);
  }

  static String _escapePdf(String raw) {
    return raw
        .replaceAll('\u00A0', ' ')
        .replaceAll('·', '-')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }

  static Uint8List _assembleMultiPagePdf(List<List<String>> pages) {
    final safePages = pages.isEmpty ? [<String>[]] : pages;
    final totalPages = safePages.length;
    final pageIds = <int>[];
    final objects = <String>[];

    // Reserve object 1 (Catalog), 2 (Pages), 3 (F1), 4 (F2).
    // Pages occupy 5, 7, 9... and Content streams occupy 6, 8, 10...
    for (var i = 0; i < totalPages; i++) {
      pageIds.add(5 + i * 2);
    }

    objects.add('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');
    final kidsStr = pageIds.map((id) => '$id 0 R').join(' ');
    objects.add(
      '2 0 obj\n<< /Type /Pages /Kids [$kidsStr] /Count $totalPages >>\nendobj\n',
    );
    objects.add(
      '3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
    );
    objects.add(
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
    );

    for (var i = 0; i < totalPages; i++) {
      final pageObjId = 5 + i * 2;
      final contentObjId = 6 + i * 2;
      final cmds = List<String>.from(safePages[i]);
      if (totalPages > 1) {
        _drawText(
          cmds,
          'Halaman ${i + 1} dari $totalPages',
          465,
          28,
          size: 8,
          color: '0.45 0.45 0.45',
        );
      }
      final streamContent = cmds.join('\n');
      objects.add(
        '$pageObjId 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentObjId 0 R >>\nendobj\n',
      );
      objects.add(
        '$contentObjId 0 obj\n<< /Length ${streamContent.length} >>\nstream\n$streamContent\nendstream\nendobj\n',
      );
    }

    final pdf = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(pdf.length);
      pdf.write(obj);
    }
    final xrefOffset = pdf.length;
    pdf.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n',
    );
    return Uint8List.fromList(latin1.encode(pdf.toString()));
  }

  static void _drawText(
    List<String> cmds,
    String text,
    int x,
    int y, {
    int size = 10,
    bool bold = false,
    String color = '0.07 0.07 0.07',
  }) {
    final font = bold ? '/F2' : '/F1';
    cmds.add(
      'BT $font $size Tf $color rg 1 0 0 1 $x $y Tm (${_escapePdf(text)}) Tj ET',
    );
  }

  static void _drawLine(List<String> cmds, int x1, int y1, int x2, int y2) {
    cmds.add('0.82 G 0.8 w $x1 $y1 m $x2 $y2 l S');
  }

  static Uint8List buildSalesReportPdf(List<Order> orders) {
    final pages = <List<String>>[<String>[]];
    var y = 790;
    final paidOrders = orders
        .where((o) =>
            o.status != OrderStatus.dibatalkan &&
            o.status != OrderStatus.menungguPembayaran)
        .toList();
    final totalRevenue = paidOrders.fold<int>(0, (s, o) => s + o.total);

    int drawTableHeader(List<String> cmds, int startY) {
      _drawText(cmds, 'NO. PESANAN', 44, startY, size: 9, bold: true);
      _drawText(cmds, 'TANGGAL', 170, startY, size: 9, bold: true);
      _drawText(cmds, 'PELANGGAN', 270, startY, size: 9, bold: true);
      _drawText(cmds, 'STATUS', 380, startY, size: 9, bold: true);
      _drawText(cmds, 'TOTAL', 475, startY, size: 9, bold: true);
      var nextY = startY - 10;
      _drawLine(cmds, 44, nextY, 550, nextY);
      return nextY - 14;
    }

    var cmds = pages.last;
    _drawText(cmds, 'GUNG MART ADMIN', 44, y, size: 18, bold: true, color: '0.14 0.33 1');
    y -= 18;
    _drawText(cmds, 'LAPORAN PENJUALAN & TRANSAKSI', 44, y, size: 12, bold: true);
    _drawText(cmds, 'Dicetak: ${_asciiDate(DateTime.now())}', 390, y, size: 9, color: '0.4 0.4 0.4');
    y -= 12;
    _drawLine(cmds, 44, y, 550, y);
    y -= 18;

    _drawText(
      cmds,
      'Total Transaksi: ${orders.length}   |   Pesanan Terbayar: ${paidOrders.length}   |   Omzet: ${_moneyAscii(totalRevenue)}',
      44,
      y,
      size: 10,
      bold: true,
    );
    y -= 16;
    _drawLine(cmds, 44, y, 550, y);
    y -= 16;

    y = drawTableHeader(cmds, y);

    for (final order in orders) {
      if (y < 60) {
        pages.add(<String>[]);
        cmds = pages.last;
        y = 790;
        _drawText(cmds, 'LAPORAN PENJUALAN (LANJUTAN)', 44, y, size: 10, bold: true, color: '0.4 0.4 0.4');
        y -= 18;
        y = drawTableHeader(cmds, y);
      }
      final name = order.address.recipientName.length > 18
          ? '${order.address.recipientName.substring(0, 17)}...'
          : order.address.recipientName;
      _drawText(cmds, order.orderNumber, 44, y, size: 8);
      _drawText(cmds, _asciiDate(order.createdAt), 170, y, size: 8);
      _drawText(cmds, name, 270, y, size: 8);
      _drawText(cmds, order.status.label, 380, y, size: 8);
      _drawText(cmds, _moneyAscii(order.total), 475, y, size: 8, bold: true);
      y -= 14;
    }

    return _assembleMultiPagePdf(pages);
  }

  static Uint8List buildReturnsReportPdf(List<ReturnClaim> claims) {
    final pages = <List<String>>[<String>[]];
    var y = 790;
    final totalRefund = claims
        .where((c) => c.resolution == ReturnResolution.refund)
        .fold<int>(0, (s, c) => s + c.refundAmount);

    int drawTableHeader(List<String> cmds, int startY) {
      _drawText(cmds, 'NO. KLAIM', 44, startY, size: 9, bold: true);
      _drawText(cmds, 'PESANAN', 150, startY, size: 9, bold: true);
      _drawText(cmds, 'RESOLUSI', 260, startY, size: 9, bold: true);
      _drawText(cmds, 'STATUS', 360, startY, size: 9, bold: true);
      _drawText(cmds, 'REFUND', 475, startY, size: 9, bold: true);
      var nextY = startY - 10;
      _drawLine(cmds, 44, nextY, 550, nextY);
      return nextY - 14;
    }

    var cmds = pages.last;
    _drawText(cmds, 'GUNG MART ADMIN', 44, y, size: 18, bold: true, color: '0.14 0.33 1');
    y -= 18;
    _drawText(cmds, 'REKAP RETUR & KLAIM GARANSI', 44, y, size: 12, bold: true);
    _drawText(cmds, 'Dicetak: ${_asciiDate(DateTime.now())}', 390, y, size: 9, color: '0.4 0.4 0.4');
    y -= 12;
    _drawLine(cmds, 44, y, 550, y);
    y -= 18;

    _drawText(
      cmds,
      'Total Klaim: ${claims.length}   |   Klaim Aktif: ${claims.where((c) => c.isOpen).length}   |   Total Refund: ${_moneyAscii(totalRefund)}',
      44,
      y,
      size: 10,
      bold: true,
    );
    y -= 16;
    _drawLine(cmds, 44, y, 550, y);
    y -= 16;

    y = drawTableHeader(cmds, y);

    for (final c in claims) {
      if (y < 60) {
        pages.add(<String>[]);
        cmds = pages.last;
        y = 790;
        _drawText(cmds, 'REKAP RETUR & KLAIM GARANSI (LANJUTAN)', 44, y, size: 10, bold: true, color: '0.4 0.4 0.4');
        y -= 18;
        y = drawTableHeader(cmds, y);
      }
      _drawText(cmds, c.claimNumber, 44, y, size: 8);
      _drawText(cmds, c.orderNumber, 150, y, size: 8);
      _drawText(cmds, c.resolution.label, 260, y, size: 8);
      _drawText(cmds, c.status.label, 360, y, size: 8);
      _drawText(
        cmds,
        c.refundAmount > 0 ? _moneyAscii(c.refundAmount) : '-',
        475,
        y,
        size: 8,
        bold: true,
      );
      y -= 14;
    }

    return _assembleMultiPagePdf(pages);
  }

  static Uint8List buildOrderInvoicePdf(Order order) {
    final pages = <List<String>>[<String>[]];
    var y = 790;
    var cmds = pages.last;

    int drawItemsHeader(List<String> targetCmds, int startY) {
      _drawText(targetCmds, 'PRODUK', 44, startY, size: 9, bold: true);
      _drawText(targetCmds, 'QTY', 330, startY, size: 9, bold: true);
      _drawText(targetCmds, 'HARGA', 385, startY, size: 9, bold: true);
      _drawText(targetCmds, 'SUBTOTAL', 475, startY, size: 9, bold: true);
      var nextY = startY - 10;
      _drawLine(targetCmds, 44, nextY, 550, nextY);
      return nextY - 15;
    }

    _drawText(cmds, 'GUNG MART', 44, y, size: 20, bold: true, color: '0.14 0.33 1');
    _drawText(cmds, 'INVOICE PEMBELIAN RESMI', 370, y + 3, size: 12, bold: true);
    y -= 18;
    _drawText(cmds, 'Garansi Resmi Toko 12 Bulan Setiap Unit Elektronik', 44, y, size: 9, color: '0.4 0.4 0.4');
    _drawText(cmds, 'No: ${order.orderNumber}', 370, y, size: 10, bold: true);
    y -= 13;
    _drawText(cmds, 'Tanggal: ${_asciiDate(order.createdAt)}', 370, y, size: 9, color: '0.4 0.4 0.4');
    y -= 14;
    _drawLine(cmds, 44, y, 550, y);
    y -= 18;

    _drawText(cmds, 'Penerima: ${order.address.recipientName} (${order.address.phone})', 44, y, size: 10, bold: true);
    _drawText(cmds, 'Status: ${order.status.label}', 370, y, size: 10);
    y -= 14;
    _drawText(
      cmds,
      '${order.address.fullAddress}, ${order.address.city}, ${order.address.province} ${order.address.postalCode}',
      44,
      y,
      size: 9,
      color: '0.35 0.35 0.35',
    );
    y -= 16;
    _drawLine(cmds, 44, y, 550, y);
    y -= 16;

    y = drawItemsHeader(cmds, y);

    for (final item in order.items) {
      if (y < 75) {
        pages.add(<String>[]);
        cmds = pages.last;
        y = 790;
        _drawText(cmds, 'INVOICE ${order.orderNumber} (LANJUTAN)', 44, y, size: 10, bold: true, color: '0.4 0.4 0.4');
        y -= 18;
        y = drawItemsHeader(cmds, y);
      }
      final name = item.name.length > 42 ? '${item.name.substring(0, 41)}...' : item.name;
      _drawText(cmds, name, 44, y, size: 9, bold: true);
      _drawText(cmds, '${item.quantity}', 335, y, size: 9);
      _drawText(cmds, _moneyAscii(item.price), 385, y, size: 9);
      _drawText(cmds, _moneyAscii(item.lineTotal), 475, y, size: 9, bold: true);
      y -= 15;
    }

    if (y < 140) {
      pages.add(<String>[]);
      cmds = pages.last;
      y = 790;
      _drawText(cmds, 'RINGKASAN INVOICE ${order.orderNumber}', 44, y, size: 10, bold: true, color: '0.4 0.4 0.4');
      y -= 18;
    }

    _drawLine(cmds, 44, y, 550, y);
    y -= 18;
    _drawText(cmds, 'Subtotal', 340, y, size: 10);
    _drawText(cmds, _moneyAscii(order.subtotal), 475, y, size: 10);
    y -= 14;
    _drawText(cmds, 'Ongkir', 340, y, size: 10);
    _drawText(cmds, _moneyAscii(order.shippingFee), 475, y, size: 10);
    y -= 14;
    if (order.voucherDiscount > 0) {
      _drawText(cmds, 'Voucher (${order.voucherCode ?? 'PROMO'})', 340, y, size: 10, color: '0.08 0.5 0.24');
      _drawText(cmds, '-${_moneyAscii(order.voucherDiscount)}', 475, y, size: 10, color: '0.08 0.5 0.24');
      y -= 14;
    }
    _drawLine(cmds, 340, y + 6, 550, y + 6);
    y -= 4;
    _drawText(cmds, 'TOTAL', 340, y, size: 11, bold: true);
    _drawText(cmds, _moneyAscii(order.total), 475, y, size: 11, bold: true, color: '0.14 0.33 1');

    return _assembleMultiPagePdf(pages);
  }

  /// Menyimpan file ke folder Downloads/GUNG_MART (Android 10+) dan membuka share sheet.
  static Future<String> saveAndShareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    bool share = true,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Ekspor file langsung belum didukung pada Flutter Web.',
      );
    }

    try {
      final result = await _channel.invokeMethod<String>('saveAndShareFile', {
        'bytes': bytes,
        'fileName': fileName,
        'mimeType': mimeType,
        'share': share,
      });
      if (result != null && result.isNotEmpty) return result;
    } on MissingPluginException {
      // Fallback ketika dijalankan di desktop / test runner tanpa channel native
    }

    final fallback = File('${Directory.systemTemp.path}/$fileName');
    await fallback.writeAsBytes(bytes, flush: true);
    return fallback.path;
  }
}
