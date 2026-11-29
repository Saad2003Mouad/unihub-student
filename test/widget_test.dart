import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unihub_student/core/services/offline_cache_service.dart';
import 'package:unihub_student/features/auth/presentation/login_screen.dart';

void main() {
  testWidgets('LoginScreen shows academic login and offline mode checkbox', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('UniHub Student'), findsOneWidget);
    expect(find.text('رقم القيد أو البريد الجامعي'), findsOneWidget);
    expect(find.text('الدخول بدون إنترنت (وضع أوفلاين)'), findsOneWidget);

    await tester.tap(find.text('الدخول بدون إنترنت (وضع أوفلاين)'));
    await tester.pump();
    expect(find.text('دخول بدون إنترنت'), findsOneWidget);
    expect(find.text('كلمة المرور (للتحقق من هويتك)'), findsOneWidget);
  });

  test('OfflineCacheService stores and retrieves cached student portal data', () async {
    SharedPreferences.setMockInitialValues({});
    await OfflineCacheService.instance.saveJson('portal_summary', {
      'status': true,
      'student': {'full_name': 'طالب تجريبي'},
    });

    final restored = await OfflineCacheService.instance.readMap('portal_summary');
    expect(restored?['status'], isTrue);
    expect((restored?['student'] as Map?)?['full_name'], equals('طالب تجريبي'));
  });
}
