import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:hotel_manager/component/buttons/primary_button.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/feedback/custom_snackbar.dart';
import 'package:hotel_manager/component/inputs/app_phone_field.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/crm_models.dart';
import 'package:hotel_manager/core/models/shift_feedback_models.dart';
import 'package:hotel_manager/core/models/user_model.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/theme/app_design.dart';

String _tr(AppLanguage lang, String key) {
  final entry = _feedbackStrings[key];
  if (entry == null) return key;
  return switch (lang) {
    AppLanguage.en => entry.$1,
    AppLanguage.hi => entry.$2,
    AppLanguage.pa => entry.$3,
  };
}

const Map<String, (String en, String hi, String pa)> _feedbackStrings = {
  'titleStaff': ('Guest Reviews', 'अतिथि समीक्षाएँ', 'ਮਹਿਮਾਨ ਸਮੀਖਿਆਵਾਂ'),
  'titleGuest': ('Submit Feedback', 'फ़ीडबैक दें', 'ਫੀਡਬੈਕ ਦਿਓ'),
  'qrCardTitle': (
    'Guest QR Feedback Link',
    'अतिथि QR फ़ीडबैक लिंक',
    'ਮਹਿਮਾਨ QR ਫੀਡਬੈਕ ਲਿੰਕ',
  ),
  'qrCardHint': (
    'Share this link or QR with guests so only real guests submit ratings.',
    'यह लिंक या QR मेहमानों को दें ताकि केवल असली मेहमान ही रेटिंग दे सकें।',
    'ਇਹ ਲਿੰਕ ਜਾਂ QR ਮਹਿਮਾਨਾਂ ਨਾਲ ਸਾਂਝਾ ਕਰੋ ਤਾਂ ਜੋ ਸਿਰਫ਼ ਅਸਲ ਮਹਿਮਾਨ ਹੀ ਰੇਟਿੰਗ ਦੇ ਸਕਣ।',
  ),
  'copyLink': ('Copy Link', 'लिंक कॉपी करें', 'ਲਿੰਕ ਕਾਪੀ ਕਰੋ'),
  'linkCopied': (
    'Feedback link copied!',
    'फ़ीडबैक लिंक कॉपी हो गया!',
    'ਫੀਡਬੈਕ ਲਿੰਕ ਕਾਪੀ ਹੋ ਗਿਆ!',
  ),
  'invalidLink': (
    'Invalid feedback link. Please scan the QR code at your table or reception.',
    'अमान्य फ़ीडबैक लिंक। कृपया अपनी टेबल या रिसेप्शन पर मौजूद QR कोड स्कैन करें।',
    'ਗਲਤ ਫੀਡਬੈਕ ਲਿੰਕ। ਕਿਰਪਾ ਕਰਕੇ ਆਪਣੀ ਟੇਬਲ ਜਾਂ ਰਿਸੈਪਸ਼ਨ ਦਾ QR ਕੋਡ ਸਕੈਨ ਕਰੋ।',
  ),
  'howWasExp': (
    'How was your experience?',
    'आपका अनुभव कैसा रहा?',
    'ਤੁਹਾਡਾ ਤਜਰਬਾ ਕਿਵੇਂ ਰਿਹਾ?',
  ),
  'category': ('Category', 'श्रेणी', 'ਸ਼੍ਰੇਣੀ'),
  'commentLabel': (
    'Comment (optional)',
    'टिप्पणी (वैकल्पिक)',
    'ਟਿੱਪਣੀ (ਵਿਕਲਪਿਕ)',
  ),
  'commentHint': (
    'Tell us what went well or what we can improve...',
    'बताएं कि क्या अच्छा रहा या हम क्या बेहतर कर सकते हैं...',
    'ਦੱਸੋ ਕਿ ਕੀ ਵਧੀਆ ਰਿਹਾ ਜਾਂ ਅਸੀਂ ਕੀ ਬਿਹਤਰ ਕਰ ਸਕਦੇ ਹਾਂ...',
  ),
  'nameLabel': (
    'Guest Name (optional)',
    'नाम (वैकल्पिक)',
    'ਨਾਮ (ਵਿਕਲਪਿਕ)',
  ),
  'nameHint': ('Your name', 'आपका नाम', 'ਤੁਹਾਡਾ ਨਾਮ'),
  'phoneLabel': (
    'Guest Phone (optional)',
    'फ़ोन नंबर (वैकल्पिक)',
    'ਫ਼ੋਨ ਨੰਬਰ (ਵਿਕਲਪਿਕ)',
  ),
  'phoneHint': (
    '10-digit mobile number',
    '10 अंकों का मोबाइल नंबर',
    '10 ਅੰਕਾਂ ਦਾ ਮੋਬਾਈਲ ਨੰਬਰ',
  ),
  'phoneError': (
    'Phone number must be exactly 10 digits',
    'फ़ोन नंबर ठीक 10 अंकों का होना चाहिए',
    'ਫ਼ੋਨ ਨੰਬਰ ਬਿਲਕੁਲ 10 ਅੰਕਾਂ ਦਾ ਹੋਣਾ ਚਾਹੀਦਾ ਹੈ',
  ),
  'submit': ('Submit Feedback', 'फ़ीडबैक भेजें', 'ਫੀਡਬੈਕ ਭੇਜੋ'),
  'thanks': (
    'Thank you for your feedback!',
    'आपके फ़ीडबैक के लिए धन्यवाद!',
    'ਤੁਹਾਡੇ ਫੀਡਬੈਕ ਲਈ ਧੰਨਵਾਦ!',
  ),
  'submitAnother': (
    'Submit Another Review',
    'एक और समीक्षा दें',
    'ਇੱਕ ਹੋਰ ਸਮੀਖਿਆ ਦਿਓ',
  ),
  'submitFailed': (
    'Failed to submit feedback',
    'फ़ीडबैक भेजने में विफल',
    'ਫੀਡਬੈਕ ਭੇਜਣ ਵਿੱਚ ਅਸਫਲ',
  ),
  'loadFailed': (
    'Failed to load reviews',
    'समीक्षाएँ लोड करने में विफल',
    'ਸਮੀਖਿਆਵਾਂ ਲੋਡ ਕਰਨ ਵਿੱਚ ਅਸਫਲ',
  ),
  'updateFailed': (
    'Failed to update review',
    'समीक्षा अपडेट करने में विफल',
    'ਸਮੀਖਿਆ ਅੱਪਡੇਟ ਕਰਨ ਵਿੱਚ ਅਸਫਲ',
  ),
  'noReviews': (
    'No guest reviews yet.',
    'अभी तक कोई अतिथि समीक्षा नहीं है।',
    'ਹਾਲੇ ਤੱਕ ਕੋਈ ਮਹਿਮਾਨ ਸਮੀਖਿਆ ਨਹੀਂ ਹੈ।',
  ),
  'totalReviews': ('total reviews', 'कुल समीक्षाएँ', 'ਕੁੱਲ ਸਮੀਖਿਆਵਾਂ'),
  'lowRating': ('Low-Rating', 'कम रेटिंग', 'ਘੱਟ ਰੇਟਿੰਗ'),
  'resolved': ('Resolved', 'हल हो गया', 'ਹੱਲ ਹੋ ਗਿਆ'),
  'resolve': ('Resolve', 'हल करें', 'ਹੱਲ ਕਰੋ'),
  'reopen': ('Reopen', 'फिर खोलें', 'ਦੁਬਾਰਾ ਖੋਲ੍ਹੋ'),
  'rate1': ('Very Poor', 'बहुत खराब', 'ਬਹੁਤ ਮਾੜਾ'),
  'rate2': ('Poor', 'खराब', 'ਮਾੜਾ'),
  'rate3': ('Okay', 'ठीक है', 'ਠੀਕ ਹੈ'),
  'rate4': ('Good', 'अच्छा', 'ਵਧੀਆ'),
  'rate5': ('Excellent', 'शानदार', 'ਸ਼ਾਨਦਾਰ'),
  'catFood': ('Food', 'खाना', 'ਖਾਣਾ'),
  'catService': ('Service', 'सेवा', 'ਸੇਵਾ'),
  'catCleanliness': ('Cleanliness', 'सफाई', 'ਸਫ਼ਾਈ'),
  'catAmbience': ('Ambience', 'माहौल', 'ਮਾਹੌਲ'),
  'catEvents': ('Events', 'इवेंट', 'ਇਵੈਂਟ'),
  'catOther': ('Other', 'अन्य', 'ਹੋਰ'),
};

