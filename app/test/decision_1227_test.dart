import 'package:fitness_app/main.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 결정 d1227-1 홈에서도 몸무게 숨기기, d1227-2 쉰 날은 식단·루틴 기간에서 빼기
void main() {
  final savedDate = demo.dateOverride;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(() {
    demo.dateOverride = savedDate;
    demo.logout();
  });

  testWidgets('d1227-1 몸무게를 숨기면 홈에서도 숫자가 안 보이고, 고칠 때만 보인다', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    demo.weightLogs = [WeightLog(demo.today.subtract(const Duration(days: 7)), 73), WeightLog(demo.today, 72)];
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
    expect(findTextContaining('72kg'), findsOneWidget);
    demo.update(() => demo.hideWeightChart = true);
    await tester.pumpAndSettle();
    expect(findTextContaining('kg'), findsNothing);
    expect(findText('완료'), findsOneWidget);
    await tester.tap(findText('이번 주 몸무게 기록'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '72'), findsOneWidget);
  });

  test('d1227-2 쉬는 중에는 기간이 끝났다고 알리지 않고, 쉰 날만큼 뒤에 알린다', () {
    demo.planPeriod = '일주일';
    demo.planPeriodFrom = DateTime(2026, 12, 1);
    demo.dateOverride = DateTime(2026, 12, 3);
    demo.setRestMode(true);
    demo.dateOverride = DateTime(2026, 12, 8);
    expect(demo.planPeriodEnded, isFalse, reason: '쉬는 중');
    demo.setRestMode(false);
    expect((demo.planPeriodFrom, demo.planPeriodEnded), (DateTime(2026, 12, 6), false));
    demo.dateOverride = DateTime(2026, 12, 13);
    expect(demo.planPeriodEnded, isTrue, reason: '5일 쉬었으니 5일 뒤');
  });

  test('d1227-2 같은 날 켰다 끄거나, 쉬는 중에 새로 만든 앞의 날은 빼지 않는다', () {
    demo.dateOverride = DateTime(2026, 12, 3);
    demo.planPeriodFrom = DateTime(2026, 12, 1);
    demo.setRestMode(true);
    demo.setRestMode(false);
    expect(demo.planPeriodFrom, DateTime(2026, 12, 1));
    demo.setRestMode(true);
    demo.planPeriodFrom = DateTime(2026, 12, 5);
    demo.dateOverride = DateTime(2026, 12, 6);
    demo.setRestMode(false);
    expect(demo.planPeriodFrom, DateTime(2026, 12, 6));
  });

  test('d1227-2 7일이 지나 저절로 꺼져도 쉰 7일만 뺀다', () async {
    demo.dateOverride = DateTime(2026, 12, 3);
    demo.planPeriodFrom = DateTime(2026, 12, 1);
    demo.setRestMode(true);
    await demo.save();
    demo.dateOverride = DateTime(2026, 12, 14);
    await demo.load();
    expect((demo.restMode, demo.planPeriodFrom), (false, DateTime(2026, 12, 8)));
    await demo.save();
    await demo.load();
    expect(demo.planPeriodFrom, DateTime(2026, 12, 8), reason: '다시 열어도 또 밀리지 않는다');
  });
}
