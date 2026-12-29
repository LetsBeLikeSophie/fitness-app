import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/screens/logbook.dart';
import 'package:fitness_app/screens/logbook/log_row_card.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 일지 작성: 메모처럼 적기, 세트별 기록, 카톡용 복사 (사용자 요청 2026-12-28)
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

  const memo = '김지아님\n1. 런지\n12개,12개,10개,10개\n2. 이너타이\n12.5키로 20개\n15키로 20개 3세트 -보조\n'
      '3. 벤치프레스-숏바 + 덤벨컬\n빈바 20개 + 5키로 15개 2세트\n10키로 20개 + 5키로 12개 2세트';

  testWidgets('메모를 정리해 보내면 세트마다 다른 기록이 그대로 회원에게 간다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester, Routes.logWrite, args: '김지아');
    await tester.enterText(field('오늘 한 운동'), memo);
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    expect(findText('메모를 4종목으로 정리했어요'), findsOneWidget);
    expect(findTextContaining('메모에는'), findsNothing, reason: '같은 회원이면 알리지 않는다');
    expect(findText('체중 · 12개, 12개, 10개, 10개'), findsOneWidget);
    expect(findText('15kg · 20개 × 3세트 (보조)'), findsOneWidget);
    await tap(tester, findText('카톡용으로 복사'));
    expect(copied, contains('3. 벤치프레스 (숏바) + 덤벨 컬 (슈퍼세트)\n벤치프레스 (숏바)\n빈바 20개 2세트\n10키로 20개 2세트\n덤벨 컬\n'));
    await tap(tester, findText('김지아 회원님께 보내기'));
    final log = demo.sentLogs['김지아']!.single;
    expect(log.title, '하체 · 가슴 · 이두');
    expect(log.items.map((x) => x.linked), [false, false, false, true]);
    expect(log.items.first.records.map((s) => s.reps), [12, 12, 10, 10]);

    demo.switchRole('member');
    demoNavigatorKey.currentState!.pushNamed(Routes.logDetail, arguments: log);
    await tester.pumpAndSettle();
    expect(findText('슈퍼세트'), findsOneWidget);
    expect(findText('체중 · 12개, 12개, 10개, 10개'), findsOneWidget);
    await tap(tester, findText('런지'));
    expect(findText('제자리 런지'), findsWidgets, reason: '줄여 쓴 이름도 앱의 운동 설명으로 이어진다');
  });

  testWidgets('다른 회원 이름과 모르는 줄은 알리고, 빠진 값은 펼쳐서 알려 준다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await tap(tester, findText('종목으로 정리하기'));
    expect(findText('오늘 한 운동을 적어 주세요'), findsOneWidget);
    await tester.enterText(field('오늘 한 운동'), '이도현님\n오늘 컨디션 좋음\n스쿼트 20키로 10개\n벤치프레스\n20키로');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    expect(findText("메모에는 '이도현'님이라고 적혀 있어요"), findsOneWidget);
    expect(findText("'오늘 컨디션 좋음'"), findsOneWidget);
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(findText('2번 종목의 횟수를 적어 주세요'), findsOneWidget);
    expect(demo.sentLogs['김지아'], isNull);
    // 다시 정리하면 되돌릴 수 있고, 메모는 남아 있다
    await tester.scrollUntilVisible(findText('메모 고치기'), -200, scrollable: page.first);
    await tap(tester, findText('메모 고치기'));
    expect(findTextContaining('스쿼트 20키로 10개'), findsOneWidget);
    await tester.enterText(field('오늘 한 운동'), '런지 20개 3세트');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    expect(findText('1. 런지'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, '되돌리기'));
    await tester.pumpAndSettle();
    expect(findText('1. 런지'), findsNothing);
    expect(findText('1. 스쿼트'), findsOneWidget);
  });

  testWidgets('손으로도 세트 줄을 늘리고 표시를 달 수 있고, 임시 저장과 고치기에 그대로 남는다', (tester) async {
    await open(tester, Routes.logWrite, args: '박서연');
    await tester.enterText(field('오늘 한 운동'), '스쿼트 20키로 10개 2세트');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    await tap(tester, findText('고치기'));
    await tap(tester, findText('+ 세트 줄 추가'));
    await tap(tester, findText('한쪽').last);
    await tester.enterText(field('횟수').last, '8');
    await tester.enterText(field('자세 설명'), '무릎이 안으로 모이지 않게');
    await tester.pumpAndSettle();
    await tap(tester, findText('임시 저장'));
    demoNavigatorKey.currentState!.pushNamed(Routes.logWrite, arguments: '박서연');
    await tester.pumpAndSettle();
    await tap(tester, findText('박서연 회원님께 보내기'));
    final log = demo.sentLogs['박서연']!.single;
    expect(doseLines(log.items.single.records), ['20kg · 10개 × 2세트', '한쪽 20kg · 8개 × 1세트']);
    expect(log.items.single.desc, '무릎이 안으로 모이지 않게');
    demoNavigatorKey.currentState!.pushNamed(Routes.logWrite, arguments: LogEditArgs('박서연', log));
    await tester.pumpAndSettle();
    expect(findText('메모처럼 적기'), findsNothing);
    await tap(tester, find.byTooltip('1번째 세트 줄 빼기'));
    await tap(tester, findText('고친 내용 저장'));
    expect(doseLines(demo.sentLogs['박서연']!.single.items.single.records), ['한쪽 20kg · 8개 × 1세트']);
  });

  testWidgets('묶음의 첫 종목을 빼면 다음 종목이 앞 종목에 붙지 않는다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await tester.enterText(field('오늘 한 운동'), '스쿼트 20키로 10개\n벤치프레스 20키로 10개 + 덤벨컬 5키로 10개');
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    final bench = find.ancestor(of: findText('2-1. 벤치프레스'), matching: find.byType(LogRowCard));
    await tap(tester, find.descendant(of: bench, matching: findText('고치기')));
    await tester.scrollUntilVisible(findText('종목 2-1 · 슈퍼세트'), -100, scrollable: page.first);
    expect(findText('종목 2-1 · 슈퍼세트'), findsOneWidget);
    await tap(tester, findText('빼기'));
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(demo.sentLogs['김지아']!.single.items.map((x) => (x.name, x.linked)), [('스쿼트', false), ('덤벨 컬', false)]);
  });

  testWidgets('글씨를 두 배로 키워도 넘치지 않는다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아', scale: 2);
    await tester.enterText(field('오늘 한 운동'), memo);
    await tester.pumpAndSettle();
    await tap(tester, findText('종목으로 정리하기'));
    await tap(tester, findText('고치기').first);
    expect(tester.takeException(), isNull);
    await tap(tester, findText('김지아 회원님께 보내기'));
    demo.switchRole('member');
    demoNavigatorKey.currentState!.pushNamed(Routes.logDetail, arguments: demo.sentLogs['김지아']!.single);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
