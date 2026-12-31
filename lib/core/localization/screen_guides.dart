import 'package:hotel_manager/core/localization/app_language_cubit.dart';

/// Localized onboarding copy for a single screen or module.
class ScreenGuideContent {
  /// Creates a [ScreenGuideContent] block.
  const ScreenGuideContent({
    required this.title,
    required this.why,
    required this.howTo,
  });

  /// Short screen title.
  final String title;

  /// One-line explanation of why this screen matters for hotel operations.
  final String why;

  /// Three concise, practical steps to use this screen.
  final List<String> howTo;

  /// Full narration script read aloud by the voice guide.
  String get speechScript => '$title. $why ${howTo.join(' ')}';
}

/// Multi-language guide bundle containing English, Hindi, and Punjabi copy.
class ScreenGuideBundle {
  /// Creates a [ScreenGuideBundle] for all supported languages.
  const ScreenGuideBundle({
    required this.en,
    required this.hi,
    required this.pa,
  });

  /// English guide copy.
  final ScreenGuideContent en;

  /// Hindi guide copy.
  final ScreenGuideContent hi;

  /// Punjabi guide copy.
  final ScreenGuideContent pa;

  /// Returns the localized content for [language].
  ScreenGuideContent forLanguage(AppLanguage language) => switch (language) {
        AppLanguage.en => en,
        AppLanguage.hi => hi,
        AppLanguage.pa => pa,
      };
}

/// Resolves the best matching [ScreenGuideBundle] for a GoRouter [route].
///
/// Precedence: exact match → longest prefix match (deep routes) →
/// nested segment match (e.g. `/po/`, `receive`, `grn-history`) →
/// parent prefix match → default.
ScreenGuideBundle getScreenGuide(String route) {
  final raw = route.split('?').first.split('#').first.trim().toLowerCase();
  final cleanRoute = raw.length > 1 && raw.endsWith('/')
      ? raw.substring(0, raw.length - 1)
      : raw;

  // 1. Exact match
  final exact = _screenGuides[cleanRoute];
  if (exact != null) return exact;

  // 2. Find longest prefix match
  String? bestKey;
  for (final key in _screenGuides.keys) {
    if (cleanRoute.startsWith('$key/')) {
      if (bestKey == null || key.length > bestKey.length) {
        bestKey = key;
      }
    }
  }

  // 3. Dedicated Receive Goods check takes precedence over GRN/Inventory prefixes.
  final segments = cleanRoute.split('/').where((s) => s.isNotEmpty).toList();
  if (segments.any(
    (s) =>
        s == 'receive' ||
        s == 'receiving' ||
        s == 'receive-goods' ||
        s == 'goods-receiving',
  )) {
    return _receiveGoodsGuide;
  }

  // 4. Nested segment match takes precedence over single-segment parent prefixes
  //    (e.g. `/inventory/po/123` beats `/inventory`).
  final bestDepth = bestKey == null
      ? 0
      : bestKey.split('/').where((s) => s.isNotEmpty).length;
  if (bestDepth <= 1) {
    for (final entry in _segmentGuides.entries) {
      final token = entry.key;
      if (token.startsWith('/') && token.endsWith('/')) {
        if (cleanRoute.contains(token)) return entry.value;
      } else if (segments.contains(token)) {
        return entry.value;
      }
    }
  }

  if (bestKey != null) return _screenGuides[bestKey]!;
  return _defaultGuide;
}

const ScreenGuideBundle _defaultGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'Screen Guide',
    why: 'This module helps staff manage daily hotel operations smoothly.',
    howTo: [
      'Review the items or records shown on this screen.',
      'Tap any card or button to view details or take action.',
      'Use the language chips here anytime to switch the app language.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'स्क्रीन गाइड',
    why: 'यह स्क्रीन होटल के रोज़ाना के काम को आसानी से चलाने में मदद करती है।',
    howTo: [
      'स्क्रीन पर दिख रही जानकारी को देखें।',
      'किसी भी कार्ड या बटन पर टैप करके विवरण देखें या काम पूरा करें।',
      'भाषा बदलने के लिए नीचे दिए गए विकल्प चुनें।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'ਸਕਰੀਨ ਗਾਈਡ',
    why: 'ਇਹ ਸਕਰੀਨ ਹੋਟਲ ਦੇ ਰੋਜ਼ਾਨਾ ਕੰਮ ਨੂੰ ਆਸਾਨੀ ਨਾਲ ਚਲਾਉਣ ਵਿੱਚ ਮਦਦ ਕਰਦੀ ਹੈ।',
    howTo: [
      'ਸਕਰੀਨ ਉੱਤੇ ਦਿਖ ਰਹੀ ਜਾਣਕਾਰੀ ਨੂੰ ਵੇਖੋ।',
      'ਕਿਸੇ ਵੀ ਕਾਰਡ ਜਾਂ ਬਟਨ ਉੱਤੇ ਟੈਪ ਕਰਕੇ ਵੇਰਵਾ ਵੇਖੋ ਜਾਂ ਕੰਮ ਕਰੋ।',
      'ਭਾਸ਼ਾ ਬਦਲਣ ਲਈ ਉੱਪਰ ਦਿੱਤੇ ਬਟਨ ਵਰਤੋ।',
    ],
  ),
);

