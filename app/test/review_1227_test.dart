import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 사용자 관점 리뷰 12/27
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

  Future<void> openApp(WidgetTester tester, {int tab = 0}) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    demo.tab = tab;
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    if (findText(text).evaluate().isEmpty) {
      await tester.dragUntilVisible(findText(text), find.byType(Scrollable).last, const Offset(0, -300));
    }
    await tester.ensureVisible(findText(text).last);
    await tester.pumpAndSettle();
    await tester.tap(findText(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String label, String value) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), value);
    await tester.pumpAndSettle();
  }

  void fillBody() {
    demo.sex = '여';
    demo.height = '165';
    demo.age = '35';
    demo.weight = '60';
    demo.calorieCalculated = true;
  }

  Future<void> back(WidgetTester tester) async {
    demoNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
  }

  testWidgets('#1 다시 계산하다 틀린 값으로 뒤로 가면 들어오기 전 값으로 돌아간다', (tester) async {
    demo.logout();
    fillBody();
    final target = demo.tdee.target;
    await openApp(tester);
    demoNavigatorKey.currentState!.pushNamed(Routes.body);
    await tester.pumpAndSettle();
    await type(tester, '나이 (만)', '15');
    await type(tester, '몸무게 (kg)', '');
    await back(tester);
    expect((demo.age, demo.weight, demo.tdee.target), ('35', '60', target));
    // 맞는 값으로 고쳤으면 그대로 둔다
    demoNavigatorKey.currentState!.pushNamed(Routes.body);
    await tester.pumpAndSettle();
    await type(tester, '몸무게 (kg)', '62');
    await back(tester);
    expect(demo.weight, '62');
  });

  testWidgets('#1 처음 계산한 뒤 되돌아와 지워도 돌아가고, 그사이 고른 운동 조건은 남는다', (tester) async {
    demo.logout();
    fillBody();
    demo.calorieCalculated = false;
    await openApp(tester);
    demoNavigatorKey.currentState!.pushNamed(Routes.body);
    await tester.pumpAndSettle();
    await tap(tester, '다음');
    expect(findText('2 / 3단계'), findsOneWidget);
    demo.update(() {
      demo.place = '집';
      demo.calorieCalculated = true;
    });
    await tester.pumpAndSettle();
    await back(tester);
    await type(tester, '나이 (만)', '15');
    await back(tester);
    expect((demo.age, demo.place), ('35', '집'));
  });

  testWidgets('#1 저장된 몸 정보가 틀렸으면 루틴을 만들지 않고 몸 정보부터 확인한다', (tester) async {
    fillBody();
    demo.age = '15';
    demo.planOutdated = true;
    await openApp(tester, tab: 1);
    await tap(tester, '새로 만들기');
    expect(findText('기간 선택'), findsNothing);
    expect(findText('1 / 3단계'), findsOneWidget);
    expect(findTextContaining('만 19세 이상만'), findsWidgets);
  });
}
