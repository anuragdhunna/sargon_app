import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:hotel_manager/component/buttons/primary_button.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/feedback/custom_snackbar.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/audit_log.dart';
import 'package:hotel_manager/core/models/payment_models.dart';
import 'package:hotel_manager/core/models/shift_feedback_models.dart';
import 'package:hotel_manager/core/services/audit_service.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/billing/logic/billing_cubit.dart';
import 'package:hotel_manager/features/billing/logic/billing_state.dart';
import 'package:hotel_manager/theme/app_design.dart';

String _tr(AppLanguage lang, String key) {
  final entry = _shiftStrings[key];
  if (entry == null) return key;
  return switch (lang) {
    AppLanguage.en => entry.$1,
    AppLanguage.hi => entry.$2,
    AppLanguage.pa => entry.$3,
  };
}

const Map<String, (String en, String hi, String pa)> _shiftStrings = {
  'title': (
    'Shift Closing & Cash',
    'शिफ्ट क्लोजिंग और नकद',
    'ਸ਼ਿਫ਼ਟ ਕਲੋਜ਼ਿੰਗ ਅਤੇ ਨਕਦ',
  ),
  'signInPrompt': (
    'Please sign in to manage cash shifts.',
    'नकद शिफ्ट प्रबंधित करने के लिए कृपया साइन इन करें।',
    'ਨਕਦ ਸ਼ਿਫ਼ਟ ਪ੍ਰਬੰਧਿਤ ਕਰਨ ਲਈ ਕਿਰਪਾ ਕਰਕੇ ਸਾਈਨ ਇਨ ਕਰੋ।',
  ),
  'step1Title': (
    'Step 1: Start Shift',
    'चरण 1: शिफ्ट शुरू करें',
    'ਕਦਮ 1: ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਕਰੋ',
  ),
  'step1Subtitle': (
    'Enter the opening cash float in the drawer before taking cash orders.',
    'नकद ऑर्डर लेने से पहले गल्ले में शुरुआती नकद राशि दर्ज करें।',
    'ਨਕਦ ਆਰਡਰ ਲੈਣ ਤੋਂ ਪਹਿਲਾਂ ਗੱਲੇ ਵਿੱਚ ਸ਼ੁਰੂਆਤੀ ਨਕਦ ਰਕਮ ਦਰਜ ਕਰੋ।',
  ),
  'openingFloat': (
    'Opening Cash Float',
    'शुरुआती नकद (Float)',
    'ਸ਼ੁਰੂਆਤੀ ਨਕਦ (Float)',
  ),
  'startShift': ('Start Shift', 'शिफ्ट शुरू करें', 'ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਕਰੋ'),
  'shiftStarted': ('Shift started.', 'शिफ्ट शुरू हो गई।', 'ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਹੋ ਗਈ।'),
  'startFailed': (
    'Failed to start shift',
    'शिफ्ट शुरू करने में विफल',
    'ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਕਰਨ ਵਿੱਚ ਅਸਫਲ',
  ),
  'step2Title': (
    'Step 2: Close & Reconcile Shift',
    'चरण 2: शिफ्ट बंद करें और मिलान करें',
    'ਕਦਮ 2: ਸ਼ਿਫ਼ਟ ਬੰਦ ਕਰੋ ਅਤੇ ਮਿਲਾਨ ਕਰੋ',
  ),
  'openSince': ('Shift open since', 'शिफ्ट खुली है:', 'ਸ਼ਿਫ਼ਟ ਖੁੱਲ੍ਹੀ ਹੈ:'),
  'opening': ('Opening', 'शुरुआती', 'ਸ਼ੁਰੂਆਤੀ'),
  'expectedDrawer': (
    'Expected Drawer',
    'अपेक्षित नकद',
    'ਅਪੇਕਸ਼ਿਤ ਨਕਦ',
  ),
  'actual': ('Actual', 'वास्तविक', 'ਅਸਲ'),
  'exact': ('Exact', 'सही मिलान', 'ਬਿਲਕੁਲ ਸਹੀ'),
  'shortage': ('Shortage', 'कमी', 'ਘਾਟ'),
  'overage': ('Overage', 'अतिरिक्त', 'ਵਾਧੂ'),
  'cashSales': ('Cash Sales', 'नकद बिक्री', 'ਨਕਦ ਵਿਕਰੀ'),
  'cashRefunds': ('Cash Refunds', 'नकद रिफंड', 'ਨਕਦ ਰਿਫੰਡ'),
  'cashExpenses': ('Cash Expenses', 'नकद खर्च', 'ਨਕਦ ਖਰਚ'),
  'actualCounted': (
    'Actual Counted Cash',
    'गिना गया वास्तविक नकद',
    'ਗਿਣਿਆ ਗਿਆ ਅਸਲ ਨਕਦ',
  ),
  'varianceReason': (
    'Variance Reason (required)',
    'अंतर का कारण (आवश्यक)',
    'ਫ਼ਰਕ ਦਾ ਕਾਰਨ (ਜ਼ਰੂਰੀ)',
  ),
  'varianceHint': (
    'Explain shortage or overage...',
    'कमी या अतिरिक्त राशि का कारण लिखें...',
    'ਘਾਟ ਜਾਂ ਵਾਧੂ ਰਕਮ ਦਾ ਕਾਰਨ ਲਿਖੋ...',
  ),
  'varianceRequired': (
    'Variance reason is required when drawer does not match.',
    'जब नकद राशि मेल न खाए तो अंतर का कारण लिखना आवश्यक है।',
    'ਜਦੋਂ ਨਕਦ ਰਕਮ ਮੇਲ ਨਾ ਖਾਵੇ ਤਾਂ ਫ਼ਰਕ ਦਾ ਕਾਰਨ ਲਿਖਣਾ ਜ਼ਰੂਰੀ ਹੈ।',
  ),
  'closeShift': ('Close Shift', 'शिफ्ट बंद करें', 'ਸ਼ਿਫ਼ਟ ਬੰਦ ਕਰੋ'),
  'shiftClosed': (
    'Shift closed and saved.',
    'शिफ्ट बंद करके सहेजी गई।',
    'ਸ਼ਿਫ਼ਟ ਬੰਦ ਕਰਕੇ ਸੁਰੱਖਿਅਤ ਕੀਤੀ ਗਈ।',
  ),
  'closeFailed': (
    'Failed to close shift',
    'शिफ्ट बंद करने में विफल',
    'ਸ਼ਿਫ਼ਟ ਬੰਦ ਕਰਨ ਵਿੱਚ ਅਸਫਲ',
  ),
  'recentShifts': ('Recent Shifts', 'हाल की शिफ्ट', 'ਹਾਲ ਦੀਆਂ ਸ਼ਿਫ਼ਟਾਂ'),
  'noClosedShifts': (
    'No closed shifts recorded yet.',
    'अभी तक कोई बंद शिफ्ट दर्ज नहीं हुई है।',
    'ਹਾਲੇ ਤੱਕ ਕੋਈ ਬੰਦ ਸ਼ਿਫ਼ਟ ਦਰਜ ਨਹੀਂ ਹੋਈ ਹੈ।',
  ),
  'loadError': (
    'Could not load shift history',
    'शिफ्ट इतिहास लोड नहीं हो सका',
    'ਸ਼ਿਫ਼ਟ ਇਤਿਹਾਸ ਲੋਡ ਨਹੀਂ ਹੋ ਸਕਿਆ',
  ),
  'expShort': ('Exp', 'अपेक्षित', 'ਅਪੇਕਸ਼ਿਤ'),
  'actShort': ('Act', 'वास्तविक', 'ਅਸਲ'),
};

