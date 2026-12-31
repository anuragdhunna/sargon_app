import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/billing/logic/billing_cubit.dart';
import 'package:hotel_manager/features/billing/logic/billing_state.dart';
import 'package:hotel_manager/features/rooms/logic/room_cubit.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/buttons/premium_button.dart';
import 'package:hotel_manager/core/services/pdf_service.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:intl/intl.dart';

class RoomFolioScreen extends StatefulWidget {
  final String bookingId;

  const RoomFolioScreen({super.key, required this.bookingId});

  static const String routeName = '/folio/:bookingId';

  @override
  State<RoomFolioScreen> createState() => _RoomFolioScreenState();
}

class _RoomFolioScreenState extends State<RoomFolioScreen> {
  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthVerified && authState.hotelId.isNotEmpty) {
      context.read<BillingCubit>().loadBillingData(hotelId: authState.hotelId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final databaseService = context.read<DatabaseService>();

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        if (authState is! AuthVerified || authState.hotelId.isEmpty) {
          return Scaffold(
            backgroundColor: AppDesign.neutral50,
            appBar: AppBar(
              title: const Text('Room Folio & Charges'),
              backgroundColor: Colors.white,
              elevation: 0,
            ),
            body: const Center(
              child: Text('Please sign in to view this room folio.'),
            ),
          );
        }

        final hotelId = authState.hotelId;
        return StreamBuilder<RoomFolio?>(
          stream: databaseService.streamFolio(hotelId, widget.bookingId),
          builder: (context, folioSnapshot) {
            return BlocBuilder<BillingCubit, BillingState>(
              builder: (context, billingState) {
                return BlocBuilder<RoomCubit, RoomState>(
                  builder: (context, roomState) {
                    final folio = folioSnapshot.data;
                    final bills = billingState is BillingLoaded
                        ? billingState.bills
                              .where((b) => b.bookingId == widget.bookingId)
                              .toList()
                        : <Bill>[];
                    final Booking? booking = roomState is RoomLoaded
                        ? roomState.allBookings.cast<Booking?>().firstWhere(
                            (b) => b?.id == widget.bookingId,
                            orElse: () => null,
                          )
                        : null;

                    final double roomTariff = booking?.totalAmount ?? 0.0;
                    final double roomAdvance = booking?.paidAmount ?? 0.0;
                    final double posTotal = bills.fold(
                      0.0,
                      (sum, b) => sum + b.grandTotal,
                    );
                    final double otherCharges =
                        (folio != null && folio.totalAmount > posTotal)
                            ? folio.totalAmount - posTotal
                            : 0.0;
                    final double totalCharges =
                        roomTariff + posTotal + otherCharges;
                    final double posPaid = bills.fold(
                      0.0,
                      (sum, b) => sum + b.paidAmount,
                    );
                    final double totalPaid = roomAdvance + posPaid;
                    final double balance = totalCharges - totalPaid;

                    final isLoading =
                        billingState is BillingLoading ||
                        folioSnapshot.connectionState ==
                            ConnectionState.waiting;

                    void exportPdf() => PdfService.generateConsolidatedFolio(
                      widget.bookingId,
                      bills,
                      totalCharges,
                      totalPaid,
                    );

                    return Scaffold(
                      backgroundColor: AppDesign.neutral50,
                      appBar: AppBar(
                        title: const Text('Room Folio & Charges'),
                        backgroundColor: Colors.white,
                        elevation: 0,
                        actions: [
                          IconButton(
                            icon: const Icon(
                              Icons.print,
                              color: AppDesign.primaryStart,
                            ),
                            onPressed: isLoading ? null : exportPdf,
                            tooltip: 'Print Folio',
                          ),
                        ],
                      ),
                      body: isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _FolioHeader(
                                    bookingId: widget.bookingId,
                                    status: balance <= 0 ? 'Settled' : 'Active',
                                  ),
                                  const SizedBox(height: 24),
                                  _ChargesSummary(
                                    bookingId: widget.bookingId,
                                    bills: bills,
                                    folio: folio,
                                    booking: booking,
                                    onPrint: exportPdf,
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Details of Charges',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ...bills.map(
                                    (bill) => _BillItemCard(bill: bill),
                                  ),
                                  if (bills.isEmpty)
                                    const Center(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 40,
                                        ),
                                        child: Text(
                                          'No restaurant bills linked to this room yet.',
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _FolioHeader extends StatelessWidget {
  final String bookingId;
  final String status;
  const _FolioHeader({required this.bookingId, required this.status});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppDesign.primaryStart.withOpacity(0.1),
            child: Icon(Icons.person, color: AppDesign.primaryStart, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Consolidated Folio',
                  style: AppDesign.bodySmall.copyWith(
                    color: AppDesign.neutral500,
                  ),
                ),
                Text(
                  'Booking ID: ${bookingId.split('_').last}',
                  style: AppDesign.titleLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          _StatusBadge(status: status),
        ],
      ),
    );
  }
}

class _ChargesSummary extends StatelessWidget {
  final String bookingId;
  final List<Bill> bills;
  final RoomFolio? folio;
  final Booking? booking;
  final VoidCallback onPrint;

  const _ChargesSummary({
    required this.bookingId,
    required this.bills,
    this.folio,
    this.booking,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    final double roomTariff = booking?.totalAmount ?? 0.0;
    final double roomAdvance = booking?.paidAmount ?? 0.0;
    final double posTotal = bills.fold(0.0, (sum, b) => sum + b.grandTotal);
    final double otherCharges =
        (folio != null && folio!.totalAmount > posTotal)
            ? folio!.totalAmount - posTotal
            : 0.0;
    final double totalCharges = roomTariff + posTotal + otherCharges;
    final double totalPaid =
        roomAdvance + bills.fold(0.0, (sum, b) => sum + b.paidAmount);
    final double balance = totalCharges - totalPaid;

    return AppCard(
      color: AppDesign.primaryStart,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SummaryItem(
                label: 'Room Tariff',
                value: _formatCurrency(roomTariff),
                light: true,
              ),
              _SummaryItem(
                label: 'POS Charges',
                value: _formatCurrency(posTotal),
                light: true,
              ),
              _SummaryItem(
                label: 'Advance Paid',
                value: _formatCurrency(roomAdvance),
                light: true,
              ),
            ],
          ),
          const Divider(height: 32, color: Colors.white24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Net Outstanding',
                    style: AppDesign.bodySmall.copyWith(color: Colors.white70),
                  ),
                  Text(
                    _formatCurrency(balance),
                    style: AppDesign.headlineMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: balance <= 0
                    ? null
                    : () => _showSettlementDialog(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppDesign.primaryStart,
                  disabledBackgroundColor: Colors.white24,
                  disabledForegroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                child: const Text('Settle Folio'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PremiumButton.secondary(
            label: 'Print Consolidated Folio',
            onPressed: onPrint,
            isFullWidth: true,
            icon: Icons.print,
          ),
        ],
      ),
    );
  }

  static String _formatCurrency(double amount) {
    final normalized = amount % 1 == 0
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return '₹$normalized';
  }

  void _showSettlementDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Settle Folio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose payment method for total checkout:'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.money),
              title: const Text('Cash'),
              onTap: () => _settle(context, PaymentMethod.cash),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code),
              title: const Text('UPI'),
              onTap: () => _settle(context, PaymentMethod.upi),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card),
              title: const Text('Card'),
              onTap: () => _settle(context, PaymentMethod.card),
            ),
          ],
        ),
      ),
    );
  }

  void _settle(BuildContext context, PaymentMethod method) async {
    Navigator.pop(context); // Close dialog

    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthVerified || authState.hotelId.isEmpty) return;
    final hotelId = authState.hotelId;

    await context.read<BillingCubit>().settleFolio(
      bookingId: bookingId,
      hotelId: hotelId,
      method: method,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Folio settled via ${method.displayName}'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final bool light;

  const _SummaryItem({
    required this.label,
    required this.value,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppDesign.bodySmall.copyWith(
            color: light ? Colors.white70 : AppDesign.neutral500,
          ),
        ),
        Text(
          value,
          style: AppDesign.titleMedium.copyWith(
            color: light ? Colors.white : AppDesign.neutral900,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _BillItemCard extends StatelessWidget {
  final Bill bill;
  const _BillItemCard({required this.bill});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: IconButton(
          icon: const Icon(Icons.receipt_long, color: AppDesign.primaryStart),
          onPressed: () => _redirectToOrderHistory(context),
          tooltip: 'View Order Details',
        ),
        title: Text('Bill #${bill.id.split('_').last}'),
        subtitle: Text(
          'Date: ${DateFormat('dd MMM, hh:mm a').format(bill.openedAt)}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₹${bill.grandTotal}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            Text(
              bill.paymentStatus.displayName.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: bill.paymentStatus == PaymentStatus.paid
                    ? Colors.green
                    : (bill.paymentStatus == PaymentStatus.toRoom
                          ? Colors.blue
                          : Colors.orange),
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _DetailRow(label: 'Subtotal', value: '₹${bill.subTotal}'),
                _DetailRow(
                  label: 'Service Charge',
                  value: '₹${bill.taxSummary.serviceChargeAmount}',
                ),
                _DetailRow(
                  label: 'Tax (GST)',
                  value: '₹${bill.taxSummary.totalTax}',
                ),
                const Divider(),
                _DetailRow(
                  label: 'Total Amount',
                  value: '₹${bill.grandTotal}',
                  bold: true,
                ),
                _DetailRow(
                  label: 'Amount Paid',
                  value: '₹${bill.paidAmount}',
                  color: Colors.green,
                ),
                _DetailRow(
                  label: 'Balance',
                  value: '₹${bill.remainingBalance}',
                  color: Colors.red,
                  bold: true,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _redirectToOrderHistory(context),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('View Linked Orders'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _redirectToOrderHistory(BuildContext context) {
    context.push('${OrderHistoryScreen.routeName}?bookingId=${bill.bookingId}');
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  const _DetailRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppDesign.neutral600)),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: color ?? AppDesign.neutral900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.withOpacity(0.5)),
      ),
      child: Text(
        status,
        style: const TextStyle(
          color: Colors.green,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
