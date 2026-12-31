import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';

/// Lightweight, zero-dependency string catalog for [AppLanguage].
class AppStrings {
  const AppStrings._();

  /// Safely reads the active [AppLanguage] from [AppLanguageCubit], falling
  /// back to [AppLanguage.en] when no provider is present in [context].
  static AppLanguage langOf(BuildContext context) {
    try {
      return context.watch<AppLanguageCubit>().state;
    } on ProviderNotFoundException {
      return AppLanguage.en;
    }
  }

  /// Returns the localized string for [key] in [lang], falling back to English
  /// or [key] itself when missing.
  static String t(AppLanguage lang, String key) {
    final entry = _strings[key];
    if (entry == null) return key;
    return switch (lang) {
      AppLanguage.en => entry.$1,
      AppLanguage.hi => entry.$2,
      AppLanguage.pa => entry.$3,
    };
  }

  static const Map<String, (String en, String hi, String pa)> _strings = {
    // Common
    'all': ('All', 'सभी', 'ਸਾਰੇ'),
    'retry': ('Retry', 'पुनः प्रयास करें', 'ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ'),
    'loading': ('Loading...', 'लोड हो रहा है...', 'ਲੋਡ ਹੋ ਰਿਹਾ ਹੈ...'),
    'cancel': ('Cancel', 'रद्द करें', 'ਰੱਦ ਕਰੋ'),
    'save': ('Save', 'सहेजें', 'ਸੰਭਾਲੋ'),
    'close': ('Close', 'बंद करें', 'ਬੰਦ ਕਰੋ'),
    'clear': ('Clear', 'हटाएं', 'ਸਾਫ਼ ਕਰੋ'),
    'clearFilters': ('Clear Filters', 'फ़िल्टर हटाएं', 'ਫਿਲਟਰ ਹਟਾਓ'),
    'filteredBy': ('Filtered by', 'फ़िल्टर', 'ਫਿਲਟਰ'),
    'day': ('day', 'दिन', 'ਦਿਨ'),
    'days': ('days', 'दिन', 'ਦਿਨ'),

    // Tables
    'tablesTitle': ('Table Management', 'टेबल प्रबंधन', 'ਟੇਬਲ ਪ੍ਰਬੰਧਨ'),
    'available': ('Available', 'उपलब्ध', 'ਉਪਲਬਧ'),
    'occupied': ('Occupied', 'व्यस्त', 'ਰੁੱਝਿਆ'),
    'billed': ('Billed', 'बिल बना', 'ਬਿੱਲ ਬਣਿਆ'),
    'cleaning': ('Cleaning', 'सफाई', 'ਸਫ਼ਾਈ'),
    'reserved': ('Reserved', 'आरक्षित', 'ਰਾਖਵਾਂ'),
    'ready': ('Ready', 'तैयार', 'ਤਿਆਰ'),
    'transferTable': ('Transfer Table', 'टेबल बदलें', 'ਟੇਬਲ ਬਦਲੋ'),
    'markClean': ('Mark Clean', 'साफ़ चिह्नित करें', 'ਸਾਫ਼ ਮਾਰਕ ਕਰੋ'),
    'markServed': ('Mark Served', 'परोसा हुआ चिह्नित करें', 'ਪਰੋਸਿਆ ਮਾਰਕ ਕਰੋ'),
    'addRound': ('Add Round', 'और आइटम जोड़ें', 'ਹੋਰ ਆਈਟਮ ਜੋੜੋ'),
    'viewOrders': ('View Orders', 'ऑर्डर देखें', 'ਆਰਡਰ ਵੇਖੋ'),

    // Order Taking
    'newOrder': ('New Order', 'नया ऑर्डर', 'ਨਵਾਂ ਆਰਡਰ'),
    'searchMenu': ('Search menu...', 'मेनू खोजें...', 'ਮੀਨੂ ਖੋਜੋ...'),
    'noItemsFound': ('No items found', 'कोई आइटम नहीं मिला', 'ਕੋਈ ਆਈਟਮ ਨਹੀਂ ਮਿਲੀ'),
    'addToCart': ('Add to Cart', 'कार्ट में जोड़ें', 'ਕਾਰਟ ਵਿੱਚ ਜੋੜੋ'),
    'sendOrder': ('Send Order', 'ऑर्डर भेजें', 'ਆਰਡਰ ਭੇਜੋ'),
    'tablesShortcut': ('Tables', 'टेबल', 'ਟੇਬਲ'),

    // Kitchen KDS
    'kitchenTitle': ('Kitchen KDS', 'किचन KDS', 'ਰਸੋਈ KDS'),
    'starters': ('Starters', 'स्टार्टर', 'ਸਟਾਰਟਰ'),
    'mains': ('Mains', 'मेन कोर्स', 'ਮੇਨ ਕੋਰਸ'),
    'drinks': ('Drinks', 'ड्रिंक्स', 'ਡ੍ਰਿੰਕਸ'),
    'desserts': ('Desserts', 'मिठाई', 'ਮਿਠਾਈਆਂ'),
    'noActiveTickets': (
      'No active kitchen orders.',
      'कोई सक्रिय किचन ऑर्डर नहीं है।',
      'ਕੋਈ ਸਰਗਰਮ ਰਸੋਈ ਆਰਡਰ ਨਹੀਂ ਹੈ।',
    ),

    // Inventory
    'inventoryTitle': ('Inventory', 'इन्वेंटरी', 'ਇਨਵੈਂਟਰੀ'),
    'searchInventory': (
      'Search inventory...',
      'इन्वेंटरी खोजें...',
      'ਇਨਵੈਂਟਰੀ ਖੋਜੋ...',
    ),
    'lowStockAlerts': ('Low Stock Alerts', 'कम स्टॉक अलर्ट', 'ਘੱਟ ਸਟਾਕ ਅਲਰਟ'),
    'reorderAll': ('Reorder All', 'सभी पुनः ऑर्डर करें', 'ਸਭ ਦੁਬਾਰਾ ਆਰਡਰ ਕਰੋ'),
    'reorder': ('Reorder', 'पुनः ऑर्डर', 'ਦੁਬਾਰਾ ਆਰਡਰ'),
    'allItems': ('All Items', 'सभी आइटम', 'ਸਾਰੀਆਂ ਆਈਟਮਾਂ'),
    'orders': ('Orders', 'ऑर्डर', 'ਆਰਡਰ'),
    'receive': ('Receive', 'प्राप्त करें', 'ਪ੍ਰਾਪਤ ਕਰੋ'),
    'add': ('Add', 'जोड़ें', 'ਜੋੜੋ'),
    'grn': ('GRN', 'GRN', 'GRN'),

    // Events
    'eventsTitle': ('Event Management', 'इवेंट प्रबंधन', 'ਇਵੈਂਟ ਪ੍ਰਬੰਧਨ'),
    'searchEvents': (
      'Search by event name, type, or guest...',
      'इवेंट नाम, प्रकार या मेहमान से खोजें...',
      'ਇਵੈਂਟ ਨਾਮ, ਕਿਸਮ ਜਾਂ ਮਹਿਮਾਨ ਨਾਲ ਖੋਜੋ...',
    ),
    'noEvents': (
      'No events scheduled',
      'कोई इवेंट निर्धारित नहीं है',
      'ਕੋਈ ਇਵੈਂਟ ਨਿਰਧਾਰਤ ਨਹੀਂ ਹੈ',
    ),
    'newEvent': ('New Event', 'नया इवेंट', 'ਨਵਾਂ ਇਵੈਂਟ'),

    // GRN Tracking
    'grnTracking': ('GRN Tracking', 'GRN ट्रैकिंग', 'GRN ਟਰੈਕਿੰਗ'),
    'searchGrn': (
      'Search GRN or vendor...',
      'GRN या विक्रेता खोजें...',
      'GRN ਜਾਂ ਵਿਕਰੇਤਾ ਖੋਜੋ...',
    ),
    'delayed': ('Delayed', 'विलंबित', 'ਦੇਰੀ'),
    'onTime': ('On Time', 'समय पर', 'ਸਮੇਂ ਸਿਰ'),
    'pending': ('Pending', 'लंबित', 'ਬਕਾਇਆ'),
    'received': ('Received', 'प्राप्त', 'ਪ੍ਰਾਪਤ'),
    'items': ('Items', 'आइटम', 'ਆਈਟਮਾਂ'),
    'receivedBy': ('Received By', 'प्राप्तकर्ता', 'ਪ੍ਰਾਪਤਕਰਤਾ'),
    'viewPo': ('View PO', 'PO देखें', 'PO ਵੇਖੋ'),
    'noGrnFound': ('No GRNs Found', 'कोई GRN नहीं मिला', 'ਕੋਈ GRN ਨਹੀਂ ਮਿਲਿਆ'),
    'noGrnYet': (
      'No goods have been received yet',
      'अभी तक कोई सामान प्राप्त नहीं हुआ है',
      'ਹਾਲੇ ਤੱਕ ਕੋਈ ਸਮਾਨ ਪ੍ਰਾਪਤ ਨਹੀਂ ਹੋਇਆ ਹੈ',
    ),
    'adjustSearchOrFilters': (
      'Try adjusting your search or filters',
      'अपनी खोज या फ़िल्टर बदलकर देखें',
      'ਆਪਣੀ ਖੋਜ ਜਾਂ ਫਿਲਟਰ ਬਦਲ ਕੇ ਵੇਖੋ',
    ),
    'failedToLoadGrns': (
      'Failed to Load GRNs',
      'GRN लोड करने में विफल',
      'GRN ਲੋਡ ਕਰਨ ਵਿੱਚ ਅਸਫਲ',
    ),
    'noVendor': ('No Vendor', 'कोई विक्रेता नहीं', 'ਕੋਈ ਵਿਕਰੇਤਾ ਨਹੀਂ'),
    'filterByDeliveryStatus': (
      'Filter by Delivery Status',
      'डिलीवरी स्थिति के अनुसार फ़िल्टर करें',
      'ਡਿਲੀਵਰੀ ਸਥਿਤੀ ਮੁਤਾਬਕ ਫਿਲਟਰ ਕਰੋ',
    ),
    'allGrns': ('All GRNs', 'सभी GRN', 'ਸਾਰੇ GRN'),

    // Shift Closing
    'shiftClosing': ('Shift Closing', 'शिफ्ट क्लोजिंग', 'ਸ਼ਿਫਟ ਕਲੋਜ਼ਿੰਗ'),
    'startShift': ('Start Shift', 'शिफ्ट शुरू करें', 'ਸ਼ਿਫਟ ਸ਼ੁਰੂ ਕਰੋ'),
    'closeShift': ('Close Shift', 'शिफ्ट बंद करें', 'ਸ਼ਿਫਟ ਬੰਦ ਕਰੋ'),
    'openingCash': ('Opening Cash', 'ओपनिंग कैश', 'ਓਪਨਿੰਗ ਕੈਸ਼'),
    'cashSales': ('Cash Sales', 'नकद बिक्री', 'ਨਕਦ ਵਿਕਰੀ'),
    'cashRefunds': ('Cash Refunds', 'नकद रिफंड', 'ਨਕਦ ਰਿਫੰਡ'),
    'cashExpenses': ('Cash Expenses', 'नकद खर्च', 'ਨਕਦ ਖਰਚੇ'),
    'expectedDrawer': ('Expected Drawer', 'अपेक्षित कैश', 'ਅਨੁਮਾਨਿਤ ਕੈਸ਼'),
    'actualCash': ('Actual Cash', 'वास्तविक कैश', 'ਅਸਲ ਕੈਸ਼'),
    'variance': ('Variance', 'अंतर', 'ਫ਼ਰਕ'),

    // Guest Feedback
    'guestFeedback': ('Guest Feedback', 'मेहमान फीडबैक', 'ਮਹਿਮਾਨ ਫੀਡਬੈਕ'),
    'guestReviews': ('Guest Reviews', 'मेहमान समीक्षाएं', 'ਮਹਿਮਾਨ ਸਮੀਖਿਆਵਾਂ'),
    'copyFeedbackLink': (
      'Copy Feedback Link',
      'फीडबैक लिंक कॉपी करें',
      'ਫੀਡਬੈਕ ਲਿੰਕ ਕਾਪੀ ਕਰੋ',
    ),

    // Food Costing
    'foodCosting': ('Food Costing', 'फूड कॉस्टिंग', 'ਫੂਡ ਕਾਸਟਿੰਗ'),
    'searchDishes': ('Search dishes...', 'व्यंजन खोजें...', 'ਪਕਵਾਨ ਖੋਜੋ...'),

    // Reservations
    'reservationsTitle': ('Reservations', 'रिज़र्वेशन', 'ਰਿਜ਼ਰਵੇਸ਼ਨ'),
    'reserveTable': ('Reserve Table', 'टेबल आरक्षित करें', 'ਟੇਬਲ ਬੁੱਕ ਕਰੋ'),
    'seatGuest': ('Seat Guest', 'मेहमान बैठाएं', 'ਮਹਿਮਾਨ ਬਿਠਾਓ'),
  };
}
