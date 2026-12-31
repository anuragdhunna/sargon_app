import 'base_entity.dart';

/// Lifecycle status for a table reservation.
enum ReservationStatus { confirmed, seated, cancelled, noShow }

/// Display helpers for [ReservationStatus].
extension ReservationStatusExtension on ReservationStatus {
  /// Human-readable label for UI badges and actions.
  String get displayName {
    switch (this) {
      case ReservationStatus.confirmed:
        return 'Confirmed';
      case ReservationStatus.seated:
        return 'Seated';
      case ReservationStatus.cancelled:
        return 'Cancelled';
      case ReservationStatus.noShow:
        return 'No-Show';
    }
  }
}

/// Lifecycle status for a walk-in waitlist entry.
enum WaitlistStatus { waiting, notified, seated, cancelled }

/// Display helpers for [WaitlistStatus].
extension WaitlistStatusExtension on WaitlistStatus {
  /// Human-readable label for UI badges and actions.
  String get displayName {
    switch (this) {
      case WaitlistStatus.waiting:
        return 'Waiting';
      case WaitlistStatus.notified:
        return 'Notified';
      case WaitlistStatus.seated:
        return 'Seated';
      case WaitlistStatus.cancelled:
        return 'Cancelled';
    }
  }
}

/// A tenant-scoped table reservation stored under `hotels/{hotelId}/reservations`.
class Reservation extends BaseEntity {
  /// Guest full name.
  final String guestName;

  /// Guest 10-digit phone number.
  final String guestPhone;

  /// Party size (number of guests).
  final int pax;

  /// Scheduled reservation date and time.
  final DateTime dateTime;

  /// Optional assigned table document ID.
  final String? tableId;

  /// Optional assigned table display code (e.g., `T-4`).
  final String? tableCode;

  /// Optional seating zone (e.g., `Indoor`, `Patio`).
  final String? zone;

  /// Optional advance booking deposit amount.
  final double advanceAmount;

  /// Refundable amount recorded upon cancellation.
  final double refundAmount;

  /// Reason recorded when a reservation is cancelled.
  final String? cancellationReason;

  /// Refund workflow state: `'none'`, `'pending'`, or `'refunded'`.
  final String? refundStatus;

  /// Optional dietary, occasion, or seating notes.
  final String? specialRequests;

  /// Current reservation status.
  final ReservationStatus status;

  /// Creates a [Reservation].
  const Reservation({
    required super.id,
    required super.hotelId,
    required this.guestName,
    required this.guestPhone,
    required this.pax,
    required this.dateTime,
    this.tableId,
    this.tableCode,
    this.zone,
    this.advanceAmount = 0,
    this.refundAmount = 0,
    this.cancellationReason,
    this.refundStatus,
    this.specialRequests,
    this.status = ReservationStatus.confirmed,
    super.createdBy,
    super.createdOn,
    super.updatedBy,
    super.updatedOn,
    super.deletedBy,
    super.deletedOn,
    super.isDeleted,
  });

  /// Whether this reservation currently holds a table slot.
  bool get isActive =>
      !isDeleted &&
      (status == ReservationStatus.confirmed ||
          status == ReservationStatus.seated);

  /// Returns a copy with the specified fields replaced.
  Reservation copyWith({
    String? id,
    String? hotelId,
    String? guestName,
    String? guestPhone,
    int? pax,
    DateTime? dateTime,
    String? tableId,
    String? tableCode,
    String? zone,
    double? advanceAmount,
    double? refundAmount,
    String? cancellationReason,
    String? refundStatus,
    String? specialRequests,
    ReservationStatus? status,
    String? createdBy,
    DateTime? createdOn,
    String? updatedBy,
    DateTime? updatedOn,
    String? deletedBy,
    DateTime? deletedOn,
    bool? isDeleted,
  }) {
    return Reservation(
      id: id ?? this.id,
      hotelId: hotelId ?? this.hotelId,
      guestName: guestName ?? this.guestName,
      guestPhone: guestPhone ?? this.guestPhone,
      pax: pax ?? this.pax,
      dateTime: dateTime ?? this.dateTime,
      tableId: tableId ?? this.tableId,
      tableCode: tableCode ?? this.tableCode,
      zone: zone ?? this.zone,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      refundAmount: refundAmount ?? this.refundAmount,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundStatus: refundStatus ?? this.refundStatus,
      specialRequests: specialRequests ?? this.specialRequests,
      status: status ?? this.status,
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
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      ...super.toAuditJson(),
      'guestName': guestName,
      'guestPhone': guestPhone,
      'pax': pax,
      'dateTime': dateTime.toIso8601String(),
      if (tableId != null) 'tableId': tableId,
      if (tableCode != null) 'tableCode': tableCode,
      if (zone != null) 'zone': zone,
      'advanceAmount': advanceAmount,
      'refundAmount': refundAmount,
      if (cancellationReason != null) 'cancellationReason': cancellationReason,
      if (refundStatus != null) 'refundStatus': refundStatus,
      if (specialRequests != null) 'specialRequests': specialRequests,
      'status': status.name,
    };
  }

