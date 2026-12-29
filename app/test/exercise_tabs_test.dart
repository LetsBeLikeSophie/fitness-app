import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 운동 고르기의 탭: 하나만 골라 그 목록만 본다 (사용자 요청 2026-12-27)
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
    demo.favorites.clear();
  });
  tearDown(() {
    demo.favorites.clear();
    demo.logout();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const FitnessApp());
    demoNavigatorKey.currentState!.pushNamed(Routes.exercisePick);
    await tester.pumpAndSettle();
  }

  String value(WidgetTester tester) => tester.widget<PageTabs>(find.byType(PageTabs)).value;
  Future<void> tapTab(WidgetTester tester, String name) async {
    await tester.tap(find.descendant(of: find.byType(PageTabs), matching: findText(name)));
    await tester.pumpAndSettle();
  }

  testWidgets('탭은 하나만 골라지고, 즐겨찾기는 내 조건과 맞지 않아도 보인다', (tester) async {
    final place = demo.place;
    final gear = [...demo.homeGear];
    addTearDown(() {
      demo.place = place;
      demo.homeGear = gear;
    });
    demo.place = '집';
    demo.homeGear = [];
    demo.favorites.add('deadlift');
    await open(tester);
    expect(value(tester), '내 조건 맞춤');
    expect(findText(demo.conditionText), findsOneWidget);
    await tapTab(tester, '즐겨찾기');
    expect(value(tester), '즐겨찾기');
    expect(findText(demo.conditionText), findsNothing);
    expect(findText('운동 1개'), findsOneWidget);
    await tapTab(tester, '전체');
    expect(findText('운동 71개'), findsOneWidget);
  });

  testWidgets('즐겨찾기가 비면 전체에서 보기로 옮겨 간다', (tester) async {
    await open(tester);
    await tapTab(tester, '즐겨찾기');
    expect(findTextContaining('즐겨찾기한 운동이 없어요'), findsOneWidget);
    await tester.tap(findText('전체에서 보기'));
    await tester.pumpAndSettle();
    expect(value(tester), '전체');
  });

  testWidgets('선생님은 전체 탭으로 시작한다', (tester) async {
    demo.switchRole('trainer');
    await open(tester);
    expect(value(tester), '전체');
  });
}