const Map<String, ScreenGuideBundle> _screenGuides = {
  '/dashboard': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Dashboard',
      why: 'Shows live sales, occupancy, and pending work so owners can act fast.',
      howTo: [
        'Check today’s revenue, active orders, and room status cards.',
        'Watch alerts for delayed kitchen tickets or low stock.',
        'Tap any shortcut to jump directly to that department.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'डैशबोर्ड',
      why: 'यहाँ आज की कमाई, कमरे और पेंडिंग काम एक साथ दिखते हैं ताकि मालिक तुरंत फ़ैसला ले सकें।',
      howTo: [
        'आज की सेल, चालू ऑर्डर और कमरों की स्थिति देखें।',
        'किचन की देरी या कम स्टॉक वाले अलर्ट पर ध्यान दें।',
        'किसी भी कार्ड पर टैप करके सीधे उस हिस्से में जाएँ।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਡੈਸ਼ਬੋਰਡ',
      why: 'ਇੱਥੇ ਅੱਜ ਦੀ ਕਮਾਈ, ਕਮਰੇ ਅਤੇ ਬਾਕੀ ਕੰਮ ਇੱਕੋ ਥਾਂ ਦਿਖਦੇ ਹਨ ਤਾਂ ਜੋ ਮਾਲਕ ਤੁਰੰਤ ਫ਼ੈਸਲਾ ਲੈ ਸਕਣ।',
      howTo: [
        'ਅੱਜ ਦੀ ਸੇਲ, ਚੱਲ ਰਹੇ ਆਰਡਰ ਅਤੇ ਕਮਰਿਆਂ ਦੀ ਸਥਿਤੀ ਵੇਖੋ।',
        'ਰਸੋਈ ਦੀ ਦੇਰੀ ਜਾਂ ਘੱਟ ਸਟਾਕ ਵਾਲੇ ਅਲਰਟ ਵੇਖੋ।',
        'ਕਿਸੇ ਵੀ ਕਾਰਡ ਉੱਤੇ ਟੈਪ ਕਰਕੇ ਸਿੱਧਾ ਉਸ ਵਿਭਾਗ ਵਿੱਚ ਜਾਓ।',
      ],
    ),
  ),
  '/super-admin-dashboard': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Super Admin Dashboard',
      why: 'Monitor all hotels, owners, and enabled features from one control center.',
      howTo: [
        'Review total active properties and system health.',
        'Open Owners to onboard hotels or toggle feature access.',
        'Audit critical changes across tenants regularly.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'सुपर एडमिन डैशबोर्ड',
      why: 'यहाँ से सभी होटलों, मालिकों और चालू सुविधाओं पर एक साथ नज़र रखी जाती है।',
      howTo: [
        'कुल सक्रिय होटलों और सिस्टम की स्थिति देखें।',
        'नए होटल जोड़ने या फीचर चालू/बंद करने के लिए मालिक सेक्शन खोलें।',
        'जरूरी बदलावों की नियमित जाँच करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸੁਪਰ ਐਡਮਿਨ ਡੈਸ਼ਬੋਰਡ',
      why: 'ਇੱਥੋਂ ਸਾਰੇ ਹੋਟਲਾਂ, ਮਾਲਕਾਂ ਅਤੇ ਚਾਲੂ ਸਹੂਲਤਾਂ ਉੱਤੇ ਇੱਕੋ ਥਾਂ ਨਜ਼ਰ ਰੱਖੀ ਜਾਂਦੀ ਹੈ।',
      howTo: [
        'ਕੁੱਲ ਸਰਗਰਮ ਹੋਟਲਾਂ ਅਤੇ ਸਿਸਟਮ ਦੀ ਹਾਲਤ ਵੇਖੋ।',
        'ਨਵੇਂ ਹੋਟਲ ਜੋੜਨ ਜਾਂ ਫੀਚਰ ਬਦਲਣ ਲਈ ਮਾਲਕ ਸੈਕਸ਼ਨ ਖੋਲ੍ਹੋ।',
        'ਜ਼ਰੂਰੀ ਬਦਲਾਵਾਂ ਦੀ ਨਿਯਮਤ ਜਾਂਚ ਕਰੋ।',
      ],
    ),
  ),
  '/tables': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Tables & Floor View',
      why: 'Helps waiters seat guests quickly and track free, occupied, or cleaning tables.',
      howTo: [
        'Check table colors to see Available, Occupied, Billed, or Cleaning.',
        'Tap a table to seat guests or open a new dine-in order.',
        'After payment, mark cleaning done so the table is ready again.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'टेबल और फ्लोर व्यू',
      why: 'वेटर को जल्दी पता चलता है कि कौन-सी टेबल खाली है, भरी है या साफ हो रही है।',
      howTo: [
        'रंग देखकर खाली, व्यस्त, बिल बनी या सफाई वाली टेबल पहचानें।',
        'मेहमान बैठाने या ऑर्डर लेने के लिए टेबल पर टैप करें।',
        'सफाई पूरी होने पर टेबल को फिर से उपलब्ध करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਟੇਬਲ ਅਤੇ ਫਲੋਰ ਵਿਊ',
      why: 'ਵੇਟਰ ਨੂੰ ਤੁਰੰਤ ਪਤਾ ਲੱਗਦਾ ਹੈ ਕਿ ਕਿਹੜੀ ਟੇਬਲ ਖਾਲੀ ਹੈ, ਭਰੀ ਹੈ ਜਾਂ ਸਾਫ਼ ਹੋ ਰਹੀ ਹੈ।',
      howTo: [
        'ਰੰਗ ਵੇਖ ਕੇ ਖਾਲੀ, ਭਰੀ, ਬਿਲ ਬਣੀ ਜਾਂ ਸਫ਼ਾਈ ਵਾਲੀ ਟੇਬਲ ਪਛਾਣੋ।',
        'ਮਹਿਮਾਨ ਬਿਠਾਉਣ ਜਾਂ ਆਰਡਰ ਲੈਣ ਲਈ ਟੇਬਲ ਉੱਤੇ ਟੈਪ ਕਰੋ।',
        'ਸਫ਼ਾਈ ਪੂਰੀ ਹੋਣ ਉੱਤੇ ਟੇਬਲ ਨੂੰ ਦੁਬਾਰਾ ਖਾਲੀ ਕਰੋ।',
      ],
    ),
  ),
  '/order-taking': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Take Order',
      why: 'Sends accurate food orders straight to the kitchen without paper slips.',
      howTo: [
        'Select the table or room, then search or tap menu categories.',
        'Add items, quantities, and special notes like less spicy.',
        'Review the cart and tap Submit to send straight to the kitchen.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'ऑर्डर लेना',
      why: 'बिना पर्ची के सही ऑर्डर सीधे किचन स्क्रीन पर पहुँचता है और गलती नहीं होती।',
      howTo: [
        'पहले टेबल या कमरा चुनें, फिर मेन्यू से डिश खोजें।',
        'आइटम की संख्या और खास निर्देश जैसे कम तीखा लिखें।',
        'कार्ट जाँचकर सबमिट करें ताकि ऑर्डर तुरंत किचन को जाए।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਆਰਡਰ ਲੈਣਾ',
      why: 'ਬਿਨਾਂ ਪਰਚੀ ਦੇ ਸਹੀ ਆਰਡਰ ਸਿੱਧਾ ਰਸੋਈ ਸਕਰੀਨ ਉੱਤੇ ਜਾਂਦਾ ਹੈ ਅਤੇ ਗਲਤੀ ਨਹੀਂ ਹੁੰਦੀ।',
      howTo: [
        'ਪਹਿਲਾਂ ਟੇਬਲ ਜਾਂ ਕਮਰਾ ਚੁਣੋ, ਫਿਰ ਮੇਨੂ ਤੋਂ ਡਿਸ਼ ਲੱਭੋ।',
        'ਆਈਟਮ ਦੀ ਗਿਣਤੀ ਅਤੇ ਖ਼ਾਸ ਨਿਰਦੇਸ਼ ਜਿਵੇਂ ਘੱਟ ਤਿੱਖਾ ਲਿਖੋ।',
        'ਕਾਰਟ ਚੈੱਕ ਕਰਕੇ ਸਬਮਿਟ ਕਰੋ ਤਾਂ ਜੋ ਆਰਡਰ ਤੁਰੰਤ ਰਸੋਈ ਜਾਵੇ।',
      ],
    ),
  ),
  '/order-history': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Order History',
      why: 'Tracks every live and past order so waiters know when food is ready and billed.',
      howTo: [
        'Check Ready badges so hot food is served right away.',
        'Tap an order to apply offers or add more items.',
        'Generate the bill and record payment when guests are done.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'ऑर्डर सूची',
      why: 'सभी चालू और पुराने ऑर्डर यहाँ दिखते हैं ताकि तैयार खाना तुरंत परोसा जाए और बिल बने।',
      howTo: [
        'रेडी बैज देखकर तैयार खाना तुरंत टेबल पर पहुँचाएँ।',
        'ऑर्डर पर टैप करके ऑफ़र लगाएँ या विवरण देखें।',
        'खाना पूरा होने पर बिल बनाएँ और पेमेंट दर्ज करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਆਰਡਰ ਸੂਚੀ',
      why: 'ਸਾਰੇ ਚੱਲ ਰਹੇ ਅਤੇ ਪੁਰਾਣੇ ਆਰਡਰ ਇੱਥੇ ਦਿਖਦੇ ਹਨ ਤਾਂ ਜੋ ਤਿਆਰ ਖਾਣਾ ਤੁਰੰਤ ਦਿੱਤਾ ਜਾਵੇ।',
      howTo: [
        'ਰੈਡੀ ਬੈਜ ਵੇਖ ਕੇ ਤਿਆਰ ਖਾਣਾ ਤੁਰੰਤ ਟੇਬਲ ਉੱਤੇ ਪਹੁੰਚਾਓ।',
        'ਆਰਡਰ ਉੱਤੇ ਟੈਪ ਕਰਕੇ ਆਫ਼ਰ ਲਗਾਓ ਜਾਂ ਵੇਰਵਾ ਵੇਖੋ।',
        'ਖਾਣਾ ਪੂਰਾ ਹੋਣ ਉੱਤੇ ਬਿਲ ਬਣਾਓ ਅਤੇ ਭੁਗਤਾਨ ਦਰਜ ਕਰੋ।',
      ],
    ),
  ),
  '/kitchen': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Kitchen Display (KDS)',
      why: 'Keeps chefs organized by showing incoming orders, timers, and course priority.',
      howTo: [
        'Read new tickets in order and tap Start/Fire to begin cooking.',
        'Watch the timer bar to avoid delayed dishes.',
        'Mark items Ready so waiters get an instant alert to serve.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'किचन स्क्रीन (KDS)',
      why: 'शेफ को नए ऑर्डर, समय और प्राथमिकता साफ दिखती है ताकि खाना समय पर तैयार हो।',
      howTo: [
        'नए टिकट देखकर काम शुरू करने के लिए फायर या स्टार्ट दबाएँ।',
        'टाइमर देखकर देरी से बचें।',
        'डिश बनते ही रेडी दबाएँ ताकि वेटर को तुरंत सूचना मिल जाए।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਰਸੋਈ ਸਕਰੀਨ (KDS)',
      why: 'ਸ਼ੈੱਫ ਨੂੰ ਨਵੇਂ ਆਰਡਰ, ਸਮਾਂ ਅਤੇ ਤਰਜੀਹ ਸਾਫ਼ ਦਿਖਦੀ ਹੈ ਤਾਂ ਜੋ ਖਾਣਾ ਸਮੇਂ ਸਿਰ ਬਣੇ।',
      howTo: [
        'ਨਵੇਂ ਟਿਕਟ ਵੇਖ ਕੇ ਕੰਮ ਸ਼ੁਰੂ ਕਰਨ ਲਈ ਫਾਇਰ ਜਾਂ ਸਟਾਰਟ ਦਬਾਓ।',
        'ਟਾਈਮਰ ਵੇਖ ਕੇ ਦੇਰੀ ਤੋਂ ਬਚੋ।',
        'ਡਿਸ਼ ਬਣਦੇ ਹੀ ਰੈਡੀ ਦਬਾਓ ਤਾਂ ਜੋ ਵੇਟਰ ਨੂੰ ਤੁਰੰਤ ਪਤਾ ਲੱਗੇ।',
      ],
    ),
  ),
  '/billing': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Billing & Payments',
      why: 'Calculates accurate taxes, discounts, and loyalty points before settling a bill.',
      howTo: [
        'Select the pending order or table to review line items.',
        'Link a customer phone number for loyalty points or apply offers.',
        'Choose payment mode (Cash, UPI, Card, or Room) and confirm.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'बिलिंग और पेमेंट',
      why: 'सही टैक्स, डिस्काउंट और लॉयल्टी पॉइंट जोड़कर बिना गलती के पक्का बिल बनाता है।',
      howTo: [
        'पेंडिंग ऑर्डर या टेबल चुनकर आइटम जाँचें।',
        'लॉयल्टी पॉइंट के लिए ग्राहक का नंबर जोड़ें या ऑफ़र लगाएँ।',
        'पेमेंट का तरीका (कैश, यूपीआई, कार्ड या रूम) चुनकर बिल पक्का करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਬਿਲਿੰਗ ਅਤੇ ਭੁਗਤਾਨ',
      why: 'ਸਹੀ ਟੈਕਸ, ਛੋਟ ਅਤੇ ਲਾਇਲਟੀ ਪੁਆਇੰਟ ਜੋੜ ਕੇ ਬਿਨਾਂ ਗਲਤੀ ਪੱਕਾ ਬਿਲ ਬਣਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਬਕਾਇਆ ਆਰਡਰ ਜਾਂ ਟੇਬਲ ਚੁਣ ਕੇ ਆਈਟਮ ਚੈੱਕ ਕਰੋ।',
        'ਲਾਇਲਟੀ ਪੁਆਇੰਟ ਲਈ ਗਾਹਕ ਦਾ ਨੰਬਰ ਜੋੜੋ ਜਾਂ ਆਫ਼ਰ ਲਗਾਓ।',
        'ਭੁਗਤਾਨ ਦਾ ਤਰੀਕਾ (ਕੈਸ਼, ਯੂਪੀਆਈ, ਕਾਰਡ ਜਾਂ ਕਮਰਾ) ਚੁਣ ਕੇ ਪੱਕਾ ਕਰੋ।',
      ],
    ),
  ),
  '/rooms': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Rooms & Bookings',
      why: 'Tracks room occupancy, guest check-ins, and room-service billing in real time.',
      howTo: [
        'Check which rooms are free, occupied, or need housekeeping.',
        'Tap a room to check in a guest or view their active booking.',
        'Use Order directly from an occupied room to charge room service.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'कमरे और बुकिंग',
      why: 'कौन-सा कमरा खाली है, मेहमान चेक-इन हैं या रूम सर्विस का बिल है, सब यहाँ दिखता है।',
      howTo: [
        'खाली, बुक और सफाई वाले कमरों की स्थिति देखें।',
        'नए चेक-इन या मेहमान की जानकारी के लिए कमरे पर टैप करें।',
        'रूम सर्विस ऑर्डर को सीधे मेहमान के कमरे के खाते में जोड़ें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਕਮਰੇ ਅਤੇ ਬੁਕਿੰਗ',
      why: 'ਕਿਹੜਾ ਕਮਰਾ ਖਾਲੀ ਹੈ, ਮਹਿਮਾਨ ਚੈੱਕ-ਇਨ ਹਨ ਜਾਂ ਰੂਮ ਸਰਵਿਸ ਦਾ ਬਿਲ ਹੈ, ਸਭ ਇੱਥੇ ਦਿਖਦਾ ਹੈ।',
      howTo: [
        'ਖਾਲੀ, ਬੁੱਕ ਅਤੇ ਸਫ਼ਾਈ ਵਾਲੇ ਕਮਰਿਆਂ ਦੀ ਹਾਲਤ ਵੇਖੋ।',
        'ਨਵੇਂ ਚੈੱਕ-ਇਨ ਜਾਂ ਮਹਿਮਾਨ ਦੀ ਜਾਣਕਾਰੀ ਲਈ ਕਮਰੇ ਉੱਤੇ ਟੈਪ ਕਰੋ।',
        'ਰੂਮ ਸਰਵਿਸ ਆਰਡਰ ਨੂੰ ਸਿੱਧਾ ਮਹਿਮਾਨ ਦੇ ਕਮਰੇ ਦੇ ਖਾਤੇ ਵਿੱਚ ਜੋੜੋ।',
      ],
    ),
  ),
  '/booking-history': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Booking History',
      why: 'Gives front desk quick access to past stays, invoices, and guest records.',
      howTo: [
        'Search by guest name, phone number, or room number.',
        'Open a booking to review stay dates and charges.',
        'Use past records to resolve guest billing questions fast.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'बुकिंग इतिहास',
      why: 'पुराने मेहमानों की बुकिंग, बिल और रुकने की जानकारी तुरंत मिल जाती है।',
      howTo: [
        'मेहमान का नाम, फोन या कमरा नंबर डालकर खोजें।',
        'पूरी तारीख और खर्च देखने के लिए बुकिंग खोलें।',
        'बिल से जुड़े सवालों का तुरंत सही जवाब दें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਬੁਕਿੰਗ ਇਤਿਹਾਸ',
      why: 'ਪੁਰਾਣੇ ਮਹਿਮਾਨਾਂ ਦੀ ਬੁਕਿੰਗ, ਬਿਲ ਅਤੇ ਠਹਿਰਨ ਦੀ ਜਾਣਕਾਰੀ ਤੁਰੰਤ ਮਿਲ ਜਾਂਦੀ ਹੈ।',
      howTo: [
        'ਮਹਿਮਾਨ ਦਾ ਨਾਮ, ਫੋਨ ਜਾਂ ਕਮਰਾ ਨੰਬਰ ਪਾ ਕੇ ਲੱਭੋ।',
        'ਪੂਰੀ ਤਰੀਕ ਅਤੇ ਖਰਚ ਵੇਖਣ ਲਈ ਬੁਕਿੰਗ ਖੋਲ੍ਹੋ।',
        'ਬਿਲ ਨਾਲ ਜੁੜੇ ਸਵਾਲਾਂ ਦਾ ਤੁਰੰਤ ਸਹੀ ਜਵਾਬ ਦਿਓ।',
      ],
    ),
  ),
  '/events': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Events & Banquets',
      why: 'Prevents double-booked halls and tracks event quotes, staff, and vendor costs.',
      howTo: [
        'Pick event dates and halls; conflicts are flagged automatically.',
        'Check live cost estimates based on hall rent and guest count.',
        'Track staff duties, vendor orders, and event notes inside each booking.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इवेंट और बैंक्वेट',
      why: 'हॉल की डबल बुकिंग रोकता है और शादी-पार्टी के खर्च, स्टाफ और वेंडर का हिसाब रखता है।',
      howTo: [
        'इवेंट की तारीख और हॉल चुनें ताकि टकराव तुरंत पता चले।',
        'मेहमानों की संख्या के हिसाब से अनुमानित बिल देखें।',
        'स्टाफ ड्यूटी, वेंडर ऑर्डर और नोट्स एक ही जगह संभालें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਇਵੈਂਟ ਅਤੇ ਬੈਂਕਵੇਟ',
      why: 'ਹਾਲ ਦੀ ਡਬਲ ਬੁਕਿੰਗ ਰੋਕਦਾ ਹੈ ਅਤੇ ਪਾਰਟੀ ਦੇ ਖਰਚ, ਸਟਾਫ਼ ਅਤੇ ਵੈਂਡਰ ਦਾ ਹਿਸਾਬ ਰੱਖਦਾ ਹੈ।',
      howTo: [
        'ਇਵੈਂਟ ਦੀ ਤਰੀਕ ਅਤੇ ਹਾਲ ਚੁਣੋ ਤਾਂ ਜੋ ਟਕਰਾਅ ਤੁਰੰਤ ਪਤਾ ਲੱਗੇ।',
        'ਮਹਿਮਾਨਾਂ ਦੀ ਗਿਣਤੀ ਮੁਤਾਬਕ ਅੰਦਾਜ਼ਨ ਬਿਲ ਵੇਖੋ।',
        'ਸਟਾਫ਼ ਡਿਊਟੀ, ਵੈਂਡਰ ਆਰਡਰ ਅਤੇ ਨੋਟਸ ਇੱਕੋ ਥਾਂ ਸੰਭਾਲੋ।',
      ],
    ),
  ),
  '/settings/halls': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Hall Settings',
      why: 'Defines banquet hall capacity and base pricing for accurate event quotes.',
      howTo: [
        'Add each hall with its seating capacity and base rate.',
        'Update rates seasonally when needed.',
        'Save changes so new event bookings use the latest values.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'हॉल सेटिंग्स',
      why: 'हर बैंक्वेट हॉल की क्षमता और किराया तय करता है ताकि सही कोटेशन बने।',
      howTo: [
        'हर हॉल का नाम, मेहमान क्षमता और बेस किराया जोड़ें।',
        'सीज़न के हिसाब से दाम बदलें।',
        'सेव करें ताकि नई बुकिंग में नया किराया लगे।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਹਾਲ ਸੈਟਿੰਗਜ਼',
      why: 'ਹਰ ਬੈਂਕਵੇਟ ਹਾਲ ਦੀ ਸਮਰੱਥਾ ਅਤੇ ਕਿਰਾਇਆ ਤੈਅ ਕਰਦਾ ਹੈ ਤਾਂ ਜੋ ਸਹੀ ਕੋਟੇਸ਼ਨ ਬਣੇ।',
      howTo: [
        'ਹਰ ਹਾਲ ਦਾ ਨਾਮ, ਮਹਿਮਾਨ ਸਮਰੱਥਾ ਅਤੇ ਕਿਰਾਇਆ ਜੋੜੋ।',
        'ਸੀਜ਼ਨ ਮੁਤਾਬਕ ਰੇਟ ਬਦਲੋ।',
        'ਸੇਵ ਕਰੋ ਤਾਂ ਜੋ ਨਵੀਂ ਬੁਕਿੰਗ ਵਿੱਚ ਨਵਾਂ ਰੇਟ ਲੱਗੇ।',
      ],
    ),
  ),
  '/settings/menu': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Menu Settings',
      why: 'Keeps dish prices, categories, and availability synced across waiters and KDS.',
      howTo: [
        'Add or edit menu items with category, price, and course.',
        'Turn off sold-out items so waiters cannot accidentally order them.',
        'Save updates to reflect instantly on Order Taking screens.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'मेन्यू सेटिंग्स',
      why: 'सभी डिश के दाम और उपलब्धता वेटर और किचन में एक जैसी बनाए रखता है।',
      howTo: [
        'नई डिश जोड़ें या दाम, कैटेगरी और कोर्स अपडेट करें।',
        'खत्म हुई डिश को बंद करें ताकि उसका गलत ऑर्डर न लगे।',
        'सेव करते ही बदलाव ऑर्डर स्क्रीन पर दिखने लगेंगे।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਮੇਨੂ ਸੈਟਿੰਗਜ਼',
      why: 'ਸਾਰੀਆਂ ਡਿਸ਼ਾਂ ਦੇ ਰੇਟ ਅਤੇ ਉਪਲਬਧਤਾ ਵੇਟਰ ਅਤੇ ਰਸੋਈ ਵਿੱਚ ਇੱਕੋ ਜਿਹੀ ਰੱਖਦਾ ਹੈ।',
      howTo: [
        'ਨਵੀਂ ਡਿਸ਼ ਜੋੜੋ ਜਾਂ ਰੇਟ, ਕੈਟੇਗਰੀ ਅਤੇ ਕੋਰਸ ਬਦਲੋ।',
        'ਮੁੱਕੀ ਹੋਈ ਡਿਸ਼ ਬੰਦ ਕਰੋ ਤਾਂ ਜੋ ਗਲਤ ਆਰਡਰ ਨਾ ਲੱਗੇ।',
        'ਸੇਵ ਕਰਦੇ ਹੀ ਬਦਲਾਅ ਆਰਡਰ ਸਕਰੀਨ ਉੱਤੇ ਦਿਖਣਗੇ।',
      ],
    ),
  ),
  '/settings/tables': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Table Settings',
      why: 'Configures dining table numbers and seating limits for smarter floor seating.',
      howTo: [
        'Add tables with their number and maximum guest seats.',
        'Group joinable tables for large families or parties.',
        'Remove or edit tables if your floor layout changes.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'टेबल सेटिंग्स',
      why: 'रेस्टोरेंट की हर टेबल का नंबर और बैठने की क्षमता तय करता है।',
      howTo: [
        'टेबल नंबर और बैठने वालों की संख्या जोड़ें।',
        'बड़े ग्रुप के लिए जुड़ने वाली टेबल सेट करें।',
        'सिटिंग बदलने पर टेबल आसानी से अपडेट करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਟੇਬਲ ਸੈਟਿੰਗਜ਼',
      why: 'ਰੈਸਟੋਰੈਂਟ ਦੀ ਹਰ ਟੇਬਲ ਦਾ ਨੰਬਰ ਅਤੇ ਬੈਠਣ ਦੀ ਸਮਰੱਥਾ ਤੈਅ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਟੇਬਲ ਨੰਬਰ ਅਤੇ ਬੈਠਣ ਵਾਲਿਆਂ ਦੀ ਗਿਣਤੀ ਜੋੜੋ।',
        'ਵੱਡੇ ਗਰੁੱਪ ਲਈ ਜੁੜਨ ਵਾਲੀਆਂ ਟੇਬਲਾਂ ਸੈੱਟ ਕਰੋ।',
        'ਸਿਟਿੰਗ ਬਦਲਣ ਉੱਤੇ ਟੇਬਲ ਆਸਾਨੀ ਨਾਲ ਬਦਲੋ।',
      ],
    ),
  ),
  '/settings/tax': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Tax & Service Charge Settings',
      why: 'Ensures every bill calculates GST and service charges legally and automatically.',
      howTo: [
        'Enter CGST, SGST, and optional service charge percentages.',
        'Double-check rules with your accountant before saving.',
        'New bills will automatically apply these updated rates.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'टैक्स और सर्विस चार्ज सेटिंग्स',
      why: 'हर बिल में सही जीएसटी और सर्विस चार्ज अपने आप जोड़ने के लिए ज़रूरी है।',
      howTo: [
        'सीजीएसटी, एसजीएसटी और सर्विस चार्ज का प्रतिशत भरें।',
        'सेव करने से पहले अपने अकाउंटेंट से जाँच कर लें।',
        'नए सभी बिलों में यही दरें अपने आप लागू होंगी।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਟੈਕਸ ਅਤੇ ਸਰਵਿਸ ਚਾਰਜ ਸੈਟਿੰਗਜ਼',
      why: 'ਹਰ ਬਿਲ ਵਿੱਚ ਸਹੀ ਜੀਐਸਟੀ ਅਤੇ ਸਰਵਿਸ ਚਾਰਜ ਆਪਣੇ ਆਪ ਜੋੜਨ ਲਈ ਜ਼ਰੂਰੀ ਹੈ।',
      howTo: [
        'ਸੀਜੀਐਸਟੀ, ਐਸਜੀਐਸਟੀ ਅਤੇ ਸਰਵਿਸ ਚਾਰਜ ਦੀ ਦਰ ਭਰੋ।',
        'ਸੇਵ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਅਕਾਊਂਟੈਂਟ ਨਾਲ ਜਾਂਚ ਕਰੋ।',
        'ਨਵੇਂ ਸਾਰੇ ਬਿਲਾਂ ਵਿੱਚ ਇਹੀ ਦਰਾਂ ਆਪਣੇ ਆਪ ਲੱਗਣਗੀਆਂ।',
      ],
    ),
  ),
  '/inventory': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Inventory & Stock',
      why: 'Prevents kitchen stockouts and cuts waste by tracking every ingredient.',
      howTo: [
        'Check low-stock warnings before busy lunch or dinner hours.',
        'Record received goods and vendor purchase orders promptly.',
        'Adjust counts after physical stock audits.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इन्वेंटरी और स्टॉक',
      why: 'किचन में सामान खत्म होने से रोकता है और राशन की बर्बादी कम करता है।',
      howTo: [
        'लंच या डिनर की भीड़ से पहले कम स्टॉक वाले अलर्ट देखें।',
        'आया हुआ सामान और खरीद ऑर्डर समय पर दर्ज करें।',
        'गिनती के बाद स्टॉक मात्रा अपडेट करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸਟਾਕ ਅਤੇ ਇਨਵੈਂਟਰੀ',
      why: 'ਰਸੋਈ ਵਿੱਚ ਸਮਾਨ ਮੁੱਕਣ ਤੋਂ ਰੋਕਦਾ ਹੈ ਅਤੇ ਬਰਬਾਦੀ ਘਟਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਲੰਚ ਜਾਂ ਡਿਨਰ ਦੀ ਭੀੜ ਤੋਂ ਪਹਿਲਾਂ ਘੱਟ ਸਟਾਕ ਅਲਰਟ ਵੇਖੋ।',
        'ਆਇਆ ਹੋਇਆ ਸਮਾਨ ਅਤੇ ਖ਼ਰੀਦ ਆਰਡਰ ਸਮੇਂ ਸਿਰ ਦਰਜ ਕਰੋ।',
        'ਗਿਣਤੀ ਤੋਂ ਬਾਅਦ ਸਟਾਕ ਮਾਤਰਾ ਅੱਪਡੇਟ ਕਰੋ।',
      ],
    ),
  ),
  '/checklists': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Checklists & Tasks',
      why: 'Makes sure daily cleaning, opening, and closing steps are never missed.',
      howTo: [
        'Open your assigned checklist for the current shift.',
        'Tick each step as you finish and add notes if needed.',
        'Submit the checklist so managers see it is complete.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'चेकलिस्ट और काम',
      why: 'सफाई, ओपनिंग और क्लोज़िंग का कोई भी ज़रूरी काम छूटे नहीं, इसका ध्यान रखता है।',
      howTo: [
        'अपनी शिफ्ट की मिली हुई चेकलिस्ट खोलें।',
        'हर काम पूरा होने पर टिक लगाएँ और ज़रूरत हो तो नोट लिखें।',
        'सबमिट करें ताकि मैनेजर को काम पूरा दिख जाए।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਚੈੱਕਲਿਸਟ ਅਤੇ ਕੰਮ',
      why: 'ਸਫ਼ਾਈ, ਓਪਨਿੰਗ ਅਤੇ ਕਲੋਜ਼ਿੰਗ ਦਾ ਕੋਈ ਵੀ ਜ਼ਰੂਰੀ ਕੰਮ ਨਾ ਛੁੱਟੇ, ਇਹ ਪੱਕਾ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਆਪਣੀ ਸ਼ਿਫ਼ਟ ਦੀ ਮਿਲੀ ਚੈੱਕਲਿਸਟ ਖੋਲ੍ਹੋ।',
        'ਹਰ ਕੰਮ ਪੂਰਾ ਹੋਣ ਉੱਤੇ ਟਿੱਕ ਲਗਾਓ ਅਤੇ ਨੋਟ ਲਿਖੋ।',
        'ਸਬਮਿਟ ਕਰੋ ਤਾਂ ਜੋ ਮੈਨੇਜਰ ਨੂੰ ਕੰਮ ਪੂਰਾ ਦਿਖੇ।',
      ],
    ),
  ),
  '/incidents': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Incidents & Issues',
      why: 'Logs breakages, guest complaints, or safety issues so problems get fixed fast.',
      howTo: [
        'Tap Add to report a damaged item, leak, or complaint.',
        'Choose urgency and add a clear description or photo.',
        'Track status until maintenance or a manager resolves it.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'शिकायत और समस्याएँ',
      why: 'टूट-फूट, लीकेज या मेहमान की शिकायत तुरंत दर्ज करके जल्दी हल करवाने के लिए।',
      howTo: [
        'नई समस्या दर्ज करने के लिए जोड़ें बटन दबाएँ।',
        'गंभीरता चुनें और साफ जानकारी या फोटो लगाएँ।',
        'काम पूरा होने तक इसकी स्थिति देखते रहें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸ਼ਿਕਾਇਤਾਂ ਅਤੇ ਸਮੱਸਿਆਵਾਂ',
      why: 'ਟੁੱਟ-ਭੱਜ, ਲੀਕੇਜ ਜਾਂ ਮਹਿਮਾਨ ਦੀ ਸ਼ਿਕਾਇਤ ਤੁਰੰਤ ਦਰਜ ਕਰਕੇ ਜਲਦੀ ਹੱਲ ਕਰਵਾਉਣ ਲਈ।',
      howTo: [
        'ਨਵੀਂ ਸਮੱਸਿਆ ਦਰਜ ਕਰਨ ਲਈ ਜੋੜੋ ਬਟਨ ਦਬਾਓ।',
        'ਜ਼ਰੂਰੀ ਦਰਜਾ ਚੁਣੋ ਅਤੇ ਸਾਫ਼ ਜਾਣਕਾਰੀ ਜਾਂ ਫੋਟੋ ਲਗਾਓ।',
        'ਹੱਲ ਹੋਣ ਤੱਕ ਇਸ ਦੀ ਸਥਿਤੀ ਵੇਖਦੇ ਰਹੋ।',
      ],
    ),
  ),
  '/attendance': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Attendance',
      why: 'Tracks staff check-in and check-out times accurately for smooth payroll.',
      howTo: [
        'Tap Check In as soon as your shift starts.',
        'Allow location if asked to verify you are at the hotel.',
        'Remember to Check Out when leaving so hours are saved properly.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'हाज़िरी',
      why: 'शिफ्ट शुरू और खत्म होने का सही समय दर्ज करता है ताकि सैलरी हिसाब सही रहे।',
      howTo: [
        'ड्यूटी शुरू होते ही चेक-इन बटन दबाएँ।',
        'होटल की लोकेशन पुष्टि के लिए अनुमति माँगने पर हाँ करें।',
        'छुट्टी करते समय चेक-आउट दबाना न भूलें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਹਾਜ਼ਰੀ',
      why: 'ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਅਤੇ ਖ਼ਤਮ ਹੋਣ ਦਾ ਸਹੀ ਸਮਾਂ ਦਰਜ ਕਰਦਾ ਹੈ ਤਾਂ ਜੋ ਤਨਖ਼ਾਹ ਹਿਸਾਬ ਸਹੀ ਰਹੇ।',
      howTo: [
        'ਡਿਊਟੀ ਸ਼ੁਰੂ ਹੁੰਦੇ ਹੀ ਚੈੱਕ-ਇਨ ਬਟਨ ਦਬਾਓ।',
        'ਹੋਟਲ ਦੀ ਲੋਕੇਸ਼ਨ ਪੁਸ਼ਟੀ ਲਈ ਇਜਾਜ਼ਤ ਮੰਗਣ ਉੱਤੇ ਹਾਂ ਕਰੋ।',
        'ਜਾਣ ਵੇਲੇ ਚੈੱਕ-ਆਊਟ ਦਬਾਉਣਾ ਨਾ ਭੁੱਲੋ।',
      ],
    ),
  ),
  '/offers': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Offers & Discounts',
      why: 'Creates happy hours and promo deals to bring more guests during slow hours.',
      howTo: [
        'Add an offer with discount type, value, and maximum cap.',
        'Choose which items or time window the offer applies to.',
        'Toggle offers active or inactive anytime.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'ऑफ़र और डिस्काउंट',
      why: 'कम भीड़ वाले समय में ज़्यादा ग्राहक लाने के लिए डिस्काउंट और हैप्पी आवर चलाता है।',
      howTo: [
        'नया ऑफ़र बनाएँ और छूट की रकम व सीमा तय करें।',
        'तय करें कि छूट किन डिश या समय पर लागू होगी।',
        'जरूरत के हिसाब से ऑफ़र चालू या बंद करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਆਫ਼ਰ ਅਤੇ ਛੋਟ',
      why: 'ਘੱਟ ਭੀੜ ਵਾਲੇ ਸਮੇਂ ਵਿੱਚ ਵੱਧ ਗਾਹਕ ਲਿਆਉਣ ਲਈ ਡਿਸਕਾਊਂਟ ਅਤੇ ਹੈਪੀ ਆਵਰ ਚਲਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਨਵਾਂ ਆਫ਼ਰ ਬਣਾਓ ਅਤੇ ਛੋਟ ਦੀ ਰਕਮ ਤੇ ਹੱਦ ਤੈਅ ਕਰੋ।',
        'ਚੁਣੋ ਕਿ ਛੋਟ ਕਿਹੜੀਆਂ ਡਿਸ਼ਾਂ ਜਾਂ ਸਮੇਂ ਉੱਤੇ ਲੱਗੇਗੀ।',
        'ਲੋੜ ਮੁਤਾਬਕ ਆਫ਼ਰ ਚਾਲੂ ਜਾਂ ਬੰਦ ਕਰੋ।',
      ],
    ),
  ),
  '/loyalty': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Loyalty Program',
      why: 'Rewards repeat customers with points so they keep coming back to your hotel.',
      howTo: [
        'Set how many points guests earn per bill amount.',
        'Create Silver, Gold, or Platinum tiers with perks.',
        'Guests can redeem saved points right during billing.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'लॉयल्टी प्रोग्राम',
      why: 'बार-बार आने वाले मेहमानों को पॉइंट देकर वापस बुलाने में मदद करता है।',
      howTo: [
        'बिल की रकम पर कितने पॉइंट मिलेंगे, यह तय करें।',
        'सिल्वर, गोल्ड जैसे लेवल और उनके फायदे बनाएँ।',
        'बिल बनाते समय ग्राहक अपने पॉइंट इस्तेमाल कर सकते हैं।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਲਾਇਲਟੀ ਪ੍ਰੋਗਰਾਮ',
      why: 'ਵਾਰ-ਵਾਰ ਆਉਣ ਵਾਲੇ ਮਹਿਮਾਨਾਂ ਨੂੰ ਪੁਆਇੰਟ ਦੇ ਕੇ ਦੁਬਾਰਾ ਬੁਲਾਉਣ ਵਿੱਚ ਮਦਦ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਬਿਲ ਦੀ ਰਕਮ ਉੱਤੇ ਕਿੰਨੇ ਪੁਆਇੰਟ ਮਿਲਣਗੇ, ਇਹ ਤੈਅ ਕਰੋ।',
        'ਸਿਲਵਰ, ਗੋਲਡ ਵਰਗੇ ਲੈਵਲ ਅਤੇ ਉਨ੍ਹਾਂ ਦੇ ਫ਼ਾਇਦੇ ਬਣਾਓ।',
        'ਬਿਲ ਬਣਾਉਂਦੇ ਸਮੇਂ ਗਾਹਕ ਆਪਣੇ ਪੁਆਇੰਟ ਵਰਤ ਸਕਦੇ ਹਨ।',
      ],
    ),
  ),
  '/staff': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Staff Management',
      why: 'Controls who can log in and what screens each role is allowed to see.',
      howTo: [
        'Add staff members with their phone number and correct role.',
        'Assign waiters, chefs, housekeeping, or managers carefully.',
        'Deactivate accounts immediately when someone leaves.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'स्टाफ प्रबंधन',
      why: 'तय करता है कि कौन लॉगिन कर सकता है और किस कर्मचारी को कौन-सी स्क्रीन दिखेगी।',
      howTo: [
        'स्टाफ का मोबाइल नंबर और सही भूमिका (रोल) जोड़ें।',
        'वेटर, शेफ, हाउसकीपिंग या मैनेजर की सही पहुँच दें।',
        'काम छोड़ने वाले कर्मचारी का खाता तुरंत बंद करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸਟਾਫ਼ ਪ੍ਰਬੰਧਨ',
      why: 'ਤੈਅ ਕਰਦਾ ਹੈ ਕਿ ਕੌਣ ਲਾਗਇਨ ਕਰ ਸਕਦਾ ਹੈ ਅਤੇ ਕਿਸ ਕਰਮਚਾਰੀ ਨੂੰ ਕਿਹੜੀ ਸਕਰੀਨ ਦਿਖੇਗੀ।',
      howTo: [
        'ਸਟਾਫ਼ ਦਾ ਫੋਨ ਨੰਬਰ ਅਤੇ ਸਹੀ ਭੂਮਿਕਾ (ਰੋਲ) ਜੋੜੋ।',
        'ਵੇਟਰ, ਸ਼ੈੱਫ, ਹਾਊਸਕੀਪਿੰਗ ਜਾਂ ਮੈਨੇਜਰ ਦੀ ਸਹੀ ਪਹੁੰਚ ਦਿਓ।',
        'ਕੰਮ ਛੱਡਣ ਵਾਲੇ ਕਰਮਚਾਰੀ ਦਾ ਖਾਤਾ ਤੁਰੰਤ ਬੰਦ ਕਰੋ।',
      ],
    ),
  ),
  '/customers': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Customers & CRM',
      why: 'Tracks regular guests, total spending, and phone contacts for better service.',
      howTo: [
        'Search any guest to view their visits and spending history.',
        'Spot VIP repeat customers and thank them personally.',
        'Use accurate phone details to link loyalty points smoothly.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'ग्राहक और सीआरएम',
      why: 'नियमित ग्राहकों, उनके कुल खर्च और संपर्क जानकारी का पूरा रिकॉर्ड रखता है।',
      howTo: [
        'किसी भी ग्राहक को खोजकर उसकी पिछली विज़िट और खर्च देखें।',
        'खास नियमित ग्राहकों की पहचान करें और बेहतर सेवा दें।',
        'लॉयल्टी पॉइंट जोड़ने के लिए सही फोन नंबर रखें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਗਾਹਕ ਅਤੇ ਸੀਆਰਐਮ',
      why: 'ਨਿਯਮਤ ਗਾਹਕਾਂ, ਉਨ੍ਹਾਂ ਦੇ ਕੁੱਲ ਖਰਚ ਅਤੇ ਸੰਪਰਕ ਜਾਣਕਾਰੀ ਦਾ ਪੂਰਾ ਰਿਕਾਰਡ ਰੱਖਦਾ ਹੈ।',
      howTo: [
        'ਕਿਸੇ ਵੀ ਗਾਹਕ ਨੂੰ ਲੱਭ ਕੇ ਪਿਛਲੀ ਵਿਜ਼ਿਟ ਅਤੇ ਖਰਚ ਵੇਖੋ।',
        'ਖ਼ਾਸ ਨਿਯਮਤ ਗਾਹਕਾਂ ਦੀ ਪਛਾਣ ਕਰਕੇ ਵਧੀਆ ਸੇਵਾ ਦਿਓ।',
        'ਲਾਇਲਟੀ ਪੁਆਇੰਟ ਜੋੜਨ ਲਈ ਸਹੀ ਫੋਨ ਨੰਬਰ ਰੱਖੋ।',
      ],
    ),
  ),
  '/audit-logs': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Audit Logs',
      why: 'Provides a tamper-safe history of who changed bills, orders, or settings.',
      howTo: [
        'Filter logs by date, staff member, or action type.',
        'Review sensitive edits like discounts, voids, or role changes.',
        'Use this record to resolve mistakes fairly.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'ऑडिट लॉग',
      why: 'किसने बिल, ऑर्डर या सेटिंग्स में क्या बदलाव किया, इसका पक्का रिकॉर्ड यहाँ रहता है।',
      howTo: [
        'तारीख, स्टाफ या काम के प्रकार से लॉग छानें।',
        'डिस्काउंट, रद्द बिल या रोल बदलाव जैसी संवेदनशील एंट्री जाँचें।',
        'किसी भी गलती का सही कारण यहाँ से तुरंत पता करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਆਡਿਟ ਲਾਗ',
      why: 'ਕਿਸਨੇ ਬਿਲ, ਆਰਡਰ ਜਾਂ ਸੈਟਿੰਗਜ਼ ਵਿੱਚ ਕੀ ਬਦਲਿਆ, ਇਸ ਦਾ ਪੱਕਾ ਰਿਕਾਰਡ ਇੱਥੇ ਰਹਿੰਦਾ ਹੈ।',
      howTo: [
        'ਤਰੀਕ, ਸਟਾਫ਼ ਜਾਂ ਕੰਮ ਦੀ ਕਿਸਮ ਨਾਲ ਲਾਗ ਫਿਲਟਰ ਕਰੋ।',
        'ਛੋਟ, ਰੱਦ ਬਿਲ ਜਾਂ ਰੋਲ ਬਦਲਾਅ ਵਰਗੀਆਂ ਐਂਟਰੀਆਂ ਚੈੱਕ ਕਰੋ।',
        'ਕਿਸੇ ਵੀ ਗਲਤੀ ਦਾ ਸਹੀ ਕਾਰਨ ਇੱਥੋਂ ਤੁਰੰਤ ਪਤਾ ਕਰੋ।',
      ],
    ),
  ),
  '/notifications': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Notifications',
      why: 'Keeps staff alerted about ready food, urgent tasks, and operational updates.',
      howTo: [
        'Check unread alerts first during busy service hours.',
        'Tap a notification to jump straight to the related screen.',
        'Mark resolved alerts as read to stay organized.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'सूचनाएँ',
      why: 'तैयार खाना, ज़रूरी काम और अलर्ट की जानकारी तुरंत पहुँचाता है।',
      howTo: [
        'भीड़ के समय सबसे पहले नई सूचनाएँ देखें।',
        'सीधे उस स्क्रीन पर जाने के लिए सूचना पर टैप करें।',
        'काम पूरा होने पर सूचना को पढ़ा हुआ मार्क करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸੂਚਨਾਵਾਂ',
      why: 'ਤਿਆਰ ਖਾਣਾ, ਜ਼ਰੂਰੀ ਕੰਮ ਅਤੇ ਅਲਰਟ ਦੀ ਜਾਣਕਾਰੀ ਤੁਰੰਤ ਪਹੁੰਚਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਭੀੜ ਦੇ ਸਮੇਂ ਸਭ ਤੋਂ ਪਹਿਲਾਂ ਨਵੀਆਂ ਸੂਚਨਾਵਾਂ ਵੇਖੋ।',
        'ਸਿੱਧਾ ਉਸ ਸਕਰੀਨ ਉੱਤੇ ਜਾਣ ਲਈ ਸੂਚਨਾ ਉੱਤੇ ਟੈਪ ਕਰੋ।',
        'ਕੰਮ ਪੂਰਾ ਹੋਣ ਉੱਤੇ ਸੂਚਨਾ ਨੂੰ ਪੜ੍ਹਿਆ ਹੋਇਆ ਮਾਰਕ ਕਰੋ।',
      ],
    ),
  ),
  '/settings': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Settings',
      why: 'Central hub to configure your hotel menu, tables, halls, and tax rules.',
      howTo: [
        'Choose the section you want to update (Menu, Tables, Halls, or Tax).',
        'Verify values carefully before saving changes.',
        'Changes sync across all staff devices automatically.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'सेटिंग्स',
      why: 'होटल का मेन्यू, टेबल, हॉल और टैक्स नियम एक ही जगह से बदलने का केंद्र है।',
      howTo: [
        'मेन्यू, टेबल, हॉल या टैक्स में से ज़रूरी हिस्सा चुनें।',
        'सेव करने से पहले जानकारी ध्यान से जाँच लें।',
        'बदलाव सभी स्टाफ के फोन और कंप्यूटर पर अपने आप लागू होंगे।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸੈਟਿੰਗਜ਼',
      why: 'ਹੋਟਲ ਦਾ ਮੇਨੂ, ਟੇਬਲ, ਹਾਲ ਅਤੇ ਟੈਕਸ ਨਿਯਮ ਇੱਕੋ ਥਾਂ ਤੋਂ ਬਦਲਣ ਦਾ ਕੇਂਦਰ ਹੈ।',
      howTo: [
        'ਮੇਨੂ, ਟੇਬਲ, ਹਾਲ ਜਾਂ ਟੈਕਸ ਵਿੱਚੋਂ ਲੋੜੀਂਦਾ ਹਿੱਸਾ ਚੁਣੋ।',
        'ਸੇਵ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਜਾਣਕਾਰੀ ਧਿਆਨ ਨਾਲ ਚੈੱਕ ਕਰੋ।',
        'ਬਦਲਾਅ ਸਾਰੇ ਸਟਾਫ਼ ਦੇ ਫੋਨ ਅਤੇ ਕੰਪਿਊਟਰ ਉੱਤੇ ਆਪਣੇ ਆਪ ਲੱਗਣਗੇ।',
      ],
    ),
  ),
  '/inventory/purchase-orders': _poListGuide,
  '/inventory/goods-receipt/receive': _receiveGoodsGuide,
  '/goods-receiving': _receiveGoodsGuide,
  '/receive-goods': _receiveGoodsGuide,
  '/inventory/goods-receipt': _goodsReceiptGuide,
  '/inventory/grn-tracking': _grnTrackingGuide,
  '/inventory/vendors': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Vendors & Suppliers',
      why: 'Keeps supplier contacts, rates, and supply reliability in one place.',
      howTo: [
        'Add vendors with phone number, category, and payment terms.',
        'Review past orders to compare prices before reordering.',
        'Update contact details whenever a supplier changes.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'वेंडर और सप्लायर',
      why: 'सप्लायर के नंबर, सामान के रेट और पेमेंट जानकारी एक जगह रखता है।',
      howTo: [
        'वेंडर का नाम, फोन नंबर और कैटेगरी जोड़ें।',
        'दोबारा ऑर्डर से पहले पुराने बिल और रेट जाँचें।',
        'नंबर या शर्तें बदलने पर जानकारी तुरंत अपडेट करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਵੈਂਡਰ ਅਤੇ ਸਪਲਾਇਰ',
      why: 'ਸਪਲਾਇਰ ਦੇ ਨੰਬਰ, ਸਮਾਨ ਦੇ ਰੇਟ ਅਤੇ ਭੁਗਤਾਨ ਜਾਣਕਾਰੀ ਇੱਕੋ ਥਾਂ ਰੱਖਦਾ ਹੈ।',
      howTo: [
        'ਵੈਂਡਰ ਦਾ ਨਾਮ, ਫੋਨ ਨੰਬਰ ਅਤੇ ਕੈਟੇਗਰੀ ਜੋੜੋ।',
        'ਦੁਬਾਰਾ ਆਰਡਰ ਤੋਂ ਪਹਿਲਾਂ ਪੁਰਾਣੇ ਬਿਲ ਅਤੇ ਰੇਟ ਚੈੱਕ ਕਰੋ।',
        'ਨੰਬਰ ਜਾਂ ਸ਼ਰਤਾਂ ਬਦਲਣ ਉੱਤੇ ਜਾਣਕਾਰੀ ਅੱਪਡੇਟ ਕਰੋ।',
      ],
    ),
  ),
  '/events/create': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Create Event Booking',
      why: 'Books halls without double-booking and calculates live event quotes.',
      howTo: [
        'Pick event dates, time slot, and one or more halls.',
        'Enter guest count and package details to view the quote.',
        'Check conflict alerts before saving the booking.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'नया इवेंट बुकिंग',
      why: 'डबल बुकिंग रोके बिना सही हॉल और अनुमानित खर्च के साथ इवेंट बुक करता है।',
      howTo: [
        'इवेंट की तारीख, समय और एक या ज़्यादा हॉल चुनें।',
        'मेहमानों की संख्या और पैकेज भरकर कोटेशन देखें।',
        'कोई टकराव अलर्ट न हो, तभी बुकिंग सेव करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਨਵੀਂ ਇਵੈਂਟ ਬੁਕਿੰਗ',
      why: 'ਡਬਲ ਬੁਕਿੰਗ ਰੋਕ ਕੇ ਸਹੀ ਹਾਲ ਅਤੇ ਅੰਦਾਜ਼ਨ ਖਰਚ ਨਾਲ ਇਵੈਂਟ ਬੁੱਕ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਇਵੈਂਟ ਦੀ ਤਰੀਕ, ਸਮਾਂ ਅਤੇ ਇੱਕ ਜਾਂ ਵੱਧ ਹਾਲ ਚੁਣੋ।',
        'ਮਹਿਮਾਨਾਂ ਦੀ ਗਿਣਤੀ ਅਤੇ ਪੈਕੇਜ ਭਰ ਕੇ ਕੋਟੇਸ਼ਨ ਵੇਖੋ।',
        'ਕੋਈ ਟਕਰਾਅ ਅਲਰਟ ਨਾ ਹੋਵੇ, ਤਦ ਹੀ ਬੁਕਿੰਗ ਸੇਵ ਕਰੋ।',
      ],
    ),
  ),
  '/events/details': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Event Details',
      why: 'Central workspace for one event’s staff, vendor orders, notes, and status.',
      howTo: [
        'Assign staff duties and review hall schedule timings.',
        'Add vendor purchase orders or log event incidents if needed.',
        'Tap Billing when ready to settle the event account.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इवेंट विवरण',
      why: 'एक ही जगह से उस इवेंट के स्टाफ, वेंडर ऑर्डर और कामकाज को संभालता है।',
      howTo: [
        'स्टाफ ड्यूटी और हॉल का टाइमिंग शेड्यूल जाँचें।',
        'ज़रूरत हो तो वेंडर ऑर्डर जोड़ें या कोई समस्या दर्ज करें।',
        'हिसाब पूरा करने के लिए बिलिंग बटन खोलें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਇਵੈਂਟ ਵੇਰਵਾ',
      why: 'ਇੱਕੋ ਥਾਂ ਤੋਂ ਉਸ ਇਵੈਂਟ ਦੇ ਸਟਾਫ਼, ਵੈਂਡਰ ਆਰਡਰ ਅਤੇ ਕੰਮਕਾਜ ਨੂੰ ਸੰਭਾਲਦਾ ਹੈ।',
      howTo: [
        'ਸਟਾਫ਼ ਡਿਊਟੀ ਅਤੇ ਹਾਲ ਦਾ ਸਮਾਂ ਚੈੱਕ ਕਰੋ।',
        'ਲੋੜ ਹੋਵੇ ਤਾਂ ਵੈਂਡਰ ਆਰਡਰ ਜੋੜੋ ਜਾਂ ਸਮੱਸਿਆ ਦਰਜ ਕਰੋ।',
        'ਹਿਸਾਬ ਪੂਰਾ ਕਰਨ ਲਈ ਬਿਲਿੰਗ ਬਟਨ ਖੋਲ੍ਹੋ।',
      ],
    ),
  ),
  '/events/billing': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Event Billing',
      why: 'Combines hall rent, catering, vendor costs, and advances into one final bill.',
      howTo: [
        'Verify hall charges, per-guest rates, and extra vendor items.',
        'Record any advance payments received from the client.',
        'Generate the final invoice and collect the remaining balance.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इवेंट बिलिंग',
      why: 'हॉल किराया, खाना, वेंडर खर्च और एडवांस जोड़कर सही फाइनल बिल बनाता है।',
      howTo: [
        'हॉल चार्ज, प्लेट रेट और एक्स्ट्रा वेंडर खर्च जाँच लें।',
        'ग्राहक से मिला एडवांस पेमेंट दर्ज करें।',
        'फाइनल बिल बनाकर बाकी रकम जमा करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਇਵੈਂਟ ਬਿਲਿੰਗ',
      why: 'ਹਾਲ ਕਿਰਾਇਆ, ਖਾਣਾ, ਵੈਂਡਰ ਖਰਚ ਅਤੇ ਐਡਵਾਂਸ ਜੋੜ ਕੇ ਸਹੀ ਫਾਈਨਲ ਬਿਲ ਬਣਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਹਾਲ ਚਾਰਜ, ਪਲੇਟ ਰੇਟ ਅਤੇ ਵਾਧੂ ਵੈਂਡਰ ਖਰਚ ਚੈੱਕ ਕਰੋ।',
        'ਗਾਹਕ ਤੋਂ ਮਿਲਿਆ ਐਡਵਾਂਸ ਭੁਗਤਾਨ ਦਰਜ ਕਰੋ।',
        'ਫਾਈਨਲ ਬਿਲ ਬਣਾ ਕੇ ਬਾਕੀ ਰਕਮ ਜਮ੍ਹਾ ਕਰੋ।',
      ],
    ),
  ),
  '/events/calendar': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Event Calendar',
      why: 'Shows booked and free hall dates at a glance to avoid scheduling clashes.',
      howTo: [
        'Browse dates by month or week to check hall availability.',
        'Tap a highlighted date to open that event’s details.',
        'Use free slots to confirm new party inquiries fast.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इवेंट कैलेंडर',
      why: 'एक नज़र में दिखता है कि किस तारीख को कौन-सा हॉल बुक है या खाली है।',
      howTo: [
        'महीने या हफ्ते के हिसाब से हॉल की उपलब्धता देखें।',
        'बुक तारीख पर टैप करके इवेंट की जानकारी खोलें।',
        'खाली तारीख देखकर नई बुकिंग तुरंत पक्की करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਇਵੈਂਟ ਕੈਲੰਡਰ',
      why: 'ਇੱਕ ਨਜ਼ਰ ਵਿੱਚ ਦਿਖਦਾ ਹੈ ਕਿ ਕਿਸ ਤਰੀਕ ਨੂੰ ਕਿਹੜਾ ਹਾਲ ਬੁੱਕ ਹੈ ਜਾਂ ਖਾਲੀ ਹੈ।',
      howTo: [
        'ਮਹੀਨੇ ਜਾਂ ਹਫ਼ਤੇ ਮੁਤਾਬਕ ਹਾਲ ਦੀ ਉਪਲਬਧਤਾ ਵੇਖੋ।',
        'ਬੁੱਕ ਤਰੀਕ ਉੱਤੇ ਟੈਪ ਕਰਕੇ ਇਵੈਂਟ ਦਾ ਵੇਰਵਾ ਖੋਲ੍ਹੋ।',
        'ਖਾਲੀ ਤਰੀਕ ਵੇਖ ਕੇ ਨਵੀਂ ਬੁਕਿੰਗ ਤੁਰੰਤ ਪੱਕੀ ਕਰੋ।',
      ],
    ),
  ),
  '/events/reports': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Event Reports',
      why: 'Tracks banquet revenue, vendor expenses, and event profit margins.',
      howTo: [
        'Pick a date range to review completed and upcoming events.',
        'Compare total billing against vendor and incident costs.',
        'Use insights to price future event packages accurately.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'इवेंट रिपोर्ट',
      why: 'बैंक्वेट की कमाई, वेंडर खर्च और असली मुनाफे का साफ हिसाब दिखाता है।',
      howTo: [
        'तारीख चुनकर पूरे और आने वाले इवेंट देखें।',
        'कुल बिल की तुलना वेंडर और नुकसान खर्च से करें।',
        'इस डेटा से अगले इवेंट पैकेज के सही दाम तय करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਇਵੈਂਟ ਰਿਪੋਰਟ',
      why: 'ਬੈਂਕਵੇਟ ਦੀ ਕਮਾਈ, ਵੈਂਡਰ ਖਰਚ ਅਤੇ ਅਸਲੀ ਮੁਨਾਫ਼ੇ ਦਾ ਸਾਫ਼ ਹਿਸਾਬ ਦਿਖਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਤਰੀਕ ਚੁਣ ਕੇ ਪੂਰੇ ਅਤੇ ਆਉਣ ਵਾਲੇ ਇਵੈਂਟ ਵੇਖੋ।',
        'ਕੁੱਲ ਬਿਲ ਦੀ ਤੁਲਨਾ ਵੈਂਡਰ ਅਤੇ ਹੋਰ ਖਰਚ ਨਾਲ ਕਰੋ।',
        'ਇਸ ਡਾਟਾ ਨਾਲ ਅਗਲੇ ਪੈਕੇਜ ਦੇ ਸਹੀ ਰੇਟ ਤੈਅ ਕਰੋ।',
      ],
    ),
  ),
  '/attendance/live': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Live Attendance',
      why: 'Shows who is currently on duty across departments right now.',
      howTo: [
        'Scan the active list to confirm key staff have checked in.',
        'Spot late arrivals or missing shifts early.',
        'Follow up quickly to keep service running smoothly.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'लाइव हाज़िरी',
      why: 'अभी होटल में कौन-कौन ड्यूटी पर मौजूद है, यह तुरंत दिखता है।',
      howTo: [
        'देखें कि हर विभाग का ज़रूरी स्टाफ चेक-इन हो गया है।',
        'देरी से आने या गैरहाज़िर स्टाफ को तुरंत पहचानें।',
        'सर्विस सुचारु रखने के लिए समय पर बैकअप व्यवस्था करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਲਾਈਵ ਹਾਜ਼ਰੀ',
      why: 'ਹੁਣ ਹੋਟਲ ਵਿੱਚ ਕੌਣ-ਕੌਣ ਡਿਊਟੀ ਉੱਤੇ ਮੌਜੂਦ ਹੈ, ਇਹ ਤੁਰੰਤ ਦਿਖਦਾ ਹੈ।',
      howTo: [
        'ਵੇਖੋ ਕਿ ਹਰ ਵਿਭਾਗ ਦਾ ਜ਼ਰੂਰੀ ਸਟਾਫ਼ ਚੈੱਕ-ਇਨ ਹੋ ਗਿਆ ਹੈ।',
        'ਦੇਰੀ ਨਾਲ ਆਉਣ ਜਾਂ ਗੈਰਹਾਜ਼ਰ ਸਟਾਫ਼ ਨੂੰ ਤੁਰੰਤ ਪਛਾਣੋ।',
        'ਸਰਵਿਸ ਵਧੀਆ ਰੱਖਣ ਲਈ ਸਮੇਂ ਸਿਰ ਬੈਕਅੱਪ ਕਰੋ।',
      ],
    ),
  ),
  '/attendance/reports': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Attendance Reports',
      why: 'Summarizes total hours, absences, and late entries for error-free payroll.',
      howTo: [
        'Choose the month or date range and filter by staff if needed.',
        'Check flagged late marks or missing check-outs.',
        'Use verified totals before calculating monthly salaries.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'हाज़िरी रिपोर्ट',
      why: 'सैलरी बनाने के लिए कुल घंटे, छुट्टी और देरी का सही हिसाब देता है।',
      howTo: [
        'महीना या तारीख चुनें और ज़रूरत हो तो कर्मचारी के हिसाब से देखें।',
        'छूटे हुए चेक-आउट या देरी वाली एंट्री जाँच लें।',
        'तसल्ली के बाद ही सैलरी के लिए यह आंकड़े इस्तेमाल करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਹਾਜ਼ਰੀ ਰਿਪੋਰਟ',
      why: 'ਤਨਖ਼ਾਹ ਬਣਾਉਣ ਲਈ ਕੁੱਲ ਘੰਟੇ, ਛੁੱਟੀ ਅਤੇ ਦੇਰੀ ਦਾ ਸਹੀ ਹਿਸਾਬ ਦਿੰਦਾ ਹੈ।',
      howTo: [
        'ਮਹੀਨਾ ਜਾਂ ਤਰੀਕ ਚੁਣੋ ਅਤੇ ਲੋੜ ਮੁਤਾਬਕ ਸਟਾਫ਼ ਫਿਲਟਰ ਕਰੋ।',
        'ਛੁੱਟੇ ਹੋਏ ਚੈੱਕ-ਆਊਟ ਜਾਂ ਦੇਰੀ ਵਾਲੀ ਐਂਟਰੀ ਚੈੱਕ ਕਰੋ।',
        'ਪੁਸ਼ਟੀ ਤੋਂ ਬਾਅਦ ਹੀ ਤਨਖ਼ਾਹ ਲਈ ਇਹ ਅੰਕੜੇ ਵਰਤੋ।',
      ],
    ),
  ),
  '/attendance/calendar': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Attendance Calendar',
      why: 'Shows daily present, absent, and leave status across the full month.',
      howTo: [
        'Tap any date to see which staff worked that day.',
        'Watch patterns of frequent absences or weekend gaps.',
        'Use color markers to plan upcoming shift rosters.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'हाज़िरी कैलेंडर',
      why: 'पूरे महीने में किस दिन कौन हाज़िर, गैरहाज़िर या छुट्टी पर था, यह साफ दिखता है।',
      howTo: [
        'किसी भी तारीख पर टैप करके उस दिन की हाज़िरी देखें।',
        'लगातार छुट्टी या वीकेंड की कमी को जल्दी पहचानें।',
        'रंग देखकर अगले हफ्ते की शिफ्ट प्लान करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਹਾਜ਼ਰੀ ਕੈਲੰਡਰ',
      why: 'ਪੂਰੇ ਮਹੀਨੇ ਵਿੱਚ ਕਿਸ ਦਿਨ ਕੌਣ ਹਾਜ਼ਰ, ਗੈਰਹਾਜ਼ਰ ਜਾਂ ਛੁੱਟੀ ਉੱਤੇ ਸੀ, ਇਹ ਸਾਫ਼ ਦਿਖਦਾ ਹੈ।',
      howTo: [
        'ਕਿਸੇ ਵੀ ਤਰੀਕ ਉੱਤੇ ਟੈਪ ਕਰਕੇ ਉਸ ਦਿਨ ਦੀ ਹਾਜ਼ਰੀ ਵੇਖੋ।',
        'ਲਗਾਤਾਰ ਛੁੱਟੀ ਜਾਂ ਵੀਕਐਂਡ ਦੀ ਕਮੀ ਪਛਾਣੋ।',
        'ਰੰਗ ਵੇਖ ਕੇ ਅਗਲੇ ਹਫ਼ਤੇ ਦੀ ਸ਼ਿਫ਼ਟ ਪਲਾਨ ਕਰੋ।',
      ],
    ),
  ),
  '/folio': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Guest Folio',
      why: 'Collects room rent, room-service bills, and payments in one guest ledger.',
      howTo: [
        'Review every room charge and food order posted to the stay.',
        'Record advance or partial payments as the guest pays.',
        'Settle the remaining balance before completing checkout.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'गेस्ट फोलियो (खाता)',
      why: 'कमरे का किराया, रूम सर्विस और पेमेंट एक ही मेहमान खाते में जोड़ता है।',
      howTo: [
        'रूम चार्ज और खाने के सभी बिल ध्यान से जाँचें।',
        'मेहमान से मिला हर एडवांस या आधा पेमेंट दर्ज करें।',
        'चेक-आउट से पहले बाकी रकम क्लियर करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਗੈਸਟ ਫੋਲੀਓ (ਖਾਤਾ)',
      why: 'ਕਮਰੇ ਦਾ ਕਿਰਾਇਆ, ਰੂਮ ਸਰਵਿਸ ਅਤੇ ਭੁਗਤਾਨ ਇੱਕੋ ਮਹਿਮਾਨ ਖਾਤੇ ਵਿੱਚ ਜੋੜਦਾ ਹੈ।',
      howTo: [
        'ਕਮਰੇ ਦੇ ਚਾਰਜ ਅਤੇ ਖਾਣੇ ਦੇ ਸਾਰੇ ਬਿਲ ਧਿਆਨ ਨਾਲ ਚੈੱਕ ਕਰੋ।',
        'ਮਹਿਮਾਨ ਤੋਂ ਮਿਲਿਆ ਹਰ ਐਡਵਾਂਸ ਜਾਂ ਭੁਗਤਾਨ ਦਰਜ ਕਰੋ।',
        'ਚੈੱਕ-ਆਊਟ ਤੋਂ ਪਹਿਲਾਂ ਬਾਕੀ ਰਕਮ ਕਲੀਅਰ ਕਰੋ।',
      ],
    ),
  ),
  '/reservations': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Reservations & Waitlist',
      why: 'Books tables ahead by time and party size while tracking walk-in wait times.',
      howTo: [
        'Create a reservation with guest phone, pax, date, and time slot.',
        'Check overlap warnings and smart table suggestions before confirming.',
        'Add walk-ins to the waitlist and seat them as tables free up.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'रिज़र्वेशन और वेटलिस्ट',
      why: 'समय और मेहमानों के हिसाब से टेबल बुक करता है और वॉक-इन की बारी ट्रैक करता है।',
      howTo: [
        'मेहमान का नंबर, लोग, तारीख और समय डालकर बुकिंग बनाएँ।',
        'कन्फ़र्म करने से पहले खाली टेबल सुझाव और ओवरलैप अलर्ट देखें।',
        'वॉक-इन मेहमानों को वेटलिस्ट में जोड़ें और टेबल खाली होते ही बैठाएँ।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਰਿਜ਼ਰਵੇਸ਼ਨ ਅਤੇ ਵੇਟਲਿਸਟ',
      why: 'ਸਮੇਂ ਅਤੇ ਮਹਿਮਾਨਾਂ ਮੁਤਾਬਕ ਟੇਬਲ ਬੁੱਕ ਕਰਦਾ ਹੈ ਅਤੇ ਵਾਕ-ਇਨ ਦੀ ਵਾਰੀ ਟ੍ਰੈਕ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਮਹਿਮਾਨ ਦਾ ਨੰਬਰ, ਗਿਣਤੀ, ਤਰੀਕ ਅਤੇ ਸਮਾਂ ਪਾ ਕੇ ਬੁਕਿੰਗ ਬਣਾਓ।',
        'ਪੱਕੀ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਖਾਲੀ ਟੇਬਲ ਸੁਝਾਅ ਅਤੇ ਓਵਰਲੈਪ ਅਲਰਟ ਵੇਖੋ।',
        'ਵਾਕ-ਇਨ ਮਹਿਮਾਨਾਂ ਨੂੰ ਵੇਟਲਿਸਟ ਵਿੱਚ ਜੋੜੋ ਅਤੇ ਟੇਬਲ ਖਾਲੀ ਹੋਣ ਤੇ ਬਿਠਾਓ।',
      ],
    ),
  ),
  '/food-costing': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Food Costing & Menu Engineering',
      why: 'Shows recipe ingredient cost, profit margin, and Stars/Dogs across the menu.',
      howTo: [
        'Review food-cost % and gross profit for each dish.',
        'Focus on Stars (high profit, popular) and reprice or promote Puzzles/Dogs.',
        'Keep inventory unit costs updated so margins stay accurate.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'फ़ूड कॉस्टिंग और मेन्यू मुनाफ़ा',
      why: 'हर डिश की सामग्री लागत, मुनाफ़ा और फूड-कॉस्ट प्रतिशत साफ़ दिखाता है।',
      howTo: [
        'हर डिश का कॉस्ट % और शुद्ध मुनाफ़ा जाँचें।',
        'ज़्यादा बिकने वाली मुनाफ़ेदार डिश बढ़ाएँ और कम मार्जिन वाले दाम सुधारें।',
        'सही हिसाब के लिए इन्वेंटरी के यूनिट दाम अपडेट रखें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਫੂਡ ਕਾਸਟਿੰਗ ਅਤੇ ਮੇਨੂ ਮੁਨਾਫ਼ਾ',
      why: 'ਹਰ ਡਿਸ਼ ਦੀ ਸਮੱਗਰੀ ਲਾਗਤ, ਮੁਨਾਫ਼ਾ ਅਤੇ ਫੂਡ-ਕਾਸਟ ਫ਼ੀਸਦੀ ਸਾਫ਼ ਦਿਖਾਉਂਦਾ ਹੈ।',
      howTo: [
        'ਹਰ ਡਿਸ਼ ਦੀ ਲਾਗਤ % ਅਤੇ ਸ਼ੁੱਧ ਮੁਨਾਫ਼ਾ ਚੈੱਕ ਕਰੋ।',
        'ਵੱਧ ਵਿਕਣ ਵਾਲੀਆਂ ਮੁਨਾਫ਼ੇਦਾਰ ਡਿਸ਼ਾਂ ਵਧਾਓ ਅਤੇ ਘੱਟ ਮਾਰਜਿਨ ਵਾਲੇ ਰੇਟ ਸੁਧਾਰੋ।',
        'ਸਹੀ ਹਿਸਾਬ ਲਈ ਸਟਾਕ ਦੇ ਯੂਨਿਟ ਰੇਟ ਅੱਪਡੇਟ ਰੱਖੋ।',
      ],
    ),
  ),
  '/shift-closing': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Shift Closing & Cash Reconciliation',
      why: 'Matches expected cash against counted drawer cash to prevent daily leakage.',
      howTo: [
        'Enter opening cash when starting the shift and log cash expenses.',
        'At closing, count physical cash and compare with expected balance.',
        'Add a reason for any shortage or overage before manager sign-off.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'शिफ्ट क्लोज़िंग और कैश मिलान',
      why: 'अपेक्षित कैश और गल्ले में गिने गए कैश का मिलान करके रोज़ का नुकसान रोकता है।',
      howTo: [
        'शिफ्ट शुरू करते समय ओपनिंग कैश भरें और कैश खर्च दर्ज करें।',
        'बंद करते समय गल्ले का कैश गिनें और सिस्टम बैलेंस से मिलाएँ।',
        'कम या ज़्यादा कैश होने पर कारण लिखकर मैनेजर से साइन-ऑफ कराएँ।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਸ਼ਿਫ਼ਟ ਕਲੋਜ਼ਿੰਗ ਅਤੇ ਕੈਸ਼ ਮਿਲਾਨ',
      why: 'ਉਮੀਦ ਕੀਤੇ ਕੈਸ਼ ਅਤੇ ਗੱਲੇ ਵਿੱਚ ਗਿਣੇ ਕੈਸ਼ ਦਾ ਮਿਲਾਨ ਕਰਕੇ ਰੋਜ਼ਾਨਾ ਨੁਕਸਾਨ ਰੋਕਦਾ ਹੈ।',
      howTo: [
        'ਸ਼ਿਫ਼ਟ ਸ਼ੁਰੂ ਕਰਦੇ ਸਮੇਂ ਓਪਨਿੰਗ ਕੈਸ਼ ਭਰੋ ਅਤੇ ਕੈਸ਼ ਖਰਚ ਦਰਜ ਕਰੋ।',
        'ਬੰਦ ਕਰਦੇ ਸਮੇਂ ਗੱਲੇ ਦਾ ਕੈਸ਼ ਗਿਣੋ ਅਤੇ ਸਿਸਟਮ ਬੈਲੈਂਸ ਨਾਲ ਮਿਲਾਓ।',
        'ਘੱਟ ਜਾਂ ਵੱਧ ਕੈਸ਼ ਹੋਣ ਉੱਤੇ ਕਾਰਨ ਲਿਖ ਕੇ ਮੈਨੇਜਰ ਤੋਂ ਮਨਜ਼ੂਰ ਕਰਵਾਓ।',
      ],
    ),
  ),
  '/feedback': ScreenGuideBundle(
    en: ScreenGuideContent(
      title: 'Guest Feedback',
      why: 'Collects 1–5 star ratings via QR and alerts managers fast on low scores.',
      howTo: [
        'Share the QR link after billing or checkout for quick ratings.',
        'Review recent comments and filter low-rating alerts first.',
        'Follow up with unhappy guests to recover trust immediately.',
      ],
    ),
    hi: ScreenGuideContent(
      title: 'मेहमान फ़ीडबैक',
      why: 'QR से 1–5 स्टार रेटिंग लेता है और कम रेटिंग पर मैनेजर को तुरंत अलर्ट देता है।',
      howTo: [
        'बिल या चेक-आउट के बाद QR लिंक मेहमान के साथ शेयर करें।',
        'नई टिप्पणियाँ पढ़ें और पहले कम रेटिंग वाले अलर्ट देखें।',
        'नाराज़ मेहमान से तुरंत संपर्क करके समस्या हल करें।',
      ],
    ),
    pa: ScreenGuideContent(
      title: 'ਮਹਿਮਾਨ ਫੀਡਬੈਕ',
      why: 'QR ਰਾਹੀਂ 1–5 ਸਟਾਰ ਰੇਟਿੰਗ ਲੈਂਦਾ ਹੈ ਅਤੇ ਘੱਟ ਰੇਟਿੰਗ ਉੱਤੇ ਮੈਨੇਜਰ ਨੂੰ ਅਲਰਟ ਕਰਦਾ ਹੈ।',
      howTo: [
        'ਬਿਲ ਜਾਂ ਚੈੱਕ-ਆਊਟ ਤੋਂ ਬਾਅਦ QR ਲਿੰਕ ਮਹਿਮਾਨ ਨਾਲ ਸਾਂਝਾ ਕਰੋ।',
        'ਨਵੀਆਂ ਟਿੱਪਣੀਆਂ ਪੜ੍ਹੋ ਅਤੇ ਪਹਿਲਾਂ ਘੱਟ ਰੇਟਿੰਗ ਵਾਲੇ ਅਲਰਟ ਵੇਖੋ।',
        'ਨਾਰਾਜ਼ ਮਹਿਮਾਨ ਨਾਲ ਤੁਰੰਤ ਗੱਲ ਕਰਕੇ ਸਮੱਸਿਆ ਹੱਲ ਕਰੋ।',
      ],
    ),
  ),
};

