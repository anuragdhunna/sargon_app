import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/audit_log.dart';
import '../../../core/models/crm_models.dart';
import '../../../core/models/reservation_model.dart';
import '../../../core/models/restaurant_models.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/database_service.dart';

/// Base state for [ReservationCubit].
abstract class ReservationState extends Equatable {
  /// Creates a [ReservationState].
  const ReservationState();

  @override
  List<Object?> get props => <Object?>[];
}

/// Initial idle state before any stream subscription starts.
class ReservationInitial extends ReservationState {
  /// Creates a [ReservationInitial].
  const ReservationInitial();
}

/// Loading state while initial Firestore snapshots are fetched.
class ReservationLoading extends ReservationState {
  /// Creates a [ReservationLoading].
  const ReservationLoading();
}

/// Loaded state carrying live reservations and walk-in waitlist entries.
class ReservationLoaded extends ReservationState {
  /// Non-deleted reservations sorted chronologically by `dateTime`.
  final List<Reservation> reservations;

  /// Non-deleted waitlist entries sorted chronologically by `joinedAt`.
  final List<WaitlistEntry> waitlist;

  /// Creates a [ReservationLoaded].
  const ReservationLoaded({
    required this.reservations,
    required this.waitlist,
  });

  /// Returns a copy with updated lists.
  ReservationLoaded copyWith({
    List<Reservation>? reservations,
    List<WaitlistEntry>? waitlist,
  }) {
    return ReservationLoaded(
      reservations: reservations ?? this.reservations,
      waitlist: waitlist ?? this.waitlist,
    );
  }

  @override
  List<Object?> get props => <Object?>[reservations, waitlist];
}

/// Error state emitted when a stream or write operation fails.
class ReservationError extends ReservationState {
  /// User-facing error message.
  final String message;

  /// Creates a [ReservationError].
  const ReservationError({required this.message});

  @override
  List<Object?> get props => <Object?>[message];
}

/// Cubit managing table reservations and walk-in waitlist entries in Firestore.
///
/// Data is scoped under `hotels/{hotelId}/reservations` and
/// `hotels/{hotelId}/waitlist`. Soft-deleted documents (`isDeleted == true`)
/// are filtered out and records are sorted in Dart to avoid composite indexes.
class ReservationCubit extends Cubit<ReservationState> {
  final FirebaseFirestore _firestore;
  final DatabaseService _databaseService;
  final AuditService? _auditService;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _reservationsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _waitlistSubscription;

  List<Reservation> _reservations = const <Reservation>[];
  List<WaitlistEntry> _waitlist = const <WaitlistEntry>[];
  bool _reservationsReady = false;
  bool _waitlistReady = false;
  String? _activeHotelId;

  /// Creates a [ReservationCubit] using optional injectable dependencies.
  ReservationCubit({
    FirebaseFirestore? firestore,
    DatabaseService? databaseService,
    AuditService? auditService,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _databaseService =
           databaseService ??
           DatabaseService(firestore: firestore ?? FirebaseFirestore.instance),
       _auditService = auditService,
       super(const ReservationInitial());

  CollectionReference<Map<String, dynamic>> _reservationsRef(String hotelId) =>
      _firestore.collection('hotels').doc(hotelId).collection('reservations');

  CollectionReference<Map<String, dynamic>> _waitlistRef(String hotelId) =>
      _firestore.collection('hotels').doc(hotelId).collection('waitlist');

  /// Starts streaming reservations and waitlist entries for [hotelId].
  void load(String hotelId) {
    _activeHotelId = hotelId;
    _reservationsReady = false;
    _waitlistReady = false;
    emit(const ReservationLoading());

    _reservationsSubscription?.cancel();
    _waitlistSubscription?.cancel();

    _reservationsSubscription = _reservationsRef(hotelId)
        .snapshots()
        .listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            final List<Reservation> items = snapshot.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                      Reservation.fromJson(<String, dynamic>{
                        ...doc.data(),
                        'id': doc.id,
                        'hotelId': doc.data()['hotelId'] ?? hotelId,
                      }),
                )
                .where((Reservation r) => !r.isDeleted)
                .toList()
              ..sort(
                (Reservation a, Reservation b) =>
                    a.dateTime.compareTo(b.dateTime),
              );
            _reservations = items;
            _reservationsReady = true;
            _emitLoadedIfReady();
          },
          onError: (Object error) {
            emit(ReservationError(message: 'Failed to load reservations: $error'));
          },
        );

