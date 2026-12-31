import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/offers/logic/offer_cubit.dart';
import 'package:hotel_manager/features/offers/logic/offer_state.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/buttons/premium_button.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';

class OfferManagementScreen extends StatelessWidget {
  const OfferManagementScreen({super.key});

  static const String routeName = '/offers';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        title: const Text('Offer Management'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: BlocBuilder<OfferCubit, OfferState>(
          builder: (context, state) {
            if (state is OfferLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is OfferError) {
              return Center(child: Text('Error: ${state.message}'));
            }

            if (state is OfferLoaded) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final double pad = constraints.maxWidth < 600 ? 16 : 24;
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(pad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          title: 'Active Offers',
                          buttonLabel: 'Create New Offer',
                          onPressed: () => _showOfferDialog(context),
                        ),
                        const SizedBox(height: 16),
                        if (state.offers.isEmpty)
                          const _EmptyState(message: 'No active offers.')
                        else
                          _OffersGrid(offers: state.offers),
                        const SizedBox(height: 36),
                        _SectionHeader(
                          title: 'Happy Hours',
                          buttonLabel: 'Set Happy Hour',
                          onPressed: () => _showHappyHourDialog(context),
                        ),
                        const SizedBox(height: 16),
                        if (state.happyHours.isEmpty)
                          const _EmptyState(
                            message: 'No happy hours scheduled.',
                          )
                        else
                          _HappyHoursList(happyHours: state.happyHours),
                      ],
                    ),
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  void _showOfferDialog(BuildContext context, [Offer? offer]) {
    showDialog(
      context: context,
      builder: (context) => _OfferFormDialog(offer: offer),
    );
  }

  void _showHappyHourDialog(BuildContext context, [HappyHour? happyHour]) {
    showDialog(
      context: context,
      builder: (context) => _HappyHourFormDialog(happyHour: happyHour),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _SectionHeader({
    required this.title,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          Text(
            title,
            style: AppDesign.titleLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          PremiumButton.primary(label: buttonLabel, onPressed: onPressed),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Text(
          message,
          style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral500),
        ),
      ),
    );
  }
}

class _OffersGrid extends StatelessWidget {
  final List<Offer> offers;
  const _OffersGrid({required this.offers});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= 1000
            ? 3
            : width >= 600
                ? 2
                : 1;
        const double spacing = 16;

        if (columns == 1) {
          return Column(
            children: [
              for (int i = 0; i < offers.length; i++) ...[
                _OfferCard(offer: offers[i]),
                if (i < offers.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }

        final double cardWidth =
            ((width - spacing * (columns - 1)) / columns).floorToDouble();

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: offers
              .map(
                (offer) => SizedBox(
                  width: cardWidth,
                  child: _OfferCard(offer: offer),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _OfferCard extends StatelessWidget {
  final Offer offer;
  const _OfferCard({required this.offer});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: _TypeBadge(type: offer.offerType.name)),
              const Spacer(),
              Switch(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                value: offer.isActive,
                onChanged: (val) {
                  // Offer has no copyWith; preserve all fields when toggling.
                  final updated = Offer(
                    hotelId: offer.hotelId,
                    id: offer.id,
                    name: offer.name,
                    offerType: offer.offerType,
                    discountType: offer.discountType,
                    discountValue: offer.discountValue,
                    applicableItemIds: offer.applicableItemIds,
                    applicableCategoryIds: offer.applicableCategoryIds,
                    applicableDays: offer.applicableDays,
                    startTime: offer.startTime,
                    endTime: offer.endTime,
                    validFrom: offer.validFrom,
                    validTo: offer.validTo,
                    minBillAmount: offer.minBillAmount,
                    maxDiscountAmount: offer.maxDiscountAmount,
                    usageLimitPerDay: offer.usageLimitPerDay,
                    autoApply: offer.autoApply,
                    isActive: val,
                    description: offer.description,
                    createdBy: offer.createdBy,
                    createdOn: offer.createdOn,
                    updatedBy: offer.updatedBy,
                    updatedOn: offer.updatedOn,
                    isDeleted: offer.isDeleted,
                  );
                  context.read<OfferCubit>().saveOffer(updated);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            offer.name,
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            _formatDiscount(offer.discountType, offer.discountValue),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.green.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            offer.description ?? 'Generic discount for customers.',
            style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral500),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String type;
  const _TypeBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppDesign.primaryStart.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AppDesign.primaryStart,
        ),
      ),
    );
  }
}

class _HappyHoursList extends StatelessWidget {
  final List<HappyHour> happyHours;
  const _HappyHoursList({required this.happyHours});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: happyHours.map((hh) => _HappyHourCard(happyHour: hh)).toList(),
    );
  }
}

class _HappyHourCard extends StatelessWidget {
  final HappyHour happyHour;
  const _HappyHourCard({required this.happyHour});

  @override
  Widget build(BuildContext context) {
    final String daysText = _formatDays(happyHour.applicableDays);
    final String discountText =
        _formatDiscount(happyHour.discountType, happyHour.discountValue);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.timer_outlined, color: Colors.orange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    happyHour.name,
                    style: AppDesign.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${happyHour.startTime} – ${happyHour.endTime} • $daysText',
                    style: AppDesign.bodySmall.copyWith(
                      color: AppDesign.neutral600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    discountText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              value: happyHour.isActive,
              onChanged: (val) {
                // HappyHour has no copyWith; preserve all fields when toggling.
                final updated = HappyHour(
                  hotelId: happyHour.hotelId,
                  id: happyHour.id,
                  name: happyHour.name,
                  applicableDays: happyHour.applicableDays,
                  startTime: happyHour.startTime,
                  endTime: happyHour.endTime,
                  applicableCategoryIds: happyHour.applicableCategoryIds,
                  applicableItemIds: happyHour.applicableItemIds,
                  discountType: happyHour.discountType,
                  discountValue: happyHour.discountValue,
                  autoApply: happyHour.autoApply,
                  isActive: val,
                  priority: happyHour.priority,
                  createdBy: happyHour.createdBy,
                  createdOn: happyHour.createdOn,
                  updatedBy: happyHour.updatedBy,
                  updatedOn: happyHour.updatedOn,
                  isDeleted: happyHour.isDeleted,
                );
                context.read<OfferCubit>().saveHappyHour(updated);
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDiscount(DiscountType? type, double value) {
  final String formatted =
      value == value.roundToDouble() ? value.toInt().toString() : '$value';
  return type == DiscountType.percent ? '$formatted% Off' : '₹$formatted Off';
}

const List<String> _dayOrder = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _dayShort = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

String _formatDays(List<String> days) {
  final indices = days
      .map(
        (d) => _dayOrder.indexWhere(
          (name) => name.toLowerCase() == d.trim().toLowerCase(),
        ),
      )
      .where((i) => i >= 0)
      .toSet()
      .toList()
    ..sort();

  if (indices.isEmpty) return days.join(', ');
  if (indices.length == 7) return 'Daily';

  final List<String> parts = [];
  int start = indices.first;
  int end = start;
  for (int i = 1; i <= indices.length; i++) {
    final bool contiguous = i < indices.length && indices[i] == end + 1;
    if (contiguous) {
      end = indices[i];
      continue;
    }
    if (end - start >= 2) {
      parts.add('${_dayShort[start]}–${_dayShort[end]}');
    } else if (end == start) {
      parts.add(_dayShort[start]);
    } else {
      parts.add(_dayShort[start]);
      parts.add(_dayShort[end]);
    }
    if (i < indices.length) {
      start = indices[i];
      end = start;
    }
  }
  return parts.join(', ');
}

class _OfferFormDialog extends StatefulWidget {
  final Offer? offer;
  const _OfferFormDialog({this.offer});

  @override
  State<_OfferFormDialog> createState() => _OfferFormDialogState();
}

class _OfferFormDialogState extends State<_OfferFormDialog> {
  final _formKey = GlobalKey<FormBuilderState>();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.offer == null ? 'Create Offer' : 'Edit Offer'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: FormBuilder(
            key: _formKey,
            initialValue: {
              'name': widget.offer?.name,
              'offerType': widget.offer?.offerType ?? OfferType.bill,
              'discountType':
                  widget.offer?.discountType ?? DiscountType.percent,
              'discountValue': widget.offer?.discountValue.toString(),
              'description': widget.offer?.description,
              'minBillAmount': widget.offer?.minBillAmount.toString() ?? '0',
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  name: 'name',
                  label: 'Offer Name',
                  validator: FormBuilderValidators.required(),
                ),
                const SizedBox(height: 16),
                FormBuilderDropdown<OfferType>(
                  name: 'offerType',
                  decoration: const InputDecoration(labelText: 'Offer Type'),
                  items: OfferType.values
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t.name.toUpperCase()),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FormBuilderDropdown<DiscountType>(
                        name: 'discountType',
                        decoration: const InputDecoration(
                          labelText: 'Discount Type',
                        ),
                        items: DiscountType.values
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.name.toUpperCase()),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AppTextField(
                        name: 'discountValue',
                        label: 'Value',
                        keyboardType: TextInputType.number,
                        validator: FormBuilderValidators.compose([
                          FormBuilderValidators.required(),
                          FormBuilderValidators.numeric(),
                        ]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  name: 'minBillAmount',
                  label: 'Min Bill Amount',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  name: 'description',
                  label: 'Description',
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.saveAndValidate() ?? false) {
              final val = _formKey.currentState!.value;
              final newOffer = Offer(
                hotelId: (widget.offer?.hotelId.isNotEmpty ?? false)
                    ? widget.offer!.hotelId
                    : context.hotelId,
                id:
                    widget.offer?.id ??
                    'off_${DateTime.now().millisecondsSinceEpoch}',
                name: val['name'],
                offerType: val['offerType'],
                discountType: val['discountType'],
                discountValue: double.parse(val['discountValue']),
                minBillAmount:
                    double.tryParse(val['minBillAmount'] ?? '0') ?? 0,
                description: val['description'],
                isActive: widget.offer?.isActive ?? true,
              );
              context.read<OfferCubit>().saveOffer(newOffer);
              Navigator.pop(context);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _HappyHourFormDialog extends StatefulWidget {
  final HappyHour? happyHour;
  const _HappyHourFormDialog({this.happyHour});

  @override
  State<_HappyHourFormDialog> createState() => _HappyHourFormDialogState();
}

class _HappyHourFormDialogState extends State<_HappyHourFormDialog> {
  final _formKey = GlobalKey<FormBuilderState>();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.happyHour == null ? 'Set Happy Hour' : 'Edit Happy Hour',
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: FormBuilder(
            key: _formKey,
            initialValue: {
              'name': widget.happyHour?.name,
              'startTime': widget.happyHour?.startTime ?? '18:00',
              'endTime': widget.happyHour?.endTime ?? '21:00',
              'discountType':
                  widget.happyHour?.discountType ?? DiscountType.percent,
              'discountValue': widget.happyHour?.discountValue.toString(),
              'applicableDays':
                  widget.happyHour?.applicableDays ??
                  [
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                    'Saturday',
                    'Sunday',
                  ],
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  name: 'name',
                  label: 'Name (e.g. Evening Happy Hour)',
                  validator: FormBuilderValidators.required(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        name: 'startTime',
                        label: 'Start (HH:mm)',
                        validator: FormBuilderValidators.required(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AppTextField(
                        name: 'endTime',
                        label: 'End (HH:mm)',
                        validator: FormBuilderValidators.required(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FormBuilderCheckboxGroup<String>(
                  name: 'applicableDays',
                  decoration: const InputDecoration(labelText: 'Active Days'),
                  options: const [
                    FormBuilderFieldOption(value: 'Monday'),
                    FormBuilderFieldOption(value: 'Tuesday'),
                    FormBuilderFieldOption(value: 'Wednesday'),
                    FormBuilderFieldOption(value: 'Thursday'),
                    FormBuilderFieldOption(value: 'Friday'),
                    FormBuilderFieldOption(value: 'Saturday'),
                    FormBuilderFieldOption(value: 'Sunday'),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FormBuilderDropdown<DiscountType>(
                        name: 'discountType',
                        decoration: const InputDecoration(
                          labelText: 'Discount Type',
                        ),
                        items: DiscountType.values
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.name.toUpperCase()),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AppTextField(
                        name: 'discountValue',
                        label: 'Value',
                        keyboardType: TextInputType.number,
                        validator: FormBuilderValidators.compose([
                          FormBuilderValidators.required(),
                          FormBuilderValidators.numeric(),
                        ]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.saveAndValidate() ?? false) {
              final val = _formKey.currentState!.value;
              final newHH = HappyHour(
                hotelId: (widget.happyHour?.hotelId.isNotEmpty ?? false)
                    ? widget.happyHour!.hotelId
                    : context.hotelId,
                id:
                    widget.happyHour?.id ??
                    'hh_${DateTime.now().millisecondsSinceEpoch}',
                name: val['name'],
                applicableDays: List<String>.from(val['applicableDays']),
                startTime: val['startTime'],
                endTime: val['endTime'],
                discountType: val['discountType'],
                discountValue: double.parse(val['discountValue']),
                isActive: widget.happyHour?.isActive ?? true,
              );
              context.read<OfferCubit>().saveHappyHour(newHH);
              Navigator.pop(context);
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