  /// Safely deserializes a Firestore document map into a [Reservation].
  factory Reservation.fromJson(Map<String, dynamic> json) {
    final String rawStatus = json['status']?.toString() ?? '';
    return Reservation(
      id: json['id']?.toString() ?? '',
      hotelId: json['hotelId']?.toString() ?? 'unknown',
      guestName: json['guestName']?.toString() ?? 'Guest',
      guestPhone: json['guestPhone']?.toString() ?? '',
      pax: _parseInt(json['pax'], fallback: 2),
      dateTime: BaseEntity.parseDateTime(json['dateTime']) ?? DateTime.now(),
      tableId: _nullableString(json['tableId']),
      tableCode: _nullableString(json['tableCode']),
      zone: _nullableString(json['zone']),
      advanceAmount: _parseDouble(json['advanceAmount']),
      refundAmount: _parseDouble(json['refundAmount']),
      cancellationReason: _nullableString(json['cancellationReason']),
      refundStatus: _nullableString(json['refundStatus']),
      specialRequests: _nullableString(json['specialRequests']),
      status: ReservationStatus.values.firstWhere(
        (ReservationStatus e) => e.name == rawStatus,
        orElse: () => ReservationStatus.confirmed,
      ),
      createdBy: _nullableString(json['createdBy']),
      createdOn: BaseEntity.parseDateTime(json['createdOn']),
      updatedBy: _nullableString(json['updatedBy']),
      updatedOn: BaseEntity.parseDateTime(json['updatedOn']),
      deletedBy: _nullableString(json['deletedBy']),
      deletedOn: BaseEntity.parseDateTime(json['deletedOn']),
      isDeleted: json['isDeleted'] == true,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    ...super.props,
    guestName,
    guestPhone,
    pax,
    dateTime,
    tableId,
    tableCode,
    zone,
    advanceAmount,
    refundAmount,
    cancellationReason,
    refundStatus,
    specialRequests,
    status,
  ];
}

/// A tenant-scoped walk-in waitlist entry under `hotels/{hotelId}/waitlist`.
class WaitlistEntry extends BaseEntity {
  /// Guest full name.
  final String guestName;

  /// Guest 10-digit phone number.
  final String guestPhone;

  /// Party size (number of guests).
  final int pax;

  /// Estimated waiting time in minutes.
  final int estimatedWaitMinutes;

  /// Optional seating preference or special note.
  final String? notes;

  /// Current waitlist status.
  final WaitlistStatus status;

  /// Timestamp when the guest joined the waitlist.
  final DateTime joinedAt;

  /// Creates a [WaitlistEntry].
  const WaitlistEntry({
    required super.id,
    required super.hotelId,
    required this.guestName,
    required this.guestPhone,
    required this.pax,
    this.estimatedWaitMinutes = 15,
    this.notes,
    this.status = WaitlistStatus.waiting,
    required this.joinedAt,
    super.createdBy,
    super.createdOn,
    super.updatedBy,
    super.updatedOn,
    super.deletedBy,
    super.deletedOn,
    super.isDeleted,
  });

  /// Returns a copy with the specified fields replaced.
  WaitlistEntry copyWith({
    String? id,
    String? hotelId,
    String? guestName,
    String? guestPhone,
    int? pax,
    int? estimatedWaitMinutes,
    String? notes,
    WaitlistStatus? status,
    DateTime? joinedAt,
    String? createdBy,
    DateTime? createdOn,
    String? updatedBy,
    DateTime? updatedOn,
    String? deletedBy,
    DateTime? deletedOn,
    bool? isDeleted,
  }) {
    return WaitlistEntry(
      id: id ?? this.id,
      hotelId: hotelId ?? this.hotelId,
      guestName: guestName ?? this.guestName,
      guestPhone: guestPhone ?? this.guestPhone,
      pax: pax ?? this.pax,
      estimatedWaitMinutes: estimatedWaitMinutes ?? this.estimatedWaitMinutes,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      joinedAt: joinedAt ?? this.joinedAt,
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
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      ...super.toAuditJson(),
      'guestName': guestName,
      'guestPhone': guestPhone,
      'pax': pax,
      'estimatedWaitMinutes': estimatedWaitMinutes,
      if (notes != null) 'notes': notes,
      'status': status.name,
      'joinedAt': joinedAt.toIso8601String(),
    };
  }

  /// Safely deserializes a Firestore document map into a [WaitlistEntry].
  factory WaitlistEntry.fromJson(Map<String, dynamic> json) {
    final String rawStatus = json['status']?.toString() ?? '';
    return WaitlistEntry(
      id: json['id']?.toString() ?? '',
      hotelId: json['hotelId']?.toString() ?? 'unknown',
      guestName: json['guestName']?.toString() ?? 'Guest',
      guestPhone: json['guestPhone']?.toString() ?? '',
      pax: _parseInt(json['pax'], fallback: 2),
      estimatedWaitMinutes: _parseInt(
        json['estimatedWaitMinutes'],
        fallback: 15,
      ),
      notes: _nullableString(json['notes']),
      status: WaitlistStatus.values.firstWhere(
        (WaitlistStatus e) => e.name == rawStatus,
        orElse: () => WaitlistStatus.waiting,
      ),
      joinedAt: BaseEntity.parseDateTime(json['joinedAt']) ?? DateTime.now(),
      createdBy: _nullableString(json['createdBy']),
      createdOn: BaseEntity.parseDateTime(json['createdOn']),
      updatedBy: _nullableString(json['updatedBy']),
      updatedOn: BaseEntity.parseDateTime(json['updatedOn']),
      deletedBy: _nullableString(json['deletedBy']),
      deletedOn: BaseEntity.parseDateTime(json['deletedOn']),
      isDeleted: json['isDeleted'] == true,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    ...super.props,
    guestName,
    guestPhone,
    pax,
    estimatedWaitMinutes,
    notes,
    status,
    joinedAt,
  ];
}

int _parseInt(dynamic value, {required int fallback}) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _parseDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String? _nullableString(dynamic value) {
  if (value == null) return null;
  final String text = value.toString();
  return text.isEmpty ? null : text;
}
