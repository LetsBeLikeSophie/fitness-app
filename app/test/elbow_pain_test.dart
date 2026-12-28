import 'package:fitness_app/data/exercises.dart';
import 'package:fitness_app/screens/onboarding/food_body.dart';
import 'package:fitness_app/screens/session.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/state/workout_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 아픈 부위 '팔꿈치' (사용자 요청 2026-12-28). 운동을 바꾸고, 어느 부위든 시작할 때 토스트로 알린다
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(demo.logout);

  String told(String who) => '운동 중 $who 통증이 있으면 무게나 강도를 낮추거나 다른 운동부터 진행해 주세요';
  Future<void> openSession(WidgetTester tester, List<String> pain, List<String> names) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    demo.painAreas = [...pain];
    demo.session = WorkoutSession([for (final n in names) SessionExercise(n, '10개', 3)], atHome: false);
    await tester.pumpWidget(const MaterialApp(home: WorkoutSessionScreen()));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('어느 부위든 운동을 시작할 때 토스트가 한 번 뜨고 저절로 사라진다', (tester) async {
    for (final area in FoodBodyScreen.painOptions) {
      await openSession(tester, [area], ['힙 어브덕션 머신', '데드버그']);
      expect(find.descendant(of: find.byType(SnackBar), matching: findText(told(area))), findsOneWidget, reason: area);
      // 실제처럼 1초씩 흘린다
      var seconds = 0;
      while (find.byType(SnackBar).evaluate().isNotEmpty && seconds < 12) {
        await tester.pump(const Duration(seconds: 1));
        seconds++;
      }
      expect(find.byType(SnackBar), findsNothing, reason: area);
      await tester.tap(findText('다음 운동'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SnackBar), findsNothing, reason: '$area 다음 운동에서는 되풀이하지 않는다');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('두 곳은 이름을 함께, 세 곳부터는 짧게, 아픈 데가 없으면 뜨지 않는다', (tester) async {
    await openSession(tester, ['어깨', '허리'], ['데드버그']);
    expect(findText(told('어깨, 허리')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await openSession(tester, ['어깨', '허리', '무릎'], ['데드버그']);
    expect(findText(told('아픈 부위에')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await openSession(tester, [], ['데드버그']);
    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('같은 운동에 다시 들어오면 토스트가 또 뜨지 않는다. 앱을 다시 켜도 (디자인 리뷰 12/28 #4)', (tester) async {
    await openSession(tester, ['어깨'], ['데드버그']);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    for (final s in [demo.session!, WorkoutSession.fromJson(demo.session!.toJson())!]) {
      demo.session = s;
      await tester.pumpWidget(MaterialApp(home: WorkoutSessionScreen()));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('직접 넣은 운동이 아픈 부위와 겹치면 경고 상자도 보인다', (tester) async {
    await openSession(tester, ['팔꿈치'], ['덤벨 컬']);
    expect(findTextContaining('팔꿈치 통증이 있으면 이 운동은 피하는 게 좋아요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('아픈 부위마다 피하는 운동이 있고, 고를 수 없는 부위 이름은 없다', () {
    final used = {for (final e in exercises) ...e.avoidFor};
    expect(used, FoodBodyScreen.painOptions.toSet());
  });

  testWidgets('팔꿈치를 고를 수 있다', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    addTearDown(demo.logout);
    demo.logout();
    await tester.pumpWidget(MaterialApp(home: FoodBodyScreen()));
    await tester.pumpAndSettle();
    await tester.tap(findText('팔꿈치'));
    await tester.pumpAndSettle();
    expect(demo.painAreas, contains('팔꿈치'));
  });
}
