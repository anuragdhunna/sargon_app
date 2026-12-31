import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../component/badges/status_badge.dart';
import '../../../component/buttons/primary_button.dart';
import '../../../component/cards/app_card.dart';
import '../../../component/dialogs/confirmation_dialog.dart';
import '../../../component/dialogs/reason_picker_dialog.dart';
import '../../../component/feedback/custom_snackbar.dart';
import '../../../component/inputs/app_date_time_picker.dart';
import '../../../component/inputs/app_dropdown.dart';
import '../../../component/inputs/app_phone_field.dart';
import '../../../component/inputs/app_text_field.dart';
import '../../../component/states/empty_state.dart';
import '../../../core/models/reservation_model.dart';
import '../../../core/models/restaurant_models.dart';
import '../../../core/models/user_model.dart';
import '../../../core/utils/build_context_ext.dart';
import '../../../theme/app_design.dart';
import '../../auth/logic/auth_cubit.dart';
import '../../auth/logic/auth_state.dart';
import '../../table_mgmt/logic/table_cubit.dart';
import '../../table_mgmt/logic/table_state.dart';
import '../logic/reservation_cubit.dart';

const List<int> _kQuickPaxOptions = <int>[2, 4, 6, 8, 10];
const List<String> _kCancelReasons = <String>[
  'Guest cancelled',
  'Schedule changed',
  'Found another venue',
  'Booking mistake',
  'Duplicate reservation',
];
const double _kScrollBottomPadding = 88;
final DateFormat _kDateOnlyFmt = DateFormat('EEE, MMM d, y');
final DateFormat _kDateTimeFmt = DateFormat('EEE, MMM d • h:mm a');
final DateFormat _kTimeFmt = DateFormat('h:mm a');

/// Mobile-first screen for managing table reservations and walk-in waitlist.
class ReservationsScreen extends StatelessWidget {
  /// Named route identifier for navigation.
  static const String routeName = '/reservations';

  /// Optional list of tables supplied by a parent screen.
  final List<TableEntity>? tables;

  /// Creates a [ReservationsScreen].
  const ReservationsScreen({super.key, this.tables});

  @override
  Widget build(BuildContext context) {
    final String hotelId = context.hotelId;
    return BlocProvider<ReservationCubit>(
      create: (_) => ReservationCubit()..load(hotelId),
      child: _ReservationsView(hotelId: hotelId, tables: tables),
    );
  }
}

class _ReservationsView extends StatelessWidget {
  final String hotelId;
  final List<TableEntity>? tables;

  const _ReservationsView({required this.hotelId, this.tables});

  List<TableEntity> _resolveTables(BuildContext context) {
    if (tables != null) return tables!;
    try {
      final TableState tableState = context.read<TableCubit>().state;
      if (tableState is TableLoaded) return tableState.tables;
    } catch (_) {
      // TableCubit is optional when navigating directly to this screen.
    }
    return const <TableEntity>[];
  }