/// Dual-mode feedback screen:
/// - Authenticated staff see read-only Guest Reviews + shareable QR guest link.
/// - Unauthenticated public guests scanning the QR link see the review form.
class FeedbackScreen extends StatelessWidget {
  const FeedbackScreen({super.key});

  /// Route name registered for navigation.
  static const String routeName = '/feedback';

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final isStaff = authState is AuthVerified;
        return Scaffold(
          backgroundColor: AppDesign.neutral50,
          appBar: AppBar(
            title: Text(_tr(lang, isStaff ? 'titleStaff' : 'titleGuest')),
          ),
          body: SafeArea(
            child: isStaff
                ? _GuestReviewsInbox(auth: authState, lang: lang)
                : _PublicGuestFeedbackForm(lang: lang),
          ),
        );
      },
    );
  }
}

class _PublicGuestFeedbackForm extends StatefulWidget {
  final AppLanguage lang;

  const _PublicGuestFeedbackForm({required this.lang});

  @override
  State<_PublicGuestFeedbackForm> createState() =>
      _PublicGuestFeedbackFormState();
}

class _PublicGuestFeedbackFormState extends State<_PublicGuestFeedbackForm> {
  static const _categories = [
    ('Food', 'catFood'),
    ('Service', 'catService'),
    ('Cleanliness', 'catCleanliness'),
    ('Ambience', 'catAmbience'),
    ('Events', 'catEvents'),
    ('Other', 'catOther'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  int _rating = 5;
  String _category = _categories.first.$1;
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Map<String, String> _queryParams(BuildContext context) {
    try {
      final routerParams = GoRouterState.of(context).uri.queryParameters;
      if (routerParams.isNotEmpty) return routerParams;
    } catch (_) {
      // Fallback to Uri.base when rendered outside GoRouter.
    }
    return Uri.base.queryParameters;
  }

  Future<void> _submit(String hotelId, String? billId) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      final now = DateTime.now();
      final feedback = GuestFeedback(
        id: const Uuid().v4(),
        hotelId: hotelId,
        rating: _rating,
        category: _category,
        comment: _commentCtrl.text.trim(),
        guestName: _nameCtrl.text.trim(),
        guestPhone: _phoneCtrl.text.trim(),
        source: 'qr_guest',
        createdBy: 'qr_guest',
        createdOn: now,
        updatedBy: 'qr_guest',
        updatedOn: now,
      );

      final data = feedback.toJson();
      if (billId != null && billId.isNotEmpty) {
        data['billId'] = billId;
      }

      await FirebaseFirestore.instance
          .collection('hotels')
          .doc(hotelId)
          .collection('feedback')
          .doc(feedback.id)
          .set(data);

      final guestPhone = feedback.guestPhone ?? '';
      if (guestPhone.trim().isNotEmpty) {
        await _upsertCustomerByPhone(
          hotelId: hotelId,
          name: feedback.guestName ?? '',
          phone: guestPhone,
        );
      }

      if (!mounted) return;
      _commentCtrl.clear();
      _nameCtrl.clear();
      _phoneCtrl.clear();
      setState(() {
        _rating = 5;
        _category = _categories.first.$1;
        _submitted = true;
      });
      CustomSnackbar.showSuccess(context, _tr(widget.lang, 'thanks'));
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar.showError(
        context,
        '${_tr(widget.lang, 'submitFailed')}: $e',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _upsertCustomerByPhone({
    required String hotelId,
    required String name,
    required String phone,
  }) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (hotelId.isEmpty || normalized.isEmpty) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('hotels')
          .doc(hotelId)
          .collection('customers');
      final snap = await col.get();
      final exists = snap.docs.any((doc) {
        final existing = (doc.data()['phone']?.toString() ?? '').replaceAll(
          RegExp(r'\D'),
          '',
        );
        return existing.isNotEmpty && existing == normalized;
      });
      if (exists) return;

      final ref = col.doc();
      final now = DateTime.now();
      final trimmedName = name.trim();
      final customer = Customer(
        id: ref.id,
        hotelId: hotelId,
        name: trimmedName.isEmpty ? 'Guest' : trimmedName,
        phone: normalized,
        lastVisit: now,
        totalBookings: 1,
        totalSpent: 0.0,
        createdOn: now,
        updatedOn: now,
        isDeleted: false,
      );
      await ref.set(customer.toJson());
    } catch (_) {
      // Best-effort CRM sync: never fail feedback submission.
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final params = _queryParams(context);
    final hotelId = (params['hotelId'] ?? '').trim();
    final billId = params['billId']?.trim();

    if (hotelId.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDesign.space6),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 48,
                  color: AppDesign.neutral400,
                ),
                const SizedBox(height: AppDesign.space3),
                Text(
                  _tr(lang, 'invalidLink'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppDesign.neutral700),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_submitted) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDesign.space6),
          child: AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 56,
                  color: AppDesign.success,
                ),
                const SizedBox(height: AppDesign.space3),
                Text(
                  _tr(lang, 'thanks'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDesign.space4),
                PrimaryButton(
                  label: _tr(lang, 'submitAnother'),
                  onPressed: () => setState(() => _submitted = false),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDesign.space4),
      child: Form(
        key: _formKey,
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _tr(lang, 'howWasExp'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppDesign.space2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  final selected = star <= _rating;
                  return IconButton(
                    onPressed: () => setState(() => _rating = star),
                    iconSize: 36,
                    icon: Icon(
                      selected ? Icons.star_rounded : Icons.star_border_rounded,
                      color: selected
                          ? AppDesign.warning
                          : AppDesign.neutral300,
                    ),
                  );
                }),
              ),
              Text(
                _tr(lang, 'rate$_rating'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _rating <= 2 ? AppDesign.error : AppDesign.neutral600,
                ),
              ),
              const SizedBox(height: AppDesign.space4),
              Text(
                _tr(lang, 'category'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppDesign.space2),
              Wrap(
                spacing: AppDesign.space2,
                runSpacing: AppDesign.space2,
                children: _categories.map((cat) {
                  return ChoiceChip(
                    label: Text(_tr(lang, cat.$2)),
                    selected: _category == cat.$1,
                    onSelected: (_) => setState(() => _category = cat.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDesign.space4),
              AppTextField(
                labelText: _tr(lang, 'commentLabel'),
                hintText: _tr(lang, 'commentHint'),
                controller: _commentCtrl,
                maxLines: 3,
              ),
              const SizedBox(height: AppDesign.space3),
              AppTextField(
                labelText: _tr(lang, 'nameLabel'),
                hintText: _tr(lang, 'nameHint'),
                controller: _nameCtrl,
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: AppDesign.space3),
              AppPhoneField(
                controller: _phoneCtrl,
                label: _tr(lang, 'phoneLabel'),
                hint: _tr(lang, 'phoneHint'),
                validator: (value) {
                  if (value == null || value.isEmpty) return null;
                  if (value.length != 10) return _tr(lang, 'phoneError');
                  return null;
                },
              ),
              const SizedBox(height: AppDesign.space4),
              PrimaryButton(
                label: _tr(lang, 'submit'),
                icon: Icons.send_rounded,
                isLoading: _isSubmitting,
                onPressed: () => _submit(hotelId, billId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuestReviewsInbox extends StatelessWidget {
  final AuthVerified auth;
  final AppLanguage lang;

  const _GuestReviewsInbox({required this.auth, required this.lang});

  bool get _canResolve =>
      auth.role == UserRole.manager ||
      auth.role == UserRole.owner ||
      auth.role == UserRole.superAdmin;

  String get _guestLink =>
      'https://sargon-25f65.web.app/#/feedback?hotelId=${auth.hotelId}';

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _guestLink));
    if (!context.mounted) return;
    CustomSnackbar.showSuccess(context, _tr(lang, 'linkCopied'));
  }

  Future<void> _toggleResolved(
    BuildContext context,
    GuestFeedback item,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('hotels')
          .doc(auth.hotelId)
          .collection('feedback')
          .doc(item.id)
          .update({
            'isResolved': !item.isResolved,
            'updatedBy': auth.userId,
            'updatedOn': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      if (!context.mounted) return;
      CustomSnackbar.showError(
        context,
        '${_tr(lang, 'updateFailed')}: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('hotels')
        .doc(auth.hotelId)
        .collection('feedback')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text('${_tr(lang, 'loadFailed')}: ${snapshot.error}'),
          );
        }

        final reviews =
            (snapshot.data?.docs ?? [])
                .map((d) => GuestFeedback.fromJson({...d.data(), 'id': d.id}))
                .where((r) => !r.isDeleted)
                .toList()
              ..sort(
                (a, b) => (b.createdOn ?? DateTime(1970)).compareTo(
                  a.createdOn ?? DateTime(1970),
                ),
              );

        final avg = reviews.isEmpty
            ? 0.0
            : reviews.fold<int>(0, (total, r) => total + r.rating) /
                  reviews.length;
        final lowCount = reviews.where((r) => r.isLowRating).length;
        final fmt = DateFormat('dd MMM, hh:mm a');

        return ListView(
          padding: const EdgeInsets.all(AppDesign.space4),
          children: [
            _QrLinkCard(
              link: _guestLink,
              lang: lang,
              onCopy: () => _copyLink(context),
            ),
            const SizedBox(height: AppDesign.space3),
            if (reviews.isEmpty)
              AppCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppDesign.space4),
                  child: Text(
                    _tr(lang, 'noReviews'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppDesign.neutral500),
                  ),
                ),
              )
            else ...[
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: AppDesign.warning,
                                size: 28,
                              ),
                              const SizedBox(width: AppDesign.space1),
                              Text(
                                avg.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${reviews.length} ${_tr(lang, 'totalReviews')}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppDesign.neutral500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDesign.space3,
                        vertical: AppDesign.space2,
                      ),
                      decoration: BoxDecoration(
                        color: (lowCount > 0
                                ? AppDesign.error
                                : AppDesign.success)
                            .withValues(alpha: 0.12),
                        borderRadius:
                            BorderRadius.circular(AppDesign.radiusFull),
                      ),
                      child: Text(
                        '$lowCount ${_tr(lang, 'lowRating')}',
                        style: TextStyle(
                          color: lowCount > 0
                              ? AppDesign.error
                              : AppDesign.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDesign.space3),
              ...reviews.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: AppDesign.space2),
                  child: _ReviewCard(
                    review: r,
                    formattedTime: r.createdOn != null
                        ? fmt.format(r.createdOn!)
                        : '',
                    canResolve: _canResolve,
                    lang: lang,
                    onToggleResolved: () => _toggleResolved(context, r),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _QrLinkCard extends StatelessWidget {
  final String link;
  final AppLanguage lang;
  final VoidCallback onCopy;

  const _QrLinkCard({
    required this.link,
    required this.lang,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final qrUrl =
        'https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${Uri.encodeComponent(link)}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2_rounded, color: AppDesign.primaryStart),
              const SizedBox(width: AppDesign.space2),
              Expanded(
                child: Text(
                  _tr(lang, 'qrCardTitle'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space1),
          Text(
            _tr(lang, 'qrCardHint'),
            style: const TextStyle(fontSize: 12, color: AppDesign.neutral600),
          ),
          const SizedBox(height: AppDesign.space3),
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppDesign.space3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                border: Border.all(color: AppDesign.neutral200),
              ),
              child: Image.network(
                qrUrl,
                width: 200,
                height: 200,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const SizedBox(
                    width: 200,
                    height: 200,
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  width: 200,
                  height: 200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        size: 64,
                        color: AppDesign.neutral400,
                      ),
                      SizedBox(height: AppDesign.space2),
                      Text(
                        'QR unavailable offline',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppDesign.neutral500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDesign.space3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDesign.space3,
              vertical: AppDesign.space2,
            ),
            decoration: BoxDecoration(
              color: AppDesign.neutral100,
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            ),
            child: SelectableText(
              link,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppDesign.neutral800,
              ),
            ),
          ),
          const SizedBox(height: AppDesign.space2),
          Center(
            child: OutlinedButton.icon(
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(_tr(lang, 'copyLink')),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final GuestFeedback review;
  final String formattedTime;
  final bool canResolve;
  final AppLanguage lang;
  final VoidCallback onToggleResolved;

  const _ReviewCard({
    required this.review,
    required this.formattedTime,
    required this.canResolve,
    required this.lang,
    required this.onToggleResolved,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < review.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 18,
                    color: i < review.rating
                        ? (review.isLowRating
                              ? AppDesign.error
                              : AppDesign.warning)
                        : AppDesign.neutral300,
                  ),
                ),
              ),
              const SizedBox(width: AppDesign.space2),
              Chip(
                label: Text(
                  review.category,
                  style: const TextStyle(fontSize: 11),
                ),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              const Spacer(),
              if (review.isResolved)
                Text(
                  _tr(lang, 'resolved'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppDesign.success,
                  ),
                ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: AppDesign.space2),
            Text(review.comment!),
          ],
          const SizedBox(height: AppDesign.space2),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    if (review.guestName != null &&
                        review.guestName!.isNotEmpty)
                      review.guestName!,
                    if (review.guestPhone != null &&
                        review.guestPhone!.isNotEmpty)
                      review.guestPhone!,
                    if (formattedTime.isNotEmpty) formattedTime,
                  ].join(' • '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppDesign.neutral500,
                  ),
                ),
              ),
              if (canResolve)
                TextButton(
                  onPressed: onToggleResolved,
                  child: Text(
                    _tr(lang, review.isResolved ? 'reopen' : 'resolve'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