/// Screen for the 2-step cashier shift lifecycle: Start Shift -> Close & Reconcile.
class ShiftClosingScreen extends StatefulWidget {
  const ShiftClosingScreen({super.key});

  /// Route name registered for navigation.
  static const String routeName = '/shift-closing';

  @override
  State<ShiftClosingScreen> createState() => _ShiftClosingScreenState();
}

class _ShiftClosingScreenState extends State<ShiftClosingScreen> {
  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d{0,2}'),
  );
  static const _currency = '₹';

  final _openingCtrl = TextEditingController();
  final _cashSalesCtrl = TextEditingController();
  final _refundsCtrl = TextEditingController();
  final _expensesCtrl = TextEditingController();
  final _actualCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();

  late final Listenable _amountsListenable;
  String? _streamHotelId;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _shiftsStream;

  bool _didPrefillSales = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountsListenable = Listenable.merge([
      _cashSalesCtrl,
      _refundsCtrl,
      _expensesCtrl,
      _actualCtrl,
    ]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrefillSales) {
      _didPrefillSales = true;
      final prefilled = _computeTodayCashSales(context);
      if (prefilled > 0) {
        _cashSalesCtrl.text = prefilled.toStringAsFixed(2);
      }
    }
  }

  @override
  void dispose() {
    _openingCtrl.dispose();
    _cashSalesCtrl.dispose();
    _refundsCtrl.dispose();
    _expensesCtrl.dispose();
    _actualCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _getShiftsStream(String hotelId) {
    if (_shiftsStream == null || _streamHotelId != hotelId) {
      _streamHotelId = hotelId;
      _shiftsStream = FirebaseFirestore.instance
          .collection('hotels')
          .doc(hotelId)
          .collection('cash_shifts')
          .limit(30)
          .snapshots();
    }
    return _shiftsStream!;
  }

  double _parse(TextEditingController ctrl) =>
      double.tryParse(ctrl.text.trim()) ?? 0.0;

  double _computeTodayCashSales(BuildContext context) {
    try {
      final billingState = context.read<BillingCubit>().state;
      if (billingState is! BillingLoaded) return 0.0;
      final now = DateTime.now();
      double total = 0.0;
      for (final bill in billingState.bills) {
        for (final p in bill.payments) {
          if (p.method == PaymentMethod.cash &&
              p.timestamp.year == now.year &&
              p.timestamp.month == now.month &&
              p.timestamp.day == now.day) {
            total += p.amount;
          }
        }
      }
      return total;
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> _startShift(AuthVerified auth, AppLanguage lang) async {
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final openingCash = _parse(_openingCtrl);
      final shift = CashShift(
        id: const Uuid().v4(),
        hotelId: auth.hotelId,
        openedAt: now,
        openedBy: auth.userId,
        openingCash: openingCash,
        isClosed: false,
        createdBy: auth.userId,
        createdOn: now,
        updatedBy: auth.userId,
        updatedOn: now,
      );

      await FirebaseFirestore.instance
          .collection('hotels')
          .doc(auth.hotelId)
          .collection('cash_shifts')
          .doc(shift.id)
          .set(shift.toJson());

      try {
        await AuditService().log(
          hotelId: auth.hotelId,
          userId: auth.userId,
          userName: auth.userName,
          userRole: auth.role.name,
          entity: 'billing',
          entityId: shift.id,
          action: AuditAction.other,
          description:
              'SHIFT_STARTED: Opening $_currency${openingCash.toStringAsFixed(2)}',
          newData: {'action': 'SHIFT_STARTED', ...shift.toJson()},
        );
      } catch (e) {
        debugPrint('Shift start audit log failed: $e');
      }

      if (!mounted) return;
      final prefilled = _computeTodayCashSales(context);
      _cashSalesCtrl.text = prefilled > 0 ? prefilled.toStringAsFixed(2) : '';
      _refundsCtrl.clear();
      _expensesCtrl.clear();
      _actualCtrl.clear();
      _reasonCtrl.clear();
      CustomSnackbar.showSuccess(context, _tr(lang, 'shiftStarted'));
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar.showError(context, '${_tr(lang, 'startFailed')}: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _closeShift(
    AuthVerified auth,
    CashShift openShift,
    AppLanguage lang,
  ) async {
    final cashSales = _parse(_cashSalesCtrl);
    final cashRefunds = _parse(_refundsCtrl);
    final cashExpenses = _parse(_expensesCtrl);
    final actualCash = _parse(_actualCtrl);
    final expected =
        openShift.openingCash + cashSales - cashRefunds - cashExpenses;
    final variance = actualCash - expected;
    final reason = _reasonCtrl.text.trim();

    if (variance.abs() > 0.01 && reason.isEmpty) {
      CustomSnackbar.showWarning(context, _tr(lang, 'varianceRequired'));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final closed = openShift.copyWith(
        closedAt: now,
        closedBy: auth.userId,
        cashSales: cashSales,
        cashRefunds: cashRefunds,
        cashExpenses: cashExpenses,
        actualCash: actualCash,
        varianceReason: reason.isEmpty ? null : reason,
        isClosed: true,
        updatedBy: auth.userId,
        updatedOn: now,
      );

      await FirebaseFirestore.instance
          .collection('hotels')
          .doc(auth.hotelId)
          .collection('cash_shifts')
          .doc(openShift.id)
          .set(closed.toJson(), SetOptions(merge: true));

      try {
        await AuditService().log(
          hotelId: auth.hotelId,
          userId: auth.userId,
          userName: auth.userName,
          userRole: auth.role.name,
          entity: 'billing',
          entityId: closed.id,
          action: AuditAction.other,
          description:
              'SHIFT_CLOSED: Expected $_currency${closed.expectedCash.toStringAsFixed(2)}, '
              'Actual $_currency${closed.actualCash.toStringAsFixed(2)}, '
              'Variance $_currency${closed.variance.toStringAsFixed(2)}',
          newData: {
            'action': 'SHIFT_CLOSED',
            ...closed.toJson(),
            'expectedCash': closed.expectedCash,
            'variance': closed.variance,
          },
        );
      } catch (e) {
        debugPrint('Shift close audit log failed: $e');
      }

      if (!mounted) return;
      _openingCtrl.clear();
      _reasonCtrl.clear();
      _actualCtrl.clear();
      _refundsCtrl.clear();
      _expensesCtrl.clear();
      CustomSnackbar.showSuccess(context, _tr(lang, 'shiftClosed'));
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar.showError(context, '${_tr(lang, 'closeFailed')}: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(title: Text(_tr(lang, 'title'))),
      body: SafeArea(
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            if (authState is! AuthVerified) {
              return Center(child: Text(_tr(lang, 'signInPrompt')));
            }
            return _buildShiftStream(authState, lang);
          },
        ),
      ),
    );
  }

  Widget _buildShiftStream(AuthVerified auth, AppLanguage lang) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _getShiftsStream(auth.hotelId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('${_tr(lang, 'loadError')}: ${snapshot.error}'),
          );
        }

        final allShifts =
            (snapshot.data?.docs ?? [])
                .map((d) => CashShift.fromJson({...d.data(), 'id': d.id}))
                .where((s) => !s.isDeleted)
                .toList();

        final openShifts = allShifts.where((s) => !s.isClosed).toList()
          ..sort((a, b) => b.openedAt.compareTo(a.openedAt));
        final activeShift = openShifts.isNotEmpty ? openShifts.first : null;

        final closedShifts = allShifts.where((s) => s.isClosed).toList()
          ..sort(
            (a, b) => (b.closedAt ?? b.openedAt).compareTo(
              a.closedAt ?? a.openedAt,
            ),
          );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (activeShift == null)
                _buildStartShiftCard(auth, lang)
              else ...[
                _buildActiveBanner(activeShift, lang),
                const SizedBox(height: AppDesign.space3),
                _buildSummaryCard(activeShift, lang),
                const SizedBox(height: AppDesign.space4),
                _buildCloseShiftCard(auth, activeShift, lang),
              ],
              const SizedBox(height: AppDesign.space6),
              Text(
                _tr(lang, 'recentShifts'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDesign.space2),
              _RecentShiftsList(shifts: closedShifts, lang: lang),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStartShiftCard(AuthVerified auth, AppLanguage lang) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.play_circle_outline, color: AppDesign.primaryStart),
              const SizedBox(width: AppDesign.space2),
              Expanded(
                child: Text(
                  _tr(lang, 'step1Title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space2),
          Text(
            _tr(lang, 'step1Subtitle'),
            style: const TextStyle(fontSize: 13, color: AppDesign.neutral600),
          ),
          const SizedBox(height: AppDesign.space4),
          _numField(_tr(lang, 'openingFloat'), _openingCtrl, hint: '2000'),
          const SizedBox(height: AppDesign.space4),
          PrimaryButton(
            label: _tr(lang, 'startShift'),
            icon: Icons.play_arrow_rounded,
            isLoading: _isSaving,
            onPressed: () => _startShift(auth, lang),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveBanner(CashShift shift, AppLanguage lang) {
    final timeStr = DateFormat('HH:mm').format(shift.openedAt);
    return Container(
      padding: const EdgeInsets.all(AppDesign.space3),
      decoration: BoxDecoration(
        color: AppDesign.primaryStart.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        border: Border.all(color: AppDesign.primaryStart.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tr(lang, 'step2Title'),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppDesign.primaryStart,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_tr(lang, 'openSince')} $timeStr • ${_tr(lang, 'opening')} '
            '$_currency${shift.openingCash.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 13, color: AppDesign.neutral700),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(CashShift shift, AppLanguage lang) {
    return ListenableBuilder(
      listenable: _amountsListenable,
      builder: (context, _) {
        final expected =
            shift.openingCash +
            _parse(_cashSalesCtrl) -
            _parse(_refundsCtrl) -
            _parse(_expensesCtrl);
        final actual = _parse(_actualCtrl);
        return _ShiftSummaryCard(
          expectedCash: expected,
          actualCash: actual,
          variance: actual - expected,
          lang: lang,
        );
      },
    );
  }

  Widget _buildCloseShiftCard(
    AuthVerified auth,
    CashShift shift,
    AppLanguage lang,
  ) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _numField(
                  _tr(lang, 'cashSales'),
                  _cashSalesCtrl,
                  hint: '0',
                ),
              ),
              const SizedBox(width: AppDesign.space3),
              Expanded(
                child: _numField(
                  _tr(lang, 'cashRefunds'),
                  _refundsCtrl,
                  hint: '0',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space3),
          _numField(_tr(lang, 'cashExpenses'), _expensesCtrl, hint: '0'),
          const SizedBox(height: AppDesign.space3),
          _numField(
            _tr(lang, 'actualCounted'),
            _actualCtrl,
            hint: '0',
            icon: Icons.payments_outlined,
          ),
          ListenableBuilder(
            listenable: _amountsListenable,
            builder: (context, _) {
              final expected =
                  shift.openingCash +
                  _parse(_cashSalesCtrl) -
                  _parse(_refundsCtrl) -
                  _parse(_expensesCtrl);
              final hasVariance = (_parse(_actualCtrl) - expected).abs() > 0.01;
              if (!hasVariance) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppDesign.space3),
                child: AppTextField(
                  labelText: _tr(lang, 'varianceReason'),
                  hintText: _tr(lang, 'varianceHint'),
                  controller: _reasonCtrl,
                  maxLines: 2,
                  prefixIcon: Icons.note_alt_outlined,
                ),
              );
            },
          ),
          const SizedBox(height: AppDesign.space4),
          PrimaryButton(
            label: _tr(lang, 'closeShift'),
            icon: Icons.lock_clock_outlined,
            isLoading: _isSaving,
            onPressed: () => _closeShift(auth, shift, lang),
          ),
        ],
      ),
    );
  }

  Widget _numField(
    String label,
    TextEditingController controller, {
    IconData? icon,
    String? hint,
  }) {
    return AppTextField(
      labelText: label,
      hintText: hint,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [_decimalFormatter],
      prefixIcon: icon ?? Icons.currency_rupee,
    );
  }
}

class _ShiftSummaryCard extends StatelessWidget {
  final double expectedCash;
  final double actualCash;
  final double variance;
  final AppLanguage lang;

  const _ShiftSummaryCard({
    required this.expectedCash,
    required this.actualCash,
    required this.variance,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final isExact = variance.abs() <= 0.01;
    final isShortage = variance < -0.01;
    final statusColor = isExact
        ? AppDesign.success
        : isShortage
        ? AppDesign.error
        : AppDesign.warning;
    final statusLabel = isExact
        ? _tr(lang, 'exact')
        : isShortage
        ? '${_tr(lang, 'shortage')}: ₹${variance.abs().toStringAsFixed(2)}'
        : '${_tr(lang, 'overage')}: ₹${variance.toStringAsFixed(2)}';

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: _tr(lang, 'expectedDrawer'),
                  value: '₹${expectedCash.toStringAsFixed(2)}',
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: _tr(lang, 'actual'),
                  value: '₹${actualCash.toStringAsFixed(2)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDesign.space3,
              vertical: AppDesign.space2,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
              border: Border.all(color: statusColor.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isExact
                      ? Icons.check_circle_outline
                      : isShortage
                      ? Icons.trending_down
                      : Icons.trending_up,
                  color: statusColor,
                  size: 18,
                ),
                const SizedBox(width: AppDesign.space2),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppDesign.neutral500, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppDesign.neutral900,
          ),
        ),
      ],
    );
  }
}

