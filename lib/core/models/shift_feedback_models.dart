import 'base_entity.dart';

/// Represents a cashier shift and cash drawer reconciliation record.
class CashShift extends BaseEntity {
  final DateTime openedAt;
  final DateTime? closedAt;
  final String openedBy;
  final String? closedBy;
  final double openingCash;
  final double cashSales;
  final double cashRefunds;
  final double cashExpenses;
  final double actualCash;
  final String? varianceReason;
  final bool isClosed;

  const CashShift({
    required super.id,
    required super.hotelId,
    required this.openedAt,
    this.closedAt,
    required this.openedBy,
    this.closedBy,
    this.openingCash = 0,
    this.cashSales = 0,
    this.cashRefunds = 0,
    this.cashExpenses = 0,
    this.actualCash = 0,
    this.varianceReason,
    this.isClosed = false,
    super.createdBy,
    super.createdOn,
    super.updatedBy,
    super.updatedOn,
    super.deletedBy,
    super.deletedOn,
    super.isDeleted,
  });

  /// Expected cash amount in the drawer based on opening float and activity.
  double get expectedCash =>
      openingCash + cashSales - cashRefunds - cashExpenses;

  /// Difference between counted cash and expected cash (negative = shortage).
  double get variance => actualCash - expectedCash;

  @override
  Map<String, dynamic> toJson() => {
    ...super.toAuditJson(),
    'openedAt': openedAt.toIso8601String(),
    if (closedAt != null) 'closedAt': closedAt!.toIso8601String(),
    'openedBy': openedBy,
    if (closedBy != null) 'closedBy': closedBy,
    'openingCash': openingCash,
    'cashSales': cashSales,
    'cashRefunds': cashRefunds,
    'cashExpenses': cashExpenses,
    'actualCash': actualCash,
    if (varianceReason != null && varianceReason!.isNotEmpty)
      'varianceReason': varianceReason,
    'isClosed': isClosed,
  };

