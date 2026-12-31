import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:hotel_manager/core/services/location_service.dart';

enum AttendanceType { checkIn, checkOut }

class AttendanceRecord extends Equatable {
  final String id;
  final String userId;
  final DateTime timestamp;
  final AttendanceType type;
  final double latitude;
  final double longitude;
  final bool isWithinPremises;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.isWithinPremises,
  });

  /// Serializes this record for Firestore persistence.
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'timestamp': timestamp.toIso8601String(),
    'type': type.name,
    'latitude': latitude,
    'longitude': longitude,
    'isWithinPremises': isWithinPremises,
  };

  /// Safely parses a record from a Firestore document map.
  factory AttendanceRecord.fromJson(
    Map<String, dynamic> json, {
    String? docId,
  }) {
    final rawType = json['type']?.toString();
    final type = AttendanceType.values.firstWhere(
      (e) => e.name == rawType,
      orElse: () => AttendanceType.checkOut,
    );

    return AttendanceRecord(
      id: docId ?? json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      timestamp: _parseTimestamp(json['timestamp']),
      type: type,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      isWithinPremises: json['isWithinPremises'] is bool
          ? json['isWithinPremises'] as bool
          : false,
    );
  }

  static DateTime _parseTimestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    timestamp,
    type,
    latitude,
    longitude,
    isWithinPremises,
  ];
}

class AttendanceRepository {
  final LocationService _locationService;
  final FirebaseFirestore? _firestore;
  final String _hotelId;

  // Hotel Coordinates (Default: Central Park, CP, New Delhi)
  static const double hotelLat = 28.6297;
  static const double hotelLng = 77.2177;
  static const double allowedRadiusMeters = 200; // 200 meters radius

  AttendanceRepository({
    LocationService? locationService,
    FirebaseFirestore? firestore,
    String? hotelId,
  }) : _locationService = locationService ?? LocationService(),
       _firestore = firestore,
       _hotelId = (hotelId ?? '').trim();

  CollectionReference<Map<String, dynamic>>? get _collection {
    if (_hotelId.isEmpty) return null;
    final db = _firestore ?? FirebaseFirestore.instance;
    return db.collection('hotels').doc(_hotelId).collection('attendance');
  }

  AttendanceRecord? _recordFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    try {
      final raw = doc.data();
      final map = Map<String, dynamic>.from(raw);
      return AttendanceRecord.fromJson(map, docId: doc.id);
    } catch (e) {
      debugPrint('AttendanceRepository: skipping malformed doc ${doc.id}: $e');
      return null;
    }
  }

  AttendanceStatus _statusForDay(List<AttendanceRecord> dayRecords) {
    if (dayRecords.isEmpty) return AttendanceStatus.absent;

    final checkInRecord = dayRecords.firstWhere(
      (r) => r.type == AttendanceType.checkIn,
      orElse: () => dayRecords.first,
    );

    if (checkInRecord.type != AttendanceType.checkIn) {
      return AttendanceStatus.absent;
    }

    final checkInTime = checkInRecord.timestamp;
    final lateThreshold = DateTime(
      checkInTime.year,
      checkInTime.month,
      checkInTime.day,
      9,
      30,
    );
    return checkInTime.isAfter(lateThreshold)
        ? AttendanceStatus.late
        : AttendanceStatus.present;
  }

  Future<List<AttendanceRecord>> getHistory(String userId) async {
    final collection = _collection;
    if (collection == null || userId.trim().isEmpty) return [];

    try {
      final snapshot = await collection
          .where('userId', isEqualTo: userId)
          .get();
      final records = snapshot.docs
          .map(_recordFromDoc)
          .whereType<AttendanceRecord>()
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return records;
    } catch (e) {
      debugPrint('AttendanceRepository.getHistory error: $e');
      return [];
    }
  }

  Future<AttendanceRecord> punch(String userId, AttendanceType type) async {
    final collection = _collection;
    if (collection == null) {
      throw StateError('Cannot record attendance without a valid hotelId.');
    }

    // 1. Get Location
    final position = await _locationService.determinePosition();

    // 2. Check Geofence
    final distance = _locationService.getDistanceBetween(
      position.latitude,
      position.longitude,
      hotelLat,
      hotelLng,
    );

    final isWithinPremises = distance <= allowedRadiusMeters;

    if (!isWithinPremises) {
      throw Exception(
        'You are ${(distance - allowedRadiusMeters).toStringAsFixed(0)}m away from the hotel. Please reach the hotel to punch in.',
      );
    }

    // 3. Create & Persist Record
    final docRef = collection.doc();
    final record = AttendanceRecord(
      id: docRef.id,
      userId: userId,
      timestamp: DateTime.now(),
      type: type,
      latitude: position.latitude,
      longitude: position.longitude,
      isWithinPremises: isWithinPremises,
    );

    await docRef.set({...record.toJson(), 'hotelId': _hotelId});
    return record;
  }

  Future<void> regularize(
    String userId,
    DateTime timestamp,
    AttendanceType type,
    String reason,
  ) async {
    final collection = _collection;
    if (collection == null) {
      throw StateError('Cannot regularize attendance without a valid hotelId.');
    }

    final docRef = collection.doc();
    final record = AttendanceRecord(
      id: docRef.id,
      userId: userId,
      timestamp: timestamp,
      type: type,
      latitude: hotelLat, // Assume regularized at hotel
      longitude: hotelLng,
      isWithinPremises: true,
    );

    await docRef.set({
      ...record.toJson(),
      'hotelId': _hotelId,
      'reason': reason,
      'isRegularized': true,
    });
  }

  Future<bool> isCheckedIn(String userId) async {
    final history = await getHistory(userId);
    if (history.isEmpty) return false;
    return history.first.type == AttendanceType.checkIn;
  }

  /// Get attendance status for all users for today.
  Future<Map<String, AttendanceStatus>> getAllUsersAttendanceToday() async {
    final collection = _collection;
    if (collection == null) return {};

    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    try {
      final snapshot = await collection
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: todayStart.toIso8601String(),
          )
          .where('timestamp', isLessThan: todayEnd.toIso8601String())
          .get();

      final grouped = <String, List<AttendanceRecord>>{};
      for (final doc in snapshot.docs) {
        final record = _recordFromDoc(doc);
        if (record == null || record.userId.isEmpty) continue;
        grouped.putIfAbsent(record.userId, () => []).add(record);
      }

      return {
        for (final entry in grouped.entries)
          entry.key: _statusForDay(entry.value),
      };
    } catch (e) {
      debugPrint('AttendanceRepository.getAllUsersAttendanceToday error: $e');
      return {};
    }
  }

  /// Get monthly attendance for a user.
  Future<Map<DateTime, AttendanceStatus>> getMonthlyAttendance(
    String userId,
    int year,
    int month,
  ) async {
    if (_hotelId.isEmpty || userId.trim().isEmpty) return {};

    final history = await getHistory(userId);
    final Map<DateTime, AttendanceStatus> monthlyData = {};
    final daysInMonth = DateTime(year, month + 1, 0).day;

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final dayEnd = date.add(const Duration(days: 1));

      final dayRecords = history
          .where(
            (r) =>
                !r.timestamp.isBefore(date) && r.timestamp.isBefore(dayEnd),
          )
          .toList();

      monthlyData[date] = _statusForDay(dayRecords);
    }

    return monthlyData;
  }
}

enum AttendanceStatus { present, absent, late, onLeave }
