import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dar_almakulat/config/admin_navigation.dart';
import 'package:dar_almakulat/config/routes.dart';
import 'package:dar_almakulat/config/theme.dart';
import 'package:dar_almakulat/providers/auth_provider.dart';
import 'package:dar_almakulat/providers/theme_provider.dart';
import 'package:dar_almakulat/widgets/admin/admin_shell.dart';
import 'package:dar_almakulat/widgets/admin/admin_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeProvider', () {
    test('يحمي الأوضاع الثلاثة ويحفظ الاختيار', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await provider.init();
      expect(provider.isSystem, isTrue);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.isDark, isTrue);
      expect(provider.themeModeNameArabic, 'الوضع الليلي');

      final reloaded = ThemeProvider();
      await reloaded.init();
      expect(reloaded.isDark, isTrue);

      await reloaded.setThemeMode(ThemeMode.light);
      final reloadedAgain = ThemeProvider();
      await reloadedAgain.init();
      expect(reloadedAgain.isLight, isTrue);

      await reloadedAgain.setThemeMode(ThemeMode.system);
      final systemAgain = ThemeProvider();
      await systemAgain.init();
      expect(systemAgain.isSystem, isTrue);
    });

    test('يهاجر المفتاح القديم darkMode', () async {
      SharedPreferences.setMockInitialValues({'darkMode': true});
      final provider = ThemeProvider();
      await provider.init();
      expect(provider.isDark, isTrue);

      SharedPreferences.setMockInitialValues({'darkMode': false});
      final lightProvider = ThemeProvider();
      await lightProvider.init();
      expect(lightProvider.isLight, isTrue);
    });
  });

  group('AdminThemeSelector', () {
    testWidgets('يعرض الأوضاع الثلاثة ويبدّل الوضع عند الاختيار',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final theme = ThemeProvider();
      await theme.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: theme,
          child: const MaterialApp(
            home: Scaffold(body: AdminThemeSelector(compact: false)),
          ),
        ),
      );

      expect(find.text('نهاري'), findsOneWidget);
      expect(find.text('ليلي'), findsOneWidget);
      expect(find.text('تلقائي'), findsOneWidget);

      await tester.tap(find.text('ليلي'));
      await tester.pumpAndSettle();
      expect(theme.isDark, isTrue);

      await tester.tap(find.text('تلقائي'));
      await tester.pumpAndSettle();
      expect(theme.isSystem, isTrue);
    });
  });

  group('AdminShell', () {
    testWidgets('أيقونات الشريط العلوي مرئية في الوضع النهاري', (tester) async {
      final auth = AuthProvider()..setDemoUser();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminShell(title: 'اختبار', child: SizedBox()),
          ),
        ),
      );

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.iconTheme?.color, AppTheme.textPrimaryLight);
      expect(appBar.iconTheme?.color, isNot(Colors.white));
    });
  });

  group('AdminNavigation', () {
    test('كل أقسام الإدارة لها هدف صالح ومعرّف فريد', () {
      final ids = <String>{};
      for (final item in AdminNavigation.items) {
        expect(item.id.isNotEmpty, isTrue);
        expect(ids.add(item.id), isTrue, reason: 'معرّر مكرر: ${item.id}');
        expect(item.hasTarget, isTrue, reason: 'لا يوجد هدف: ${item.id}');
        if (item.route != null) {
          expect(AppRoutes.routes.containsKey(item.route!), isTrue,
              reason: 'مسار غير مسجّل: ${item.route}');
        }
      }
    });

    test('كل صفحات الموقع العامة مسجّلة في خريطة المسارات', () {
      for (final page in AdminNavigation.publicPages) {
        expect(page.isPublicPage, isTrue);
        expect(page.route, isNotNull);
        expect(AppRoutes.routes.containsKey(page.route!), isTrue,
            reason: 'صفحة غير مسجّلة: ${page.route}');
      }
      expect(AdminNavigation.publicPages.length, greaterThan(10));
    });
  });
}
