import 'package:fitness_app/data/exercises.dart';
import 'package:fitness_app/logic/routine.dart';
import 'package:fitness_app/screens/onboarding/food_body.dart';
import 'package:fitness_app/screens/session.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/state/workout_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 아픈 부위 '팔꿈치' (사용자 요청 2026-12-28). 운동은 빼지 않고 토스트로만 알린다
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(demo.logout);

  test('팔꿈치를 골라도 루틴에서 빠지는 운동이 없다', () {
    List<List<String>> week(List<String> pain) => [
          for (final d in demoWeek(place: '둘 다', homeGear: homeGearOptions, noise: '예', minutes: '45분', painAreas: pain, daysPerWeek: '6일'))
            [for (final x in d.items) x.name],
        ];
    expect(week(['팔꿈치']), week([]));
    // 다른 부위는 그대로 뺀다
    expect(week(['팔꿈치', '어깨']), week(['어깨']));
    expect(week(['어깨']), isNot(week([])));
  });

  const told = '운동 중 팔꿈치 통증이 있으면 무게를 낮추거나 다른 운동부터 진행해 주세요';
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

  testWidgets('팔꿈치를 쓰는 운동이 처음 나올 때 토스트로 한 번만 알린다', (tester) async {
    await openSession(tester, ['팔꿈치'], ['레그 프레스', '벤치프레스', '덤벨 컬']);
    expect(findText(told), findsNothing);
    await tester.tap(findText('다음 운동'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.descendant(of: find.byType(SnackBar), matching: findText(told)), findsOneWidget);
    expect(findTextContaining('피하는 게 좋아요'), findsNothing);
    // 실제처럼 1초씩 흘려 토스트가 저절로 사라지는지 본다
    var seconds = 0;
    while (findText(told).evaluate().isNotEmpty && seconds < 12) {
      await tester.pump(const Duration(seconds: 1));
      seconds++;
    }
    expect(findText(told), findsNothing);
    await tester.tap(findText('다음 운동'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(findText('덤벨 컬'), findsWidgets);
    expect(findText(told), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('다른 부위는 전처럼 경고 상자, 팔꿈치를 안 고르면 토스트가 없다', (tester) async {
    await openSession(tester, ['어깨'], ['벤치프레스']);
    expect(findTextContaining('어깨 통증이 있으면 이 운동은 피하는 게 좋아요'), findsOneWidget);
    expect(findText(told), findsNothing);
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