const ScreenGuideBundle _poListGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'Purchase Orders',
    why: 'Controls stock buying by tracking every vendor order from draft to delivery.',
    howTo: [
      'Create a PO with supplier, items, quantities, and agreed rates.',
      'Check Pending or Approved tags to follow up on deliveries.',
      'Tap any PO to open its details or mark stock received.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'खरीद ऑर्डर (PO)',
    why: 'वेंडर से सामान मँगाने का पूरा हिसाब ड्राफ्ट से डिलीवरी तक साफ रखता है।',
    howTo: [
      'सप्लायर, सामान, मात्रा और तय रेट भरकर नया PO बनाएँ।',
      'पेंडिंग या अप्रूव्ड स्टेटस देखकर डिलीवरी फॉलो-अप करें।',
      'विवरण देखने या सामान रिसीव करने के लिए PO खोलें।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'ਖ਼ਰੀਦ ਆਰਡਰ (PO)',
    why: 'ਵੈਂਡਰ ਤੋਂ ਸਮਾਨ ਮੰਗਵਾਉਣ ਦਾ ਪੂਰਾ ਹਿਸਾਬ ਡਰਾਫ਼ਟ ਤੋਂ ਡਿਲੀਵਰੀ ਤੱਕ ਸਾਫ਼ ਰੱਖਦਾ ਹੈ।',
    howTo: [
      'ਸਪਲਾਇਰ, ਸਮਾਨ, ਮਾਤਰਾ ਅਤੇ ਤੈਅ ਰੇਟ ਭਰ ਕੇ ਨਵਾਂ PO ਬਣਾਓ।',
      'ਪੈਂਡਿੰਗ ਜਾਂ ਮਨਜ਼ੂਰ ਸਥਿਤੀ ਵੇਖ ਕੇ ਡਿਲੀਵਰੀ ਪੁੱਛੋ।',
      'ਵੇਰਵਾ ਵੇਖਣ ਜਾਂ ਸਮਾਨ ਰਿਸੀਵ ਕਰਨ ਲਈ PO ਖੋਲ੍ਹੋ।',
    ],
  ),
);