    _waitlistSubscription = _waitlistRef(hotelId)
        .snapshots()
        .listen(
          (QuerySnapshot<Map<String, dynamic>> snapshot) {
            final List<WaitlistEntry> items = snapshot.docs
                .map(
                  (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                      WaitlistEntry.fromJson(<String, dynamic>{
                        ...doc.data(),
                        'id': doc.id,
                        'hotelId': doc.data()['hotelId'] ?? hotelId,
                      }),
                )
                .where((WaitlistEntry e) => !e.isDeleted)
                .toList()
              ..sort(
                (WaitlistEntry a, WaitlistEntry b) =>
                    a.joinedAt.compareTo(b.joinedAt),
              );
            _waitlist = items;
            _waitlistReady = true;
            _emitLoadedIfReady();
          },
          onError: (Object error) {
            emit(ReservationError(message: 'Failed to load waitlist: $error'));
          },
        );
  }

  /// Retries loading for the most recently requested hotel.
  void retry() {
    final String? hotelId = _activeHotelId;
    if (hotelId != null) {
      load(hotelId);
    }
  }

  void _emitLoadedIfReady() {
    if (!_reservationsReady && !_waitlistReady) return;
    emit(
      ReservationLoaded(
        reservations: List<Reservation>.unmodifiable(_reservations),
        waitlist: List<WaitlistEntry>.unmodifiable(_waitlist),
      ),
    );
  }

  /// Picks the smallest available, active table with `maxCapacity >= pax`.
  TableEntity? findBestTable(List<TableEntity> tables, int pax) {
    final List<TableEntity> candidates = tables
        .where(
          (TableEntity t) =>
              t.isActive &&
              !t.isDeleted &&
              t.status == TableStatus.available &&
              t.maxCapacity >= pax,
        )
        .toList()
      ..sort((TableEntity a, TableEntity b) {
        final int byCapacity = a.maxCapacity.compareTo(b.maxCapacity);
        if (byCapacity != 0) return byCapacity;
        return a.tableCode.compareTo(b.tableCode);
      });
    return candidates.isEmpty ? null : candidates.first;
  }

  /// Checks whether an active reservation overlaps [start] on [tableId].
  bool hasOverlapConflict(
    String tableId,
    DateTime start, {
    Duration window = const Duration(hours: 2),
    String? excludeId,
  }) {
    if (tableId.isEmpty) return false;
    return _reservations.any((Reservation reservation) {
      if (!reservation.isActive) return false;
      if (reservation.id == excludeId) return false;
      if (reservation.tableId != tableId) return false;
      return reservation.dateTime.difference(start).abs() < window;
    });
  }

  /// Saves (creates or updates) a [reservation].
  ///
  /// When confirmed with a table on the same calendar day (or within 4 hours),
  /// marks that table as [TableStatus.reserved].
  /// Returns `null` on success or a user-friendly error message on failure.
  Future<String?> saveReservation(Reservation reservation) async {
    try {
      final CollectionReference<Map<String, dynamic>> col = _reservationsRef(
        reservation.hotelId,
      );
      final String docId = reservation.id.isEmpty ? col.doc().id : reservation.id;
      final DateTime now = DateTime.now();
      final Reservation payload = reservation.copyWith(
        id: docId,
        createdOn: reservation.createdOn ?? now,
        updatedOn: now,
      );
      await col.doc(docId).set(payload.toJson(), SetOptions(merge: true));

      await _upsertCustomerFromGuest(
        hotelId: payload.hotelId,
        name: payload.guestName,
        phone: payload.guestPhone,
      );

      final String? tableId = payload.tableId;
      if (payload.status == ReservationStatus.confirmed &&
          tableId != null &&
          tableId.isNotEmpty &&
          _isDueTodayOrSoon(payload.dateTime, now)) {
        await _databaseService.updateTableStatus(
          payload.hotelId,
          tableId,
          TableStatus.reserved,
        );
      }
      return null;
    } catch (error) {
      return 'Failed to save reservation: $error';
    }
  }

