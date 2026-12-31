import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/checklists/logic/checklist_cubit.dart';
import 'package:hotel_manager/features/rooms/data/room_repository.dart';
import 'package:uuid/uuid.dart';

/// Room Cubit State
abstract class RoomState extends Equatable {
  const RoomState();
}

class RoomInitial extends RoomState {
  @override
  List<Object> get props => [];
}

class RoomLoading extends RoomState {
  @override
  List<Object> get props => [];
}

class RoomLoaded extends RoomState {
  final List<Room> rooms;
  final List<Booking> allBookings;
  final Map<String, Booking> activeBookings; // Current check-ins/reservations
  final DateTime? filterFrom;
  final DateTime? filterTo;
  final bool availableOnly;

  const RoomLoaded({
    required this.rooms,
    required this.allBookings,
    required this.activeBookings,
    this.filterFrom,
    this.filterTo,
    this.availableOnly = false,
  });

  @override
  List<Object?> get props => [
    rooms,
    allBookings,
    activeBookings,
    filterFrom,
    filterTo,
    availableOnly,
  ];

  RoomLoaded copyWith({
    List<Room>? rooms,
    List<Booking>? allBookings,
    Map<String, Booking>? activeBookings,
    DateTime? filterFrom,
    DateTime? filterTo,
    bool? availableOnly,
  }) {
    return RoomLoaded(
      rooms: rooms ?? this.rooms,
      allBookings: allBookings ?? this.allBookings,
      activeBookings: activeBookings ?? this.activeBookings,
      filterFrom: filterFrom ?? this.filterFrom,
      filterTo: filterTo ?? this.filterTo,
      availableOnly: availableOnly ?? this.availableOnly,
    );
  }
}

class RoomError extends RoomState {
  final String message;
  const RoomError(this.message);
  @override
  List<Object> get props => [message];
}

/// Room Cubit - Manages room bookings and status
class RoomCubit extends Cubit<RoomState> {
  final RoomRepository _repository;
  final ChecklistCubit checklistCubit;
  final Uuid _uuid = const Uuid();
  StreamSubscription? _roomsSubscription;
  StreamSubscription? _bookingsSubscription;

  RoomCubit({required RoomRepository repository, required this.checklistCubit})
    : _repository = repository,
      super(RoomInitial());

  /// Load all rooms and bookings in real-time
  void loadRooms(String hotelId) {
    emit(RoomLoading());
    _roomsSubscription?.cancel();
    _bookingsSubscription?.cancel();

    // Combined stream would be better but let's handle them separately for now
    _roomsSubscription = _repository.streamRooms(hotelId).listen((rooms) {
      final currentState = state;
      if (currentState is RoomLoaded) {
        emit(currentState.copyWith(rooms: rooms));
      } else {
        _updateState(rooms: rooms);
      }
    }, onError: (e) => emit(RoomError('Failed to load rooms: $e')));

    _bookingsSubscription = _repository.streamBookings(hotelId).listen((
      bookings,
    ) {
      final currentState = state;
      if (currentState is RoomLoaded) {
        emit(
          currentState.copyWith(
            allBookings: bookings,
            activeBookings: _getActiveBookings(bookings),
          ),
        );
      } else {
        _updateState(allBookings: bookings);
      }
    }, onError: (e) => emit(RoomError('Failed to load bookings: $e')));
  }

  void _updateState({List<Room>? rooms, List<Booking>? allBookings}) {
    final curRooms =
        rooms ?? (state is RoomLoaded ? (state as RoomLoaded).rooms : <Room>[]);
    final curBookings =
        allBookings ??
        (state is RoomLoaded ? (state as RoomLoaded).allBookings : <Booking>[]);

    emit(
      RoomLoaded(
        rooms: curRooms,
        allBookings: curBookings,
        activeBookings: _getActiveBookings(curBookings),
      ),
    );
  }

