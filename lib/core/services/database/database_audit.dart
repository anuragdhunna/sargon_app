part of '../database_service.dart';

extension DatabaseAudit on DatabaseService {
  CollectionReference _auditLogsRef() => firestore.collection('audit_logs');

  /// Stream audit logs for a specific hotel (sorted newest-first in Dart to avoid composite index requirement)
  Stream<List<AuditLog>> streamAuditLogs(String hotelId) {
    return _auditLogsRef().where('hotelId', isEqualTo: hotelId).snapshots().map(
      (snapshot) {
        final logs = snapshot.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return AuditLog.fromJson(data);
        }).toList();
        logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return logs;
      },
    );
  }

  /// Stream all audit logs (for Super Admin), sorted newest-first in Dart
  Stream<List<AuditLog>> streamAllAuditLogs() {
    return _auditLogsRef().snapshots().map((snapshot) {
      final logs = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return AuditLog.fromJson(data);
      }).toList();
      logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return logs;
    });
  }

  /// Fetch all audit logs once, sorted newest-first in Dart
  Future<List<AuditLog>> getAllAuditLogs() async {
    final snapshot = await _auditLogsRef().get();
    final logs = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return AuditLog.fromJson(data);
    }).toList();
    logs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return logs;
  }

  /// Save an audit log to root `audit_logs` (matches `firestore.rules`).
  /// Ensures `hotelId` is always present for `belongsToHotel` rule checks.
  Future<void> saveAuditLog(AuditLog log) async {
    final data = log.toJson();
    data['hotelId'] = log.hotelId;
    await _auditLogsRef().doc(log.id).set(data);
  }
}
