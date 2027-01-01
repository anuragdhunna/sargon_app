import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/component/buttons/action_button.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/dialogs/confirmation_dialog.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/rooms/logic/room_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/features/rooms/ui/booking_history_screen.dart';
import 'package:hotel_manager/features/rooms/ui/create_booking_dialog.dart';
import 'package:hotel_manager/features/rooms/ui/guest_details_dialog.dart';
import 'package:hotel_manager/features/staff_mgmt/logic/customer_cubit.dart';
import 'package:hotel_manager/theme/app_design.dart';

class RoomsScreen extends StatefulWidget {
  final String? initialCustomerId;

  const RoomsScreen({super.key, this.initialCustomerId});

  static const String routeName = '/rooms';

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  RoomType? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthVerified) {
        context.read<RoomCubit>().loadRooms(authState.hotelId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        leading: (widget.initialCustomerId != null ||
                (GoRouter.maybeOf(context)?.canPop() ?? false))
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null && router.canPop()) {
                    router.pop();
                  } else if (router != null) {
                    router.go('/customers');
                  } else {
                    Navigator.maybePop(context);
                  }
                },
              )
            : null,
        title: const Text('Room Management'),
        actions: [
          BlocBuilder<RoomCubit, RoomState>(
            builder: (context, state) {
              if (state is! RoomLoaded) return const SizedBox.shrink();

              return ActionButton.add(
                tooltip: 'Quick Booking',
                onPressed: () {
                  final filteredRooms = _filterRooms(state.rooms);
                  final availableRooms = filteredRooms
                      .where((r) => r.status == RoomStatus.available)
                      .toList();
                  if (availableRooms.isNotEmpty) {
                    showDialog(
                      context: context,
                      builder: (_) => BlocProvider.value(
                        value: context.read<RoomCubit>(),
                        child: CreateBookingDialog(
                          room: availableRooms.first,
                          initialCustomer: _getInitialCustomer(
                            context.read<CustomerCubit>().state,
                          ),
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No available rooms in selected category',
                        ),
                      ),
                    );
                  }
                },
              );
            },
          ),
          IconButton(
            icon: Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () => _showRoomsGuide(context),
            tooltip: 'How to use Rooms',
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => context.push(BookingHistoryScreen.routeName),
            tooltip: 'Booking History',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocConsumer<RoomCubit, RoomState>(
        listener: (context, state) {
          if (state is RoomError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is RoomInitial || state is RoomLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is RoomError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${state.message}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final authState = context.read<AuthCubit>().state;
                      if (authState is AuthVerified) {
                        context.read<RoomCubit>().loadRooms(authState.hotelId);
                      }
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is! RoomLoaded) {
            return const Center(child: Text('Unknown state'));
          }

          final allRooms = state.rooms;
          final bookings = state.activeBookings;
          final filteredRooms = _filterRooms(
            context.read<RoomCubit>().getFilteredRooms(),
          );

          final colorScheme = Theme.of(context).colorScheme;

          return Column(
            children: [
              if (widget.initialCustomerId != null)
                BlocBuilder<CustomerCubit, CustomerState>(
                  builder: (context, customerState) {
                    final customer = _getInitialCustomer(customerState);
                    if (customer == null) return const SizedBox.shrink();
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      color: colorScheme.primaryContainer,
                      child: Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            size: 18,
                            color: colorScheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Booking room for ${customer.name} — select a room below',
                              style: AppDesign.bodyMedium.copyWith(
                                color: colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

              // Date Filters
              _buildDateFilters(),
              const Divider(height: 1),

              // Category Filter Bar
              _buildCategoryFilter(allRooms),
              const Divider(height: 1),

              // Room Status Legend
              _buildStatusLegend(filteredRooms),

              // Room Grid
              Expanded(
                child: filteredRooms.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.meeting_room_outlined,
                              size: 64,
                              color: AppDesign.neutral400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No rooms match your filters',
                              style: AppDesign.titleMedium.copyWith(
                                color: AppDesign.neutral600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                setState(() => _selectedCategory = null);
                                context.read<RoomCubit>().setFilters(
                                  availableOnly: false,
                                );
                              },
                              child: const Text('Clear Filters'),
                            ),
                          ],
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            final crossAxisCount = width < 600
                                ? 2
                                : width < 900
                                ? 3
                                : width < 1200
                                ? 4
                                : width < 1500
                                ? 5
                                : 6;
                            final childAspectRatio = width < 600
                                ? 1.3
                                : width < 900
                                ? 1.32
                                : 1.28;
                            return GridView.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    childAspectRatio: childAspectRatio,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: filteredRooms.length,
                              itemBuilder: (context, index) {
                                final room = filteredRooms[index];
                                final booking = bookings[room.id];

                                return _RoomCard(
                                  room: room,
                                  booking: booking,
                                  onTap: () => _handleRoomClick(room, booking),
                                );
                              },
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateFilters() {
    final colorScheme = Theme.of(context).colorScheme;
    return BlocBuilder<RoomCubit, RoomState>(
      builder: (context, state) {
        if (state is! RoomLoaded) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                  onTap: () async {
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDateRange:
                          state.filterFrom != null && state.filterTo != null
                          ? DateTimeRange(
                              start: state.filterFrom!,
                              end: state.filterTo!,
                            )
                          : null,
                      builder: (context, child) {
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 400,
                              maxHeight: 550,
                            ),
                            child: child,
                          ),
                        );
                      },
                    );
                    if (picked != null && context.mounted) {
                      context.read<RoomCubit>().setFilters(
                        from: picked.start,
                        to: picked.end,
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.date_range,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          state.filterFrom == null
                              ? 'Select Dates'
                              : '${state.filterFrom!.day}/${state.filterFrom!.month} - ${state.filterTo!.day}/${state.filterTo!.month}',
                          style: AppDesign.bodyMedium.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Row(
                children: [
                  Text('Available Only', style: AppDesign.bodySmall),
                  Switch(
                    value: state.availableOnly,
                    activeTrackColor: colorScheme.primary.withValues(alpha: 0.4),
                    activeThumbColor: colorScheme.primary,
                    onChanged: (val) {
                      context.read<RoomCubit>().setFilters(availableOnly: val);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  List<Room> _filterRooms(List<Room> rooms) {
    if (_selectedCategory == null) return rooms;
    return rooms.where((r) => r.type == _selectedCategory).toList();
  }

  Widget _buildCategoryFilter(List<Room> allRooms) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilterChip(
              label: Text('All Rooms (${allRooms.length})'),
              selected: _selectedCategory == null,
              selectedColor: colorScheme.primaryContainer,
              checkmarkColor: colorScheme.onPrimaryContainer,
              labelStyle: TextStyle(
                color: _selectedCategory == null
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
                fontWeight: _selectedCategory == null
                    ? FontWeight.w600
                    : FontWeight.w500,
              ),
              onSelected: (selected) =>
                  setState(() => _selectedCategory = null),
            ),
            const SizedBox(width: 8),

            ...RoomType.values.map((type) {
              final count = allRooms.where((r) => r.type == type).length;
              final isSelected = _selectedCategory == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  avatar: Icon(
                    type.icon,
                    size: 16,
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : AppDesign.neutral600,
                  ),
                  label: Text('${type.displayName} ($count)'),
                  selected: isSelected,
                  selectedColor: colorScheme.primaryContainer,
                  checkmarkColor: colorScheme.onPrimaryContainer,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (selected) => setState(
                    () => _selectedCategory = selected ? type : null,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusLegend(List<Room> filteredRooms) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: RoomStatus.values.map((status) {
          final count = filteredRooms.where((r) => r.status == status).length;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: status.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${status.displayName} ($count)',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Customer? _getInitialCustomer(CustomerState state) {
    final id = widget.initialCustomerId;
    if (id == null || state is! CustomerLoaded) return null;
    for (final customer in state.customers) {
      if (customer.id == id) return customer;
    }
    return null;
  }

  void _handleRoomClick(Room room, Booking? booking) {
    if (room.status == RoomStatus.occupied && booking != null) {
      showDialog(
        context: context,
        builder: (_) => BlocProvider.value(
          value: context.read<RoomCubit>(),
          child: GuestDetailsDialog(room: room, booking: booking),
        ),
      );
    } else if (room.status == RoomStatus.reserved && booking != null) {
      showDialog(
        context: context,
        builder: (_) => BlocProvider.value(
          value: context.read<RoomCubit>(),
          child: GuestDetailsDialog(room: room, booking: booking),
        ),
      );
    } else if (room.status == RoomStatus.cleaning) {
      _showCleaningConfirmation(room);
    } else if (room.status == RoomStatus.available) {
      showDialog(
        context: context,
        builder: (_) => BlocProvider.value(
          value: context.read<RoomCubit>(),
          child: CreateBookingDialog(
            room: room,
            initialCustomer: _getInitialCustomer(
              context.read<CustomerCubit>().state,
            ),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Room ${room.roomNumber} is currently ${room.status.displayName}',
          ),
        ),
      );
    }
  }

  void _showCleaningConfirmation(Room room) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => ConfirmationDialog(
            title: 'Mark Room as Cleaned?',
            message:
                'Room ${room.roomNumber} will be marked as available for new bookings.',
            confirmText: 'Mark as Cleaned',
            icon: const Icon(
              Icons.cleaning_services,
              size: 48,
              color: Colors.green,
            ),
          ),
        ) ??
        false;

    if (confirmed && mounted) {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthVerified) {
        context.read<RoomCubit>().updateRoomStatus(
          hotelId: authState.hotelId,
          roomId: room.id,
          newStatus: RoomStatus.available,
          userId: authState.userId,
          userName: authState.userName,
          userRole: authState.role.name,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Room ${room.roomNumber} marked as Available'),
              backgroundColor: AppDesign.success,
            ),
          );
        }
      }
    }
  }

  void _showRoomsGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Room Management Guide'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Status Legend:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildGuideItem(RoomStatus.available, 'Ready for new guests.'),
              _buildGuideItem(
                RoomStatus.occupied,
                'Guest stayed in, checking folio enabled.',
              ),
              _buildGuideItem(
                RoomStatus.cleaning,
                'Needs housekeeping attention.',
              ),
              _buildGuideItem(
                RoomStatus.reserved,
                'Booking confirmed, waiting for check-in.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Actions:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Text(
                '• Click an Available room to Create Booking.',
                style: TextStyle(height: 1.5),
              ),
              const Text(
                '• Click Occupied/Reserved to View Guest Details.',
                style: TextStyle(height: 1.5),
              ),
              const Text(
                '• Use the History icon to view old bookings.',
                style: TextStyle(height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideItem(RoomStatus status, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${status.displayName}: $description',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;
  final Booking? booking;
  final VoidCallback onTap;

  const _RoomCard({
    required this.room,
    required this.booking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = room.status.color;
    final colorScheme = Theme.of(context).colorScheme;

    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        child: Container(
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            border: Border.all(
              color: statusColor.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      room.roomNumber,
                      style: AppDesign.titleLarge.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppDesign.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          room.status.displayName,
                          style: AppDesign.labelSmall.copyWith(
                            fontSize: 10,
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppDesign.radiusSm),
                  border: Border.all(
                    color: AppDesign.neutral200,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(room.type.icon, size: 13, color: AppDesign.neutral600),
                    const SizedBox(width: 4),
                    Text(
                      room.type.displayName,
                      style: AppDesign.labelSmall.copyWith(
                        color: AppDesign.neutral700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₹${room.pricePerNight.toStringAsFixed(0)}/nt',
                    style: AppDesign.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (booking != null) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        booking!.guestName,
                        style: AppDesign.bodySmall.copyWith(
                          color: AppDesign.neutral600,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