  /// Cancels a reservation with a required [reason] and optional [refundAmount].
  ///
  /// Sets `refundStatus` to `'pending'` when [refundAmount] > 0 else `'none'`,
  /// releases the assigned table back to [TableStatus.available] if currently
  /// [TableStatus.reserved], and records an audit log entry.
  Future<String?> cancelReservationWithRefund({
    required String hotelId,
    required String id,
    required String reason,
    double refundAmount = 0,
    String? performedBy,
    String? performedByRole,
  }) async {
    try {
      final Reservation? existing = await _findReservation(hotelId, id);
      final String refundStatus = refundAmount > 0 ? 'pending' : 'none';
      final DateTime now = DateTime.now();

      await _reservationsRef(hotelId).doc(id).update(<String, dynamic>{
        'status': ReservationStatus.cancelled.name,
        'cancellationReason': reason.trim(),
        'refundAmount': refundAmount,
        'refundStatus': refundStatus,
        'updatedOn': now.toIso8601String(),
      });

      await _releaseTableIfReserved(hotelId, existing?.tableId);

      await _logAudit(
        hotelId: hotelId,
        entityId: id,
        event: 'RESERVATION_CANCELLED',
        description:
            'Reservation cancelled${existing != null ? ' for ${existing.guestName}' : ''}: ${reason.trim()}'
            '${refundAmount > 0 ? ' (Refund pending: ₹${refundAmount.toStringAsFixed(0)})' : ''}',
        performedBy: performedBy,
        performedByRole: performedByRole,
        metadata: <String, dynamic>{
          'event': 'RESERVATION_CANCELLED',
          'reason': reason.trim(),
          'refundAmount': refundAmount,
          'refundStatus': refundStatus,
          if (existing?.tableId != null) 'tableId': existing!.tableId,
        },
      );
      return null;
    } catch (error) {
      return 'Failed to cancel reservation: $error';
    }
  }

  /// Updates the status of a reservation document.
  ///
  /// When transitioning to [ReservationStatus.noShow], releases the assigned
  /// table if currently [TableStatus.reserved] and logs an audit entry.
  /// Returns `null` on success or a user-friendly error message on failure.
  Future<String?> updateReservationStatus(
    String hotelId,
    String id,
    ReservationStatus status, {
    String? performedBy,
    String? performedByRole,
  }) async {
    try {
      final Reservation? existing = status == ReservationStatus.noShow
          ? await _findReservation(hotelId, id)
          : null;

      if (status == ReservationStatus.noShow &&
          existing != null &&
          DateTime.now().isBefore(existing.dateTime)) {
        return 'Cannot mark No-Show before scheduled reservation time';
      }

      await _reservationsRef(hotelId).doc(id).update(<String, dynamic>{
        'status': status.name,
        'updatedOn': DateTime.now().toIso8601String(),
      });

      if (status == ReservationStatus.noShow) {
        await _releaseTableIfReserved(hotelId, existing?.tableId);
        await _logAudit(
          hotelId: hotelId,
          entityId: id,
          event: 'RESERVATION_NO_SHOW',
          description:
              'Reservation marked No-Show${existing != null ? ' for ${existing.guestName}' : ''}',
          performedBy: performedBy,
          performedByRole: performedByRole,
          metadata: <String, dynamic>{
            'event': 'RESERVATION_NO_SHOW',
            if (existing?.tableId != null) 'tableId': existing!.tableId,
          },
        );
      }
      return null;
    } catch (error) {
      return 'Failed to update reservation: $error';
    }
  }

  bool _isDueTodayOrSoon(DateTime dateTime, DateTime now) {
    final bool sameDay =
        dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day;
    final bool withinFourHours =
        !dateTime.isBefore(now) && dateTime.difference(now).inMinutes <= 240;
    return sameDay || withinFourHours;
  }

  Future<Reservation?> _findReservation(String hotelId, String id) async {
    for (final Reservation r in _reservations) {
      if (r.id == id) return r;
    }
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _reservationsRef(hotelId).doc(id).get();
    final Map<String, dynamic>? data = doc.data();
    if (data == null) return null;
    return Reservation.fromJson(<String, dynamic>{
      ...data,
      'id': doc.id,
      'hotelId': data['hotelId'] ?? hotelId,
    });
  }

  Future<void> _releaseTableIfReserved(String hotelId, String? tableId) async {
    if (tableId == null || tableId.isEmpty) return;
    try {
      final DocumentSnapshot<Map<String, dynamic>> tableDoc = await _firestore
          .collection('hotels')
          .doc(hotelId)
          .collection('tables')
          .doc(tableId)
          .get();
      final String? rawStatus = tableDoc.data()?['status']?.toString();
      if (rawStatus == TableStatus.reserved.name) {
        await _databaseService.updateTableStatus(
          hotelId,
          tableId,
          TableStatus.available,
        );
      }
    } catch (_) {
      // Do not fail reservation status change if table lookup/release fails.
    }
  }

