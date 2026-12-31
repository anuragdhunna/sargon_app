part of '../database_service.dart';

extension DatabaseUsers on DatabaseService {
  CollectionReference _usersRef() => firestore.collection('users');

  /// Stream all users (real-time)
  Stream<List<User>> streamUsers(String hotelId) {
    return _usersRef().where('hotelId', isEqualTo: hotelId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return User.fromJson(data);
      }).toList();
    });
  }

  bool _docBelongsToHotel(Map<String, dynamic> data, String hotelId) {
    final docHotelId = data['hotelId'] as String?;
    final docHotelIds = data['hotelIds'] as List<dynamic>?;
    return docHotelId == hotelId ||
        (docHotelIds != null && docHotelIds.contains(hotelId));
  }

  /// Get user by ID
  Future<User?> getUser(String hotelId, String userId) async {
    final doc = await _usersRef().doc(userId).get();
    if (!doc.exists) return null;
    final data = doc.data() as Map<String, dynamic>;
    if (hotelId != 'system' &&
        hotelId.isNotEmpty &&
        !_docBelongsToHotel(data, hotelId)) {
      return null;
    }
    return User.fromJson(data);
  }

  /// Save user (enforces tenant scope when updating an existing record)
  Future<void> saveUser(User user) async {
    if (user.hotelId.isEmpty && user.hotelIds.isEmpty) {
      throw ArgumentError('User must belong to at least one hotel.');
    }
    final ref = _usersRef().doc(user.id);
    final existing = await ref.get();
    if (existing.exists) {
      final data = existing.data() as Map<String, dynamic>;
      final sameHotel = user.hotelId.isNotEmpty &&
          _docBelongsToHotel(data, user.hotelId);
      final sharesAny = user.hotelIds.any(
        (id) => id.isNotEmpty && _docBelongsToHotel(data, id),
      );
      if (!sameHotel && !sharesAny) {
        throw StateError(
          'Cannot modify user ${user.id} belonging to another hotel.',
        );
      }
    }
    await ref.set(user.toJson());
  }

  /// Update user status (enforces tenant scope unless called with 'system')
  Future<void> updateUserStatus(
    String hotelId,
    String userId,
    bool isActive,
  ) async {
    final ref = _usersRef().doc(userId);
    if (hotelId != 'system') {
      if (hotelId.isEmpty) {
        throw ArgumentError('hotelId must not be empty.');
      }
      final doc = await ref.get();
      if (!doc.exists) {
        throw StateError('User $userId not found.');
      }
      final data = doc.data() as Map<String, dynamic>;
      if (!_docBelongsToHotel(data, hotelId)) {
        throw StateError(
          'Cannot update status for user $userId belonging to another hotel.',
        );
      }
    }
    await ref.update({
      'status': isActive ? UserStatus.active.name : UserStatus.inactive.name,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  /// Delete user (enforces tenant scope unless called with 'system')
  Future<void> deleteUser(String hotelId, String userId) async {
    final ref = _usersRef().doc(userId);
    if (hotelId != 'system') {
      if (hotelId.isEmpty) {
        throw ArgumentError('hotelId must not be empty.');
      }
      final doc = await ref.get();
      if (!doc.exists) return;
      final data = doc.data() as Map<String, dynamic>;
      if (!_docBelongsToHotel(data, hotelId)) {
        throw StateError(
          'Cannot delete user $userId belonging to another hotel.',
        );
      }
    }
    await ref.delete();
  }
}

extension DatabaseOwners on DatabaseService {
  /// Stream all owners in a hotel
  Stream<List<User>> streamOwners(String hotelId) {
    return firestore
        .collection('users')
        .where('hotelId', isEqualTo: hotelId)
        .where('role', isEqualTo: UserRole.owner.name)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return User.fromJson(doc.data());
          }).toList();
        });
  }

  /// Stream ALL owners (for Super Admin)
  Stream<List<User>> streamAllOwners() {
    return firestore
        .collection('users')
        .where('role', isEqualTo: UserRole.owner.name)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return User.fromJson(doc.data());
          }).toList();
        });
  }
}