const ScreenGuideBundle _poDetailGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'PO Detail',
    why: 'Lets you verify ordered items, prices, and approval status before goods arrive.',
    howTo: [
      'Check every item quantity and rate against the vendor quote.',
      'Approve or update the PO status before sharing it.',
      'Tap Receive Goods when the truck arrives to log a GRN.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'PO विवरण',
    why: 'सामान आने से पहले ऑर्डर मात्रा, दाम और मंज़ूरी की जाँच के लिए है।',
    howTo: [
      'हर आइटम की मात्रा और रेट वेंडर कोटेशन से मिला लें।',
      'आगे भेजने से पहले PO को मंज़ूर या अपडेट करें।',
      'सामान पहुँचने पर GRN बनाने के लिए रिसीव गुड्स दबाएँ।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'PO ਵੇਰਵਾ',
    why: 'ਸਮਾਨ ਆਉਣ ਤੋਂ ਪਹਿਲਾਂ ਆਰਡਰ ਮਾਤਰਾ, ਰੇਟ ਅਤੇ ਮਨਜ਼ੂਰੀ ਦੀ ਜਾਂਚ ਲਈ ਹੈ।',
    howTo: [
      'ਹਰ ਆਈਟਮ ਦੀ ਮਾਤਰਾ ਅਤੇ ਰੇਟ ਵੈਂਡਰ ਕੋਟੇਸ਼ਨ ਨਾਲ ਮਿਲਾਓ।',
      'ਅੱਗੇ ਭੇਜਣ ਤੋਂ ਪਹਿਲਾਂ PO ਨੂੰ ਮਨਜ਼ੂਰ ਜਾਂ ਅੱਪਡੇਟ ਕਰੋ।',
      'ਸਮਾਨ ਪਹੁੰਚਣ ਉੱਤੇ GRN ਬਣਾਉਣ ਲਈ ਰਿਸੀਵ ਗੁੱਡਜ਼ ਦਬਾਓ।',
    ],
  ),
);

