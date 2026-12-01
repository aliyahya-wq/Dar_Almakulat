import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dar_almakulat/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const DarAlmakulatApp());
    expect(find.text('دار المأكولات'), findsOneWidget);
    // إزالة الشجرة وانتظار انتهاء مؤقتات التهيئة الأولية
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 600));
  });
}