  Future<void> _logAudit({
    required String hotelId,
    required String entityId,
    required String event,
    required String description,
    String? performedBy,
    String? performedByRole,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final AuditService audit = _auditService ?? AuditService();
      await audit.log(
        hotelId: hotelId,
        entity: 'reservation',
        entityId: entityId,
        action: AuditAction.statusChange,
        description: description,
        performedBy: performedBy,
        performedByRole: performedByRole,
        metadata: <String, dynamic>{'event': event, ...?metadata},
      );
    } catch (_) {
      // AuditService may be uninitialized in isolated widget/unit tests.
    }
  }

  /// Saves (creates or updates) a walk-in waitlist [entry].
  ///
  /// Returns `null` on success or a user-friendly error message on failure.
  Future<String?> saveWaitlistEntry(WaitlistEntry entry) async {
    try {
      final CollectionReference<Map<String, dynamic>> col = _waitlistRef(
        entry.hotelId,
      );
      final String docId = entry.id.isEmpty ? col.doc().id : entry.id;
      final DateTime now = DateTime.now();
      final WaitlistEntry payload = entry.copyWith(
        id: docId,
        createdOn: entry.createdOn ?? now,
        updatedOn: now,
      );
      await col.doc(docId).set(payload.toJson(), SetOptions(merge: true));
      await _upsertCustomerFromGuest(
        hotelId: payload.hotelId,
        name: payload.guestName,
        phone: payload.guestPhone,
      );
      return null;
    } catch (error) {
      return 'Failed to save waitlist entry: $error';
    }
  }

  /// Updates the status of a waitlist document.
  ///
  /// Returns `null` on success or a user-friendly error message on failure.
  Future<String?> updateWaitlistStatus(
    String hotelId,
    String id,
    WaitlistStatus status,
  ) async {
    try {
      await _waitlistRef(hotelId).doc(id).update(<String, dynamic>{
        'status': status.name,
        'updatedOn': DateTime.now().toIso8601String(),
      });
      return null;
    } catch (error) {
      return 'Failed to update waitlist entry: $error';
    }
  }

  /// Seats a walk-in waitlist entry at [tableId] (`tableCode`).
  ///
  /// Marks the waitlist entry as [WaitlistStatus.seated], appends the assigned
  /// table code to its notes, and sets [tableId] to [TableStatus.occupied].
  Future<String?> seatWaitlistEntry({
    required String hotelId,
    required String entryId,
    required String tableId,
    required String tableCode,
  }) async {
    try {
      final WaitlistEntry? existing = _waitlist
          .where((WaitlistEntry e) => e.id == entryId)
          .firstOrNull;
      final String seatNote = 'Seated at $tableCode';
      final String existingNotes = (existing?.notes ?? '').trim();
      final String updatedNotes =
          existingNotes.isEmpty ? seatNote : '$existingNotes • $seatNote';

      await _waitlistRef(hotelId).doc(entryId).update(<String, dynamic>{
        'status': WaitlistStatus.seated.name,
        'notes': updatedNotes,
        'updatedOn': DateTime.now().toIso8601String(),
      });
      await _databaseService.updateTableStatus(
        hotelId,
        tableId,
        TableStatus.occupied,
      );
      return null;
    } catch (error) {
      return 'Failed to seat waitlist entry: $error';
    }
  }

  Future<void> _upsertCustomerFromGuest({
    required String hotelId,
    required String name,
    required String phone,
  }) async {
    final String normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (hotelId.isEmpty || normalized.isEmpty) return;
    try {
      final CollectionReference<Map<String, dynamic>> col = _firestore
          .collection('hotels')
          .doc(hotelId)
          .collection('customers');
      final QuerySnapshot<Map<String, dynamic>> snap = await col.get();
      final bool exists = snap.docs.any((
        QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
        final String existing =
            (doc.data()['phone']?.toString() ?? '').replaceAll(
              RegExp(r'\D'),
              '',
            );
        return existing.isNotEmpty && existing == normalized;
      });
      if (exists) return;

      final DocumentReference<Map<String, dynamic>> ref = col.doc();
      final DateTime now = DateTime.now();
      final String trimmedName = name.trim();
      final Customer customer = Customer(
        id: ref.id,
        hotelId: hotelId,
        name: trimmedName.isEmpty ? 'Guest' : trimmedName,
        phone: normalized,
        lastVisit: now,
        totalBookings: 1,
        totalSpent: 0.0,
        createdOn: now,
        updatedOn: now,
        isDeleted: false,
      );
      await ref.set(customer.toJson());
    } catch (_) {
      // Best-effort CRM sync: never fail reservation or waitlist save.
    }
  }

  @override
  Future<void> close() {
    _reservationsSubscription?.cancel();
    _waitlistSubscription?.cancel();
    return super.close();
  }
}
