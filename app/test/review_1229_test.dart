import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/logic/log_memo.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/screens/logbook.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// 사용자 관점 리뷰 12/29: 일지 작성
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

  Future<void> writeMemo(WidgetTester tester, String text) async {
    await tester.enterText(field('오늘 한 운동'), text);
    await tester.pumpAndSettle();
  }

  Future<void> organize(WidgetTester tester, String text) async {
    await writeMemo(tester, text);
    await tap(tester, findText('종목으로 정리하기'));
  }

  Future<void> up(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, -200, scrollable: page.first);
    await tester.pumpAndSettle();
  }

  const warning = "메모에는 '박민수'님이라고 적혀 있어요";

  testWidgets('#1 메모의 이름이 다르면 임시 저장 뒤에도 안내가 남고, 보내기 전에 한 번 묻는다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester, Routes.logWrite, args: '김지아');
    await organize(tester, '박민수님\n오늘 컨디션 좋음\n런지 12개');
    await tap(tester, findText('임시 저장'));
    demoNavigatorKey.currentState!.pushNamed(Routes.logWrite, arguments: '김지아');
    await tester.pumpAndSettle();
    expect(findText(warning), findsOneWidget);
    expect(findText("'오늘 컨디션 좋음'"), findsOneWidget);

    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(findText('김지아 회원님 일지가 맞나요?'), findsOneWidget);
    await tap(tester, findText('돌아가기'));
    expect(demo.sentLogs['김지아'], isNull);
    // 메모 칸을 다시 펼쳐도 잊지 않는다
    await up(tester, findText('메모 고치기'));
    await tap(tester, findText('메모 고치기'));
    await tap(tester, findText('카톡용으로 복사'));
    expect(copied, isNull);
    await tap(tester, findText('맞아요, 복사하기'));
    expect(copied, contains('런지'));
    // 맞다고 했으면 다시 묻지 않는다
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(demo.sentLogs['김지아']!.single.items.single.name, '런지');
  });

  testWidgets('#2 메모를 고치고 정리하지 않았으면 보내기 전에 알린다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await organize(tester, '런지 12개');
    await tap(tester, findText('메모 고치기'));
    await writeMemo(tester, '런지 20개\n스쿼트 20키로 10개');
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(findText('메모를 고쳤는데 아직 정리하지 않았어요'), findsOneWidget);
    // 창 밖을 눌러 닫으면 보내지도 정리하지도 않는다
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(demo.sentLogs['김지아'], isNull);
    await tap(tester, findText('김지아 회원님께 보내기'));
    await tap(tester, findText('정리하기'));
    expect(demo.sentLogs['김지아'], isNull);
    expect(findText('메모를 2종목으로 정리했어요'), findsOneWidget);
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(demo.sentLogs['김지아']!.single.items.map((x) => (x.name, x.reps)), [('런지', '20개'), ('스쿼트', '10개')]);
  });

  testWidgets('#2 정리하지 않은 메모를 임시 저장해도 다시 열면 고친 메모가 보이고, 이대로 보낼 수 있다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await organize(tester, '런지 12개');
    await tap(tester, findText('메모 고치기'));
    await writeMemo(tester, '런지 20개');
    await tap(tester, findText('임시 저장'));
    demoNavigatorKey.currentState!.pushNamed(Routes.logWrite, arguments: '김지아');
    await tester.pumpAndSettle();
    expect(findText('런지 20개'), findsOneWidget);
    await tap(tester, findText('김지아 회원님께 보내기'));
    await tap(tester, findText('이대로 보내기'));
    expect(demo.sentLogs['김지아']!.single.items.single.reps, '12개');
  });

  testWidgets('#3 일지 날짜는 실제 오늘이고, 해가 바뀌어도 순서가 맞다', (tester) async {
    final fixed = demo.dateOverride;
    addTearDown(() => demo.dateOverride = fixed);
    demo.dateOverride = null;
    final now = DateTime.now();
    await open(tester, Routes.logWrite, args: '김지아');
    expect(findText('${now.month}월 ${now.day}일 (${dayLabels[now.weekday - 1]}) · 오늘'), findsOneWidget);
    demo.dateOverride = DateTime(2027, 1, 2, 9);
    expect(logDateOf('12월 29일'), DateTime(2026, 12, 29));
    expect(logDateOf('1월 2일'), DateTime(2027, 1, 2));
    expect(logDateOf('1월 1일').isAfter(logDateOf('12월 31일')), isTrue);
  });

  testWidgets('#3 30일보다 오래된 일지를 고칠 때도 달력이 열린다', (tester) async {
    final d = todayDate.subtract(const Duration(days: 60));
    final log = WorkoutLog(logDateLabel(d), '하체', const [LogItem('런지', '체중', '12개', 3)], const [], '', stamps.first);
    demo.sentLogs['김지아'] = [log];
    await open(tester, Routes.logWrite, args: LogEditArgs('김지아', log));
    await tap(tester, findTextContaining('${logDateLabel(d)} ('));
    expect(tester.takeException(), isNull);
    expect(findText('확인'), findsOneWidget);
  });

  testWidgets('#4 메모만 적고 보내면 정리하기부터 누르라고 알리고 메모 칸으로 간다', (tester) async {
    await open(tester, Routes.logWrite, args: '김지아', scale: 2);
    await writeMemo(tester, '런지 12개');
    await tap(tester, findText('김지아 회원님께 보내기'));
    expect(findText('먼저 [종목으로 정리하기]를 눌러 주세요'), findsOneWidget);
    expect(findText('종목을 골라 주세요'), findsNothing);
    expect(findText('종목으로 정리하기').hitTestable(), findsOneWidget);
  });

  testWidgets("#5 무게 없이 '한쪽'을 눌러도 보낸 일지와 다시 고칠 때 남는다", (tester) async {
    await open(tester, Routes.logWrite, args: '김지아');
    await organize(tester, '런지 12개');
    await tap(tester, findText('고치기'));
    await tap(tester, findText('한쪽'));
    await tap(tester, findText('김지아 회원님께 보내기'));
    final log = demo.sentLogs['김지아']!.single;
    expect(doseLines(log.items.single.records), ['체중 · 12개 × 1세트 (한쪽)']);
    demoNavigatorKey.currentState!.pushNamed(Routes.logWrite, arguments: LogEditArgs('김지아', log));
    await tester.pumpAndSettle();
    expect(findText('한쪽'), findsOneWidget, reason: '같은 칩이 두 개 보이지 않는다');
    await tester.enterText(field('무게'), '10');
    await tester.pumpAndSettle();
    await tap(tester, findText('고친 내용 저장'));
    expect(doseLines(demo.sentLogs['김지아']!.single.items.single.records), ['한쪽 10kg · 12개 × 1세트']);
  });

  group('#6 메모 읽기', () {
    List<String> read(String memo) => [
          for (final x in parseLogMemo(memo).items) '${x.name}: ${doseLines([for (final s in x.sets) s.toLogSet()], kakao: true).join(' | ')}',
        ];

    test('줄 앞 기호를 뗀다', () {
      expect(read('- 스쿼트 20키로 10개\n• 런지 12개\n-보조 5키로 10개'), ['스쿼트: 20키로 10개', '런지: 12개 | 5키로 10개 (보조)']);
    });

    test('워밍업·본세트는 앞 종목의 세트다', () {
      const want = ['스쿼트: 20키로 10개 (워밍업) | 40키로 10개 3세트 (본세트)'];
      expect(read('스쿼트\n워밍업 20키로 10개\n본세트 40키로 10개 3세트'), want);
      expect(read('1. 스쿼트\n워밍 업: 20키로 10개\n본 세트\n40키로 10개 3세트'), want);
      expect(read('스쿼트 / 워밍업 20키로 10개 / 본세트 40키로 10개 3세트'), want);
      expect(read('런지 12개\n워밍업 런닝머신 10분'), ['런지: 12개', '워밍업 런닝머신: 10분'], reason: '따로 한 운동은 그대로 새 종목');
    });

    test('빗금으로 나눈 무게·횟수·세트는 한 줄이다', () {
      expect(read('스쿼트 40kg / 10회 / 3세트'), ['스쿼트: 40키로 10개 3세트']);
      expect(read('스쿼트\n40kg / 10회 3세트'), ['스쿼트: 40키로 10개 3세트']);
      expect(read('스쿼트 40 15 / 50 12'), ['스쿼트: 40키로 15개 | 50키로 12개']);
      expect(read('스쿼트 20키로 10개 / 30키로 8개 / 3세트'), ['스쿼트: 20키로 10개 3세트 | 30키로 8개 3세트']);
      expect(read('스쿼트 40키로 15개 / 12개 / 10개'), ['스쿼트: 40키로 15개, 12개, 10개']);
    });
  });
}
