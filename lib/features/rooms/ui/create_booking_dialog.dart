import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hotel_manager/component/buttons/premium_button.dart';
import 'package:hotel_manager/component/inputs/app_dropdown.dart';
import 'package:hotel_manager/component/inputs/app_phone_field.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';
import 'package:hotel_manager/core/services/storage/image_storage_service.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/rooms/logic/room_cubit.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/features/staff_mgmt/logic/customer_cubit.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:hotel_manager/features/staff_mgmt/ui/widgets/add_customer_dialog.dart';
import 'package:hotel_manager/features/rooms/ui/widgets/booking_form_widgets.dart';

part 'create_booking_dialog_methods.dart';

/// Enhanced booking dialog with ID proofs and guest management
class CreateBookingDialog extends StatefulWidget {
  final Room room;
  final Customer? initialCustomer;

  const CreateBookingDialog({
    super.key,
    required this.room,
    this.initialCustomer,
  });

  @override
  State<CreateBookingDialog> createState() => _CreateBookingDialogState();
}

class _CreateBookingDialogState extends State<CreateBookingDialog> {
  static const Set<String> _idProofTypes = {
    'aadhar',
    'passport',
    'driving_license',
    'voter_id',
    'pan_card',
  };

  final _formKey = GlobalKey<FormBuilderState>();
  final ImagePicker _imagePicker = ImagePicker();
  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  final List<Map<String, String>> _accompanyingPersons = [];
  Customer? _selectedCustomer;
  String? _idProofImageUrl;
  Uint8List? _idProofBytes;
  String? _idProofError;
  bool _isUploadingIdProof = false;