const ScreenGuideBundle _receiveGoodsGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'Receive Goods',
    why: 'Verifies physical deliveries with photo proof and quality checks before adding stock.',
    howTo: [
      'Select the approved Purchase Order (PO) for the arriving delivery.',
      'Click real photos of the vendor bill and delivered goods with the camera.',
      'Enter actual received quantity and mark QC pass or fail before saving to stock.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'सामान रिसीव करें',
    why: 'स्टॉक में जोड़ने से पहले असली फोटो और क्वालिटी जाँच के साथ डिलीवरी पक्की करता है।',
    howTo: [
      'पहले उस डिलीवरी का अप्रूव्ड खरीद ऑर्डर (PO) चुनें।',
      'कैमरे से वेंडर बिल और आए हुए सामान की असली फोटो खींचें।',
      'स्टॉक में सेव करने से पहले सही मिली मात्रा भरें और QC पास या फेल चुनें।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'ਸਮਾਨ ਰਿਸੀਵ ਕਰੋ',
    why: 'ਸਟਾਕ ਵਿੱਚ ਜੋੜਨ ਤੋਂ ਪਹਿਲਾਂ ਅਸਲੀ ਫੋਟੋ ਅਤੇ ਕੁਆਲਿਟੀ ਜਾਂਚ ਨਾਲ ਡਿਲੀਵਰੀ ਪੱਕੀ ਕਰਦਾ ਹੈ।',
    howTo: [
      'ਪਹਿਲਾਂ ਆਈ ਡਿਲੀਵਰੀ ਦਾ ਮਨਜ਼ੂਰ ਖ਼ਰੀਦ ਆਰਡਰ (PO) ਚੁਣੋ।',
      'ਕੈਮਰੇ ਨਾਲ ਵੈਂਡਰ ਬਿਲ ਅਤੇ ਆਏ ਸਮਾਨ ਦੀਆਂ ਅਸਲੀ ਫੋਟੋਆਂ ਖਿੱਚੋ।',
      'ਸਟਾਕ ਵਿੱਚ ਸੇਵ ਕਰਨ ਤੋਂ ਪਹਿਲਾਂ ਅਸਲ ਮਿਲੀ ਮਾਤਰਾ ਭਰੋ ਅਤੇ QC ਪਾਸ ਜਾਂ ਫੇਲ ਚੁਣੋ।',
    ],
  ),
);

