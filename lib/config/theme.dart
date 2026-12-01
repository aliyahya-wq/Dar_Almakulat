import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ═══ الهوية اللونية العصرية لمجتمع مشاركة الطعام (Warm Culinary Palette) ═══
  // البرتقالي الدافئ العصري - يرمز لحرارة الطهي، كرم الضيافة ومشاركة الطعام
  static const Color primaryOrange = Color(0xFFE8590C);
  static const Color primaryOrangeLight = Color(0xFFF97316);
  static const Color primaryOrangeDark = Color(0xFFC2410C);
  static const Color primaryOrangeSoft = Color(0xFFFFF2EB);

  // الأخضر النضر - للأعشاب والمكونات الطازجة وعلامات التوثيق
  static const Color freshGreen = Color(0xFF16A34A);
  static const Color oliveGreen = freshGreen;
  static const Color oliveGreenLight = Color(0xFF22C55E);
  static const Color oliveGreenDark = Color(0xFF15803D);

  // ─── الخلفيات النقية والأسطح العصرية ───
  static const Color backgroundLight = Color(0xFFF8F9FA);  // خلفية ناصعة مريحة للعين تبرز صور الأطباق
  static const Color backgroundDark = Color(0xFF121214);
  static const Color surfaceLight = Color(0xFFFFFFFF);      // أبيض نقي للبطاقات
  static const Color surfaceDark = Color(0xFF1E1E22);

  // ─── النصوص الفخمة عالية التباين ───
  static const Color textPrimaryLight = Color(0xFF18181B);  // أسود رُستيك دافئ فخم
  static const Color textSecondaryLight = Color(0xFF71717A); // رمادي هادئ وأنيق
  static const Color textPrimaryDark = Color(0xFFFAFAFA);
  static const Color textSecondaryDark = Color(0xFFA1A1AA);
  static const Color espressoSurface = textPrimaryLight;
  static const Color sandBorder = Color(0xFFE4E4E7);

  // توحيد الهوية وإلغاء تضارب الألوان القديمة (الأخضر مع البرتقالي مع البني)
  static const Color primaryGreen = primaryOrange;
  static const Color primaryGreenLight = primaryOrangeLight;
  static const Color primaryGreenDark = primaryOrangeDark;
  static const Color secondaryOrange = primaryOrange;
  static const Color secondaryOrangeLight = primaryOrangeLight;
  static const Color secondaryOrangeDark = primaryOrangeDark;

  // ─── ألوان الحالة ───
  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFFE8590C);

  // ─── درجات الصعوبة ───
  static const Color easyGreen = Color(0xFF16A34A);
  static const Color mediumOrange = Color(0xFFE8590C);
  static const Color hardRed = Color(0xFFDC2626);

  // ─── النجوم والتقييم ───
  static const Color starFilled = Color(0xFFF59E0B);
  static const Color starEmpty = Color(0xFFE4E4E7);

  // ─── الظلال الناعمة العصرية (Soft Ambient Shadows) ───
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 16,
          offset: const Offset(0, 4),
          spreadRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: primaryOrange.withValues(alpha: 0.30),
          blurRadius: 14,
          offset: const Offset(0, 5),
          spreadRadius: 0,
        ),
      ];

  static List<BoxShadow> get greenButtonShadow => buttonShadow;

  // ─── تدرج الخلفية الرئيسية ───
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFAFAFA), Color(0xFFF4F4F5)],
  );

  static LinearGradient backgroundGradientAdaptive(BuildContext context) {
    if (isDark(context)) {
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF141416), Color(0xFF0F0F11)],
      );
    }
    return backgroundGradient;
  }

  // ─── تدرج الطهي الدافئ (الأطباق ومشاركة الطعام) ───
  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF97316), Color(0xFFE8590C)],
  );

  static const LinearGradient oliveGradient = orangeGradient;

  // ─── نمط النص Cairo ───
  static TextStyle cairo({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    TextDecoration? decoration,
    TextDecorationStyle? decorationStyle,
    double? letterSpacing,
  }) {
    return GoogleFonts.cairo(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      decoration: decoration,
      decorationStyle: decorationStyle,
      letterSpacing: letterSpacing,
    );
  }

  // ═══ الثيم الفاتح ═══
  static ThemeData get lightTheme {
    final textTheme = GoogleFonts.cairoTextTheme().copyWith(
      displayLarge: GoogleFonts.cairo(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textPrimaryLight,
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textPrimaryLight,
      ),
      displaySmall: GoogleFonts.cairo(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: textPrimaryLight,
      ),
      headlineLarge: GoogleFonts.cairo(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textPrimaryLight,
      ),
      headlineMedium: GoogleFonts.cairo(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimaryLight,
      ),
      headlineSmall: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimaryLight,
      ),
      titleLarge: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimaryLight,
      ),
      titleMedium: GoogleFonts.cairo(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: textPrimaryLight,
      ),
      titleSmall: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textPrimaryLight,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 16,
        color: textPrimaryLight,
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 14,
        color: textPrimaryLight,
      ),
      bodySmall: GoogleFonts.cairo(
        fontSize: 12,
        color: textSecondaryLight,
      ),
      labelLarge: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      labelMedium: GoogleFonts.cairo(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondaryLight,
      ),
      labelSmall: GoogleFonts.cairo(
        fontSize: 10,
        color: textSecondaryLight,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      textTheme: textTheme,
      fontFamily: GoogleFonts.cairo().fontFamily,
      colorScheme: const ColorScheme.light(
        primary: primaryOrange,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFFFF2EB),
        onPrimaryContainer: primaryOrangeDark,
        secondary: freshGreen,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFDCFCE7),
        onSecondaryContainer: Color(0xFF15803D),
        surface: surfaceLight,
        onSurface: textPrimaryLight,
        error: error,
        onError: Colors.white,
        outline: Color(0xFFE4E4E7),
      ),
      scaffoldBackgroundColor: backgroundLight,
      // ─── AppBar العصرية ───
      appBarTheme: AppBarTheme(
        backgroundColor: primaryOrange,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      // ─── البطاقات العصرية ───
      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF4F4F5), width: 1),
        ),
      ),
      // ─── الأزرار الرئيسية ───
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          // حشو رأسي صغير كي يتّسع خط Cairo داخل الأزرار ذات الارتفاع الثابت
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      // ─── Outlined Buttons ───
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryOrange,
          side: const BorderSide(color: primaryOrange, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // ─── Text Buttons ───
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryOrange,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: const Size(48, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // ─── حقول الإدخال العصرية ───
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E4E7), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE4E4E7), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryOrange, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error, width: 2),
        ),
        labelStyle: GoogleFonts.cairo(
          color: textSecondaryLight,
          fontSize: 14,
        ),
        hintStyle: GoogleFonts.cairo(
          color: const Color(0xFFA1A1AA),
          fontSize: 14,
        ),
        prefixIconColor: primaryOrange,
        suffixIconColor: textSecondaryLight,
      ),
      // ─── شريط التنقل السفلي ───
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryOrange,
        unselectedItemColor: Color(0xFF71717A),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
      // ─── رقاقات التصنيفات (Chips) ───
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF4F4F5),
        selectedColor: primaryOrange,
        labelStyle: GoogleFonts.cairo(fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      // ─── FAB ───
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryOrange,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: CircleBorder(),
      ),
      // ─── الفواصل ───
      dividerTheme: const DividerThemeData(
        color: Color(0xFFF4F4F5),
        thickness: 1,
        space: 1,
      ),
      // ─── رسائل التنبيه (SnackBar) ───
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimaryLight,
        contentTextStyle: GoogleFonts.cairo(
          color: Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      // ─── مربعات الاختيار ───
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryOrange;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
        side: const BorderSide(color: Color(0xFFD4D4D8), width: 1.5),
      ),
      // ─── تلميحات الأزرار (Tooltips) ───
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E22),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: GoogleFonts.cairo(
          color: Colors.white,
          fontSize: 12,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    );
  }

  // ═══ الثيم الداكن ═══
  static ThemeData get darkTheme {
    final textTheme = GoogleFonts.cairoTextTheme(
      ThemeData.dark().textTheme,
    ).copyWith(
      displayLarge: GoogleFonts.cairo(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textPrimaryDark,
      ),
      displayMedium: GoogleFonts.cairo(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textPrimaryDark,
      ),
      displaySmall: GoogleFonts.cairo(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: textPrimaryDark,
      ),
      headlineLarge: GoogleFonts.cairo(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textPrimaryDark,
      ),
      headlineMedium: GoogleFonts.cairo(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: textPrimaryDark,
      ),
      headlineSmall: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimaryDark,
      ),
      titleLarge: GoogleFonts.cairo(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: textPrimaryDark,
      ),
      titleMedium: GoogleFonts.cairo(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: textPrimaryDark,
      ),
      titleSmall: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: textPrimaryDark,
      ),
      bodyLarge: GoogleFonts.cairo(
        fontSize: 16,
        color: textPrimaryDark,
      ),
      bodyMedium: GoogleFonts.cairo(
        fontSize: 14,
        color: textPrimaryDark,
      ),
      bodySmall: GoogleFonts.cairo(
        fontSize: 12,
        color: textSecondaryDark,
      ),
      labelLarge: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      labelMedium: GoogleFonts.cairo(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: textSecondaryDark,
      ),
      labelSmall: GoogleFonts.cairo(
        fontSize: 10,
        color: textSecondaryDark,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      textTheme: textTheme,
      fontFamily: GoogleFonts.cairo().fontFamily,
      colorScheme: const ColorScheme.dark(
        primary: primaryOrangeLight,
        onPrimary: Colors.white,
        primaryContainer: primaryOrangeDark,
        onPrimaryContainer: Colors.white,
        secondary: oliveGreenLight,
        onSecondary: Colors.white,
        secondaryContainer: oliveGreenDark,
        onSecondaryContainer: Colors.white,
        surface: surfaceDark,
        onSurface: textPrimaryDark,
        error: error,
        onError: Colors.white,
        outline: Color(0xFF614E3A),
      ),
      scaffoldBackgroundColor: backgroundDark,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceDark,
        foregroundColor: textPrimaryDark,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimaryDark,
        ),
        iconTheme: const IconThemeData(color: textPrimaryDark),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        shadowColor: Colors.black45,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2E2E35), width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrangeLight,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryOrangeLight,
          side: const BorderSide(color: primaryOrangeLight, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryOrangeLight,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: const Size(48, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1E1E22),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2E2E35)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2E2E35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryOrangeLight, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: GoogleFonts.cairo(
          color: const Color(0xFF71717A),
          fontSize: 14,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceDark,
        selectedItemColor: primaryOrangeLight,
        unselectedItemColor: const Color(0xFFA1A1AA),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle:
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF26262B),
        selectedColor: primaryOrangeLight,
        labelStyle: GoogleFonts.cairo(fontSize: 13, color: textPrimaryDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryOrangeLight,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: CircleBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF2E2E35),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF26262B),
        contentTextStyle: GoogleFonts.cairo(
          color: Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      // ─── تلميحات الأزرار (Tooltips) ───
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: const Color(0xFF26262B),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF383842)),
        ),
        textStyle: GoogleFonts.cairo(
          color: Colors.white,
          fontSize: 12,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    );
  }

  // ═══ دوال مساعدة وديناميكية للمظهرين الفاتح والداكن ═══

  /// هل الشاشة حالياً في المظهر الداكن
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// لون خلفية الشاشات الديناميكي
  static Color scaffoldBackground(BuildContext context) =>
      isDark(context) ? backgroundDark : backgroundLight;

  /// لون البطاقات والأسطح الديناميكي
  static Color cardColor(BuildContext context) =>
      isDark(context) ? surfaceDark : surfaceLight;

  /// لون الأسطح المرتفعة قليلاً أو الرمادية الفاتحة
  static Color surfaceRaised(BuildContext context) =>
      isDark(context) ? const Color(0xFF26262B) : const Color(0xFFF9F9FA);

  /// لون النصوص الأساسية
  static Color textPrimary(BuildContext context) =>
      isDark(context) ? textPrimaryDark : textPrimaryLight;

  /// لون النصوص الثانوية
  static Color textSecondary(BuildContext context) =>
      isDark(context) ? textSecondaryDark : textSecondaryLight;

  /// لون الحدود والفواصل
  static Color borderColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF2E2E35) : const Color(0xFFF1E7DF);

  /// لون تعبئة حقول الإدخال
  static Color inputFill(BuildContext context) =>
      isDark(context) ? const Color(0xFF1E1E22) : Colors.white;

  static Color getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'سهل':
      case 'easy':
        return easyGreen;
      case 'متوسط':
      case 'medium':
        return mediumOrange;
      case 'صعب':
      case 'hard':
        return hardRed;
      default:
        return mediumOrange;
    }
  }

  static String getDifficultyArabic(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 'سهل';
      case 'medium':
        return 'متوسط';
      case 'hard':
        return 'صعب';
      default:
        return difficulty;
    }
  }

  static IconData getDifficultyIcon(String difficulty) {
    switch (difficulty) {
      case 'easy':
      case 'سهل':
        return Icons.sentiment_satisfied_alt;
      case 'medium':
      case 'متوسط':
        return Icons.sentiment_neutral;
      case 'hard':
      case 'صعب':
        return Icons.sentiment_very_dissatisfied;
      default:
        return Icons.help_outline;
    }
  }
}
