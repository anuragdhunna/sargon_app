import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'order_history_state.dart';

class OrderHistoryCubit extends Cubit<OrderHistoryState> {
  OrderHistoryCubit({String? initialBookingId})
    : super(OrderHistoryState(initialBookingId: initialBookingId));

  void updateFilters({
    bool? showOnlyUnpaid,
    String? selectedStatus,
    bool clearStatus = false,
    String? selectedTableId,
    bool clearTableId = false,
    String? customerQuery,
    DateTime? startDate,
    DateTime? endDate,
    List<Order>? allOrders,
  }) {
    final bool shouldClearTable =
        clearTableId || (selectedTableId != null && selectedTableId.isEmpty);
    final String? effectiveStatus = clearStatus
        ? null
        : (selectedStatus ?? state.selectedStatus);
    final String? effectiveTableId = shouldClearTable
        ? null
        : (selectedTableId ?? state.selectedTableId);

    final OrderHistoryState newState = (clearStatus || shouldClearTable)
        ? OrderHistoryState(
            showOnlyUnpaid: showOnlyUnpaid ?? state.showOnlyUnpaid,
            selectedStatus: effectiveStatus,
            selectedTableId: effectiveTableId,
            customerQuery: customerQuery ?? state.customerQuery,
            startDate: startDate ?? state.startDate,
            endDate: endDate ?? state.endDate,
            initialBookingId: state.initialBookingId,
            filteredOrders: state.filteredOrders,
          )
        : state.copyWith(
            showOnlyUnpaid: showOnlyUnpaid,
            selectedStatus: selectedStatus,
            selectedTableId: selectedTableId,
            customerQuery: customerQuery,
            startDate: startDate,
            endDate: endDate,
          );

    if (allOrders != null) {
      applyFilters(allOrders, newState);
    } else {
      emit(newState);
    }
  }

  void clearDateRange(List<Order> allOrders) {
    final newState = state.copyWith(clearDates: true);
    applyFilters(allOrders, newState);
  }

  void applyFilters(List<Order> allOrders, [OrderHistoryState? currentState]) {
    final s = currentState ?? state;
    final query = s.customerQuery.trim().toLowerCase();

    final filtered = allOrders.where((o) {
      final matchesUnpaid =
          !s.showOnlyUnpaid || o.paymentStatus != PaymentStatus.paid;
      final matchesStatus =
          s.selectedStatus == null || o.status.name == s.selectedStatus;
      final matchesTable =
          s.selectedTableId == null ||
          s.selectedTableId!.isEmpty ||
          o.tableId == s.selectedTableId;
      final matchesCustomer =
          query.isEmpty ||
          (o.guestName?.toLowerCase().contains(query) ?? false) ||
          (o.phone?.toLowerCase().contains(query) ?? false) ||
          o.tableNumber.toLowerCase().contains(query);
      final matchesDate =
          (s.startDate == null || o.timestamp.isAfter(s.startDate!)) &&
          (s.endDate == null ||
              o.timestamp.isBefore(s.endDate!.add(const Duration(days: 1))));
      final matchesBooking =
          s.initialBookingId == null || o.bookingId == s.initialBookingId;

      return matchesUnpaid &&
          matchesStatus &&
          matchesTable &&
          matchesCustomer &&
          matchesDate &&
          matchesBooking;
    }).toList();

    emit(s.copyWith(filteredOrders: filtered));
  }
}
