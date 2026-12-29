import 'dart:async';

import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/logic/log_ai.dart';
import 'package:fitness_app/logic/log_memo.dart';
import 'package:fitness_app/logic/pt_records.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/screens/logbook.dart';
import 'package:fitness_app/services/pt_writer_service.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// AI로 운동일지 쓰기 (사용자 요청 2026-12-29)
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

  // 사용자가 보낸 메모 그대로 (2026-12-29)
  const memo = '1. 런지\n20개 4세트\n\n2. 시티드 로우\n20키로 20개\n40키로 20개 3세트\n\n3. 어시시트 풀업\n50키로 20개\n30키로 20개 3세트\n\n4. 플랭크\n1분 4세트';
  String good(String name) => '$name 잘 하셨어요 ! 등을 펴 주세요. 천천히 내려오세요. 숨을 참지 마세요. 다음엔 조금 더 해봐요 !';

  final real = writeLogDescs;
  tearDown(() => writeLogDescs = real);

  LogItem item(String name, List<LogSet> sets, {String desc = ''}) => LogItem.of(name, sets, desc: desc);
  WorkoutLog log(List<LogItem> items) => WorkoutLog('12월 1일', '수업', items, const [], '', stamps.first);

  testWidgets('메모를 적고 한 번 누르면 설명까지 쓴 일지가 되고, 보내거나 카톡용으로 복사할 수 있다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    demo.sentLogs['박서연'] = [log([item('시티드 로우', const [LogSet(kg: '35', reps: 20, sets: 3)])])];
    late List<Map<String, Object>> asked;
    writeLogDescs = (items) async {
      asked = items;
      return {for (final (i, x) in items.indexed) i: good(x['name'] as String)};
    };
    await open(tester, Routes.logWrite, args: '박서연');
    await writeMemo(tester, '박서연님\n$memo');
    await tap(tester, findText('AI로 일지 쓰기'));
    expect(asked.map((x) => x['name']), ['런지', '시티드 로우', '어시스트 풀업', '플랭크']);
    expect(asked.map((x) => x['first']), [true, false, true, true]);
    expect(asked[1]['best'], '40키로 20개 3세트');
    expect(asked[1]['before'], '35키로 20개 3세트');
    expect(asked.toString(), isNot(contains('박서연')), reason: '회원 이름은 AI로 보내지 않는다');
    expect(demo.sentLogs['박서연']!.length, 1, reason: '선생님이 누르기 전에는 보내지 않는다');

    await tap(tester, findText('카톡용으로 복사'));
    expect(copied, startsWith('오늘 하셨던 운동입니다 !\n\n1. 런지\n20개 4세트\n런지 잘 하셨어요 !'));
    expect(copied, contains('2. 시티드 로우\n20키로 20개\n40키로 20개 3세트 (최고)\n시티드 로우 잘'));
    expect(copied, contains('4. 플랭크\n1분 4세트\n'));
    expect(copied, endsWith('오늘 고생많으셨습니다 !'));
    await tap(tester, findText('박서연 회원님께 보내기'));
    expect(demo.sentLogs['박서연']!.last.items.map((x) => x.desc.isNotEmpty), [true, true, true, true]);
  });

  testWidgets('실패하면 이유를 알리고 적은 것은 그대로, 직접 쓴 설명은 바꾸지 않는다', (tester) async {
    writeLogDescs = (_) async => throw const PtWriterException('AI 열쇠(API 키)가 아직 서버에 없어요');
    await open(tester, Routes.logWrite, args: '박서연');
    await writeMemo(tester, '런지 12개\n플랭크 40초');
    await tap(tester, findText('AI로 일지 쓰기'));
    expect(findText('AI 열쇠(API 키)가 아직 서버에 없어요'), findsOneWidget);
    expect(findText('메모를 2종목으로 정리했어요'), findsOneWidget);

    await tap(tester, findText('고치기').first);
    await tester.enterText(field('자세 설명'), '내가 쓴 설명');
    await tester.pumpAndSettle();
    writeLogDescs = (items) async {
      expect(items.single['name'], '플랭크');
      return {0: '짧은 글이에요.'};
    };
    await tap(tester, findText('AI로 자세 설명 쓰기'));
    expect(findTextContaining('5문장보다 짧아요'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, '되돌리기'));
    await tester.pumpAndSettle();
    expect(findText('짧은 글이에요.'), findsNothing);
    await tap(tester, findText('박서연 회원님께 보내기'));
    expect(demo.sentLogs['박서연']!.single.items.map((x) => x.desc), ['내가 쓴 설명', '']);
  });

  testWidgets('쓰는 동안에는 보낼 수 없다', (tester) async {
    final wait = Completer<Map<int, String>>();
    writeLogDescs = (_) => wait.future;
    await open(tester, Routes.logWrite, args: '박서연');
    await writeMemo(tester, '런지 12개');
    await tap(tester, findText('AI로 일지 쓰기'));
    expect(findText('AI가 쓰고 있어요'), findsOneWidget);
    await tap(tester, findText('박서연 회원님께 보내기'));
    expect(demo.sentLogs['박서연'], isNull);
    wait.complete({0: good('런지')});
    await tester.pumpAndSettle();
    await tap(tester, findText('박서연 회원님께 보내기'));
    expect(demo.sentLogs['박서연']!.single.items.single.desc, good('런지'));
  });

  group('기록 견주기', () {
    RecordCheck check(LogItem now, LogItem old) => checkRecord(now, [log([old])]);
    const ten = [LogSet(kg: '10', reps: 20)];

    test('늘었을 때만 최고, 같으면 아니다', () {
      expect(check(item('런지', ten), item('스쿼트', ten)).first, isTrue);
      expect(check(item('벤치', ten), item('벤치프레스', ten)).improved, isNull);
      expect(check(item('벤치프레스', const [LogSet(kg: '10', reps: 21)]), item('벤치프레스', ten)).improved?.reps, 21);
      expect(check(item('벤치프레스', const [LogSet(kg: '7.5', reps: 30)]), item('벤치프레스', ten)).improved, isNull);
      expect(check(item('벤치프레스', const [LogSet(kg: '12.5', reps: 20, note: '보조')]), item('벤치프레스', ten)).improved, isNull);
    });

    test('도와주는 기구는 가벼울수록 높은 기록이고, 다른 바는 다른 종목이다', () {
      expect(check(item('어시스트 풀업', const [LogSet(kg: '30', reps: 20)]), item('어시스트 풀업', const [LogSet(kg: '50', reps: 20)])).improved?.kg, '30');
      expect(check(item('어시스트 풀업', const [LogSet(kg: '50', reps: 20)]), item('어시스트 풀업', const [LogSet(kg: '30', reps: 20)])).improved, isNull);
      expect(check(item('벤치프레스 (숏바)', ten), item('벤치프레스', ten)).first, isTrue);
    });

    test('한쪽 무게와 전체 무게는 견주지 않는다', () {
      expect(check(item('벤치프레스', const [LogSet(kg: '40', reps: 10)]), item('벤치프레스', const [LogSet(kg: '15', reps: 10, perSide: true)])).improved, isNull);
    });
  });

  test('지난 설명에 회원 이름이 있어도 빼고 보내고, 규칙에 안 맞는 글을 찾는다', () {
    final past = [log([item('런지', const [LogSet(reps: 10)], desc: '박서연님 무릎을 조심하세요')])];
    final sent = logAiRequest([item('런지', const [LogSet(reps: 12)])], past, '박서연');
    expect(sent.single['lastDesc'], '회원님 무릎을 조심하세요');
    expect(descProblems(good('런지')), isEmpty);
    expect(descProblems('끝까지 해내셨어요 !'), ['5문장보다 짧아요', "'해내셨'은 쓰지 않는 말이에요"]);
    expect(parseLogMemo(memo).unknown, isEmpty);
  });
}