  void _openQuickAdd(BuildContext context, int tabIndex) {
    final ReservationCubit cubit = context.read<ReservationCubit>();
    if (tabIndex == 0) {
      showDialog<void>(
        context: context,
        builder: (_) => _QuickReservationDialog(
          hotelId: hotelId,
          cubit: cubit,
          tables: _resolveTables(context),
        ),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => _QuickWaitlistDialog(hotelId: hotelId, cubit: cubit),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (BuildContext tabContext) {
          return SafeArea(
            child: Scaffold(
              appBar: AppBar(
                title: const Text('Reservations & Waitlist'),
                bottom: const TabBar(
                  tabs: <Tab>[
                    Tab(icon: Icon(Icons.event_seat_outlined), text: 'Reservations'),
                    Tab(icon: Icon(Icons.queue_outlined), text: 'Waitlist'),
                  ],
                ),
              ),
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () {
                  final int idx = DefaultTabController.of(tabContext).index;
                  _openQuickAdd(tabContext, idx);
                },
                icon: const Icon(Icons.add),
                label: const Text('Quick Add'),
              ),
              body: BlocBuilder<ReservationCubit, ReservationState>(
                builder: (BuildContext context, ReservationState state) {
                  if (state is ReservationLoading || state is ReservationInitial) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is ReservationError) {
                    return _ErrorRetryView(
                      message: state.message,
                      onRetry: () => context.read<ReservationCubit>().retry(),
                    );
                  }
                  final ReservationLoaded loaded = state as ReservationLoaded;
                  return TabBarView(
                    children: <Widget>[
                      _ReservationsTab(
                        hotelId: hotelId,
                        items: loaded.reservations,
                        onAdd: () => _openQuickAdd(tabContext, 0),
                      ),
                      _WaitlistTab(
                        hotelId: hotelId,
                        items: loaded.waitlist,
                        tables: _resolveTables(context),
                        onAdd: () => _openQuickAdd(tabContext, 1),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorRetryView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRetryView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDesign.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 48, color: AppDesign.error),
            const SizedBox(height: AppDesign.space3),
            Text(message, textAlign: TextAlign.center, style: AppDesign.bodyMedium),
            const SizedBox(height: AppDesign.space4),
            SizedBox(
              width: 180,
              child: PrimaryButton(label: 'Retry', icon: Icons.refresh, onPressed: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReservationsTab extends StatelessWidget {
  final String hotelId;
  final List<Reservation> items;
  final VoidCallback onAdd;

  const _ReservationsTab({
    required this.hotelId,
    required this.items,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.event_available_outlined,
        title: 'No Reservations Yet',
        message: 'Tap Quick Add to book a table and check for overlaps.',
        actionLabel: 'Add Reservation',
        onAction: onAdd,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDesign.space4,
        AppDesign.space4,
        AppDesign.space4,
        _kScrollBottomPadding,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDesign.space3),
      itemBuilder: (BuildContext context, int index) {
        return _ReservationCard(hotelId: hotelId, item: items[index]);
      },
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final String hotelId;
  final Reservation item;

  const _ReservationCard({required this.hotelId, required this.item});

  StatusType _badgeType(ReservationStatus status) {
    switch (status) {
      case ReservationStatus.confirmed:
        return StatusType.info;
      case ReservationStatus.seated:
        return StatusType.success;
      case ReservationStatus.cancelled:
        return StatusType.error;
      case ReservationStatus.noShow:
        return StatusType.warning;
    }
  }

  AuthVerified? _authVerified(BuildContext context) {
    try {
      final AuthState authState = context.read<AuthCubit>().state;
      return authState is AuthVerified ? authState : null;
    } catch (_) {
      return null;
    }
  }

  bool _isFutureCalendarDay(DateTime dateTime) {
    final DateTime now = DateTime.now();
    final DateTime targetDay = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final DateTime today = DateTime(now.year, now.month, now.day);
    return targetDay.isAfter(today);
  }

  bool _canOverrideFutureSeat(UserRole? role) {
    return role == UserRole.owner ||
        role == UserRole.manager ||
        role == UserRole.superAdmin;
  }

  Future<void> _setStatus(BuildContext context, ReservationStatus status) async {
    final AuthVerified? auth = _authVerified(context);
    final String? err = await context
        .read<ReservationCubit>()
        .updateReservationStatus(
          hotelId,
          item.id,
          status,
          performedBy: auth?.userId,
          performedByRole: auth?.role.name,
        );
    if (!context.mounted) return;
    if (err != null) {
      CustomSnackbar.showError(context, err);
    } else {
      CustomSnackbar.showSuccess(
        context,
        '${item.guestName} marked ${status.displayName}',
      );
    }
  }

  Future<void> _confirmAndSeat(BuildContext context) async {
    final AuthVerified? auth = _authVerified(context);
    final bool isFutureDate = _isFutureCalendarDay(item.dateTime);

    if (isFutureDate) {
      final bool canOverride = _canOverrideFutureSeat(auth?.role);
      final String formattedDate = _kDateOnlyFmt.format(item.dateTime);
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded, color: AppDesign.warning, size: 32),
          title: const Text('Future-Date Reservation'),
          content: Text(
            canOverride
                ? 'Reservation is for $formattedDate. Cannot seat a future-date reservation.\n\nAs a manager, do you want to override and seat now?'
                : 'Reservation is for $formattedDate. Cannot seat a future-date reservation. Ask a manager if an override is required.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Close'),
            ),
            if (canOverride)
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Override & Seat'),
              ),
          ],
        ),
      );
      if (proceed != true || !context.mounted) return;
      await _setStatus(context, ReservationStatus.seated);
      return;
    }

    final bool confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => ConfirmationDialog(
            title: 'Seat Guest',
            message:
                'Mark ${item.guestName} (${item.pax} pax)'
                '${item.tableCode != null ? ' at Table ${item.tableCode}' : ''} as Seated?',
            confirmText: 'Seat',
            icon: const Icon(Icons.chair_alt, size: 36, color: AppDesign.primaryStart),
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    await _setStatus(context, ReservationStatus.seated);
  }

  Future<void> _openCancelDialog(BuildContext context) async {
    final ReservationCubit cubit = context.read<ReservationCubit>();
    final AuthVerified? auth = _authVerified(context);
    final double advance = item.advanceAmount;
    final bool hasAdvance = advance > 0;
    final TextEditingController refundCtrl = TextEditingController(
      text: hasAdvance ? advance.toStringAsFixed(0) : '0',
    );

    final String? reason = await ReasonPickerDialog.show(
      context,
      title: 'Cancel Reservation',
      subtitle:
          'Cancel ${item.guestName}\'s reservation on ${_kDateTimeFmt.format(item.dateTime)}?',
      warningNote: hasAdvance
          ? 'Advance paid: ₹${advance.toStringAsFixed(0)}. '
              'Any refundable amount is marked pending for payout.'
          : null,
      suggestions: _kCancelReasons,
      confirmText: 'Confirm Cancel',
      cancelText: 'Keep',
      isDangerous: true,
      reasonLabel: 'Cancellation Reason *',
      reasonHint: 'Enter cancellation reason...',
      extra: hasAdvance
          ? AppTextField(
              controller: refundCtrl,
              labelText: 'Refundable Amount (₹)',
              hintText: '0 to ${advance.toStringAsFixed(0)}',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              prefixIcon: Icons.currency_rupee,
              validator: (String? v) {
                final double? parsed = double.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 0) return 'Enter a valid amount';
                if (parsed > advance) {
                  return 'Cannot exceed advance (₹${advance.toStringAsFixed(0)})';
                }
                return null;
              },
            )
          : null,
    );

    final double refundAmount = hasAdvance
        ? (double.tryParse(refundCtrl.text.trim()) ?? 0)
        : 0;
    refundCtrl.dispose();

    if (reason == null || !context.mounted) return;
    final String? err = await cubit.cancelReservationWithRefund(
      hotelId: hotelId,
      id: item.id,
      reason: reason,
      refundAmount: refundAmount,
      performedBy: auth?.userId,
      performedByRole: auth?.role.name,
    );
    if (!context.mounted) return;
    if (err != null) {
      CustomSnackbar.showError(context, err);
      return;
    }
    CustomSnackbar.showSuccess(
      context,
      refundAmount > 0
          ? 'Reservation cancelled • Refund pending (₹${refundAmount.toStringAsFixed(0)})'
          : 'Reservation cancelled',
    );
  }

  void _markNoShow(BuildContext context) {
    if (DateTime.now().isBefore(item.dateTime)) {
      CustomSnackbar.showError(
        context,
        'Cannot mark No-Show before scheduled time',
      );
      return;
    }
    _setStatus(context, ReservationStatus.noShow);
  }

  @override
  Widget build(BuildContext context) {
    final String tableText = item.tableCode ?? 'Unassigned';
    final bool canAct = item.status == ReservationStatus.confirmed;
    return AppCard(
      padding: const EdgeInsets.all(AppDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${item.guestName} • ${item.pax} pax',
                  style: AppDesign.titleMedium,
                ),
              ),
              StatusBadge(
                label: item.status.displayName,
                type: _badgeType(item.status),
                showGlow: false,
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space2),
          Text(
            '${_kDateTimeFmt.format(item.dateTime)}  •  Table: $tableText'
            '${item.zone != null ? ' (${item.zone})' : ''}',
            style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral600),
          ),
          if (item.guestPhone.isNotEmpty || item.advanceAmount > 0) ...<Widget>[
            const SizedBox(height: AppDesign.space1),
            Text(
              '${item.guestPhone}'
              '${item.advanceAmount > 0 ? '  •  Advance: ₹${item.advanceAmount.toStringAsFixed(0)}' : ''}',
              style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral500),
            ),
          ],
          if (item.specialRequests != null) ...<Widget>[
            const SizedBox(height: AppDesign.space1),
            Text(
              item.specialRequests!,
              style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral700),
            ),
          ],
          if (item.status == ReservationStatus.cancelled &&
              (item.cancellationReason != null || item.refundAmount > 0)) ...<Widget>[
            const SizedBox(height: AppDesign.space2),
            if (item.cancellationReason != null)
              Text(
                'Reason: ${item.cancellationReason}',
                style: AppDesign.bodySmall.copyWith(color: AppDesign.error),
              ),
            if (item.refundAmount > 0) ...<Widget>[
              const SizedBox(height: AppDesign.space1),
              StatusBadge.warning(
                label:
                    'Refund: ₹${item.refundAmount.toStringAsFixed(0)} (${item.refundStatus ?? 'pending'})',
                showGlow: false,
              ),
            ],
          ],
          if (canAct) ...<Widget>[
            const SizedBox(height: AppDesign.space3),
            Wrap(
              spacing: AppDesign.space2,
              runSpacing: AppDesign.space2,
              children: <Widget>[
                FilledButton.tonalIcon(
                  onPressed: () => _confirmAndSeat(context),
                  icon: const Icon(Icons.chair_alt, size: 16),
                  label: const Text('Seat'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _markNoShow(context),
                  icon: const Icon(Icons.person_off_outlined, size: 16),
                  label: const Text('No-Show'),
                ),
                TextButton.icon(
                  onPressed: () => _openCancelDialog(context),
                  icon: const Icon(Icons.cancel_outlined, size: 16, color: AppDesign.error),
                  label: const Text('Cancel', style: TextStyle(color: AppDesign.error)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WaitlistTab extends StatelessWidget {
  final String hotelId;
  final List<WaitlistEntry> items;
  final List<TableEntity> tables;
  final VoidCallback onAdd;

  const _WaitlistTab({
    required this.hotelId,
    required this.items,
    required this.tables,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: 'Waitlist is Clear',
        message: 'Add walk-in guests here to track wait times and notify them.',
        actionLabel: 'Add Walk-In',
        onAction: onAdd,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDesign.space4,
        AppDesign.space4,
        AppDesign.space4,
        _kScrollBottomPadding,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDesign.space3),
      itemBuilder: (BuildContext context, int index) {
        return _WaitlistCard(
          hotelId: hotelId,
          entry: items[index],
          tables: tables,
        );
      },
    );
  }
}

class _WaitlistCard extends StatelessWidget {
  final String hotelId;
  final WaitlistEntry entry;
  final List<TableEntity> tables;

  const _WaitlistCard({
    required this.hotelId,
    required this.entry,
    required this.tables,
  });

  StatusType _badgeType(WaitlistStatus status) {
    switch (status) {
      case WaitlistStatus.waiting:
        return StatusType.warning;
      case WaitlistStatus.notified:
        return StatusType.info;
      case WaitlistStatus.seated:
        return StatusType.success;
      case WaitlistStatus.cancelled:
        return StatusType.error;
    }
  }

  Future<void> _setStatus(BuildContext context, WaitlistStatus status) async {
    final String? err = await context
        .read<ReservationCubit>()
        .updateWaitlistStatus(hotelId, entry.id, status);
    if (!context.mounted) return;
    if (err != null) {
      CustomSnackbar.showError(context, err);
    } else {
      CustomSnackbar.showSuccess(
        context,
        '${entry.guestName} marked ${status.displayName}',
      );
    }
  }

  Future<void> _openSeatDialog(BuildContext context) async {
    final ReservationCubit cubit = context.read<ReservationCubit>();
    final TableEntity? selected = await showDialog<TableEntity>(
      context: context,
      builder: (_) => _SelectWaitlistTableDialog(
        entry: entry,
        tables: tables,
        bestFit: cubit.findBestTable(tables, entry.pax),
      ),
    );
    if (selected == null || !context.mounted) return;
    final String? err = await cubit.seatWaitlistEntry(
      hotelId: hotelId,
      entryId: entry.id,
      tableId: selected.id,
      tableCode: selected.tableCode,
    );
    if (!context.mounted) return;
    if (err != null) {
      CustomSnackbar.showError(context, err);
    } else {
      CustomSnackbar.showSuccess(context, 'Seated at ${selected.tableCode}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canAct = entry.status == WaitlistStatus.waiting ||
        entry.status == WaitlistStatus.notified;
    return AppCard(
      padding: const EdgeInsets.all(AppDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${entry.guestName} • ${entry.pax} pax',
                  style: AppDesign.titleMedium,
                ),
              ),
              StatusBadge(
                label: entry.status.displayName,
                type: _badgeType(entry.status),
                showGlow: false,
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space2),
          Text(
            'Joined ${_kTimeFmt.format(entry.joinedAt)}  •  Est. ${entry.estimatedWaitMinutes} min'
            '${entry.guestPhone.isNotEmpty ? '  •  ${entry.guestPhone}' : ''}',
            style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral600),
          ),
          if (entry.notes != null) ...<Widget>[
            const SizedBox(height: AppDesign.space1),
            Text(
              entry.notes!,
              style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral700),
            ),
          ],
          if (canAct) ...<Widget>[
            const SizedBox(height: AppDesign.space3),
            Wrap(
              spacing: AppDesign.space2,
              runSpacing: AppDesign.space2,
              children: <Widget>[
                if (entry.status == WaitlistStatus.waiting)
                  OutlinedButton.icon(
                    onPressed: () => _setStatus(context, WaitlistStatus.notified),
                    icon: const Icon(Icons.notifications_active_outlined, size: 16),
                    label: const Text('Notify'),
                  ),
                FilledButton.tonalIcon(
                  onPressed: () => _openSeatDialog(context),
                  icon: const Icon(Icons.chair_alt, size: 16),
                  label: const Text('Seat'),
                ),
                TextButton.icon(
                  onPressed: () => _setStatus(context, WaitlistStatus.cancelled),
                  icon: const Icon(Icons.cancel_outlined, size: 16, color: AppDesign.error),
                  label: const Text('Cancel', style: TextStyle(color: AppDesign.error)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickReservationDialog extends StatefulWidget {
  final String hotelId;
  final ReservationCubit cubit;
  final List<TableEntity> tables;

  const _QuickReservationDialog({
    required this.hotelId,
    required this.cubit,
    required this.tables,
  });

  @override
  State<_QuickReservationDialog> createState() =>
      _QuickReservationDialogState();
}

class _QuickReservationDialogState extends State<_QuickReservationDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _advanceCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();

  int _pax = 4;
  DateTime? _dateTime;
  String? _dateTimeError;
  String? _selectedTableId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedTableId = widget.cubit.findBestTable(widget.tables, _pax)?.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _advanceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bool formValid = _formKey.currentState?.validate() ?? false;
    final DateTime? pickedDateTime = _dateTime;
    if (pickedDateTime == null) {
      setState(() => _dateTimeError = 'Please select reservation date & time');
      return;
    }
    if (!formValid) return;

    setState(() {
      _dateTimeError = null;
      _saving = true;
    });
    final TableEntity? selectedTable = widget.tables
        .where((TableEntity t) => t.id == _selectedTableId)
        .firstOrNull;
    final String notes = _notesCtrl.text.trim();
    final Reservation reservation = Reservation(
      id: '',
      hotelId: widget.hotelId,
      guestName: _nameCtrl.text.trim(),
      guestPhone: _phoneCtrl.text.trim(),
      pax: _pax,
      dateTime: pickedDateTime,
      tableId: selectedTable?.id,
      tableCode: selectedTable?.tableCode,
      advanceAmount: double.tryParse(_advanceCtrl.text.trim()) ?? 0,
      specialRequests: notes.isEmpty ? null : notes,
    );
    final String? err = await widget.cubit.saveReservation(reservation);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      CustomSnackbar.showError(context, err);
      return;
    }
    Navigator.of(context).pop();
    CustomSnackbar.showSuccess(context, 'Reservation saved');
  }

  @override
  Widget build(BuildContext context) {
    final TableEntity? bestFit = widget.cubit.findBestTable(widget.tables, _pax);
    final bool hasOverlap = _selectedTableId != null &&
        _dateTime != null &&
        widget.cubit.hasOverlapConflict(_selectedTableId!, _dateTime!);

    return AlertDialog(
      title: const Text('New Reservation'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppTextField(
                  controller: _nameCtrl,
                  labelText: 'Guest Name',
                  hintText: 'Full name',
                  prefixIcon: Icons.person_outline,
                  validator: (String? v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter guest name' : null,
                ),
                const SizedBox(height: AppDesign.space3),
                AppPhoneField(controller: _phoneCtrl),
                const SizedBox(height: AppDesign.space3),
                const Text('Party Size', style: AppDesign.labelLarge),
                const SizedBox(height: AppDesign.space2),
                Wrap(
                  spacing: AppDesign.space2,
                  children: _kQuickPaxOptions.map((int count) {
                    return ChoiceChip(
                      label: Text('$count'),
                      selected: _pax == count,
                      onSelected: (_) => setState(() {
                        _pax = count;
                        _selectedTableId = widget.cubit
                            .findBestTable(widget.tables, _pax)
                            ?.id;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppDesign.space3),
                AppDateTimePicker(
                  value: _dateTime,
                  label: 'Reservation Date & Time',
                  hint: 'Tap to pick date & time',
                  isRequired: true,
                  errorText: _dateTimeError,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  onChanged: (DateTime value) => setState(() {
                    _dateTime = value;
                    _dateTimeError = null;
                  }),
                ),
                const SizedBox(height: AppDesign.space3),
                if (widget.tables.isNotEmpty) ...<Widget>[
                  AppDropdown<String>(
                    label: 'Preferred Table',
                    initialValue: _selectedTableId,
                    items: widget.tables.map((TableEntity table) {
                      final bool isBest = bestFit?.id == table.id;
                      return DropdownMenuItem<String>(
                        value: table.id,
                        child: Text(
                          '${table.tableCode} (${table.maxCapacity} seats)'
                          '${isBest ? ' • Best fit' : ''}',
                        ),
                      );
                    }).toList(),
                    onChanged: (String? v) => setState(() => _selectedTableId = v),
                  ),
                  if (bestFit != null) ...<Widget>[
                    const SizedBox(height: AppDesign.space2),
                    StatusBadge.success(
                      label: 'Suggested: ${bestFit.tableCode} (${bestFit.maxCapacity} pax)',
                      showGlow: false,
                    ),
                  ],
                ],
                if (hasOverlap) ...<Widget>[
                  const SizedBox(height: AppDesign.space2),
                  const StatusBadge.warning(
                    label: 'Overlap warning: table booked within 2h',
                    showGlow: false,
                  ),
                ],
                const SizedBox(height: AppDesign.space3),
                AppTextField(
                  controller: _advanceCtrl,
                  labelText: 'Advance Amount (Optional)',
                  hintText: '0',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  prefixIcon: Icons.currency_rupee,
                ),
                const SizedBox(height: AppDesign.space3),
                AppTextField(
                  controller: _notesCtrl,
                  labelText: 'Special Requests',
                  hintText: 'Allergies, window seat, occasion...',
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

class _SelectWaitlistTableDialog extends StatefulWidget {
  final WaitlistEntry entry;
  final List<TableEntity> tables;
  final TableEntity? bestFit;

  const _SelectWaitlistTableDialog({
    required this.entry,
    required this.tables,
    required this.bestFit,
  });

  @override
  State<_SelectWaitlistTableDialog> createState() =>
      _SelectWaitlistTableDialogState();
}

class _SelectWaitlistTableDialogState
    extends State<_SelectWaitlistTableDialog> {
  late final List<TableEntity> _available;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _available = widget.tables
        .where(
          (TableEntity t) =>
              t.isActive && !t.isDeleted && t.status == TableStatus.available,
        )
        .toList()
      ..sort((TableEntity a, TableEntity b) {
        final int byCap = a.maxCapacity.compareTo(b.maxCapacity);
        return byCap != 0 ? byCap : a.tableCode.compareTo(b.tableCode);
      });
    _selectedId = widget.bestFit?.id ?? _available.firstOrNull?.id;
  }

  @override
  Widget build(BuildContext context) {
    final TableEntity? selected = _available
        .where((TableEntity t) => t.id == _selectedId)
        .firstOrNull;
    return AlertDialog(
      title: const Text('Select Table'),
      content: SizedBox(
        width: 360,
        child: _available.isEmpty
            ? const Text('No available tables right now.')
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: RadioGroup<String>(
                  groupValue: _selectedId,
                  onChanged: (String? v) => setState(() => _selectedId = v),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _available.length,
                    itemBuilder: (BuildContext context, int index) {
                      final TableEntity table = _available[index];
                      final bool isBest = widget.bestFit?.id == table.id;
                      return RadioListTile<String>(
                        value: table.id,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Row(
                          children: <Widget>[
                            Text('${table.tableCode} (${table.maxCapacity} seats)'),
                            if (isBest) ...<Widget>[
                              const SizedBox(width: AppDesign.space2),
                              const StatusBadge.success(
                                label: 'Best fit',
                                showGlow: false,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: selected == null
              ? null
              : () => Navigator.of(context).pop(selected),
          child: const Text('Seat'),
        ),
      ],
    );
  }
}

class _QuickWaitlistDialog extends StatefulWidget {
  final String hotelId;
  final ReservationCubit cubit;

  const _QuickWaitlistDialog({required this.hotelId, required this.cubit});

  @override
  State<_QuickWaitlistDialog> createState() => _QuickWaitlistDialogState();
}

class _QuickWaitlistDialogState extends State<_QuickWaitlistDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _waitCtrl = TextEditingController(text: '15');
  final TextEditingController _notesCtrl = TextEditingController();

  int _pax = 2;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _waitCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final String notes = _notesCtrl.text.trim();
    final WaitlistEntry entry = WaitlistEntry(
      id: '',
      hotelId: widget.hotelId,
      guestName: _nameCtrl.text.trim(),
      guestPhone: _phoneCtrl.text.trim(),
      pax: _pax,
      estimatedWaitMinutes: int.tryParse(_waitCtrl.text.trim()) ?? 15,
      notes: notes.isEmpty ? null : notes,
      joinedAt: DateTime.now(),
    );
    final String? err = await widget.cubit.saveWaitlistEntry(entry);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      CustomSnackbar.showError(context, err);
      return;
    }
    Navigator.of(context).pop();
    CustomSnackbar.showSuccess(context, 'Added to waitlist');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Walk-In'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppTextField(
                  controller: _nameCtrl,
                  labelText: 'Guest Name',
                  hintText: 'Full name',
                  prefixIcon: Icons.person_outline,
                  validator: (String? v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter guest name' : null,
                ),
                const SizedBox(height: AppDesign.space3),
                AppPhoneField(controller: _phoneCtrl),
                const SizedBox(height: AppDesign.space3),
                const Text('Party Size', style: AppDesign.labelLarge),
                const SizedBox(height: AppDesign.space2),
                Wrap(
                  spacing: AppDesign.space2,
                  children: _kQuickPaxOptions.map((int count) {
                    return ChoiceChip(
                      label: Text('$count'),
                      selected: _pax == count,
                      onSelected: (_) => setState(() => _pax = count),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppDesign.space3),
                AppTextField(
                  controller: _waitCtrl,
                  labelText: 'Estimated Wait (minutes)',
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.timer_outlined,
                ),
                const SizedBox(height: AppDesign.space3),
                AppTextField(
                  controller: _notesCtrl,
                  labelText: 'Notes (Optional)',
                  hintText: 'Seating preference...',
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Add'),
        ),
      ],
    );
  }
}
