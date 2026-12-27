import 'package:fitness_app/config.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/widgets/common.dart';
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

  test('#2 쉬기 모드와 매일 알림은 앱을 다시 켜도 그대로이고, 로그아웃하면 처음으로 돌아간다', () async {
    demo.setRestMode(true);
    demo.pushOn = false;
    demo.pushTime = const TimeOfDay(hour: 21, minute: 5);
    await demo.save();
    demo.restMode = false;
    demo.pushOn = true;
    demo.pushTime = DemoState.defaultPushTime;
    await demo.load();
    expect((demo.restMode, demo.pushOn, demo.pushTime), (true, false, const TimeOfDay(hour: 21, minute: 5)));
    demo.logout();
    expect((demo.restMode, demo.restModeFrom, demo.pushOn, demo.pushTime), (false, null, true, DemoState.defaultPushTime));
  });

  testWidgets('#2 쉬기 모드는 7일이 지나면 꺼지고 홈에서 알린다', (tester) async {
    demo.dateOverride = DateTime(2026, 12, 1);
    demo.setRestMode(true);
    await demo.save();
    demo.dateOverride = DateTime(2026, 12, 7);
    await demo.load();
    expect((demo.restMode, demo.restModeExpired), (true, false), reason: '7일째까지는 쉰다');
    demo.dateOverride = DateTime(2026, 12, 8);
    await demo.load();
    expect((demo.restMode, demo.restModeExpired), (false, true));
    await openApp(tester);
    expect(findText('쉬기 모드가 끝났어요'), findsOneWidget);
    expect(findText('오늘의 작은 목표'), findsOneWidget);
    await tap(tester, '확인');
    expect(findText('쉬기 모드가 끝났어요'), findsNothing);
  });

  test('#2 앱을 켜 둔 채 날이 바뀌어도 기간이 지났으면 꺼진다', () {
    demo.setRestMode(true);
    demo.restModeFrom = DateTime(demo.today.year, demo.today.month, demo.today.day - 7);
    demo.stateDay = DateTime.now().subtract(const Duration(days: 1));
    demo.startNewDay();
    expect((demo.restMode, demo.restModeExpired), (false, true));
  });

  testWidgets('#3 몸무게만 조금 고치면 새로 만들지 묻지 않고, 많이 바뀌거나 다른 것도 바뀌면 묻는다', (tester) async {
    for (final (label, value, asks) in [('몸무게 (kg)', '71.8', false), ('몸무게 (kg)', '60', true), ('키 (cm)', '176', true)]) {
      demo.switchRole('user');
      demo.weight = '72';
      demo.height = '175';
      await openApp(tester);
      demoNavigatorKey.currentState!.pushNamed(Routes.body, arguments: 'edit');
      await tester.pumpAndSettle();
      await type(tester, label, value);
      await tap(tester, '저장하기');
      expect(findText('바뀐 조건으로 새로 만들까요?'), asks ? findsOneWidget : findsNothing, reason: '$label $value');
      if (asks) await tap(tester, '나중에');
      expect(findTextContaining('저장했어요'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('#4 무료 횟수를 다 썼으면 기간 끝 띠에서 한 번 더 하기가 진한 버튼이다', (tester) async {
    demo.planPeriodFrom = DateTime(demo.today.year, demo.today.month, demo.today.day - 7);
    await openApp(tester, tab: 1);
    ButtonKind kind(String label) => tester.widgetList<AppButton>(find.byType(AppButton)).singleWhere((b) => b.label == label).kind;
    expect((kind('한 번 더 하기'), kind('새로 만들기')), (ButtonKind.soft, ButtonKind.primary));
    demo.update(() => demo.aiUsed = AppConfig.freeMonthlyAiLimit);
    await tester.pumpAndSettle();
    expect((kind('한 번 더 하기'), kind('새로 만들기')), (ButtonKind.primary, ButtonKind.soft));
  });
}
