import 'package:fitness_app/main.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 디자인 리뷰 12/27
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(() {
    demo.todayOverride = 0;
    demo.logout();
  });

  Future<void> openApp(WidgetTester tester, {int tab = 0}) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    demo.tab = tab;
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
  }

  ButtonKind kind(WidgetTester tester, String label) =>
      tester.widgetList<AppButton>(find.byType(AppButton)).singleWhere((b) => b.label == label).kind;

  testWidgets('#1 운동 시작이 보일 때는 기간 끝 띠의 버튼을 연하게 둔다', (tester) async {
    demo.planPeriodFrom = DateTime(demo.today.year, demo.today.month, demo.today.day - 7);
    await openApp(tester, tab: 1);
    expect(kind(tester, '새로 만들기'), ButtonKind.primary);
    demo.update(() => demo.tab = 2);
    await tester.pumpAndSettle();
    expect(findText('운동 시작'), findsOneWidget);
    expect((kind(tester, '새로 만들기'), kind(tester, '한 번 더 하기')), (ButtonKind.soft, ButtonKind.quiet));
    demo.update(() => demo.workoutDone = true);
    await tester.pumpAndSettle();
    expect(kind(tester, '새로 만들기'), ButtonKind.primary);
  });
}
