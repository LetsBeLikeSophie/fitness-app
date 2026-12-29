import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/screens/logbook/log_row_card.dart';
import 'package:fitness_app/screens/logbook/log_write_model.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:fitness_app/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 디자인 리뷰 12/29: 일지 작성과 회원이 보는 일지
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    demo.switchRole('trainer');
    demo.sentLogs.clear();
    clearLogDrafts();
  });

  final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

  Future<void> open(WidgetTester tester, String route, {Object? args, double scale = 1}) async {
    tester.view.physicalSize = const Size(1200, 2580);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(const FitnessApp());
    await tester.pumpAndSettle();
    demoNavigatorKey.currentState!.pushNamed(route, arguments: args);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).last))?.removeCurrentSnackBar();
    await tester.pumpAndSettle();
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(f, 200, scrollable: page.first);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  LogItem item(String name, {bool linked = false, String desc = ''}) =>
      LogItem.of(name, const [LogSet(kg: '20', reps: 15, sets: 3)], linked: linked, desc: desc);
  WorkoutLog sample() => WorkoutLog('10월 12일', '수업',
      [item('이너타이', desc: '무릎을 천천히 모으기'), item('벤치프레스'), item('덤벨 컬', linked: true), item('바벨 스쿼트')], const [], '', stamps.first);

  testWidgets('#1 지난 수업을 불러오면 메모 정리 결과가 사라지고 적은 메모는 남는다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await tester.enterText(field('오늘 한 운동'), '컨디션 좋음\n스쿼트 20키로 10개');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    expect(findText('알아듣지 못한 줄이 있어요'), findsOneWidget);
    await tap(tester, findText('지난 수업 불러오기'));
    await tester.tap(findText('불러오기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(findText('메모처럼 적기'), -200, scrollable: page.first);
    expect(findText('알아듣지 못한 줄이 있어요'), findsNothing);
    expect(findTextContaining('컨디션 좋음'), findsOneWidget);
  });

  testWidgets('#2·#4 묶은 종목은 2-1, 2-2로 세고, 고친 카드는 접을 수 있다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await tester.enterText(field('오늘 한 운동'), '스쿼트 20키로 10개\n벤치프레스 20키로 10개 + 덤벨컬 5키로 10개\n런지 20개');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    await tester.scrollUntilVisible(findText('3. 런지'), 200, scrollable: page.first);
    expect(findText('2-1. 벤치프레스'), findsOneWidget);
    expect(findText('2-2. 덤벨 컬'), findsOneWidget);
    final lunge = find.ancestor(of: findText('3. 런지'), matching: find.byType(LogRowCard));
    await tap(tester, find.descendant(of: lunge, matching: findText('고치기')));
    // 횟수가 비면 접을 수 없다
    await tester.enterText(field('횟수'), '');
    await tester.pumpAndSettle();
    expect(findText('접기'), findsNothing);
    await tester.enterText(field('횟수'), '15');
    await tester.pumpAndSettle();
    await tap(tester, findText('접기'));
    expect(findText('접기'), findsNothing);
    expect(findText('3. 런지'), findsOneWidget);
    expect(findText('체중 · 15개 × 1세트'), findsOneWidget);
  });

  testWidgets('#4 짐작해서 나눈 종목은 펼쳐 보고 접으면 안내가 사라진다', (tester) async {
    final row = LogRow()
      ..exercise = '바벨 스쿼트'
      ..reps = '10'
      ..sets = '3'
      ..folded = true
      ..unsure = true;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (_, set) => LogRowCard(
                        row: row, index: 0, number: '1', showHeader: true,
                        onChanged: () => set(() {}), onRemove: () {}, onAddVideo: () {}, onRemoveVideo: (_) {}))))));
    expect(findTextContaining('짐작해서'), findsOneWidget);
    await tester.tap(findText('고치기'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(findText('접기'));
    await tester.tap(findText('접기'));
    await tester.pumpAndSettle();
    expect(findTextContaining('짐작해서'), findsNothing);
    expect(row.folded, isTrue);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('#2·#3·#5·#7 회원 일지: 묶음은 카드 하나, 설명은 그 종목 줄 안, 모르는 종목은 안 눌린다 (글씨 $scale배)', (tester) async {
      demo.switchRole('member');
      await open(tester, Routes.logDetail, args: sample(), scale: scale);
      Finder rowOf(String name) => find.ancestor(of: findText(name), matching: find.byType(LineRow));
      Finder cardOf(String name) => find.ancestor(of: findText(name), matching: find.byType(AppCard));
      expect(find.descendant(of: rowOf('이너타이'), matching: findText('무릎을 천천히 모으기')), findsOneWidget);
      expect(tester.widget<LineRow>(rowOf('이너타이')).onTap, isNull);
      expect(find.descendant(of: rowOf('이너타이'), matching: find.byIcon(Icons.chevron_right)), findsNothing);
      expect(tester.widget<LineRow>(rowOf('벤치프레스')).onTap, isNotNull);
      expect(find.descendant(of: cardOf('벤치프레스'), matching: findText('덤벨 컬')), findsOneWidget);
      await tester.scrollUntilVisible(findText('바벨 스쿼트'), 100, scrollable: page.first);
      expect(cardOf('바벨 스쿼트'), findsNothing);
      if (scale == 2) {
        final dose = find.descendant(of: rowOf('바벨 스쿼트'), matching: findTextContaining('15개'));
        expect(tester.getTopLeft(dose).dx, tester.getTopLeft(findText('바벨 스쿼트')).dx);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
