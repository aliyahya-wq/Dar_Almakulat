/// نظام العملات المتكامل لمنصة "دار المأكولات"
/// يدعم جميع عملات الدول العربية وأبرز العملات العالمية، والعملة الافتراضية هي الريال اليمني (YER).
library;

class AppCurrency {
  final String code;
  final String nameAr;
  final String symbol;
  final String flag;

  const AppCurrency({
    required this.code,
    required this.nameAr,
    required this.symbol,
    required this.flag,
  });
}

class CurrencyService {
  /// العملة الافتراضية للمنصة
  static const String defaultCurrencyCode = 'YER';

  /// قائمة العملات المدعومة (الدول العربية + عملات غربية رئيسية)
  static const List<AppCurrency> currencies = [
    // 🇾🇪 العملة الافتراضية
    AppCurrency(
      code: 'YER',
      nameAr: 'ريال يمني',
      symbol: 'ر.ي',
      flag: '🇾🇪',
    ),
    // 🇸🇦 دول الخليج العربي
    AppCurrency(
      code: 'SAR',
      nameAr: 'ريال سعودي',
      symbol: 'ر.س',
      flag: '🇸🇦',
    ),
    AppCurrency(
      code: 'AED',
      nameAr: 'درهم إماراتي',
      symbol: 'د.إ',
      flag: '🇦🇪',
    ),
    AppCurrency(
      code: 'KWD',
      nameAr: 'دينار كويتي',
      symbol: 'د.ك',
      flag: '🇰🇼',
    ),
    AppCurrency(
      code: 'QAR',
      nameAr: 'ريال قطري',
      symbol: 'ر.ق',
      flag: '🇶🇦',
    ),
    AppCurrency(
      code: 'BHD',
      nameAr: 'دينار بحريني',
      symbol: 'د.ب',
      flag: '🇧🇭',
    ),
    AppCurrency(
      code: 'OMR',
      nameAr: 'ريال عماني',
      symbol: 'ر.ع',
      flag: '🇴🇲',
    ),
    // 🇪🇬 شمال أفريقيا والشرق الأوسط
    AppCurrency(
      code: 'EGP',
      nameAr: 'جنيه مصري',
      symbol: 'ج.م',
      flag: '🇪🇬',
    ),
    AppCurrency(
      code: 'JOD',
      nameAr: 'دينار أردني',
      symbol: 'د.أ',
      flag: '🇯🇴',
    ),
    AppCurrency(
      code: 'IQD',
      nameAr: 'دينار عراقي',
      symbol: 'د.ع',
      flag: '🇮🇶',
    ),
    AppCurrency(
      code: 'MAD',
      nameAr: 'درهم مغربي',
      symbol: 'د.م',
      flag: '🇲🇦',
    ),
    AppCurrency(
      code: 'DZD',
      nameAr: 'دينار جزائري',
      symbol: 'د.ج',
      flag: '🇩🇿',
    ),
    AppCurrency(
      code: 'TND',
      nameAr: 'دينار تونسي',
      symbol: 'د.ت',
      flag: '🇹🇳',
    ),
    AppCurrency(
      code: 'LBP',
      nameAr: 'ليرة لبنانية',
      symbol: 'ل.ل',
      flag: '🇱🇧',
    ),
    AppCurrency(
      code: 'SYP',
      nameAr: 'ليرة سورية',
      symbol: 'ل.س',
      flag: '🇸🇾',
    ),
    AppCurrency(
      code: 'SDG',
      nameAr: 'جنيه سوداني',
      symbol: 'ج.س',
      flag: '🇸🇩',
    ),
    // 🌍 عملات دولية رئيسية
    AppCurrency(
      code: 'USD',
      nameAr: 'دولار أمريكي',
      symbol: '\$',
      flag: '🇺🇸',
    ),
    AppCurrency(
      code: 'EUR',
      nameAr: 'يورو أوروبي',
      symbol: '€',
      flag: '🇪🇺',
    ),
    AppCurrency(
      code: 'GBP',
      nameAr: 'جنيه إسترليني',
      symbol: '£',
      flag: '🇬🇧',
    ),
  ];

  /// جلب معلومات العملة بالكود
  static AppCurrency getCurrency(String? code) {
    if (code == null || code.isEmpty) {
      return currencies.first; // YER
    }
    return currencies.firstWhere(
      (c) => c.code.toUpperCase() == code.toUpperCase(),
      orElse: () => currencies.first,
    );
  }

  /// رمز العملة (مثال: ر.ي)
  static String getSymbol(String? code) {
    return getCurrency(code).symbol;
  }

  /// تنسيق السعر مع رمز العملة
  static String format(double price, [String? currencyCode]) {
    final curr = getCurrency(currencyCode);
    final isWhole = price == price.roundToDouble();
    final formattedNum = isWhole
        ? price.toInt().toString().replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (m) => '${m[1]},',
            )
        : price.toStringAsFixed(2);

    return '$formattedNum ${curr.symbol}';
  }
}