const ScreenGuideBundle _goodsReceiptGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'Receive Goods (GRN)',
    why: 'Updates live kitchen stock only with what physically arrived in good condition.',
    howTo: [
      'Match delivered items and weights against the vendor challan.',
      'Enter actual received quantity and note any damaged items.',
      'Confirm receipt to auto-update stock levels accurately.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'सामान प्राप्ति (GRN)',
    why: 'जो सामान सही हालत में वास्तव में आया है, केवल वही स्टॉक में जोड़ता है।',
    howTo: [
      'आए हुए सामान और वज़न को वेंडर बिल से मिलाएँ।',
      'असली मिली मात्रा भरें और खराब सामान नोट करें।',
      'पुष्टि करें ताकि स्टॉक अपने आप सही अपडेट हो जाए।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'ਸਮਾਨ ਪ੍ਰਾਪਤੀ (GRN)',
    why: 'ਜੋ ਸਮਾਨ ਸਹੀ ਹਾਲਤ ਵਿੱਚ ਅਸਲ ਵਿੱਚ ਆਇਆ ਹੈ, ਸਿਰਫ਼ ਉਹੀ ਸਟਾਕ ਵਿੱਚ ਜੋੜਦਾ ਹੈ।',
    howTo: [
      'ਆਏ ਸਮਾਨ ਅਤੇ ਵਜ਼ਨ ਨੂੰ ਵੈਂਡਰ ਬਿਲ ਨਾਲ ਮਿਲਾਓ।',
      'ਅਸਲ ਮਿਲੀ ਮਾਤਰਾ ਭਰੋ ਅਤੇ ਖਰਾਬ ਸਮਾਨ ਨੋਟ ਕਰੋ।',
      'ਪੁਸ਼ਟੀ ਕਰੋ ਤਾਂ ਜੋ ਸਟਾਕ ਆਪਣੇ ਆਪ ਸਹੀ ਅੱਪਡੇਟ ਹੋਵੇ।',
    ],
  ),
);

