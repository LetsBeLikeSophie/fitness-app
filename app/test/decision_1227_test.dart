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
    expect(findTextContaining('72kg'), findsOneWidget);
  });
}