class _RecentShiftsList extends StatelessWidget {
  final List<CashShift> shifts;
  final AppLanguage lang;

  const _RecentShiftsList({required this.shifts, required this.lang});

  @override
  Widget build(BuildContext context) {
    if (shifts.isEmpty) {
      return AppCard(
        child: Text(
          _tr(lang, 'noClosedShifts'),
          style: const TextStyle(color: AppDesign.neutral500),
        ),
      );
    }

    final fmt = DateFormat('dd MMM, hh:mm a');
    return Column(
      children: shifts.take(10).map((s) {
        final isExact = s.variance.abs() <= 0.01;
        final color = isExact
            ? AppDesign.success
            : s.variance < 0
            ? AppDesign.error
            : AppDesign.warning;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppDesign.space2),
          child: AppCard(
            padding: const EdgeInsets.all(AppDesign.space3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmt.format(s.closedAt ?? s.openedAt),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '${_tr(lang, 'expShort')} ₹${s.expectedCash.toStringAsFixed(0)} • '
                        '${_tr(lang, 'actShort')} ₹${s.actualCash.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppDesign.neutral500,
                        ),
                      ),
                      if (s.varianceReason != null &&
                          s.varianceReason!.isNotEmpty)
                        Text(
                          s.varianceReason!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppDesign.neutral600,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  isExact
                      ? _tr(lang, 'exact')
                      : '${s.variance < 0 ? '-' : '+'}₹${s.variance.abs().toStringAsFixed(0)}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
