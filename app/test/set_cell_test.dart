import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/state/workout_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 운동 세트 칸을 누르면 숫자와 단위가 사라지고 커서만 남는다 (사용자 요청 2026-12-28)
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.logout();
    demo.switchRole('user');
  });
  tearDown(demo.logout);

  testWidgets('kg·회 칸: 누르면 비고, 그냥 나가면 원래 값, 적으면 적은 값', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    demo.session = WorkoutSession([SessionExercise('벤치프레스', '8~12개', 3)], atHome: false);
    await tester.pumpWidget(const FitnessApp());
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(Routes.session);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    final ex = demo.session!.items.first;
    expect(ex.bodyweight, isFalse);
    TextField cell(int i) => tester.widget<TextField>(find.byType(TextField).at(i));
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    final reps = ex.sets.first.reps;
    expect(reps, isNotEmpty);
    // 무게 칸
    expect(cell(0).decoration!.hintText, 'kg');
    await tap(find.byType(TextField).at(0));
    expect(cell(0).controller!.text, '');
    expect(cell(0).decoration!.hintText, isNull);
    expect(cell(0).decoration!.suffixText, isNull);
    await tester.enterText(find.byType(TextField).at(0), '40');
    // 횟수 칸으로 옮기면 무게는 단위와 함께 남고, 횟수는 빈칸
    await tap(find.byType(TextField).at(1));
    expect((cell(0).controller!.text, cell(0).decoration!.suffixText), ('40', 'kg'));
    expect((cell(1).controller!.text, cell(1).decoration!.suffixText), ('', null));
    // 아무것도 안 적고 완료를 누르면 원래 횟수로 기록된다
    await tap(find.byTooltip('1세트 완료'));
    expect((cell(1).controller!.text, cell(1).decoration!.suffixText), (reps, ex.unit));
    expect((ex.sets.first.kg, ex.sets.first.reps, ex.sets.first.done), ('40', reps, true));
    // 휴식 창을 닫고 새로 적으면 그 값
    await tester.tap(findText('휴식 끝내기'));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tap(find.byType(TextField).at(1));
    await tester.enterText(find.byType(TextField).at(1), '7');
    await tap(find.byType(TextField).at(0));
    expect((cell(1).controller!.text, ex.sets.first.reps), ('7', '7'));
    // 적었다 지우고 나가면 누르기 전 숫자로. 위에서 채워진 아래 세트 무게도 함께 (리뷰 12/28 #4)
    await tap(find.byType(TextField).at(0));
    await tester.enterText(find.byType(TextField).at(0), '5');
    await tester.pump();
    expect([for (final s in ex.sets) s.kg], ['5', '5', '5']);
    await tester.enterText(find.byType(TextField).at(0), '');
    await tap(find.byType(TextField).at(1));
    expect([for (final s in ex.sets) s.kg], ['40', '40', '40']);
    expect(cell(0).controller!.text, '40');
    await tester.enterText(find.byType(TextField).at(1), '9');
    await tester.enterText(find.byType(TextField).at(1), '');
    await tap(find.byType(TextField).at(0));
    expect((cell(1).controller!.text, ex.sets.first.reps), ('7', '7'));
    // 0은 그대로 받는다
    await tester.enterText(find.byType(TextField).at(0), '0');
    await tap(find.byType(TextField).at(1));
    expect(ex.sets.first.kg, '0');
    await tester.pumpWidget(const SizedBox());
  });
}
