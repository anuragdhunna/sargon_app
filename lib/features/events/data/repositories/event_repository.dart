import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/models/models.dart';
import '../../../../core/repositories/base_firestore_repository.dart';

class EventRepository extends BaseFirestoreRepository<PrivateEvent> {
  String? _lastHotelId;

  EventRepository({super.firestore, super.auth})
    : super(collectionPath: 'events');

  CollectionReference<Map<String, dynamic>> _hotelCol(
    String hotelId,
    String name,
  ) {
    _lastHotelId = hotelId;
    return firestore.collection('hotels').doc(hotelId).collection(name);
  }

  @override
  PrivateEvent fromJson(Map<String, dynamic> json) =>
      PrivateEvent.fromJson(json);

  // Halls (under hotels/{hotelId}/halls)
  Future<List<Hall>> fetchHalls(String hotelId) async {
    final snapshot = await _hotelCol(
      hotelId,
      'halls',
    ).where('isDeleted', isEqualTo: false).get();
    return snapshot.docs.map((doc) => Hall.fromJson(doc.data())).toList();
  }

  Future<void> saveHall(Hall hall) async {
    await _hotelCol(hall.hotelId, 'halls').doc(hall.id).set({
      ...hall.toJson(),
      '_userId': auth.currentUser?.uid,
    });
  }

  // Hall Features (under hotels/{hotelId}/hall_features)
  Future<List<HallFeature>> fetchHallFeatures(String hotelId) async {
    final snapshot = await _hotelCol(
      hotelId,
      'hall_features',
    ).where('isDeleted', isEqualTo: false).get();
    return snapshot.docs
        .map((doc) => HallFeature.fromJson(doc.data()))
        .toList();
  }

  Future<void> saveHallFeature(HallFeature feature) async {
    await _hotelCol(feature.hotelId, 'hall_features').doc(feature.id).set({
      ...feature.toJson(),
      '_userId': auth.currentUser?.uid,
    });
  }

