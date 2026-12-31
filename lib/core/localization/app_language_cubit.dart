import 'package:flutter_bloc/flutter_bloc.dart';

/// Supported UI and voice guide languages across the app.
enum AppLanguage {
  /// English (India).
  en(label: 'English', localeCode: 'en-IN'),

  /// Hindi (India).
  hi(label: 'हिन्दी', localeCode: 'hi-IN'),

  /// Punjabi (India).
  pa(label: 'ਪੰਜਾਬੀ', localeCode: 'pa-IN');

  const AppLanguage({required this.label, required this.localeCode});

  /// Native display name shown on language selector chips.
  final String label;

  /// BCP-47 locale tag used for Web Speech synthesis.
  final String localeCode;
}

/// Manages the active display and voice-guide language across the shell.
///
/// Defaults to [AppLanguage.en] for UI chrome while allowing instant runtime
/// switching to Hindi or Punjabi with zero extra dependencies.
class AppLanguageCubit extends Cubit<AppLanguage> {
  /// Creates an [AppLanguageCubit] starting at [initialLanguage].
  AppLanguageCubit({AppLanguage initialLanguage = AppLanguage.en})
      : super(initialLanguage);

  /// Updates the active application language.
  void setLanguage(AppLanguage language) {
    if (state != language) {
      emit(language);
    }
  }
}

/// Translates shell navigation labels into the selected [language].
String translateNavLabel(String englishLabel, AppLanguage language) {
  if (language == AppLanguage.en) return englishLabel;
  final entry = _navTranslations[englishLabel];
  if (entry == null) return englishLabel;
  return language == AppLanguage.hi ? entry.$1 : entry.$2;
}

/// Localized common dialog/shell strings for [language].
String translateShellText(String key, AppLanguage language) {
  final entry = _shellStrings[key];
  if (entry == null) return key;
  return switch (language) {
    AppLanguage.en => entry.$1,
    AppLanguage.hi => entry.$2,
    AppLanguage.pa => entry.$3,
  };
}

const Map<String, (String hi, String pa)> _navTranslations = {
  'Super Admin': ('सुपर एडमिन', 'ਸੁਪਰ ਐਡਮਿਨ'),
  'Owners': ('मालिक', 'ਮਾਲਕ'),
  'Dashboard': ('डैशबोर्ड', 'ਡੈਸ਼ਬੋਰਡ'),
  'Floor View': ('फ्लोर व्यू', 'ਫਲੋਰ ਵਿਊ'),
  'Tables': ('टेबल', 'ਟੇਬਲ'),
  'Staff': ('स्टाफ', 'ਸਟਾਫ਼'),
  'Customers': ('ग्राहक', 'ਗਾਹਕ'),
  'Rooms': ('कमरे', 'ਕਮਰੇ'),
  'Events': ('इवेंट', 'ਇਵੈਂਟ'),
  'Inventory': ('इन्वेंटरी', 'ਸਟਾਕ'),
  'Order': ('ऑर्डर', 'ਆਰਡਰ'),
  'Orders': ('ऑर्डर सूची', 'ਆਰਡਰ ਸੂਚੀ'),
  'Order History': ('ऑर्डर सूची', 'ਆਰਡਰ ਸੂਚੀ'),
  'Kitchen': ('किचन', 'ਰਸੋਈ'),
  'KDS': ('किचन', 'ਰਸੋਈ'),
  'KDS Performance': ('किचन रिपोर्ट', 'ਰਸੋਈ ਰਿਪੋਰਟ'),
  'Billing': ('बिलिंग', 'ਬਿਲਿੰਗ'),
  'Checklists': ('चेकलिस्ट', 'ਚੈੱਕਲਿਸਟ'),
  'My Tasks': ('मेरे काम', 'ਮੇਰੇ ਕੰਮ'),
  'Attendance': ('हाज़िरी', 'ਹਾਜ਼ਰੀ'),
  'Incidents': ('शिकायतें', 'ਸ਼ਿਕਾਇਤਾਂ'),
  'Performance': ('प्रदर्शन', 'ਕਾਰਗੁਜ਼ਾਰੀ'),
  'Audit Logs': ('ऑडिट लॉग', 'ਆਡਿਟ ਲਾਗ'),
  'Offers': ('ऑफ़र', 'ਆਫ਼ਰ'),
  'Loyalty': ('लॉयल्टी', 'ਲਾਇਲਟੀ'),
  'More': ('और', 'ਹੋਰ'),
  'Logout': ('लॉगआउट', 'ਲਾਗਆਊਟ'),
};

const Map<String, (String en, String hi, String pa)> _shellStrings = {
  'logoutTitle': ('Logout', 'लॉगआउट', 'ਲਾਗਆਊਟ'),
  'logoutMsg': (
    'Are you sure you want to logout?',
    'क्या आप वाकई लॉगआउट करना चाहते हैं?',
    'ਕੀ ਤੁਸੀਂ ਵਾਕਈ ਲਾਗਆਊਟ ਕਰਨਾ ਚਾਹੁੰਦੇ ਹੋ?',
  ),
  'noFeatures': (
    'Your role has no accessible features here.',
    'आपकी भूमिका के लिए यहाँ कोई सुविधा उपलब्ध नहीं है।',
    'ਤੁਹਾਡੀ ਭੂਮਿਕਾ ਲਈ ਇੱਥੇ ਕੋਈ ਸਹੂਲਤ ਉਪਲਬਧ ਨਹੀਂ ਹੈ।',
  ),
  'guideTooltip': ('Screen Guide & Voice', 'स्क्रीन गाइड और आवाज़', 'ਸਕਰੀਨ ਗਾਈਡ ਅਤੇ ਆਵਾਜ਼'),
  'whyNeeded': ('Why is this needed?', 'यह क्यों ज़रूरी है?', 'ਇਹ ਕਿਉਂ ਜ਼ਰੂਰੀ ਹੈ?'),
  'howToUse': ('How to use', 'कैसे इस्तेमाल करें', 'ਕਿਵੇਂ ਵਰਤਣਾ ਹੈ'),
  'playHindi': ('Play Hindi Voice Guide', 'हिन्दी आवाज़ में सुनें', 'ਹਿੰਦੀ ਆਵਾਜ਼ ਵਿੱਚ ਸੁਣੋ'),
  'playVoice': ('Play Voice Guide', 'आवाज़ में सुनें', 'ਆਵਾਜ਼ ਵਿੱਚ ਸੁਣੋ'),
  'stopVoice': ('Stop Audio', 'आवाज़ बंद करें', 'ਆਵਾਜ਼ ਬੰਦ ਕਰੋ'),
  'language': ('Language', 'भाषा', 'ਭਾਸ਼ਾ'),
};