  Map<String, Booking> _getActiveBookings(List<Booking> bookings) {
    final map = <String, Booking>{};
    for (var b in bookings) {
      if (b.status == BookingStatus.checkedIn ||
          b.status == BookingStatus.confirmed) {
        map[b.roomId] = b;
      }
    }
    return map;
  }

  /// Set availability filters
  void setFilters({DateTime? from, DateTime? to, bool? availableOnly}) {
    final currentState = state;
    if (currentState is RoomLoaded) {
      emit(
        currentState.copyWith(
          filterFrom: from,
          filterTo: to,
          availableOnly: availableOnly,
        ),
      );
    }
  }

  /// Check if a room is available for a given date range
  bool isRoomAvailable(String roomId, DateTime from, DateTime to) {
    final currentState = state;
    if (currentState is! RoomLoaded) return false;

    return !currentState.allBookings.any((b) {
      if (b.roomId != roomId) return false;
      if (b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.checkedOut) {
        return false;
      }

      // Check for overlap
      return (from.isBefore(b.checkOut) && to.isAfter(b.checkIn));
    });
  }

  /// Filtered rooms based on UI selection
  List<Room> getFilteredRooms() {
    final currentState = state;
    if (currentState is! RoomLoaded) return [];

    var rooms = currentState.rooms;

    if (currentState.availableOnly &&
        currentState.filterFrom != null &&
        currentState.filterTo != null) {
      rooms = rooms
          .where(
            (r) => isRoomAvailable(
              r.id,
              currentState.filterFrom!,
              currentState.filterTo!,
            ),
          )
          .toList();
    } else if (currentState.availableOnly) {
      rooms = rooms.where((r) => r.status == RoomStatus.available).toList();
    }

    return rooms;
  }

  /// Create a new booking
  Future<void> createBooking({
    required String hotelId,
    required String roomId,
    required String guestName,
    required String guestPhone,
    String? guestEmail,
    required DateTime checkIn,
    required DateTime checkOut,
    required double totalAmount,
    required String bookedByUserId,
    required String bookedByUserName,
    required String bookedByUserRole,
    String? notes,
    String? idProofType,
    String? idProofNumber,
    int numberOfGuests = 1,
    List<Map<String, dynamic>>? accompanyingPersons,
    String? customerId,
    String? idProofImageUrl,
    double paidAmount = 0.0,
    PaymentMethod? paymentMethod,
    String? paymentReference,
  }) async {
    // Zero out time part for date-only bookings
    final cleanCheckIn = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final cleanCheckOut = DateTime(checkOut.year, checkOut.month, checkOut.day);

    // Validate phone number (mandatory)
    if (guestPhone.trim().isEmpty) {
      emit(const RoomError('Phone number is mandatory for booking'));
      return;
    }

    try {
      final booking = Booking(
        id: _uuid.v4(),
        hotelId: hotelId,
        guestName: guestName,
        guestPhone: guestPhone,
        guestEmail: guestEmail,
        roomId: roomId,
        checkIn: cleanCheckIn,
        checkOut: cleanCheckOut,
        totalAmount: totalAmount,
        status: BookingStatus.confirmed,
        bookedBy: bookedByUserName,
        createdOn: DateTime.now(),
        notes: notes,
        idProofType: idProofType,
        idProofNumber: idProofNumber,
        numberOfGuests: numberOfGuests,
        accompanyingPersons: accompanyingPersons,
        customerId: customerId,
        idProofImageUrl: idProofImageUrl,
        paidAmount: paidAmount,
        paymentMethod: paymentMethod,
        paymentReference: paymentReference,
      );

      await _repository.saveBooking(booking);

      // Update room status if it's for today
      final now = DateTime.now();
      if (checkIn.year == now.year &&
          checkIn.month == now.month &&
          checkIn.day == now.day) {
        await _repository.updateRoomStatus(
          hotelId,
          roomId,
          RoomStatus.reserved,
        );
      }

      if (booking.guestPhone.trim().isNotEmpty) {
        await _upsertCustomerByPhone(
          hotelId: booking.hotelId,
          name: booking.guestName,
          phone: booking.guestPhone,
          email: booking.guestEmail,
        );
      }
    } catch (e) {
      emit(RoomError('Failed to create booking: $e'));
    }
  }

