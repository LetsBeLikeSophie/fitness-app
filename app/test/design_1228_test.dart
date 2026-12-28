import 'dart:typed_data';

import 'package:fitness_app/data/mock_stats.dart';
import 'package:fitness_app/logic/workout_stats.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/screens/meal_post.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 디자인 리뷰 12/28
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(demo.logout);

  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
  }

  test('#1 예시의 부위별 세트는 어느 요일에 봐도 같다', () {
    for (var i = 0; i < 7; i++) {
      final history = exampleHistory(DateTime(2026, 12, 7 + i));
      final parts = setsByPart(history, history.last.day);
      expect(parts.values.every((v) => v.$1 > 0 && v.$2 > 0), isTrue, reason: '$i $parts');
    }
  });

  testWidgets("#3 운동을 시작했다 바로 나오면 '이어서 하기'", (tester) async {
    await openApp(tester);
    demo.update(() => demo.tab = 2);
    await tester.pumpAndSettle();
    await tester.tap(findText('운동 시작'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    demoNavigatorKey.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(findText('이어서 하기'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("#5 빈 즐겨찾기에서 지울 것이 없으면 '검색·필터 지우기'가 없다", (tester) async {
    await openApp(tester);
    demoNavigatorKey.currentState!.pushNamed(Routes.exercisePick);
    await tester.pumpAndSettle();
    await tester.tap(findText('즐겨찾기').first);
    await tester.pumpAndSettle();
    expect(findTextContaining('즐겨찾기한 운동이 없어요'), findsOneWidget);
    expect(findText('검색·필터 지우기'), findsNothing);
    await tester.enterText(find.byType(TextField).first, '스쿼트');
    await tester.pumpAndSettle();
    expect(findText('검색·필터 지우기'), findsOneWidget);
  });

  testWidgets('#6 바꾼 운동이 있는 날은 안내가 한 번, 부위 이름과 함께 나온다', (tester) async {
    demo.painAreas
      ..clear()
      ..addAll(['어깨', '허리']);
    addTearDown(demo.painAreas.clear);
    await openApp(tester);
    demo.update(() => demo.tab = 2);
    await tester.pumpAndSettle();
    expect(demo.week[demo.todayIndex].swapped, greaterThan(0));
    expect(findTextContaining('어깨, 허리에 무리가 가는 운동 대신'), findsOneWidget);
    expect(findTextContaining('통증을 고르셨어요'), findsNothing);
  });

  testWidgets('#7 못 읽는 사진도 높이가 220이고, 사진과 아래 글 어디를 눌러도 된다', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ListView(children: [MealPhotoBox(label: '바꾸기', photo: Uint8List.fromList([1, 2, 3]), onTap: () => taps++)])),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(tester.getSize(find.byType(ClipRRect)).height, 220);
    await tester.tapAt(tester.getCenter(find.byType(ClipRRect)));
    await tester.tapAt(tester.getCenter(findText('바꾸기')));
    expect(taps, 2);
  });
}