  // Events (under hotels/{hotelId}/events)
  Stream<List<PrivateEvent>> streamEvents(String hotelId) {
    return _hotelCol(hotelId, 'events')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => fromJson(d.data())).toList());
  }

  Future<List<PrivateEvent>> fetchEvents(String hotelId) async {
    final snapshot = await _hotelCol(
      hotelId,
      'events',
    ).where('isDeleted', isEqualTo: false).get();
    return snapshot.docs.map((doc) => fromJson(doc.data())).toList();
  }

  Future<void> saveEvent(PrivateEvent event) async {
    await _hotelCol(event.hotelId, 'events').doc(event.id).set({
      ...event.toJson(),
      '_userId': auth.currentUser?.uid,
    });
  }

  Future<void> updateEventStatus(String eventId, EventStatus status) async {
    final hotelId = _lastHotelId;
    if (hotelId == null) {
      throw StateError('hotelId not set before updateEventStatus');
    }
    await _hotelCol(hotelId, 'events').doc(eventId).update({
      'status': status.name,
      '_userId': auth.currentUser?.uid,
    });
  }

  // Utility
  String nextId(String path, {String? hotelId}) {
    if (hotelId != null) {
      return _hotelCol(hotelId, path).doc().id;
    }
    return firestore.collection(path).doc().id;
  }

  Stream<List<Hall>> streamHalls(String hotelId) {
    return _hotelCol(hotelId, 'halls')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => Hall.fromJson(d.data())).toList());
  }

  Stream<List<HallFeature>> streamHallFeatures(String hotelId) {
    return _hotelCol(hotelId, 'hall_features')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => HallFeature.fromJson(d.data())).toList());
  }

  Stream<List<User>> streamStaff(String hotelId) {
    _lastHotelId = hotelId;
    return firestore
        .collection('users')
        .where('hotelId', isEqualTo: hotelId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => User.fromJson(d.data())).toList());
  }

  Future<void> saveVendor(Vendor vendor) async {
    await _hotelCol(vendor.hotelId, 'vendors').doc(vendor.id).set({
      ...vendor.toJson(),
      'hotelId': vendor.hotelId,
    });
  }

  Future<void> saveEventPO(EventPO po) async {
    await _hotelCol(po.hotelId, 'event_pos').doc(po.id).set(po.toJson());
  }

  Stream<List<EventPO>> streamEventPOs(String eventId) {
    final hotelId = _lastHotelId;
    if (hotelId == null) return const Stream.empty();
    return _hotelCol(hotelId, 'event_pos')
        .where('eventId', isEqualTo: eventId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => EventPO.fromJson(d.data())).toList());
  }

  Stream<List<EventStaffAssignment>> streamStaffAssignments(String eventId) {
    final hotelId = _lastHotelId;
    if (hotelId == null) return const Stream.empty();
    return _hotelCol(hotelId, 'event_staff')
        .where('eventId', isEqualTo: eventId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map(
          (s) => s.docs
              .map((d) => EventStaffAssignment.fromJson(d.data()))
              .toList(),
        );
  }

  Future<void> saveStaffAssignment(EventStaffAssignment assignment) async {
    await _hotelCol(
      assignment.hotelId,
      'event_staff',
    ).doc(assignment.id).set(assignment.toJson());
  }

  Stream<List<TaxRule>> streamEventTaxRules(String hotelId) {
    return _hotelCol(hotelId, 'event_taxes')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .asyncMap((s) async {
          final eventRules = s.docs
              .map((d) => TaxRule.fromJson(d.data()))
              .toList();
          if (eventRules.isNotEmpty) return eventRules;

          final fallback = await _hotelCol(hotelId, 'taxRules').get();
          return fallback.docs
              .map((d) => TaxRule.fromJson(d.data()))
              .where((r) => !r.isDeleted && r.isActive)
              .toList();
        });
  }

  Future<List<TaxRule>> fetchEventTaxRules(String hotelId) async {
    final snapshot = await _hotelCol(
      hotelId,
      'event_taxes',
    ).where('isDeleted', isEqualTo: false).get();
    final eventRules = snapshot.docs
        .map((doc) => TaxRule.fromJson(doc.data()))
        .toList();
    if (eventRules.isNotEmpty) return eventRules;

    final fallback = await _hotelCol(hotelId, 'taxRules').get();
    return fallback.docs
        .map((doc) => TaxRule.fromJson(doc.data()))
        .where((r) => !r.isDeleted && r.isActive)
        .toList();
  }

  Stream<List<EventIncident>> streamEventIncidents(String eventId) {
    final hotelId = _lastHotelId;
    if (hotelId == null) return const Stream.empty();
    return _hotelCol(hotelId, 'event_incidents')
        .where('eventId', isEqualTo: eventId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map(
          (s) => s.docs.map((d) => EventIncident.fromJson(d.data())).toList(),
        );
  }

  Future<void> saveEventIncident(EventIncident incident) async {
    await _hotelCol(
      incident.hotelId,
      'event_incidents',
    ).doc(incident.id).set(incident.toJson());
  }

  Future<List<EventIncident>> fetchEventIncidents(String eventId) async {
    final hotelId = _lastHotelId;
    if (hotelId == null) return const [];
    final snapshot = await _hotelCol(hotelId, 'event_incidents')
        .where('eventId', isEqualTo: eventId)
        .where('isDeleted', isEqualTo: false)
        .get();
    return snapshot.docs
        .map((doc) => EventIncident.fromJson(doc.data()))
        .toList();
  }

  Future<void> deleteHallFeature(String id) async {
    final hotelId = _lastHotelId;
    if (hotelId == null) {
      throw StateError('hotelId not set before deleteHallFeature');
    }
    await _hotelCol(hotelId, 'hall_features').doc(id).update({
      'isDeleted': true,
      '_userId': auth.currentUser?.uid,
    });
  }

  Stream<List<MenuItem>> streamMenuItems(String hotelId) {
    return _hotelCol(hotelId, 'menu_items')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => MenuItem.fromJson(d.data())).toList());
  }

  Stream<List<Vendor>> streamVendors(String hotelId) {
    return _hotelCol(hotelId, 'vendors')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.map((d) => Vendor.fromJson(d.data())).toList());
  }
}