  @override
  void initState() {
    super.initState();
    _checkInDate = DateTime.now();
    _checkOutDate = DateTime.now().add(const Duration(days: 1));
    _selectedCustomer = widget.initialCustomer;
    _idProofImageUrl = widget.initialCustomer?.idProofImageUrl;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 850),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.book_online,
                  size: 32,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Booking',
                        style: AppDesign.titleLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Room ${widget.room.roomNumber} - ${widget.room.type.displayName}',
                        style: AppDesign.bodyMedium.copyWith(
                          color: AppDesign.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Scrollable form
            Expanded(
              child: SingleChildScrollView(
                child: FormBuilder(
                  key: _formKey,
                  initialValue: {
                    'checkIn': _checkInDate,
                    'checkOut': _checkOutDate,
                    if (widget.initialCustomer != null) ...{
                      'guestName': widget.initialCustomer!.name,
                      'guestPhone': widget.initialCustomer!.phone,
                      if (widget.initialCustomer!.email != null)
                        'guestEmail': widget.initialCustomer!.email,
                      if (_idProofTypes.contains(
                        widget.initialCustomer!.idProofType,
                      ))
                        'idProofType': widget.initialCustomer!.idProofType,
                      if (widget.initialCustomer!.idProofNumber != null)
                        'idProofNumber': widget.initialCustomer!.idProofNumber,
                    },
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Guest Information Section
                      Text(
                        'Guest Information',
                        style: AppDesign.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Existing Customer Selection (single clean dropdown)
                      BlocBuilder<CustomerCubit, CustomerState>(
                        builder: (context, state) {
                          final customers = state is CustomerLoaded
                              ? List<Customer>.from(state.customers)
                              : <Customer>[];
                          Customer? matchedInitial;
                          if (_selectedCustomer != null) {
                            for (final c in customers) {
                              if (c.id == _selectedCustomer!.id) {
                                matchedInitial = c;
                                break;
                              }
                            }
                            if (matchedInitial == null) {
                              customers.insert(0, _selectedCustomer!);
                              matchedInitial = _selectedCustomer;
                            }
                          }

                          return Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: AppDropdown<Customer?>(
                                      name: 'customer_select',
                                      label: 'Customer',
                                      initialValue: matchedInitial,
                                      items: [
                                        const DropdownMenuItem<Customer?>(
                                          value: null,
                                          child: Text(
                                            'Walk-in / New Guest',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        ...customers.map((c) {
                                          return DropdownMenuItem<Customer?>(
                                            value: c,
                                            child: Text(
                                              '${c.name} • ${c.phone}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          );
                                        }),
                                      ],
                                      onChanged: _onCustomerSelected,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 30),
                                    child: IconButton.filled(
                                      onPressed: () =>
                                          _showAddCustomerDialog(context),
                                      icon: const Icon(Icons.add),
                                      tooltip: 'Add New Customer',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],
                          );
                        },
                      ),

                      if (_selectedCustomer == null) ...[
                        AppTextField(
                          name: 'guestName',
                          label: 'Primary Guest Name',
                          hint: 'John Doe',
                          validator: FormBuilderValidators.required(),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: AppPhoneField(
                                name: 'guestPhone',
                                label: 'Phone Number',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: AppTextField(
                                name: 'guestEmail',
                                label: 'Email (Optional)',
                                hint: 'john@example.com',
                                keyboardType: TextInputType.emailAddress,
                                validator: FormBuilderValidators.email(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        AppTextField(
                          name: 'guestEmail',
                          label: 'Email (Optional)',
                          hint: 'john@example.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: FormBuilderValidators.email(),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // ID Proof Section
                      Row(
                        children: [
                          Expanded(
                            child: AppDropdown<String>(
                              name: 'idProofType',
                              label: 'ID Proof Type',
                              items: const [
                                DropdownMenuItem(
                                  value: 'aadhar',
                                  child: Text('Aadhar Card'),
                                ),
                                DropdownMenuItem(
                                  value: 'passport',
                                  child: Text('Passport'),
                                ),
                                DropdownMenuItem(
                                  value: 'driving_license',
                                  child: Text('Driving License'),
                                ),
                                DropdownMenuItem(
                                  value: 'voter_id',
                                  child: Text('Voter ID'),
                                ),
                                DropdownMenuItem(
                                  value: 'pan_card',
                                  child: Text('PAN Card'),
                                ),
                              ],
                              validator: FormBuilderValidators.required(),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: AppTextField(
                              name: 'idProofNumber',
                              label: 'ID Proof Number *',
                              hint: '1234 5678 9012',
                              validator: FormBuilderValidators.compose([
                                FormBuilderValidators.required(
                                  errorText: 'ID proof number is required',
                                ),
                                (val) => val == null || val.trim().isEmpty
                                    ? 'ID proof number is required'
                                    : null,
                              ]),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ID Proof Image Section
                      _buildIdProofUploadSection(),
                      const SizedBox(height: 24),

                      // Number of Guests
                      AppTextField(
                        name: 'numberOfGuests',
                        label: 'Number of Guests',
                        hint: '1',
                        prefixIcon: Icons.people,
                        keyboardType: TextInputType.number,
                        initialValue: '1',
                        validator: FormBuilderValidators.compose([
                          FormBuilderValidators.required(),
                          FormBuilderValidators.numeric(),
                          FormBuilderValidators.min(1),
                          FormBuilderValidators.max(widget.room.capacity),
                        ]),
                      ),
                      const SizedBox(height: 24),

                      // Accompanying Persons Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Accompanying Guests',
                            style: AppDesign.titleMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _addPersonDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Guest'),
                          ),
                        ],
                      ),
                      if (_accompanyingPersons.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No other guest details added.',
                            style: AppDesign.bodySmall.copyWith(
                              fontStyle: FontStyle.italic,
                              color: AppDesign.neutral500,
                            ),
                          ),
                        )
                      else
                        ..._accompanyingPersons.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final person = entry.value;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              dense: true,
                              title: Text(person['name'] ?? 'Guest'),
                              subtitle: Text(
                                '${person['relation'] ?? ''} • ${person['id'] ?? ''}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _accompanyingPersons.removeAt(idx),
                                ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 24),

                      // Booking Dates Section
                      Text(
                        'Booking Period',
                        style: AppDesign.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      InkWell(
                        onTap: () async {
                          final range = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            initialDateRange: DateTimeRange(
                              start: _checkInDate ?? DateTime.now(),
                              end:
                                  _checkOutDate ??
                                  DateTime.now().add(const Duration(days: 1)),
                            ),
                          );
                          if (range != null) {
                            setState(() {
                              _checkInDate = range.start;
                              _checkOutDate = range.end;
                              _formKey.currentState?.fields['checkIn']
                                  ?.didChange(range.start);
                              _formKey.currentState?.fields['checkOut']
                                  ?.didChange(range.end);
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppDesign.neutral300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _checkInDate != null && _checkOutDate != null
                                      ? '${DateFormat('MMM dd').format(_checkInDate!)} - ${DateFormat('MMM dd, yyyy').format(_checkOutDate!)}'
                                      : 'Select Dates',
                                  style: AppDesign.bodyMedium,
                                ),
                              ),
                              const Icon(Icons.arrow_drop_down),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Advance Payment Section
                      Text(
                        'Payment Details',
                        style: AppDesign.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer.withValues(
                            alpha: 0.35,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Nights'),
                                Text(
                                  '${_getNights()}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Booking Total'),
                                Text(
                                  '₹${_calculateTotal()}',
                                  style: AppDesign.titleMedium.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              name: 'paidAmount',
                              label: 'Advance Paid',
                              hint: '0.00',
                              prefixIcon: Icons.currency_rupee,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: AppDropdown<PaymentMethod>(
                              name: 'paymentMethod',
                              label: 'Method',
                              items: PaymentMethod.values.map((method) {
                                return DropdownMenuItem(
                                  value: method,
                                  child: Text(method.displayName),
                                );
                              }).toList(),
                              initialValue: PaymentMethod.cash,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        name: 'paymentReference',
                        label: 'Reference (Optional)',
                        hint: 'UPI ID, Card Transaction, etc.',
                      ),
                      const SizedBox(height: 8),

                      // Hidden redundant fields for validation
                      const SizedBox.shrink(),
                      FormBuilderField<DateTime>(
                        name: 'checkIn',
                        validator: FormBuilderValidators.required(),
                        builder: (field) => const SizedBox.shrink(),
                      ),
                      FormBuilderField<DateTime>(
                        name: 'checkOut',
                        validator: FormBuilderValidators.required(),
                        builder: (field) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppDesign.neutral500),
                  ),
                ),
                const SizedBox(width: 16),
                PremiumButton.primary(
                  label: _isUploadingIdProof
                      ? 'Uploading ID...'
                      : 'Confirm Booking',
                  isLoading: _isUploadingIdProof,
                  onPressed: _isUploadingIdProof ? null : _confirmBooking,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