const ScreenGuideBundle _grnTrackingGuide = ScreenGuideBundle(
  en: ScreenGuideContent(
    title: 'GRN Tracking & History',
    why: 'Keeps a complete proof trail of every stock delivery for bill matching.',
    howTo: [
      'Search past GRNs by supplier, date, or PO number.',
      'Check pending vs completed receipts for short deliveries.',
      'Compare GRN totals with vendor invoices before paying.',
    ],
  ),
  hi: ScreenGuideContent(
    title: 'GRN ट्रैकिंग और इतिहास',
    why: 'पेमेंट से पहले हर डिलीवरी का पक्का रिकॉर्ड और बिल मिलान यहाँ मिलता है।',
    howTo: [
      'सप्लायर, तारीख या PO नंबर से पुराना GRN खोजें।',
      'अधूरी डिलीवरी देखने के लिए पेंडिंग रसीद जाँचें।',
      'पेमेंट करने से पहले GRN और वेंडर बिल मिला लें।',
    ],
  ),
  pa: ScreenGuideContent(
    title: 'GRN ਟ੍ਰੈਕਿੰਗ ਅਤੇ ਇਤਿਹਾਸ',
    why: 'ਭੁਗਤਾਨ ਤੋਂ ਪਹਿਲਾਂ ਹਰ ਡਿਲੀਵਰੀ ਦਾ ਪੱਕਾ ਰਿਕਾਰਡ ਅਤੇ ਬਿਲ ਮਿਲਾਨ ਇੱਥੇ ਮਿਲਦਾ ਹੈ।',
    howTo: [
      'ਸਪਲਾਇਰ, ਤਰੀਕ ਜਾਂ PO ਨੰਬਰ ਨਾਲ ਪੁਰਾਣਾ GRN ਲੱਭੋ।',
      'ਅਧੂਰੀ ਡਿਲੀਵਰੀ ਵੇਖਣ ਲਈ ਪੈਂਡਿੰਗ ਰਸੀਦ ਚੈੱਕ ਕਰੋ।',
      'ਭੁਗਤਾਨ ਤੋਂ ਪਹਿਲਾਂ GRN ਅਤੇ ਵੈਂਡਰ ਬਿਲ ਮਿਲਾਓ।',
    ],
  ),
);

const Map<String, ScreenGuideBundle> _segmentGuides = {
  'receive-goods': _receiveGoodsGuide,
  'goods-receiving': _receiveGoodsGuide,
  'receive': _receiveGoodsGuide,
  'receiving': _receiveGoodsGuide,
  '/po/': _poDetailGuide,
  'purchase-orders': _poListGuide,
  'goods-receipt': _goodsReceiptGuide,
  'grn-tracking': _grnTrackingGuide,
  'grn-history': _grnTrackingGuide,
};
