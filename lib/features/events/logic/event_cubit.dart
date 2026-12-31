import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/models/models.dart';
import '../data/repositories/event_repository.dart';

part 'event_state.dart';

class EventCubit extends Cubit<EventState> {
  final EventRepository _repository;
  final Map<String, StreamSubscription<dynamic>> _subs = {};
  String? _hotelId;

  EventRepository get repository => _repository;

  EventCubit(this._repository) : super(const EventInitial());

  void _listen<T>(
    String key,
    Stream<T> stream,
    void Function(T data) onData, {
    void Function(Object error)? onError,
  }) {
    _subs[key]?.cancel();
    _subs[key] = stream.listen(onData, onError: onError);
  }

  @override
  Future<void> close() async {
    for (final sub in _subs.values) {
      await sub.cancel();
    }
    _subs.clear();
    return super.close();
  }

  void setHotelId(String hotelId) {
    _hotelId = hotelId;
  }

  String get hotelId {
    if (_hotelId == null) {
      throw Exception('HotelId not set in EventCubit');
    }
    return _hotelId!;
  }

  void streamHalls() {
    final currentHotelId = _hotelId;
    if (currentHotelId == null || currentHotelId.isEmpty) {
      emit(
        state.copyWith(
          status: EventStatusType.error,
          message: 'HotelId not set in EventCubit',
        ),
      );
      return;
    }
    emit(state.copyWith(status: EventStatusType.loading));
    _listen<List<Hall>>(
      'halls',
      _repository.streamHalls(currentHotelId),
      (halls) =>
          emit(state.copyWith(halls: halls, status: EventStatusType.loaded)),
      onError: (e) => emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      ),
    );
  }

  void streamMenuItems() {
    _listen<List<MenuItem>>(
      'menuItems',
      _repository.streamMenuItems(hotelId),
      (items) => emit(state.copyWith(menuItems: items)),
    );
  }

  void streamVendors() {
    _listen<List<Vendor>>(
      'vendors',
      _repository.streamVendors(hotelId),
      (vendors) => emit(state.copyWith(vendors: vendors)),
    );
  }

  void streamStaff() {
    _listen<List<User>>(
      'staff',
      _repository.streamStaff(hotelId),
      (staff) => emit(state.copyWith(staff: staff)),
    );
  }

  Future<void> saveVendor(Vendor vendor) async {
    try {
      await _repository.saveVendor(vendor);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  void streamEvents() {
    emit(state.copyWith(status: EventStatusType.loading));
    _listen<List<PrivateEvent>>(
      'events',
      _repository.streamEvents(hotelId),
      (events) =>
          emit(state.copyWith(events: events, status: EventStatusType.loaded)),
      onError: (e) => emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      ),
    );
  }

  Future<void> saveHall(Hall hall) async {
    try {
      await _repository.saveHall(hall);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> saveEvent(PrivateEvent event, {bool forceSave = false}) async {
    try {
      if (!forceSave && checkConflicts(event)) {
        emit(
          state.copyWith(
            status: EventStatusType.error,
            message: 'Hall already booked for this time.',
          ),
        );
        return;
      }
      await _repository.saveEvent(event);
      await _upsertCustomerFromGuest(
        hotelId: event.hotelId,
        name: event.guestName,
        phone: event.guestPhone,
      );
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> _upsertCustomerFromGuest({
    required String hotelId,
    required String name,
    required String phone,
  }) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (hotelId.isEmpty || normalized.isEmpty) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('hotels')
          .doc(hotelId)
          .collection('customers');
      final snap = await col.get();
      final exists = snap.docs.any((doc) {
        final existing = (doc.data()['phone']?.toString() ?? '').replaceAll(
          RegExp(r'\D'),
          '',
        );
        return existing.isNotEmpty && existing == normalized;
      });
      if (exists) return;

      final ref = col.doc();
      final now = DateTime.now();
      final trimmedName = name.trim();
      final customer = Customer(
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
      // Best-effort CRM sync: never fail event save.
    }
  }

  bool checkConflicts(PrivateEvent newEvent) {
    for (var event in state.events) {
      if (event.id == newEvent.id) continue;
      if (event.status != EventStatus.confirmed &&
          event.status != EventStatus.live) {
        continue;
      }

      // Check date
      if (event.date.year == newEvent.date.year &&
          event.date.month == newEvent.date.month &&
          event.date.day == newEvent.date.day) {
        // Check hall overlap
        final hallOverlap = event.hallIds.any(
          (id) => newEvent.hallIds.contains(id),
        );
        if (hallOverlap) {
          // Check time overlap
          if (isTimeOverlap(
            event.startTime,
            event.endTime,
            newEvent.startTime,
            newEvent.endTime,
          )) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Returns conflict warnings when another active event overlaps in date/time
  /// and shares any selected feature IDs or custom add-ons (case-insensitive).
  List<String> checkEquipmentConflicts(PrivateEvent candidate) {
    final candidateFeatureIds = candidate.featureSelections
        .where((f) => f.isSelected)
        .map((f) => f.featureId.toLowerCase())
        .toSet();
    final candidateAddOns = candidate.customAddOns
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .map((a) => a.toLowerCase())
        .toSet();

    if (candidateFeatureIds.isEmpty && candidateAddOns.isEmpty) {
      return const [];
    }

    final featureNames = <String, String>{
      for (final f in state.hallFeatures) f.id.toLowerCase(): f.name,
    };

    final warnings = <String>[];
    for (final event in state.events) {
      if (event.id == candidate.id) continue;
      if (event.isDeleted || event.status == EventStatus.archived) continue;

      final sameDate = event.date.year == candidate.date.year &&
          event.date.month == candidate.date.month &&
          event.date.day == candidate.date.day;
      if (!sameDate) continue;

      if (!isTimeOverlap(
        event.startTime,
        event.endTime,
        candidate.startTime,
        candidate.endTime,
      )) {
        continue;
      }

      final sharedItems = <String>{};
      for (final selection in event.featureSelections) {
        if (!selection.isSelected) continue;
        final idKey = selection.featureId.toLowerCase();
        if (candidateFeatureIds.contains(idKey)) {
          sharedItems.add(featureNames[idKey] ?? selection.featureId);
        }
      }

      for (final addOn in event.customAddOns) {
        final trimmed = addOn.trim();
        if (trimmed.isNotEmpty &&
            candidateAddOns.contains(trimmed.toLowerCase())) {
          sharedItems.add(trimmed);
        }
      }

      if (sharedItems.isNotEmpty) {
        warnings.add(
          'Shared equipment with "${event.name}" '
          '(${event.startTime}-${event.endTime}): ${sharedItems.join(', ')}.',
        );
      }
    }
    return warnings;
  }

  bool isTimeOverlap(String start1, String end1, String start2, String end2) {
    final s1 = _timeToDouble(start1);
    final e1 = _timeToDouble(end1);
    final s2 = _timeToDouble(start2);
    final e2 = _timeToDouble(end2);
    return s1 < e2 && s2 < e1;
  }

  double _timeToDouble(String time) {
    final parts = time.split(':');
    return double.parse(parts[0]) + double.parse(parts[1]) / 60.0;
  }

  Future<void> updateStatus(String eventId, EventStatus status) async {
    try {
      await _repository.updateEventStatus(eventId, status);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> saveEventPO(EventPO po) async {
    try {
      await _repository.saveEventPO(po);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  void streamEventPOs(String eventId) {
    _listen<List<EventPO>>(
      'eventPOs',
      _repository.streamEventPOs(eventId),
      (pos) => emit(state.copyWith(eventPOs: pos)),
    );
  }

  void streamStaffAssignments(String eventId) {
    _listen<List<EventStaffAssignment>>(
      'assignments',
      _repository.streamStaffAssignments(eventId),
      (assignments) => emit(state.copyWith(assignments: assignments)),
    );
  }

  Future<void> saveStaffAssignment(EventStaffAssignment assignment) async {
    try {
      await _repository.saveStaffAssignment(assignment);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  void streamEventTaxRules() {
    _listen<List<TaxRule>>(
      'eventTaxRules',
      _repository.streamEventTaxRules(hotelId),
      (rules) => emit(state.copyWith(eventTaxRules: rules)),
    );
  }

  void streamEventIncidents(String eventId) {
    _listen<List<EventIncident>>(
      'eventIncidents',
      _repository.streamEventIncidents(eventId),
      (incidents) => emit(state.copyWith(eventIncidents: incidents)),
    );
  }

  Future<void> saveEventIncident(EventIncident incident) async {
    try {
      await _repository.saveEventIncident(incident);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> fetchEventIncidents(String eventId) async {
    try {
      final incidents = await _repository.fetchEventIncidents(eventId);
      emit(state.copyWith(eventIncidents: incidents));
    } catch (e) {
      // Log error
    }
  }

  // --- On-Demand Fetch Methods ---

  Future<void> fetchHalls() async {
    emit(state.copyWith(status: EventStatusType.loading));
    try {
      final halls = await _repository.fetchHalls(hotelId);
      emit(state.copyWith(halls: halls, status: EventStatusType.loaded));
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> fetchEvents() async {
    emit(state.copyWith(status: EventStatusType.loading));
    try {
      final events = await _repository.fetchEvents(hotelId);
      emit(state.copyWith(events: events, status: EventStatusType.loaded));
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> fetchEventTaxRules() async {
    try {
      final rules = await _repository.fetchEventTaxRules(hotelId);
      emit(state.copyWith(eventTaxRules: rules));
    } catch (e) {
      // Quietly handle or log
    }
  }

  /// Returns a list of conflicts for a specific time and set of halls.
  /// Used for instant warnings in the UI.
  List<PrivateEvent> getConflictsForDate({
    required DateTime date,
    required String startTime,
    required String endTime,
    required List<String> hallIds,
    String? excludeEventId,
  }) {
    final conflicts = <PrivateEvent>[];
    for (var event in state.events) {
      if (event.id == excludeEventId) continue;
      // Only confirmed/live/billed events cause conflicts. Drafts do not lock halls.
      if (event.status == EventStatus.draft ||
          event.status == EventStatus.archived) {
        continue;
      }

      // Check date
      if (event.date.year == date.year &&
          event.date.month == date.month &&
          event.date.day == date.day) {
        // Check hall overlap
        final hallOverlap = event.hallIds.any((id) => hallIds.contains(id));
        if (hallOverlap) {
          // Check time overlap
          if (isTimeOverlap(
            event.startTime,
            event.endTime,
            startTime,
            endTime,
          )) {
            conflicts.add(event);
          }
        }
      }
    }
    return conflicts;
  }

  Future<void> saveEventAdvancePayment(String eventId, double amount) async {
    try {
      final event = state.events.firstWhere((e) => e.id == eventId);
      final updatedEvent = event.copyWith(advancePayment: amount);
      await _repository.saveEvent(updatedEvent);
      // Refresh events after save to reflect change
      await fetchEvents();
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  // Hall Features
  Future<void> fetchHallFeatures() async {
    emit(state.copyWith(status: EventStatusType.loading));
    streamHallFeatures(); // Switch to stream for real-time updates
  }

  void streamHallFeatures() {
    final currentHotelId = _hotelId;
    if (currentHotelId == null || currentHotelId.isEmpty) {
      emit(
        state.copyWith(
          status: EventStatusType.error,
          message: 'HotelId not set in EventCubit',
        ),
      );
      return;
    }
    _listen<List<HallFeature>>(
      'hallFeatures',
      _repository.streamHallFeatures(currentHotelId),
      (features) => emit(
        state.copyWith(hallFeatures: features, status: EventStatusType.loaded),
      ),
      onError: (e) => emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      ),
    );
  }

  Future<void> saveHallFeature(HallFeature feature) async {
    try {
      await _repository.saveHallFeature(feature);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }

  Future<void> deleteHallFeature(String id) async {
    try {
      await _repository.deleteHallFeature(id);
    } catch (e) {
      emit(
        state.copyWith(status: EventStatusType.error, message: e.toString()),
      );
    }
  }
}
