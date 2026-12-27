import 'package:fitness_app/data/exercise_lookup.dart';
import 'package:fitness_app/data/exercises.dart';
import 'package:fitness_app/logic/routine.dart';
import 'package:fitness_app/screens/onboarding/food_body.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'finders.dart';

/// 아픈 부위 '팔꿈치' (사용자 요청 2026-12-28)
void main() {
  test('팔꿈치 통증: 부담되는 운동이 빠지고, 운동하는 날이 비지 않는다', () {
    for (final place in ['헬스장', '집', '둘 다']) {
      for (final gear in [<String>[], homeGearOptions]) {
        for (final intensity in ['하', '중', '상']) {
          final week = demoWeek(
              place: place, homeGear: gear, noise: '예', minutes: '45분', painAreas: ['팔꿈치'], daysPerWeek: '6일', desiredIntensity: intensity);
          for (final d in week.take(6)) {
            expect(d.items, isNotEmpty, reason: '$place $gear $intensity ${d.title}');
            for (final x in d.items) {
              expect(exerciseByName(x.name)!.avoidFor, isNot(contains('팔꿈치')), reason: x.name);
            }
          }
        }
      }
    }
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
