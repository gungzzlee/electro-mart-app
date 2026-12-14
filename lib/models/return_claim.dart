enum ReturnClaimType {
  damaged('damaged', 'Barang Rusak / Cacat'),
  warranty('warranty', 'Klaim Garansi');

  const ReturnClaimType(this.code, this.label);
  final String code;
  final String label;

  static ReturnClaimType fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in ReturnClaimType.values) {
      if (v.code == normalized) return v;
    }
    return ReturnClaimType.damaged;
  }
}

enum ReturnResolution {
  replace('replace', 'Tukar Unit Baru'),
  repair('repair', 'Perbaikan Garansi'),
  refund('refund', 'Pengembalian Dana');

  const ReturnResolution(this.code, this.label);
  final String code;
  final String label;

  static ReturnResolution fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in ReturnResolution.values) {
      if (v.code == normalized) return v;
    }
    return ReturnResolution.replace;
  }
}

enum ReturnClaimStatus {
  diajukan('Diajukan'),
  disetujui('Disetujui'),
  barangDikirimPembeli('Barang Dikirim Pembeli'),
  diterimaDiperiksa('Diterima & Diperiksa'),
  penggantiDikirim('Pengganti Dikirim'),
  selesai('Selesai'),
  ditolak('Ditolak');

  const ReturnClaimStatus(this.label);
  final String label;

  bool get isOpen => this != selesai && this != ditolak;

  static ReturnClaimStatus fromLabel(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final v in ReturnClaimStatus.values) {
      if (v.label.toLowerCase() == normalized) return v;
    }
    return ReturnClaimStatus.diajukan;
  }
}

class ClaimedReturnItem {
  const ClaimedReturnItem({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.unitPrice,
    required this.quantity,
  });

  final String productId;
  final String productName;
  final String productImage;
  final int unitPrice;
  final int quantity;
}

class ReturnClaim {
  const ReturnClaim({
    required this.id,
    required this.claimNumber,
    required this.orderId,
    required this.orderNumber,
    required this.userId,
    required this.customerName,
    this.productId,
    required this.productName,
    required this.productImage,
    required this.quantity,
    this.claimedItems = const [],
    required this.claimType,
    required this.resolution,
    required this.reason,
    this.videoUrl,
    required this.evidenceUrls,
    required this.status,
    this.returnCourierCode,
    this.returnCourierName,
    this.returnTrackingNumber,
    this.replacementCourierCode,
    this.replacementCourierName,
    this.replacementTrackingNumber,
    required this.adminNote,
    required this.refundAmount,
    this.refundStatus = 'none',
    this.refundReference,
    this.refundedAt,
    this.warrantyExpiresAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String claimNumber;
  final String orderId;
  final String orderNumber;
  final String userId;
  final String customerName;
  final String? productId;
  final String productName;
  final String productImage;
  final int quantity;
  final List<ClaimedReturnItem> claimedItems;
  final ReturnClaimType claimType;
  final ReturnResolution resolution;
  final String reason;
  final String? videoUrl;
  final List<String> evidenceUrls;
  final ReturnClaimStatus status;
  final String? returnCourierCode;
  final String? returnCourierName;
  final String? returnTrackingNumber;
  final String? replacementCourierCode;
  final String? replacementCourierName;
  final String? replacementTrackingNumber;
  final String adminNote;
  final int refundAmount;
  final String refundStatus;
  final String? refundReference;
  final DateTime? refundedAt;
  final DateTime? warrantyExpiresAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOpen => status.isOpen;

  List<ClaimedReturnItem> get effectiveItems {
    if (claimedItems.isNotEmpty) return claimedItems;
    return [
      ClaimedReturnItem(
        productId: productId ?? '',
        productName: productName,
        productImage: productImage,
        unitPrice: quantity > 0 && refundAmount > 0
            ? (refundAmount / quantity).round()
            : 0,
        quantity: quantity,
      ),
    ];
  }

  ReturnClaim copyWith({
    ReturnClaimStatus? status,
    String? returnCourierCode,
    String? returnCourierName,
    String? returnTrackingNumber,
    String? replacementCourierCode,
    String? replacementCourierName,
    String? replacementTrackingNumber,
    String? adminNote,
    int? refundAmount,
    String? refundStatus,
    String? refundReference,
    DateTime? refundedAt,
    DateTime? updatedAt,
  }) {
    return ReturnClaim(
      id: id,
      claimNumber: claimNumber,
      orderId: orderId,
      orderNumber: orderNumber,
      userId: userId,
      customerName: customerName,
      productId: productId,
      productName: productName,
      productImage: productImage,
      quantity: quantity,
      claimedItems: claimedItems,
      claimType: claimType,
      resolution: resolution,
      reason: reason,
      videoUrl: videoUrl,
      evidenceUrls: evidenceUrls,
      status: status ?? this.status,
      returnCourierCode: returnCourierCode ?? this.returnCourierCode,
      returnCourierName: returnCourierName ?? this.returnCourierName,
      returnTrackingNumber: returnTrackingNumber ?? this.returnTrackingNumber,
      replacementCourierCode:
          replacementCourierCode ?? this.replacementCourierCode,
      replacementCourierName:
          replacementCourierName ?? this.replacementCourierName,
      replacementTrackingNumber:
          replacementTrackingNumber ?? this.replacementTrackingNumber,
      adminNote: adminNote ?? this.adminNote,
      refundAmount: refundAmount ?? this.refundAmount,
      refundStatus: refundStatus ?? this.refundStatus,
      refundReference: refundReference ?? this.refundReference,
      refundedAt: refundedAt ?? this.refundedAt,
      warrantyExpiresAt: warrantyExpiresAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
