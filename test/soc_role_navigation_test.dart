import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dar_almakulat/config/role_access.dart';
import 'package:dar_almakulat/config/routes.dart';
import 'package:dar_almakulat/config/soc_navigation.dart';
import 'package:dar_almakulat/models/user.dart';
import 'package:dar_almakulat/providers/auth_provider.dart';
import 'package:dar_almakulat/providers/theme_provider.dart';
import 'package:dar_almakulat/widgets/home/home_role_links.dart';
import 'package:dar_almakulat/widgets/soc/soc_shell.dart';
import 'package:dar_almakulat/widgets/soc/soc_widgets.dart';

UserModel _user(String role) => UserModel(
  id: 'test_$role',
  name: 'حساب اختبار',
  email: '$role@daralmakulat.com',
  phone: '+967770000000',
  role: role,
  createdAt: DateTime.now(),
);

Widget _withProviders({
  required String role,
  required Widget child,
  ThemeProvider? theme,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider()..setDemoUser(role: role),
      ),
      ChangeNotifierProvider<ThemeProvider>.value(
        value: theme ?? ThemeProvider(),
      ),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RoleAccess', () {
    test('المدير العام يصل للوحة الإدارة ومركز التحقيق معاً', () {
      for (final role in ['admin', 'super_admin']) {
        final user = _user(role);
        expect(canAccessAdminDashboard(user), isTrue, reason: role);
        expect(canAccessSoc(user), isTrue, reason: role);
        expect(isSecurityAccount(user), isFalse, reason: role);
      }
    });

    test('المدير الأمني والمحقق يصلان للـ SOC فقط دون لوحة الإدارة', () {
      for (final role in ['security_admin', 'security_investigator']) {
        final user = _user(role);
        expect(canAccessAdminDashboard(user), isFalse, reason: role);
        expect(canAccessSoc(user), isTrue, reason: role);
        expect(isSecurityAccount(user), isTrue, reason: role);
      }
    });

    test('المستخدم العادي والشيف لا يصلان لأي منطقة إدارية أو أمنية', () {
      for (final role in ['user', 'chef']) {
        final user = _user(role);
        expect(canAccessAdminDashboard(user), isFalse, reason: role);
        expect(canAccessSoc(user), isFalse, reason: role);
        expect(roleLabelArabic(user), isNot('مدير أمني'));
      }
    });

    test('التسمية العربية موحّدة حسب الدور', () {
      expect(roleLabelArabic(_user('security_admin')), 'مدير أمني');
      expect(
        roleLabelArabic(_user('security_investigator')),
        'محقق جنائي رقمي',
      );
      expect(roleLabelArabic(_user('super_admin')), 'مدير عام');
      expect(roleLabelArabic(_user('admin')), 'مدير نظام');
      expect(roleLabelArabic(null), 'ضيف');
    });
  });

  group('SocNavigation', () {
    test('15 قسماً بمعرّفات فريدة وثلاث فئات', () {
      expect(SocNavigation.sections.length, 15);
      final titles = <String>{};
      for (final section in SocNavigation.sections) {
        expect(titles.add(section.title), isTrue, reason: section.title);
        expect(SocNavigation.categories, contains(section.category));
      }
      expect(
        SocNavigation.categories
            .map((c) => SocNavigation.inCategory(c).length)
            .reduce((a, b) => a + b),
        15,
      );
    });
  });

  group('HomeRoleLinks', () {
    testWidgets('المدير العام يرى لوحة التحكم ومركز التحقيق', (tester) async {
      final routes = <String>[];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: HomeRoleLinks(user: _user('admin'), onNavigate: routes.add),
            ),
          ),
        ),
      );

      expect(find.text('الوصول الإداري والأمني'), findsOneWidget);
      expect(find.text('لوحة التحكم'), findsOneWidget);
      expect(find.text('مركز التحقيق الأمني'), findsOneWidget);

      await tester.tap(find.text('لوحة التحكم'));
      await tester.tap(find.text('مركز التحقيق الأمني'));
      expect(routes, [AppRoutes.adminDashboard, AppRoutes.socDashboard]);
    });

    testWidgets('المدير الأمني يرى مركز التحقيق فقط', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: HomeRoleLinks(
                user: _user('security_admin'),
                onNavigate: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('مركز التحقيق الأمني'), findsOneWidget);
      expect(find.text('لوحة التحكم'), findsNothing);
    });

    testWidgets('المستخدم العادي لا يرى روابط إدارية', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            home: Scaffold(
              body: HomeRoleLinks(user: _user('user'), onNavigate: (_) {}),
            ),
          ),
        ),
      );

      expect(find.text('الوصول الإداري والأمني'), findsNothing);
      expect(find.text('مركز التحقيق الأمني'), findsNothing);
    });
  });

  group('SocThemeSelector', () {
    testWidgets('يبدّل الأوضاع الثلاثة ويحفظ الاختيار', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final theme = ThemeProvider();
      await theme.init();

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: theme,
          child: const MaterialApp(
            home: Scaffold(body: SocThemeSelector(compact: false)),
          ),
        ),
      );

      expect(find.text('نهاري'), findsOneWidget);
      expect(find.text('ليلي'), findsOneWidget);
      expect(find.text('تلقائي'), findsOneWidget);

      await tester.tap(find.text('ليلي'));
      await tester.pumpAndSettle();
      expect(theme.isDark, isTrue);

      final reloaded = ThemeProvider();
      await reloaded.init();
      expect(reloaded.isDark, isTrue);

      await tester.tap(find.text('تلقائي'));
      await tester.pumpAndSettle();
      expect(theme.isSystem, isTrue);

      final systemReloaded = ThemeProvider();
      await systemReloaded.init();
      expect(systemReloaded.isSystem, isTrue);
    });
  });

  group('SocShell', () {
    void useDesktopSurface(WidgetTester tester) {
      tester.view.physicalSize = const Size(1400, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets('يمنع المستخدم غير المخوّل', (tester) async {
      await tester.pumpWidget(
        _withProviders(
          role: 'user',
          child: SocShell(
            currentIndex: 0,
            onNavigate: (_) {},
            threatLevel: 'منخفض',
            threatColor: Colors.green,
            child: const SizedBox(),
          ),
        ),
      );

      expect(find.text('منطقة أمنية مقيدة ومحمية'), findsOneWidget);
      expect(find.text(SocNavigation.sections.first.title), findsNothing);
    });

    testWidgets('يفتح مركز التحقيق للمحقق ويخفي رابط لوحة الإدارة', (
      tester,
    ) async {
      useDesktopSurface(tester);
      final navigated = <int>[];
      await tester.pumpWidget(
        _withProviders(
          role: 'security_investigator',
          child: SocShell(
            currentIndex: 0,
            onNavigate: navigated.add,
            threatLevel: 'متوسط',
            threatColor: Colors.orange,
            child: const SizedBox(),
          ),
        ),
      );

      expect(find.text(SocNavigation.sections.first.title), findsWidgets);
      expect(find.text('لوحة التحكم الإدارية'), findsNothing);
      expect(find.text('موقع المستخدمين'), findsOneWidget);

      await tester.tap(find.text(SocNavigation.sections[1].title).first);
      await tester.pumpAndSettle();
      expect(navigated, [SocNavigation.events]);
    });

    testWidgets('المدير العام يرى رابط لوحة الإدارة داخل الـ SOC', (
      tester,
    ) async {
      useDesktopSurface(tester);
      await tester.pumpWidget(
        _withProviders(
          role: 'admin',
          child: SocShell(
            currentIndex: 0,
            onNavigate: (_) {},
            threatLevel: 'منخفض',
            threatColor: Colors.green,
            child: const SizedBox(),
          ),
        ),
      );

      expect(find.text('لوحة التحكم الإدارية'), findsOneWidget);
    });
  });

  group('AppRoutes.home', () {
    testWidgets('navigateToHome يفتح الصفحة الرئيسية ويزيل المسارات السابقة', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AppRoutes.navigateToHome(context),
              child: const Text('الرئيسية'),
            ),
          ),
          routes: {
            AppRoutes.home: (_) =>
                const KeyedSubtree(key: Key('home-page'), child: SizedBox()),
          },
        ),
      );

      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-page')), findsOneWidget);
      expect(find.text('الرئيسية'), findsNothing);
    });
  });
}
