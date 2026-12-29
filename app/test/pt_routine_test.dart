import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/logic/pt_routine.dart';
import 'package:fitness_app/main.dart';
import 'package:fitness_app/routes.dart';
import 'package:fitness_app/services/pt_writer_service.dart';
import 'package:fitness_app/state/demo_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'finders.dart';

/// PT 회원 개인운동 루틴 (사용자 요청 2026-12-29). 오늘은 12월 7일 월요일
void main() {
  LogItem item(String name, String kg, int reps, {bool linked = false, String note = '', bool perSide = false}) =>
      LogItem.of(name, [LogSet(kg: kg, reps: reps, sets: 3, note: note, perSide: perSide)], linked: linked);
  WorkoutLog log(String date, List<LogItem> items) => WorkoutLog(date, '수업', items, const [], '', stamps.first);

  // 최근이 앞
  final logs = [
    log('12월 5일', [item('힙 쓰러스트', '15', 15, perSide: true), item('시티드 로우', '35', 20), item('벤치프레스', '45', 5, note: '보조')]),
    log('11월 20일', [
      item('시티드 로우', '40', 20, note: '최고'), item('벤치프레스', '40', 10), item('덤벨 컬', '5', 15, linked: true),
      item('스쿼트', '40', 15), item('랫 풀다운', '30', 20), item('덤벨 숄더 프레스', '4', 20), item('비밀 운동', '10', 12), item('레그 컬', '20', 15, note: '보조'),
    ]),
  ];
  final monday = DateTime(2026, 12, 14);
  RoutineInput input({RoutinePrefs? prefs, Set<int> classDays = const {3}, bool undecided = false, PtRoutine? last}) => RoutineInput.of(
      member: '김지아', logs: logs, prefs: prefs ?? RoutinePrefs(), week: monday, classDays: classDays, undecided: undecided, last: last);
  int id(RoutineInput i, String name) => i.usable.indexWhere((x) => x.name == name);

  group('계산', () {
    test('배운 종목과 최고 기록: 보조한 세트는 빼고, 최근 7일에 처음 배운 것은 새 종목', () {
      final by = {for (final x in learnedFrom(logs)) x.name: x};
      expect(by.length, 9);
      expect(by['시티드 로우']!.best.kg, '40');
      expect(by['시티드 로우']!.isNew, isFalse);
      expect(by['벤치프레스']!.best.kg, '40', reason: '45키로는 도와준 세트');
      expect(by['힙 쓰러스트']!.isNew, isTrue);
      expect(by['레그 컬']!.helped, isTrue);
      expect(doseLines(by['시티드 로우']!.toItem().records, kakao: true), ['40키로 20개 4세트']);
      expect(learnedCombos(logs).length, 1);
    });

    test('수업 날과 일요일, 지난 날은 빼고, 수업을 모르면 주 3일', () {
      String days(List<DateTime> d) => d.map((x) => dayLabels[x.weekday - 1]).join();
      expect(days(routineDays(monday, {1, 3}, undecided: false)), '화목금토');
      expect(days(routineDays(monday, {}, undecided: true)), '월수금');
      expect(routineDays(DateTime(2026, 11, 30), {}, undecided: false), isEmpty);
    });

    test('서버로 이름·무게·불편한 부위를 보내지 않고, 불편한 부위 운동과 모르는 운동은 뺀다', () {
      final prefs = RoutinePrefs()
        ..pains.add('무릎')
        ..note = '김지아님은 하체 두 번';
      final i = input(prefs: prefs);
      expect(i.usable.map((x) => x.name), isNot(anyOf(contains('스쿼트'), contains('비밀 운동'), contains('레그 컬'))));
      final sent = i.request.toString();
      for (final secret in ['김지아', '무릎', '40', '키로']) {
        expect(sent, isNot(contains(secret)));
      }
      expect(i.build({'days': [], 'reason': ''}).caution, contains('무릎'));
    });
  });

  test('3분할은 마지막 수업 다음 부위부터 수업 날을 넣어 차례로 돌린다', () {
    // 마지막 수업(힙 쓰러스트·시티드 로우·벤치프레스)은 같은 수라 순서가 앞인 등으로 본다 → 월 가슴+팔
    final i = input(classDays: {1, 4});
    expect([for (final d in i.request['days'] as List) '${d['weekday']} ${(d['parts'] as List).join('+')}'],
        ['화 하체+어깨', '수 등+어깨', '금 하체+어깨', '토 등+어깨']);
    expect(i.guess, '수업 부위는 순서로 짐작했어요: 월 가슴+팔, 목 가슴+팔');
    final off = input(prefs: RoutinePrefs()..split = false);
    expect((off.request['days'] as List).every((d) => (d['parts'] as List).isEmpty), isTrue);
    expect(off.guess, isEmpty);
  });

  group('AI 답 검사', () {
    Map<String, dynamic> plan(List<List<List<int>>> days) => {
          'days': [for (final (i, g) in days.indexed) {'id': i, 'part': '전신', 'groups': g}],
          'reason': '이유',
        };

    test('없는 운동과 겹친 운동은 버리고, 배운 조합만 묶는다', () {
      final i = input(prefs: RoutinePrefs()..superset = true, classDays: {2, 3, 4, 5, 6});
      final (bench, curl, row) = (id(i, '벤치프레스'), id(i, '덤벨 컬'), id(i, '시티드 로우'));
      final r = i.build(plan([[[bench, curl], [row, id(i, '스쿼트')], [99], [row]]]));
      expect(routineLines(r.days.single), [
        '벤치프레스 40키로 10개 4세트 + 덤벨 컬 5키로 15개 4세트 (슈퍼세트)', '시티드 로우 40키로 20개 4세트', '스쿼트 40키로 15개 4세트',
      ]);
      expect(r.checks, contains('새로 배웠는데 빠진 운동: 힙 쓰러스트'));
      // 묶은 운동을 빼면 남은 것은 따로
      expect(r.days.single.replace(0, null).items.first.linked, isFalse);
      // 슈퍼세트를 켜지 않은 회원은 묶지 않는다
      final off = input(classDays: {2, 3, 4, 5, 6}).build(plan([[[bench, curl]]]));
      expect(off.days.single.items.any((x) => x.linked), isFalse);
    });

    test('카톡 글은 선생님이 쓰던 모양 그대로', () {
      final i = input(classDays: {2, 3, 4, 5, 6});
      final r = i.build(plan([[[id(i, '시티드 로우')], [id(i, '덤벨 숄더 프레스')], [id(i, '힙 쓰러스트')]]]), notice: '금요일은 6시까지 운영합니다~!');
      expect(kakaoRoutineText('회원E', r),
          '회원E님 이번주 개인운동 루틴입니다 !\n\n월요일 (12/14) 등 + 어깨 + 하체\n1. 시티드 로우 40키로 20개 4세트\n2. 덤벨 숄더 프레스 4키로 20개 4세트\n3. 힙 쓰러스트 한쪽 15키로 15개 4세트\n\n금요일은 6시까지 운영합니다~!');
    });
  });

  group('화면', () {
    final real = writeRoutine;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      demo.switchRole('trainer');
      demo.sentLogs.clear();
      demo.resetRoutines();
      writeRoutine = (req) async => {
            'days': [
              for (final d in req['days'] as List) {'id': d['id'], 'part': '', 'groups': [[0], [1], [2], [3]]},
            ],
            'reason': '지난 수업과 겹치지 않게 짰어요',
          };
    });
    tearDown(() => writeRoutine = real);

    Future<void> open(WidgetTester tester, String route, {double scale = 1}) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(const FitnessApp());
      await tester.pumpAndSettle();
      demoNavigatorKey.currentState!.pushNamed(route);
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      ScaffoldMessenger.maybeOf(tester.element(find.byType(Scaffold).last))?.removeCurrentSnackBar();
      await tester.pumpAndSettle();
      final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;
      if (f.evaluate().isEmpty) {
        await tester.scrollUntilVisible(f, 200, scrollable: page);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(f.first);
      await tester.pumpAndSettle();
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    testWidgets('짜고, 고치고, 보내면 회원의 PT 탭 > 개인운동에 보인다', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await open(tester, Routes.routineWrite);
      await tap(tester, find.widgetWithText(ChoiceChip, '김지아'));
      await tap(tester, findText('김지아 회원님 루틴 짜기'));
      expect(demo.routineDrafts['김지아']!.values.single.days.first.items.length, 4);
      expect(demo.sentRoutines['김지아'], isNull, reason: '누르기 전에는 보내지 않는다');

      await tap(tester, findText('바벨 스쿼트'));
      await tap(tester, findText('이 운동 빼기'));
      expect(demo.routineDrafts['김지아']!.values.single.days.first.items.length, 3);
      await tap(tester, findText('카톡용으로 복사'));
      expect(copied, startsWith('김지아님 이번주 개인운동 루틴입니다 !'));
      expect(copied, isNot(contains('겹치지')));
      await tap(tester, findText('김지아 회원님께 보내기'));
      expect(findText('회원님께 보낸 루틴이에요'), findsOneWidget);

      demoNavigatorKey.currentState!.pop();
      demo.switchRole('member');
      demo.openPtTab('개인운동');
      await tester.pumpAndSettle();
      expect(findTextContaining('주 개인운동'), findsOneWidget);
      expect(findTextContaining('지난 수업과 겹치지'), findsNothing, reason: '선생님만 보는 글');
      expect(tester.takeException(), isNull);
    });

    testWidgets('일지가 없는 회원은 이유를 알리고, 실패해도 멈추지 않는다', (tester) async {
      await open(tester, Routes.routineWrite);
      await tap(tester, find.widgetWithText(ChoiceChip, '박서연'));
      await tap(tester, findText('박서연 회원님 루틴 짜기'));
      expect(findTextContaining('박서연 회원님: 배운 운동이 아직 없어요'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await tap(tester, find.widgetWithText(ChoiceChip, '박서연'));
      await tap(tester, find.widgetWithText(ChoiceChip, '김지아'));
      writeRoutine = (_) async => throw const PtWriterException('AI가 지금 바빠요. 잠시 뒤 다시 눌러 주세요');
      await tap(tester, findText('김지아 회원님 루틴 짜기'));
      expect(findText('AI가 지금 바빠요. 잠시 뒤 다시 눌러 주세요'), findsOneWidget);
      expect(findText('김지아 회원님 루틴 짜기'), findsOneWidget);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('글씨 $scale배에서 넘치지 않는다', (tester) async {
        await open(tester, Routes.routineWrite, scale: scale);
        await tap(tester, find.widgetWithText(ChoiceChip, '김지아'));
        await tap(tester, findText('김지아 회원님 루틴 짜기'));
        await tap(tester, findText('+ 운동 추가'));
        expect(findText('넣기'), findsOneWidget);
        expect(tester.takeException(), isNull);
        demo.sentRoutines['김지아'] = {...demo.routineDrafts['김지아']!};
        demoNavigatorKey.currentState!..pop()..pop();
        demo.switchRole('member');
        demo.openPtTab('개인운동');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
