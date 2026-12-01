import 'package:flutter/material.dart';

/// الهوية البصرية الموحدة لمنصة دار المأكولات
class AppBrand {
  AppBrand._();

  static const String name = 'دار المأكولات';
  static const String englishName = 'Dar Al-Makulat';
  static const String tagline = 'وصفات • كتب • فيديوهات • مجتمع الطهاة';
  static const String shortTagline = 'منصة الطهي التشاركي الأولى';
  static const String description =
      'دار المأكولات - منصة ومجتمع تفاعلي يجمع عشاق الطهي لمشاركة أشهى الوصفات المنزلية الأصيلة وكتب الطبخ.';

  /// نسخة PNG تُستخدم عند تضمين الشعار في مستندات PDF (لا يدعم WebP).
  static const String logoAsset = 'assets/images/logo1.png';

  /// نسخة WebP خفيفة تُستخدم في واجهات التطبيق (أقل من عُشر حجم PNG).
  static const String logoAssetWebp = 'assets/images/logo1.webp';

  // الألوان المستوحاة من الشعار الرسمي (الذهبي الملكي والأسود الفاخر)
  static const Color goldPrimary = Color(0xFFD4A24C);
  static const Color goldBright = Color(0xFFF3C669);
  static const Color goldDeep = Color(0xFF9E6B1E);
  static const Color obsidianBlack = Color(0xFF000000);
  static const Color obsidianWarm = Color(0xFF140F09);

  static const String copyright =
      'دار المأكولات © 2026 • صُنع بكل شغف لمجتمع الطهي العربي';
  static const String shortCopyright = 'دار المأكولات © 2026';
}