  Future<void> _upsertCustomerByPhone({
    required String hotelId,
    required String name,
    required String phone,
    String? email,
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
      final trimmedEmail = email?.trim();
      final customer = Customer(
        id: ref.id,
        hotelId: hotelId,
        name: trimmedName.isEmpty ? 'Guest' : trimmedName,
        phone: normalized,
        email: (trimmedEmail != null && trimmedEmail.isNotEmpty)
            ? trimmedEmail
            : null,
        lastVisit: now,
        totalBookings: 1,
        totalSpent: 0.0,
        createdOn: now,
        updatedOn: now,
        isDeleted: false,
      );
      await ref.set(customer.toJson());
    } catch (_) {
      // Best-effort CRM sync: never fail room booking creation.
    }
  }

  /// Check-in a guest
  Future<void> checkIn({
    required String hotelId,
    required String bookingId,
    required String roomId,
    required String userId,
    required String userName,
    required String userRole,
  }) async {
    try {
      final booking = await _repository.getBookingById(hotelId, bookingId);
      if (booking != null) {
        await _repository.saveBooking(
          booking.copyWith(status: BookingStatus.checkedIn),
        );
        await _repository.updateRoomStatus(
          hotelId,
          roomId,
          RoomStatus.occupied,
        );
      }
    } catch (e) {
      emit(RoomError('Failed to check in: $e'));
    }
  }

  /// Check-out a guest
  Future<void> checkOut({
    required String hotelId,
    required String bookingId,
    required String roomId,
    required String userId,
    required String userName,
    required String userRole,
    double unpaidFolioBalance = 0,
    bool managerOverride = false,
  }) async {
    if (unpaidFolioBalance > 0 && !managerOverride) {
      emit(
        RoomError(
          'Unsettled folio balance: ₹${unpaidFolioBalance.toStringAsFixed(2)}',
        ),
      );
      return;
    }
    try {
      final booking = await _repository.getBookingById(hotelId, bookingId);
      if (booking != null) {
        await _repository.saveBooking(
          booking.copyWith(status: BookingStatus.checkedOut),
        );
        await _repository.updateRoomStatus(
          hotelId,
          roomId,
          RoomStatus.cleaning,
        );

        // Create cleaning checklist
        final currentState = state;
        if (currentState is RoomLoaded) {
          final roomIndex = currentState.rooms.indexWhere(
            (r) => r.id == roomId,
          );
          if (roomIndex != -1) {
            final room = currentState.rooms[roomIndex];
            checklistCubit.createCleaningChecklist(
              hotelId: room.hotelId,
              roomId: roomId,
              roomNumber: room.roomNumber,
            );
          }
        }
      }
    } catch (e) {
      emit(RoomError('Failed to check out: $e'));
    }
  }

  /// Update room status manually
  Future<void> updateRoomStatus({
    required String hotelId,
    required String roomId,
    required RoomStatus newStatus,
    required String userId,
    required String userName,
    required String userRole,
  }) async {
    try {
      await _repository.updateRoomStatus(hotelId, roomId, newStatus);
    } catch (e) {
      emit(RoomError('Failed to update room status: $e'));
    }
  }

  /// Check if a phone number already has an active overlapping booking
  bool isPhoneBooked(String phone, DateTime from, DateTime to) {
    if (state is! RoomLoaded) return false;
    final loaded = state as RoomLoaded;
    return loaded.allBookings.any(
      (b) =>
          b.guestPhone == phone &&
          (b.status == BookingStatus.confirmed ||
              b.status == BookingStatus.checkedIn) &&
          (from.isBefore(b.checkOut) && to.isAfter(b.checkIn)),
    );
  }

  @override
  Future<void> close() {
    _roomsSubscription?.cancel();
    _bookingsSubscription?.cancel();
    return super.close();
  }
}
