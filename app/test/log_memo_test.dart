import 'package:fitness_app/data/exercise_match.dart';
import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/logic/log_memo.dart';
import 'package:flutter_test/flutter_test.dart';

/// 메모처럼 적은 일지를 종목·세트로 풀기 (사용자 요청 2026-12-28)
void main() {
  List<String> read(String memo) => [
        for (final x in parseLogMemo(memo).items)
          '${x.linked ? '+' : ''}${x.name}: ${doseLines([for (final s in x.sets) s.toLogSet()], kakao: true).join(' | ')}',
      ];

  const sample = '''
운동일지 작성해줘

회원A님

1. 런지

12개,12개,10개,10개

2. 이너타이

12.5키로 20개
15키로 20개 3세트 -보조

3. 벤치프레스-숏바

빈바 20개 2세트
10키로 20개 2세트

4. 케이블 푸쉬 다운-일자바

10키로 20개
12.5키로 20개 3세트''';

  test('선생님이 평소 적는 메모를 그대로 푼다', () {
    final r = parseLogMemo(sample);
    expect(r.member, '회원A');
    expect(r.unknown, isEmpty);
    expect(read(sample), [
      '런지: 12개, 12개, 10개, 10개',
      '이너타이: 12.5키로 20개 | 15키로 20개 3세트 (보조)',
      '벤치프레스 (숏바): 빈바 20개 2세트 | 10키로 20개 2세트',
      '케이블 푸쉬 다운 (일자바): 10키로 20개 | 12.5키로 20개 3세트',
    ]);
    expect([for (final x in r.items) matchExercise(x.name)?.id], ['lunge', null, 'bench', 'pushdown']);
  });

  test('한 줄로, 단위 없이 적어도 푼다', () {
    expect(read('스쿼트 40 15 / 50 12 / 60 8\n레그프레스 100 12 3\n런지 맨몸 20 3\n플랭크 40초 3\n런닝머신 10분'), [
      '스쿼트: 40키로 15개 | 50키로 12개 | 60키로 8개',
      '레그프레스: 100키로 12개 3세트',
      '런지: 20개 3세트',
      '플랭크: 40초 3세트',
      '런닝머신: 10분',
    ]);
    expect(read('스쿼트60kg 8회 x 4세트\n벤치프레스 40kg x 10 x 3\n맨몸 스쿼트 20개 3세트'),
        ['스쿼트: 60키로 8개 4세트', '벤치프레스: 40키로 10개 3세트', '맨몸 스쿼트: 20개 3세트']);
    expect(read('덤벨컬\n5키로 15개, 12개, 10개'), ['덤벨컬: 5키로 15개, 12개, 10개'], reason: '뒤에 횟수만 적으면 같은 무게');
    expect(read('사이드 레터럴(1초 버티기) 2키로 20개 4세트'), ['사이드 레터럴(1초 버티기): 2키로 20개 4세트']);
    expect(read('힙쓰러스트 한쪽 15키로 15개 4세트\n덤벨로우 10키로 한쪽 12개'), ['힙쓰러스트: 한쪽 15키로 15개 4세트', '덤벨로우: 한쪽 10키로 12개']);
  });

  test('슈퍼세트와 트라이세트', () {
    expect(read('1. 벤치프레스 한쪽 7.5키로 10개 + 덤벨컬 5키로 15개 3세트'), ['벤치프레스: 한쪽 7.5키로 10개 3세트', '+덤벨컬: 5키로 15개 3세트']);
    expect(read('1. 렛풀다운(뒤) + 밀리터리프레스\n20키로 15개 + 빈바 10개 3세트\n25키로 12개 + 빈바 10개'),
        ['렛풀다운(뒤): 20키로 15개 3세트 | 25키로 12개', '+밀리터리프레스: 빈바 10개 3세트 | 빈바 10개']);
    expect(read('런지 + 스쿼트 + 플랭크\n런지 20개 3세트\n스쿼트 20키로 15개 3세트\n플랭크 30초 3세트'),
        ['런지: 20개 3세트', '+스쿼트: 20키로 15개 3세트', '+플랭크: 30초 3세트']);
    final byTurn = parseLogMemo('런지 + 스쿼트\n20개\n20키로 15개\n3세트').items;
    expect([for (final x in byTurn) (x.sets.single.reps, x.sets.single.sets, x.unsure)], [(20, 3, true), (15, 3, true)]);
    expect(read('프론트+백런지 12개 3세트'), ['프론트 백 런지: 12개 3세트']);
  });

  test('다 쓴 일지를 붙여 넣으면 설명은 종목 설명으로 들어간다', () {
    final r = parseLogMemo('''
오늘 하셨던 운동입니다 !

1. 런지
12개, 12개
오늘 처음 배운 운동인데 첫 세트부터 12개씩 하셨어요 ! 체중은 앞발에 실어주세요.
10키로에서도 자세가 좋았어요 !

2. 이너타이
15키로 20개 3세트 (보조)
등은 등받이에 붙이고 앉아주시면 됩니다.

오늘 고생많으셨습니다 !''');
    expect(r.unknown, isEmpty);
    expect(r.items.map((x) => x.sets.length), [2, 1]);
    expect(r.items.first.desc.length, 2);
    expect(r.items.last.sets.single.note, '보조');
    expect(r.items.last.desc.single, startsWith('등은 등받이에'));
  });

  test('모르는 줄은 버리지 않고 알려 준다. 모르는 종목도 적은 이름 그대로 남는다', () {
    final r = parseLogMemo('오늘 컨디션 좋음\n스쿼트 20키로 10개\n만두 던지기\n5키로 10개\n20키로');
    expect(r.unknown, ['오늘 컨디션 좋음']);
    expect(r.items.map((x) => x.name), ['스쿼트', '만두 던지기']);
    expect(r.items.last.sets.last.reps, isNull, reason: '횟수가 없으면 지어내지 않는다');
    expect(parseLogMemo('').items, isEmpty);
    expect(parseLogMemo('20키로 10개').unknown, ['20키로 10개']);
  });

  test('카톡 글은 선생님이 쓰는 모양으로 나온다', () {
    final items = [
      for (final x in parseLogMemo(sample).items) LogItem.of(x.name, [for (final s in x.sets) s.toLogSet()], linked: x.linked, desc: x.name == '런지' ? '무릎이 90도가 되게 내려가주세요.' : ''),
    ];
    final text = kakaoLogText(items, '');
    expect(text, startsWith('오늘 하셨던 운동입니다 !\n\n1. 런지\n12개, 12개, 10개, 10개\n무릎이 90도가 되게 내려가주세요.\n\n2. 이너타이\n12.5키로 20개\n15키로 20개 3세트 (보조)\n'));
    expect(text, endsWith('\n\n오늘 고생많으셨습니다 !'));
    expect('고생많으셨습니다'.allMatches(kakaoLogText(items, '오늘 고생많으셨습니다 !')).length, 1);
    expect(kakaoLogText(items, '', day: '12월 27일에'), startsWith('12월 27일에 하셨던 운동입니다 !'));
    final pair = [LogItem.of('벤치프레스', const [LogSet(kg: '10', reps: 10, sets: 3)]), LogItem.of('덤벨컬', const [LogSet(kg: '5', reps: 15, sets: 3)], linked: true)];
    expect(kakaoLogText(pair, ''), contains('1. 벤치프레스 + 덤벨컬 (슈퍼세트)\n벤치프레스\n10키로 10개 3세트\n덤벨컬\n5키로 15개 3세트\n'));
  });
}
