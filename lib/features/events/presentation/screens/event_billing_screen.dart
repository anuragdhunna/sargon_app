import 'package:flutter/material.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import '../../../../theme/app_design.dart';
import '../../../../component/buttons/premium_button.dart';
import '../../../../component/cards/app_card.dart';
import '../../../../core/models/event_models.dart';
import '../../../../core/models/billing_models.dart';
import '../../../../core/models/payment_models.dart';
import '../../../../core/services/database_service.dart';
import '../../logic/event_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EventBillingScreen extends StatefulWidget {
  final PrivateEvent event;

  const EventBillingScreen({super.key, required this.event});

  @override
  State<EventBillingScreen> createState() => _EventBillingScreenState();
}

class _EventBillingScreenState extends State<EventBillingScreen> {
  String? _selectedTaxRuleId;
  double _serviceChargePercent = 0.0;
  double _advancePaid = 0.0;
  late final TextEditingController _advanceController;

  @override
  void initState() {
    super.initState();
    _advancePaid = widget.event.advancePayment;
    _advanceController = TextEditingController(
      text: _advancePaid > 0 ? _advancePaid.toStringAsFixed(0) : '',
    );
    _selectedTaxRuleId = widget.event.pricing.taxRuleId;
    final cubit = context.read<EventCubit>();
    cubit.streamEventTaxRules();
    cubit.streamEventPOs(widget.event.id);
  }

