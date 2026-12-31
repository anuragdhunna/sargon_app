import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/features/billing/logic/billing_cubit.dart';
import 'package:hotel_manager/component/feedback/custom_snackbar.dart';
import 'package:hotel_manager/features/rooms/logic/room_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';

class PaymentDialog extends StatefulWidget {
  final Bill bill;

  const PaymentDialog({super.key, required this.bill});

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _amountController = TextEditingController();
  PaymentMethod _selectedMethod = PaymentMethod.cash;
  final _refController = TextEditingController();
  String? _selectedRoomId;
  String? _selectedBookingId;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.bill.remainingBalance.toStringAsFixed(2);
    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _refController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Add Payment for Bill #${widget.bill.id.split('_').last}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppDesign.primaryStart.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    color: AppDesign.primaryStart,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Outstanding Amount',
                        style: AppDesign.bodySmall.copyWith(
                          color: AppDesign.neutral600,
                        ),
                      ),
                      Text(
                        '₹${widget.bill.remainingBalance.toStringAsFixed(2)}',
                        style: AppDesign.titleMedium.copyWith(
                          color: AppDesign.primaryStart,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: 'Amount (INR)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.currency_rupee),
                filled: true,
                fillColor: AppDesign.neutral50,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            if (_selectedMethod != PaymentMethod.billToRoom) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _buildQuickAmountChips(),
              ),
              if (widget.bill.remainingBalance > 0) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: _buildSplitChips(),
                ),
              ],
            ],
            if (widget.bill.remainingBalance > 0) ...[
              const SizedBox(height: 6),
              _buildRemainingAfterText(),
            ],
            const SizedBox(height: 16),
            const Text(
              'Payment Method',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const [
                PaymentMethod.cash,
                PaymentMethod.upi,
                PaymentMethod.card,
                PaymentMethod.billToRoom,
              ].map((m) {
                final isSelected = _selectedMethod == m;
                return ChoiceChip(
                  label: Text(m.displayName),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (!selected) return;
                    setState(() => _selectedMethod = m);
                    if (m == PaymentMethod.billToRoom) {
                      final roomCubit = context.read<RoomCubit>();
                      if (roomCubit.state is RoomInitial) {
                        final authState = context.read<AuthCubit>().state;
                        if (authState is AuthVerified) {
                          roomCubit.loadRooms(authState.hotelId);
                        }
                      }
                    }
                  },
                );
              }).toList(),
            ),
            if (_selectedMethod != PaymentMethod.cash) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _refController,
                decoration: InputDecoration(
                  labelText: 'Reference / Note',
                  hintText: 'e.g., Transaction ID, Card digits',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: AppDesign.neutral50,
                ),
              ),
            ],
            if (_selectedMethod == PaymentMethod.billToRoom) ...[
              const SizedBox(height: 16),
              const Text(
                'Select Guest Room',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              BlocBuilder<RoomCubit, RoomState>(
                builder: (context, roomState) {
                  try {
                    if (roomState is RoomLoaded) {
                      final occupiedRooms = roomState.rooms
                          .where((r) => r.status == RoomStatus.occupied)
                          .toList();

                      if (occupiedRooms.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No occupied rooms found.',
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        );
                      }

                      final String? selectedValue =
                          occupiedRooms.any((r) => r.id == _selectedRoomId)
                          ? _selectedRoomId
                          : null;

                      return DropdownButtonFormField<String>(
                        initialValue: selectedValue,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: AppDesign.neutral50,
                          hintText: 'Select Room',
                        ),
                        items: occupiedRooms.map((r) {
                          final booking0 =
                              roomState.allBookings
                                  .cast<Booking?>()
                                  .firstWhere(
                                    (b) =>
                                        b?.roomId == r.id &&
                                        b?.status == BookingStatus.checkedIn,
                                    orElse: () => null,
                                  ) ??
                              roomState.allBookings.cast<Booking?>().firstWhere(
                                (b) => b?.roomId == r.id,
                                orElse: () => null,
                              );

                          return DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              'Room ${r.roomNumber} - ${booking0?.guestName ?? 'Unknown'}',
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final booking =
                                roomState.allBookings
                                    .cast<Booking?>()
                                    .firstWhere(
                                      (b) =>
                                          b?.roomId == val &&
                                          b?.status == BookingStatus.checkedIn,
                                      orElse: () => null,
                                    ) ??
                                roomState.allBookings
                                    .cast<Booking?>()
                                    .firstWhere(
                                      (b) => b?.roomId == val,
                                      orElse: () => null,
                                    );

                            setState(() {
                              _selectedRoomId = val;
                              _selectedBookingId = booking?.id;
                            });
                          }
                        },
                      );
                    }
                    if (roomState is RoomLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text('Loading occupied rooms...'),
                          ],
                        ),
                      );
                    }
                    if (roomState is RoomError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Could not load rooms: ${roomState.message}',
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                final authState = context
                                    .read<AuthCubit>()
                                    .state;
                                if (authState is AuthVerified) {
                                  context.read<RoomCubit>().loadRooms(
                                    authState.hotelId,
                                  );
                                }
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Rooms not loaded yet.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              final authState = context.read<AuthCubit>().state;
                              if (authState is AuthVerified) {
                                context.read<RoomCubit>().loadRooms(
                                  authState.hotelId,
                                );
                              }
                            },
                            child: const Text('Load Rooms'),
                          ),
                        ],
                      ),
                    );
                  } catch (e, st) {
                    // Log and show a friendly error instead of red crash screen
                    debugPrint('PaymentDialog room builder error: $e\n$st');
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Error loading rooms: $e',
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: AppDesign.neutral500)),
        ),
        ElevatedButton(
          onPressed: () async {
            final amount = double.tryParse(_amountController.text) ?? 0;
            if (amount <= 0) {
              CustomSnackbar.showError(context, 'Please enter a valid amount');
              return;
            }

            if (_selectedMethod == PaymentMethod.billToRoom &&
                (_selectedRoomId == null || _selectedBookingId == null)) {
              CustomSnackbar.showError(
                context,
                'Please select a guest room for billing',
              );
              return;
            }

            try {
              final authState = context.read<AuthCubit>().state;
              final hotelId = authState is AuthVerified
                  ? authState.hotelId
                  : 'default';

              await context.read<BillingCubit>().addPayment(
                billId: widget.bill.id,
                amount: amount,
                method: _selectedMethod,
                hotelId: hotelId,
                reference: _refController.text,
                roomId: _selectedRoomId,
                bookingId: _selectedBookingId,
              );

              if (context.mounted) {
                Navigator.pop(context);
                CustomSnackbar.showSuccess(
                  context,
                  'Payment of ₹$amount recorded!',
                );
              }
            } catch (e) {
              if (context.mounted) {
                CustomSnackbar.showError(
                  context,
                  'Error recording payment: $e',
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppDesign.primaryStart,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text('Confirm Payment'),
        ),
      ],
    );
  }

  List<Widget> _buildQuickAmountChips() {
    final remaining = widget.bill.remainingBalance;
    final presets = <double>[500, 1000, 2000]
        .where((amt) => amt < remaining)
        .toList();

    return [
      ActionChip(
        label: Text('Exact (₹${remaining.toStringAsFixed(0)})'),
        onPressed: () {
          _amountController.text = remaining.toStringAsFixed(2);
        },
      ),
      ...presets.map(
        (amt) => ActionChip(
          label: Text('₹${amt.toStringAsFixed(0)}'),
          onPressed: () {
            _amountController.text = amt.toStringAsFixed(2);
          },
        ),
      ),
    ];
  }

  List<Widget> _buildSplitChips() {
    final remaining = widget.bill.remainingBalance;
    return [
      Text(
        'Split:',
        style: AppDesign.bodySmall.copyWith(
          color: AppDesign.neutral600,
          fontWeight: FontWeight.w600,
        ),
      ),
      for (final n in const [2, 3, 4, 6])
        ActionChip(
          visualDensity: VisualDensity.compact,
          label: Text('÷$n'),
          onPressed: () {
            _amountController.text = (remaining / n).toStringAsFixed(2);
          },
        ),
    ];
  }

  Widget _buildRemainingAfterText() {
    final entered = double.tryParse(_amountController.text) ?? 0.0;
    final after = (widget.bill.remainingBalance - entered)
        .clamp(0.0, double.infinity);
    return Text(
      'After this payment: ₹${after.toStringAsFixed(2)} remaining',
      style: AppDesign.bodySmall.copyWith(
        color: after <= 0.009 ? Colors.green.shade700 : AppDesign.neutral600,
      ),
    );
  }
}
