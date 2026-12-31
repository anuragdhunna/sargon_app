import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../component/buttons/premium_button.dart';
import '../../../../component/cards/app_card.dart';
import '../../../../core/models/models.dart';
import '../../../../core/services/audit_service.dart';
import '../../../../theme/app_design.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import '../../logic/event_cubit.dart';
import '../widgets/event_incident_widget.dart';
import '../widgets/event_pricing_widget.dart';
import '../widgets/event_staff_assignment_widget.dart';
import '../widgets/event_vendor_po_widget.dart';

class EventDetailsScreen extends StatefulWidget {
  final PrivateEvent event;

  const EventDetailsScreen({super.key, required this.event});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<EventCubit>();
    cubit.fetchEvents();
    cubit.fetchHalls();
    cubit.streamHallFeatures();
    cubit.streamStaff();
    cubit.streamStaffAssignments(widget.event.id);
    cubit.streamEventPOs(widget.event.id);
    cubit.streamEventIncidents(widget.event.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EventCubit, EventState>(
      builder: (context, state) {
        final currentEvent = state.events.firstWhere(
          (e) => e.id == widget.event.id,
          orElse: () => widget.event,
        );
        final halls = state.halls
            .where((h) => currentEvent.hallIds.contains(h.id))
            .toList();

        return Scaffold(
          backgroundColor: AppDesign.neutral50,
          appBar: AppBar(
            title: Text(currentEvent.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  await context.push('/events/create', extra: currentEvent);
                  if (context.mounted) {
                    context.read<EventCubit>().fetchEvents();
                  }
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusBanner(context, currentEvent),
                const SizedBox(height: 16),
                _buildInfoSection(currentEvent, halls, state),
                const SizedBox(height: 24),
                EventStaffAssignmentWidget(event: currentEvent),
                const SizedBox(height: 24),
                EventPricingWidget(event: currentEvent),
                const SizedBox(height: 24),
                EventVendorPOWidget(event: currentEvent),
                const SizedBox(height: 24),
                EventIncidentWidget(event: currentEvent),
                const SizedBox(height: 24),
                _buildActionButtons(context, currentEvent),
                const SizedBox(height: 48),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBanner(BuildContext context, PrivateEvent event) {
    return AppCard(
      color: _getStatusColor(event.status).withValues(alpha: 0.05),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: _getStatusColor(event.status)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Event is currently in ${event.status.name.toUpperCase()} state',
                  style: AppDesign.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _getStatusColor(event.status),
                  ),
                ),
                Text(
                  _getStatusDescription(event.status),
                  style: AppDesign.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(
    PrivateEvent event,
    List<Hall> halls,
    EventState state,
  ) {
    final venueNames = halls.map((h) => h.name).toList();
    if (event.customVenueName != null &&
        event.customVenueName!.trim().isNotEmpty) {
      venueNames.add(event.customVenueName!.trim());
    }
    final venueDisplay =
        venueNames.isEmpty ? 'No halls assigned' : venueNames.join(', ');
    final foodLabel = _formatFoodSource(event.foodSource);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Event Information',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (event.eventType != null && event.eventType!.trim().isNotEmpty) ...[
            _buildInfoRow(
              Icons.celebration_outlined,
              'Event Type',
              event.eventType!.trim(),
            ),
            const Divider(),
          ],
          _buildInfoRow(
            Icons.person,
            'Contact',
            '${event.guestName} (${event.guestPhone})',
          ),
          const Divider(),
          _buildInfoRow(
            Icons.calendar_today,
            'Date & Time',
            '${DateFormat('MMM dd, yyyy').format(event.date)} • ${event.startTime} - ${event.endTime}',
          ),
          const Divider(),
          _buildInfoRow(Icons.business, 'Halls', venueDisplay),
          const Divider(),
          _buildInfoRow(Icons.group, 'Guests', '${event.expectedPax} pax'),
          if (event.seatingLayout != null &&
              event.seatingLayout!.trim().isNotEmpty) ...[
            const Divider(),
            _buildInfoRow(
              Icons.event_seat_outlined,
              'Seating',
              event.seatingLayout!.trim(),
            ),
          ],
          if (foodLabel != null) ...[
            const Divider(),
            _buildInfoRow(Icons.restaurant_outlined, 'Food Source', foodLabel),
          ],
          if (event.foodNotes != null && event.foodNotes!.trim().isNotEmpty) ...[
            const Divider(),
            _buildInfoRow(
              Icons.restaurant_menu_outlined,
              'Food Notes',
              event.foodNotes!.trim(),
            ),
          ],
          const Divider(),
          _buildInfoRow(
            Icons.payments_outlined,
            'Pricing Model',
            event.pricing.category.name.toUpperCase(),
          ),
          if (event.notes != null && event.notes!.trim().isNotEmpty) ...[
            const Divider(),
            _buildInfoRow(Icons.note, 'Notes', event.notes!.trim()),
          ],
          if (event.customAddOns.isNotEmpty) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 20,
                        color: AppDesign.neutral600,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Add-Ons & Customizations',
                        style: AppDesign.bodyMedium.copyWith(
                          color: AppDesign.neutral600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: event.customAddOns
                        .map(
                          (addOn) => Chip(
                            label: Text(
                              addOn,
                              style: AppDesign.bodySmall.copyWith(
                                color: AppDesign.primaryStart,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppDesign.primaryStart.withValues(
                              alpha: 0.08,
                            ),
                            side: BorderSide(
                              color: AppDesign.primaryStart.withValues(
                                alpha: 0.3,
                              ),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
          ...event.featureSelections.where((s) => s.isSelected).map((s) {
            final feature = state.hallFeatures.firstWhere(
              (f) => f.id == s.featureId,
              orElse: () => HallFeature(
                id: s.featureId,
                hotelId: context.hotelId,
                name: s.featureId,
                description: '',
                isActive: true,
              ),
            );
            return Column(
              children: [
                const Divider(),
                _buildInfoRow(
                  _getFeatureIcon(feature.id),
                  feature.name,
                  s.arrangement != null
                      ? 'Required (${s.arrangement})'
                      : 'Required',
                ),
                if (s.isSelected && s.arrangement == 'customer')
                  _buildWarningRow(
                    'Note: Reserve space for customer ${feature.name} equipment',
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  String? _formatFoodSource(String? foodSource) {
    switch (foodSource) {
      case 'inHouse':
        return 'In-House Hotel';
      case 'outside':
        return 'Outside Catering';
      case 'mixed':
        return 'Mixed (Both)';
      case 'none':
        return 'Venue Only';
      default:
        return null;
    }
  }

  IconData _getFeatureIcon(String featureId) {
    switch (featureId.toLowerCase()) {
      case 'dj':
        return Icons.music_note;
      case 'decoration':
        return Icons.auto_awesome;
      case 'stage':
        return Icons.layers;
      case 'lighting':
        return Icons.lightbulb;
      default:
        return Icons.star_outline;
    }
  }

  Widget _buildWarningRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8, left: 32),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppDesign.bodySmall.copyWith(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppDesign.neutral600),
          const SizedBox(width: 12),
          Text(
            label,
            style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral600),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppDesign.bodyLarge.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, PrivateEvent event) {
    if (event.status == EventStatus.billed ||
        event.status == EventStatus.archived) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showRevisePaxDialog(context, event),
                icon: const Icon(Icons.group_add_outlined, size: 18),
                label: const Text('Revise Pax'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showCancelEventDialog(context, event),
                icon: const Icon(Icons.cancel_outlined, size: 18),
                label: const Text('Cancel Event'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (event.status == EventStatus.draft)
          PremiumButton.primary(
            label: 'Confirm Event',
            isFullWidth: true,
            onPressed: () => context.read<EventCubit>().updateStatus(
              event.id,
              EventStatus.confirmed,
            ),
          ),
        if (event.status == EventStatus.confirmed)
          PremiumButton.primary(
            label: 'Mark as Live',
            isFullWidth: true,
            onPressed: () => context.read<EventCubit>().updateStatus(
              event.id,
              EventStatus.live,
            ),
          ),
        if (event.status == EventStatus.live)
          PremiumButton.primary(
            label: 'Close Event',
            isFullWidth: true,
            onPressed: () => context.read<EventCubit>().updateStatus(
              event.id,
              EventStatus.closed,
            ),
          ),
        if (event.status == EventStatus.closed)
          PremiumButton.primary(
            label: 'Generate Bill',
            isFullWidth: true,
            onPressed: () => context.push('/events/billing', extra: event),
          ),
      ],
    );
  }

  Future<void> _showRevisePaxDialog(
    BuildContext context,
    PrivateEvent event,
  ) async {
    final controller = TextEditingController(text: '${event.expectedPax}');
    final oldSubtotal = event.pricing.computeSubtotal(event.expectedPax);

    final newPax = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final parsed = int.tryParse(controller.text.trim()) ?? event.expectedPax;
          final newSubtotal = event.pricing.computeSubtotal(parsed);
          final delta = newSubtotal - oldSubtotal;
          final sign = delta >= 0 ? '+' : '';
          return AlertDialog(
            title: const Text('Revise Pax'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'New Expected Pax',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final add in const [10, 25, 50])
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text('+$add'),
                        onPressed: () {
                          final current =
                              int.tryParse(controller.text.trim()) ??
                              event.expectedPax;
                          controller.text = '${current + add}';
                          setDialogState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '₹${oldSubtotal.toStringAsFixed(0)} → ₹${newSubtotal.toStringAsFixed(0)} (Δ $sign₹${delta.toStringAsFixed(0)})',
                  style: AppDesign.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: delta >= 0 ? Colors.green.shade700 : Colors.orange.shade800,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final value = int.tryParse(controller.text.trim());
                  if (value == null || value <= 0) return;
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();

    if (newPax == null || newPax == event.expectedPax || !context.mounted) {
      return;
    }

    final updated = event.copyWith(expectedPax: newPax);
    await context.read<EventCubit>().saveEvent(updated, forceSave: true);
    if (!context.mounted) return;
    final newSubtotal = event.pricing.computeSubtotal(newPax);
    await _logEventAudit(
      context: context,
      action: AuditAction.update,
      eventId: event.id,
      hotelId: event.hotelId,
      description:
          'EVENT_PAX_REVISED: ${event.expectedPax} → $newPax pax (₹${oldSubtotal.toStringAsFixed(0)} → ₹${newSubtotal.toStringAsFixed(0)})',
      previousData: {'expectedPax': event.expectedPax, 'subtotal': oldSubtotal},
      newData: {
        'eventCode': 'EVENT_PAX_REVISED',
        'expectedPax': newPax,
        'subtotal': newSubtotal,
      },
    );
  }

  Future<void> _showCancelEventDialog(
    BuildContext context,
    PrivateEvent event,
  ) async {
    final reasonController = TextEditingController();
    String? errorText;

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Cancel Event'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This archives the event and preserves its history. A reason is required.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Cancellation Reason',
                  border: const OutlineInputBorder(),
                  errorText: errorText,
                ),
                onChanged: (_) {
                  if (errorText != null) setDialogState(() => errorText = null);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Keep Event'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final text = reasonController.text.trim();
                if (text.isEmpty) {
                  setDialogState(() => errorText = 'Please enter a reason');
                  return;
                }
                Navigator.pop(dialogContext, text);
              },
              child: const Text('Cancel Event'),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();

    if (reason == null || !context.mounted) return;
    final cancelNote = '[CANCELLED: $reason]';
    final existingNotes = event.notes?.trim() ?? '';
    final updatedNotes = existingNotes.isEmpty
        ? cancelNote
        : '$existingNotes\n$cancelNote';

    final updated = event.copyWith(
      status: EventStatus.archived,
      notes: updatedNotes,
    );
    await context.read<EventCubit>().saveEvent(updated, forceSave: true);
    if (!context.mounted) return;
    await _logEventAudit(
      context: context,
      action: AuditAction.statusChange,
      eventId: event.id,
      hotelId: event.hotelId,
      description: 'EVENT_CANCELLED: ${event.name} — $reason',
      previousData: {'status': event.status.name},
      newData: {
        'eventCode': 'EVENT_CANCELLED',
        'status': EventStatus.archived.name,
        'reason': reason,
      },
    );
  }

  Future<void> _logEventAudit({
    required BuildContext context,
    required AuditAction action,
    required String eventId,
    required String hotelId,
    required String description,
    Map<String, dynamic>? previousData,
    Map<String, dynamic>? newData,
  }) async {
    final authState = context.read<AuthCubit>().state;
    final performedBy = authState is AuthVerified ? authState.userId : 'system';
    final userName = authState is AuthVerified ? authState.userName : null;
    final performedByRole =
        authState is AuthVerified ? authState.role.name : 'unknown';

    await AuditService().log(
      hotelId: hotelId,
      performedBy: performedBy,
      userName: userName,
      performedByRole: performedByRole,
      entity: 'event',
      entityId: eventId,
      action: action,
      description: description,
      previousData: previousData,
      newData: newData,
    );
  }

  Color _getStatusColor(EventStatus status) {
    switch (status) {
      case EventStatus.draft:
        return Colors.grey;
      case EventStatus.confirmed:
        return Colors.blue;
      case EventStatus.live:
        return Colors.green;
      case EventStatus.closed:
        return Colors.orange;
      case EventStatus.billed:
        return Colors.purple;
      case EventStatus.archived:
        return Colors.blueGrey;
    }
  }

  String _getStatusDescription(EventStatus status) {
    switch (status) {
      case EventStatus.draft:
        return 'Initial inquiry. Halls are not locked.';
      case EventStatus.confirmed:
        return 'Booking confirmed. Halls are locked.';
      case EventStatus.live:
        return 'Event is currently in progress.';
      case EventStatus.closed:
        return 'Event completed. Ready for billing.';
      case EventStatus.billed:
        return 'Bill generated and settled.';
      case EventStatus.archived:
        return 'Archived for records.';
    }
  }
}