  @override
  void dispose() {
    _advanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EventCubit, EventState>(
      builder: (context, state) {
        final subtotal = _calculateSubtotal(widget.event, state.eventPOs);

        final taxRules = state.eventTaxRules.isNotEmpty
            ? state.eventTaxRules
            : _defaultTaxRules;

        final selectedTaxRule = _resolveTaxRule(taxRules);

        final serviceCharge = subtotal * (_serviceChargePercent / 100);
        final taxableAmount = subtotal + serviceCharge;
        final taxAmount =
            taxableAmount * ((selectedTaxRule?.getEffectiveTax() ?? 0) / 100);
        final grandTotal = taxableAmount + taxAmount;
        final balanceDue = grandTotal - _advancePaid;

        return Scaffold(
          backgroundColor: AppDesign.neutral50,
          appBar: AppBar(title: const Text('Event Billing')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildBillSummaryCard(
                  subtotal,
                  serviceCharge,
                  taxAmount,
                  grandTotal,
                  selectedTaxRule,
                ),
                const SizedBox(height: 24),
                _buildBillingSettingsCard(taxRules, selectedTaxRule),
                const SizedBox(height: 24),
                _buildPaymentCard(balanceDue),
                const SizedBox(height: 32),
                PremiumButton.primary(
                  label: 'Finalize & Generate Receipt',
                  isFullWidth: true,
                  onPressed: () => _finalizeBilling(
                    context,
                    subtotal: subtotal,
                    serviceCharge: serviceCharge,
                    taxableAmount: taxableAmount,
                    taxAmount: taxAmount,
                    grandTotal: grandTotal,
                    selectedTaxRule: selectedTaxRule,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  TaxRule? _resolveTaxRule(List<TaxRule> taxRules) {
    if (taxRules.isEmpty) return null;
    if (_selectedTaxRuleId != null) {
      for (final rule in taxRules) {
        if (rule.id == _selectedTaxRuleId) return rule;
      }
    }
    return taxRules.first;
  }

  List<TaxRule> get _defaultTaxRules => [
    TaxRule(
      id: 'gst5',
      hotelId: context.hotelId,
      name: 'GST 5%',
      cgstPercent: 2.5,
      sgstPercent: 2.5,
    ),
    TaxRule(
      id: 'gst18',
      hotelId: context.hotelId,
      name: 'GST 18%',
      cgstPercent: 9,
      sgstPercent: 9,
    ),
  ];

  Widget _buildBillSummaryCard(
    double subtotal,
    double serviceCharge,
    double taxAmount,
    double grandTotal,
    TaxRule? selectedTaxRule,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill Summary',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const Divider(height: 24),
          _buildBillRow('Subtotal', subtotal),
          _buildBillRow(
            'Service Charge ($_serviceChargePercent%)',
            serviceCharge,
          ),
          _buildBillRow(
            'Taxes (${selectedTaxRule?.name ?? "None"})',
            taxAmount,
          ),
          const Divider(height: 24, thickness: 2),
          _buildBillRow(
            'Grand Total',
            grandTotal,
            isBold: true,
            color: AppDesign.primaryStart,
          ),
        ],
      ),
    );
  }

  Widget _buildBillRow(
    String label,
    double amount, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppDesign.bodyMedium.copyWith(
              fontWeight: isBold ? FontWeight.bold : null,
            ),
          ),
          Text(
            '₹ ${amount.toStringAsFixed(2)}',
            style: AppDesign.bodyLarge.copyWith(
              fontWeight: isBold ? FontWeight.bold : null,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingSettingsCard(
    List<TaxRule> taxRules,
    TaxRule? selectedTaxRule,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Billing Options',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: ValueKey(selectedTaxRule?.id),
            initialValue: selectedTaxRule?.id,
            decoration: const InputDecoration(labelText: 'Tax Rule'),
            items: taxRules
                .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                .toList(),
            onChanged: (val) => setState(() => _selectedTaxRuleId = val),
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Service Charge (%)',
              hintText: '0.0',
            ),
            keyboardType: TextInputType.number,
            onChanged: (val) => setState(
              () => _serviceChargePercent = double.tryParse(val) ?? 0.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(double balanceDue) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payments & Settlement',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _advanceController,
            decoration: const InputDecoration(
              labelText: 'Advance/Paid Amount',
              prefixText: '₹ ',
            ),
            keyboardType: TextInputType.number,
            onChanged: (val) =>
                setState(() => _advancePaid = double.tryParse(val) ?? 0.0),
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Balance Due',
                style: AppDesign.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '₹ ${balanceDue.toStringAsFixed(2)}',
                style: AppDesign.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  double _calculateSubtotal(PrivateEvent event, List<EventPO> pos) {
    double total = event.pricing.computeSubtotal(event.expectedPax);

    // Include PO costs passed to customer
    for (final po in pos) {
      if (po.isPassedToCustomer) {
        total += po.cost;
      }
    }

    return total;
  }

  Future<void> _finalizeBilling(
    BuildContext context, {
    required double subtotal,
    required double serviceCharge,
    required double taxableAmount,
    required double taxAmount,
    required double grandTotal,
    required TaxRule? selectedTaxRule,
  }) async {
    final cubit = context.read<EventCubit>();
    DatabaseService? db;
    try {
      db = context.read<DatabaseService>();
    } catch (e) {
      debugPrint('[EventBilling] DatabaseService not in context: $e');
    }
    final hotelId = context.hotelId;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // 1. Update advance payment if changed
    if (_advancePaid != widget.event.advancePayment) {
      await cubit.saveEventAdvancePayment(widget.event.id, _advancePaid);
    }

    // 2. Persist a Bill record so event revenue appears in Firestore bills & reports
    if (db != null) {
      try {
        final now = DateTime.now();
        final cgst =
            taxableAmount * ((selectedTaxRule?.cgstPercent ?? 0) / 100);
        final sgst =
            taxableAmount * ((selectedTaxRule?.sgstPercent ?? 0) / 100);
        final igst =
            taxableAmount * ((selectedTaxRule?.igstPercent ?? 0) / 100);

        final paymentStatus = (_advancePaid >= grandTotal && grandTotal > 0)
            ? PaymentStatus.paid
            : (_advancePaid > 0
                  ? PaymentStatus.partiallyPaid
                  : PaymentStatus.billed);

        final bill = Bill(
          id: 'event_${widget.event.id}',
          hotelId: hotelId,
          tableId: 'event_${widget.event.id}',
          orderIds: [widget.event.id],
          subTotal: subtotal,
          taxRuleId: selectedTaxRule?.id ?? 'none',
          taxSummary: BillTaxSummary(
            subTotal: subtotal,
            serviceChargeAmount: serviceCharge,
            taxableAmount: taxableAmount,
            cgstAmount: cgst,
            sgstAmount: sgst,
            igstAmount: igst,
            totalDiscountAmount: 0.0,
            totalTax: taxAmount,
            grandTotal: grandTotal,
          ),
          paymentStatus: paymentStatus,
          payments: _advancePaid > 0
              ? [
                  BillPayment(
                    id: 'event_adv_${widget.event.id}',
                    amount: _advancePaid,
                    method: PaymentMethod.other,
                    timestamp: now,
                    reference: 'Event advance payment',
                  ),
                ]
              : const [],
          openedAt: widget.event.date,
          closedAt: paymentStatus == PaymentStatus.paid ? now : null,
          serviceChargeApplied: serviceCharge > 0,
          createdOn: now,
        );

        await db.saveBill(bill);
      } catch (e) {
        debugPrint('[EventBilling] Failed to persist bill record: $e');
      }
    }

    // 3. Update status to billed
    await cubit.updateStatus(widget.event.id, EventStatus.billed);

    // 4. Navigate back
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(content: Text('Bill generated and event finalized.')),
    );
    navigator.pop();
  }
}