  factory CashShift.fromJson(Map<String, dynamic> json) {
    return CashShift(
      id: json['id'] as String? ?? '',
      hotelId: json['hotelId'] as String? ?? '',
      openedAt: BaseEntity.parseDateTime(json['openedAt']) ?? DateTime.now(),
      closedAt: BaseEntity.parseDateTime(json['closedAt']),
      openedBy: json['openedBy'] as String? ?? '',
      closedBy: json['closedBy'] as String?,
      openingCash: _toDouble(json['openingCash']),
      cashSales: _toDouble(json['cashSales']),
      cashRefunds: _toDouble(json['cashRefunds']),
      cashExpenses: _toDouble(json['cashExpenses']),
      actualCash: _toDouble(json['actualCash']),
      varianceReason: json['varianceReason'] as String?,
      isClosed: json['isClosed'] as bool? ?? false,
      createdBy: json['createdBy'] as String?,
      createdOn: BaseEntity.parseDateTime(json['createdOn']),
      updatedBy: json['updatedBy'] as String?,
      updatedOn: BaseEntity.parseDateTime(json['updatedOn']),
      deletedBy: json['deletedBy'] as String?,
      deletedOn: BaseEntity.parseDateTime(json['deletedOn']),
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }

  CashShift copyWith({
    String? id,
    String? hotelId,
    DateTime? openedAt,
    DateTime? closedAt,
    String? openedBy,
    String? closedBy,
    double? openingCash,
    double? cashSales,
    double? cashRefunds,
    double? cashExpenses,
    double? actualCash,
    String? varianceReason,
    bool? isClosed,
    String? createdBy,
    DateTime? createdOn,
    String? updatedBy,
    DateTime? updatedOn,
    String? deletedBy,
    DateTime? deletedOn,
    bool? isDeleted,
  }) {
    return CashShift(
      id: id ?? this.id,
      hotelId: hotelId ?? this.hotelId,
      openedAt: openedAt ?? this.openedAt,
      closedAt: closedAt ?? this.closedAt,
      openedBy: openedBy ?? this.openedBy,
      closedBy: closedBy ?? this.closedBy,
      openingCash: openingCash ?? this.openingCash,
      cashSales: cashSales ?? this.cashSales,
      cashRefunds: cashRefunds ?? this.cashRefunds,
      cashExpenses: cashExpenses ?? this.cashExpenses,
      actualCash: actualCash ?? this.actualCash,
      varianceReason: varianceReason ?? this.varianceReason,
      isClosed: isClosed ?? this.isClosed,
      createdBy: createdBy ?? this.createdBy,
      createdOn: createdOn ?? this.createdOn,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedOn: updatedOn ?? this.updatedOn,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedOn: deletedOn ?? this.deletedOn,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  @override
  List<Object?> get props => [
    ...super.props,
    openedAt,
    closedAt,
    openedBy,
    closedBy,
    openingCash,
    cashSales,
    cashRefunds,
    cashExpenses,
    actualCash,
    varianceReason,
    isClosed,
  ];
}

/// Represents a guest feedback entry collected via QR or in-app form.
class GuestFeedback extends BaseEntity {
  final int rating;
  final String category;
  final String? comment;
  final String? guestName;
  final String? guestPhone;
  final String source;
  final bool isResolved;

  const GuestFeedback({
    required super.id,
    required super.hotelId,
    required this.rating,
    required this.category,
    this.comment,
    this.guestName,
    this.guestPhone,
    this.source = 'qr',
    this.isResolved = false,
    super.createdBy,
    super.createdOn,
    super.updatedBy,
    super.updatedOn,
    super.deletedBy,
    super.deletedOn,
    super.isDeleted,
  }) : assert(rating >= 1 && rating <= 5, 'rating must be between 1 and 5');

  /// Returns true when the rating requires manager attention (1 or 2 stars).
  bool get isLowRating => rating <= 2;

  @override
  Map<String, dynamic> toJson() => {
    ...super.toAuditJson(),
    'rating': rating,
    'category': category,
    if (comment != null && comment!.isNotEmpty) 'comment': comment,
    if (guestName != null && guestName!.isNotEmpty) 'guestName': guestName,
    if (guestPhone != null && guestPhone!.isNotEmpty) 'guestPhone': guestPhone,
    'source': source,
    'isResolved': isResolved,
  };

  factory GuestFeedback.fromJson(Map<String, dynamic> json) {
    final rawRating = (json['rating'] as num?)?.toInt() ?? 5;
    final clampedRating = rawRating.clamp(1, 5);
    return GuestFeedback(
      id: json['id'] as String? ?? '',
      hotelId: json['hotelId'] as String? ?? '',
      rating: clampedRating,
      category: json['category'] as String? ?? 'Other',
      comment: json['comment'] as String?,
      guestName: json['guestName'] as String?,
      guestPhone: json['guestPhone'] as String?,
      source: json['source'] as String? ?? 'qr',
      isResolved: json['isResolved'] as bool? ?? false,
      createdBy: json['createdBy'] as String?,
      createdOn: BaseEntity.parseDateTime(json['createdOn']),
      updatedBy: json['updatedBy'] as String?,
      updatedOn: BaseEntity.parseDateTime(json['updatedOn']),
      deletedBy: json['deletedBy'] as String?,
      deletedOn: BaseEntity.parseDateTime(json['deletedOn']),
      isDeleted: json['isDeleted'] as bool? ?? false,
    );
  }

  GuestFeedback copyWith({
    String? id,
    String? hotelId,
    int? rating,
    String? category,
    String? comment,
    String? guestName,
    String? guestPhone,
    String? source,
    bool? isResolved,
    String? createdBy,
    DateTime? createdOn,
    String? updatedBy,
    DateTime? updatedOn,
    String? deletedBy,
    DateTime? deletedOn,
    bool? isDeleted,
  }) {
    return GuestFeedback(
      id: id ?? this.id,
      hotelId: hotelId ?? this.hotelId,
      rating: rating ?? this.rating,
      category: category ?? this.category,
      comment: comment ?? this.comment,
      guestName: guestName ?? this.guestName,
      guestPhone: guestPhone ?? this.guestPhone,
      source: source ?? this.source,
      isResolved: isResolved ?? this.isResolved,
      createdBy: createdBy ?? this.createdBy,
      createdOn: createdOn ?? this.createdOn,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedOn: updatedOn ?? this.updatedOn,
      deletedBy: deletedBy ?? this.deletedBy,
      deletedOn: deletedOn ?? this.deletedOn,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  @override
  List<Object?> get props => [
    ...super.props,
    rating,
    category,
    comment,
    guestName,
    guestPhone,
    source,
    isResolved,
  ];
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}
