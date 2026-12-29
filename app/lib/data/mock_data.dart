/// 화면 확인용 더미 데이터. Supabase를 붙이면 실제 데이터로 바뀐다.
library;

import 'dart:typed_data';

class Food {
  const Food(this.name, this.grams, this.altName, this.altGrams, {this.cheaper = false});
  final String name;
  final int grams;
  final String altName;
  final int altGrams;

  /// 식비 예산에 맞추려고 바꿔 넣은 음식인지
  final bool cheaper;
}

class Meal {
  const Meal(this.title, this.kcal, this.foods);
  final String title;
  final int kcal;
  final List<Food> foods;
}

const mealDays = <List<Meal>>[
  [
    Meal('아침', 570, [
      Food('오트밀', 60, '현미 시리얼', 60),
      Food('달걀', 100, '두부', 150),
      Food('바나나', 120, '사과', 150),
      Food('아몬드', 15, '호두', 15),
    ]),
    Meal('점심', 650, [
      Food('닭가슴살', 170, '소고기 우둔살', 130),
      Food('현미밥', 200, '고구마', 220),
      Food('샐러드 채소', 100, '쌈채소', 100),
      Food('올리브오일', 10, '아보카도', 50),
    ]),
    Meal('간식', 310, [
      Food('그릭요거트', 200, '무가당 플레인 요거트', 200),
      Food('블루베리', 50, '딸기', 100),
      Food('호두', 20, '아몬드', 20),
    ]),
    Meal('저녁', 530, [
      Food('연어구이', 150, '고등어구이', 150),
      Food('고구마', 200, '현미밥', 140),
      Food('브로콜리', 100, '아스파라거스', 100),
    ]),
  ],
  [
    Meal('아침', 580, [
      Food('통밀빵', 100, '호밀빵', 100),
      Food('아보카도', 70, '땅콩버터', 15),
      Food('달걀', 150, '닭가슴살', 100),
    ]),
    Meal('점심', 650, [
      Food('소고기 우둔살', 150, '닭안심', 170),
      Food('잡곡밥', 200, '고구마', 250),
      Food('비빔 채소', 150, '쌈채소', 150),
      Food('참기름', 5, '들기름', 5),
    ]),
    Meal('간식', 310, [
      Food('단백질 분말', 30, '그릭요거트', 200),
      Food('사과', 200, '배', 200),
      Food('아몬드', 15, '호두', 15),
    ]),
    Meal('저녁', 540, [
      Food('두부', 250, '닭가슴살', 150),
      Food('잡곡밥', 200, '귀리밥', 200),
      Food('나물', 150, '구운 채소', 150),
      Food('참기름', 5, '들기름', 5),
    ]),
  ],
];

class Exercise {
  const Exercise(this.name, this.amount, this.sets, {this.loudAlt});
  final String name;

  /// 층간소음 걱정이 없을 때 바꿔 쓰는 점프 동작 (프로토타입 규칙)
  final String? loudAlt;

  /// '8개' 또는 '40초'
  final String amount;
  final int sets;
}

class WorkoutDay {
  const WorkoutDay(this.title, this.items, {this.atHome = false, this.removed = 0, this.tooHard = 0, this.substitutes = const {}});
  final String title;
  final List<Exercise> items;

  /// 집에서 하는 날인지 (장소 '둘 다'면 헬스장 날과 집 날이 섞인다)
  final bool atHome;

  /// 뺀 종목 수: 조건(장소·장비·소음·통증)에 맞지 않거나 아직 어려운 것
  final int removed;

  /// [removed] 중 조건은 맞는데 초보에게 어려워서 뺀 수 (리뷰 12/28 #2)
  final int tooHard;

  /// 아픈 부위 때문에 뺀 자리에 대신 넣은 운동 이름 (사용자 결정 2026-12-28)
  final Set<String> substitutes;

  /// 이날 실제로 남아 있는 대신 넣은 운동 수
  int get swapped => items.where((x) => substitutes.contains(x.name)).length;
  bool get isRest => items.isEmpty;
}

const dayLabels = ['월', '화', '수', '목', '금', '토', '일'];

/// 헬스장 운동 세션. 운동하는 날 수만큼 이 순서대로 돌아가며 쓴다 (이어지는 날에 같은 부위가 겹치지 않는 순서)
const gymSessions = [
  WorkoutDay('가슴 · 삼두', [
    Exercise('벤치프레스', '8개', 4),
    Exercise('인클라인 덤벨 프레스', '10개', 3),
    Exercise('케이블 크로스오버', '12개', 3),
    Exercise('트라이셉스 푸시다운', '12개', 3),
  ]),
  WorkoutDay('등 · 이두', [
    Exercise('랫 풀다운', '10개', 4),
    Exercise('바벨 로우', '8개', 4),
    Exercise('시티드 로우', '12개', 3),
    Exercise('덤벨 컬', '12개', 3),
  ]),
  WorkoutDay('하체', [
    Exercise('바벨 스쿼트', '8개', 4),
    Exercise('루마니안 데드리프트', '10개', 3),
    Exercise('레그 프레스', '12개', 3),
    Exercise('레그 컬', '12개', 3),
  ]),
  WorkoutDay('어깨 · 복부', [
    Exercise('오버헤드 프레스', '8개', 4),
    Exercise('사이드 레터럴 레이즈', '15개', 3),
    Exercise('페이스 풀', '15개', 3),
    Exercise('플랭크', '40초', 3),
  ]),
  WorkoutDay('전신', [
    Exercise('데드리프트', '6개', 4),
    Exercise('인클라인 덤벨 프레스', '10개', 3),
    Exercise('시티드 로우', '12개', 3),
    Exercise('레그 프레스', '12개', 3),
  ]),
];

/// 집 · 맨몸 세션 (loudAlt는 층간소음 걱정이 '아니오'일 때 쓰는 점프 동작)
const homeBodyweightSessions = [
  WorkoutDay('하체 · 코어', [
    Exercise('맨몸 스쿼트', '12개', 3, loudAlt: '점프 스쿼트'),
    Exercise('제자리 런지', '10개', 3, loudAlt: '점프 런지'),
    Exercise('힙 브릿지', '15개', 3),
    Exercise('데드버그', '10개', 3),
  ]),
  WorkoutDay('상체 · 코어', [
    Exercise('무릎 푸시업', '10개', 3, loudAlt: '푸시업'),
    Exercise('슈퍼맨', '10개', 3),
    Exercise('사이드 플랭크', '20초', 3),
    Exercise('버드독', '10개', 3),
  ]),
  WorkoutDay('전신 서킷', [
    Exercise('맨몸 스쿼트', '12개', 3, loudAlt: '버피'),
    Exercise('무릎 푸시업', '8개', 3, loudAlt: '푸시업'),
    Exercise('버드독', '10개', 3, loudAlt: '마운틴 클라이머'),
    Exercise('플랭크', '30초', 3),
  ]),
  WorkoutDay('하체 · 상체', [
    Exercise('글루트 브릿지', '15개', 3),
    Exercise('제자리 런지', '10개', 3, loudAlt: '점프 런지'),
    Exercise('벽 푸시업', '12개', 3, loudAlt: '푸시업'),
    Exercise('데드버그', '10개', 3),
  ]),
];

/// 집 · 밴드·덤벨 세션
const homeDumbbellSessions = [
  WorkoutDay('상체 (밴드·덤벨)', [
    Exercise('바닥 덤벨 프레스', '10개', 4),
    Exercise('밴드 로우', '12개', 4),
    Exercise('덤벨 숄더 프레스', '10개', 3),
    Exercise('덤벨 컬', '12개', 3),
  ]),
  WorkoutDay('하체 (덤벨)', [
    Exercise('고블릿 스쿼트', '10개', 4),
    Exercise('덤벨 루마니안 데드리프트', '10개', 3),
    Exercise('한 다리 스플릿 스쿼트', '8개', 3),
    Exercise('힙 쓰러스트', '12개', 3),
  ]),
  WorkoutDay('상체 (밴드·덤벨)', [
    Exercise('덤벨 로우', '10개', 4),
    Exercise('밴드 페이스 풀', '15개', 3),
    Exercise('바닥 덤벨 프레스', '10개', 3),
    Exercise('트라이셉스 킥백', '12개', 3),
  ]),
  WorkoutDay('하체 · 코어', [
    Exercise('고블릿 스쿼트', '10개', 4),
    Exercise('힙 쓰러스트', '12개', 3),
    Exercise('카프 레이즈', '15개', 3),
    Exercise('플랭크', '40초', 3),
  ]),
];

class MealPost {
  const MealPost(this.date, this.note, this.reply,
      {this.isToday = false, this.hasPhoto = true, this.kcal, this.kcalEdited = false, this.replied = true, this.seen = true, this.recordOnly = false, this.photo});
  final String date;
  final String note;
  final String reply;
  final bool isToday;

  /// 글만 올린 식단이면 false (결정 d1101-2)
  final bool hasPhoto;

  /// 올린 사진. 앱 메모리에만 두어 앱을 다시 열면 없다 (사용자 요청 2026-12-27)
  final Uint8List? photo;

  /// AI가 추정한 칼로리. 같은 끼니의 '먹었어요'보다 먼저 쓴다 (결정 d1107-2)
  final int? kcal;

  /// 회원이 칼로리를 고친 글 (결정 d1111-2)
  MealPost withKcal(int value) =>
      MealPost(date, note, reply, isToday: isToday, hasPhoto: hasPhoto, photo: photo, kcal: value, kcalEdited: true, replied: replied, seen: seen);

  /// AI 답변을 받은 글. 칼로리는 답변을 받은 뒤에만 채운다 (리뷰 11/13 #1)
  /// 화면을 나가 있는 동안 받은 답변은 아직 안 본 것으로 둔다 (결정 d1116-1)
  MealPost withReply(int value, {bool seen = true}) =>
      MealPost(date, note, reply, isToday: isToday, hasPhoto: hasPhoto, photo: photo, kcal: value, replied: true, seen: seen);

  /// 날짜가 바뀌어 지난 글이 된 글. '오늘 점심' → '12월 18일 점심' (리뷰 12/19 #2)
  MealPost asPast(String day) => MealPost(date.replaceFirst('오늘', day), note, reply,
      hasPhoto: hasPhoto, photo: photo, kcal: kcal, kcalEdited: kcalEdited, replied: replied, seen: seen, recordOnly: recordOnly);

  /// 회원이 답변 화면을 열어 본 글
  MealPost withSeen() =>
      MealPost(date, note, reply, isToday: isToday, hasPhoto: hasPhoto, photo: photo, kcal: kcal, kcalEdited: kcalEdited, replied: replied);

  /// AI 답변을 받았는지. 실패한 글은 다시 열어도 답변이 온 것처럼 보이지 않게 한다
  final bool replied;

  /// 회원이 칼로리를 고쳤는지. 고친 값을 AI 추정처럼 보이지 않게 (리뷰 11/12 #1)
  final bool kcalEdited;

  /// 받은 답변을 회원이 봤는지. false면 목록에 '답변 왔어요'로 보인다 (결정 d1116-1)
  final bool seen;

  /// AI 무료 횟수를 다 써서 답변 없이 사진·메모만 남긴 글 (결정 d1201-1). AI를 부르지 않고 횟수도 쓰지 않는다
  final bool recordOnly;

  /// 오늘 올린 글을 폰에 저장할 때 (리뷰 12/10 #4). 사진 자체는 넣지 않는다
  Map<String, Object?> toJson() => {
        'date': date, 'note': note, 'reply': reply, 'isToday': isToday, 'hasPhoto': hasPhoto, 'kcal': kcal,
        'kcalEdited': kcalEdited, 'replied': replied, 'seen': seen, 'recordOnly': recordOnly,
      };

  factory MealPost.fromJson(Map<String, dynamic> j) => MealPost(j['date'] as String, j['note'] as String, j['reply'] as String,
      isToday: j['isToday'] == true, hasPhoto: j['hasPhoto'] != false, kcal: j['kcal'] as int?, kcalEdited: j['kcalEdited'] == true,
      replied: j['replied'] != false, seen: j['seen'] != false, recordOnly: j['recordOnly'] == true);
}

/// 의료 조언 안내는 답변 화면 아래(Disclaimer)에 따로 있어 답변 글에는 넣지 않는다. 실제 AI 답변도 같게 (디자인 리뷰 11/30 #4)
const sampleMealReply =
    '단백질은 충분해요. 탄수화물은 밥 1공기로 적당합니다. 채소가 조금 부족하니 샐러드나 나물을 한 접시 더해 보세요.';

const initialMealPosts = [
  MealPost('어제 점심', '제육덮밥 1공기, 샐러드',
      '단백질은 충분해요. 밥 양이 많아서 절반만 드시면 목표 칼로리에 더 가까워요.'),
];

/// 일지에 적는 세트 한 줄. 같은 무게·횟수로 여러 세트면 [sets]로 묶는다 (사용자 요청 2026-12-28)
class LogSet {
  const LogSet({this.kg = '', this.reps = 0, this.sets = 1, this.seconds = false, this.bar = false, this.perSide = false, this.note = ''});

  /// 비었으면 맨몸
  final String kg;

  /// 횟수. [seconds]면 초
  final int reps;
  final int sets;
  final bool seconds;

  /// 빈 바
  final bool bar;

  /// 한쪽 원판 무게
  final bool perSide;

  /// '보조'처럼 덧붙인 말
  final String note;

  Map<String, Object?> toJson() =>
      {'kg': kg, 'reps': reps, 'sets': sets, 'seconds': seconds, 'bar': bar, 'perSide': perSide, 'note': note};

  factory LogSet.fromJson(Map<String, dynamic> j) => LogSet(
      kg: j['kg'] as String, reps: j['reps'] as int, sets: j['sets'] as int, seconds: j['seconds'] == true,
      bar: j['bar'] == true, perSide: j['perSide'] == true, note: j['note'] as String);

  String get amount => !seconds ? '$reps개' : (reps >= 60 && reps % 60 == 0 ? '${reps ~/ 60}분' : '$reps초');
  String get weight => bar ? '빈 바' : (kg.isEmpty ? '체중' : '${perSide ? '한쪽 ' : ''}${kg}kg');

  /// 카톡 일지에 쓰는 말 ('15키로', 맨몸이면 비움)
  String get kakaoWeight => bar ? '빈바' : (kg.isEmpty ? '' : '${perSide ? '한쪽 ' : ''}$kg키로');

  bool _joins(LogSet o) => sets == 1 && o.sets == 1 && weight == o.weight && note.isEmpty && o.note.isEmpty;
}

/// 세트 줄을 글로. 한 세트씩 횟수만 다르면 한 줄로 잇는다: '체중 · 12개, 12개, 10개'
/// [kakao]면 선생님이 카톡에 쓰는 모양으로: '15키로 20개 3세트 (보조)'
List<String> doseLines(List<LogSet> sets, {bool kakao = false}) {
  final out = <String>[];
  for (var i = 0; i < sets.length;) {
    var j = i + 1;
    while (j < sets.length && sets[i]._joins(sets[j])) {
      j++;
    }
    final s = sets[i];
    final amounts = [for (final x in sets.sublist(i, j)) x.amount].join(', ');
    final note = s.note.isEmpty ? '' : ' (${s.note})';
    if (kakao) {
      final count = j - i > 1 || s.sets == 1 ? '' : ' ${s.sets}세트';
      out.add('${s.kakaoWeight.isEmpty ? '' : '${s.kakaoWeight} '}$amounts$count$note');
    } else {
      out.add('${s.weight} · $amounts${j - i > 1 ? '' : ' × ${s.sets}세트'}$note');
    }
    i = j;
  }
  return out;
}

class LogItem {
  const LogItem(this.name, this.weight, this.reps, this.sets, {this.lines = const [], this.linked = false, this.desc = ''});

  /// 세트마다 무게·횟수가 다른 기록. 앞의 네 값은 첫 줄 값
  LogItem.of(this.name, this.lines, {this.linked = false, this.desc = ''})
      : weight = lines.first.weight,
        reps = lines.first.amount,
        sets = lines.first.sets;
  final String name;
  final String weight;
  final String reps;
  final int sets;
  final List<LogSet> lines;

  /// 앞 종목과 묶어서 했는지 (슈퍼세트·트라이세트)
  final bool linked;

  /// 이 종목의 자세 설명
  final String desc;

  Map<String, Object?> toJson() => {
        'name': name, 'weight': weight, 'reps': reps, 'sets': sets, 'linked': linked, 'desc': desc,
        'lines': [for (final l in lines) l.toJson()],
      };

  factory LogItem.fromJson(Map<String, dynamic> j) => LogItem(
      j['name'] as String, j['weight'] as String, j['reps'] as String, j['sets'] as int,
      lines: [for (final l in j['lines'] as List) LogSet.fromJson(l as Map<String, dynamic>)],
      linked: j['linked'] == true, desc: j['desc'] as String);

  /// 세트 줄. 예전 방식(한 줄)으로 적은 일지도 같은 모양으로 읽는다
  List<LogSet> get records => lines.isNotEmpty
      ? lines
      : [
          LogSet(
            kg: weight == '체중' ? '' : weight.replaceAll('kg', ''),
            reps: int.tryParse(reps.replaceAll(RegExp('[^0-9]'), '')) ?? 0,
            sets: sets,
            seconds: reps.endsWith('초'),
          ),
        ];

  /// 기획서 순서(무게 → 횟수 → 세트)대로 한 곳에서 만든다. 예: '60kg · 8개 × 4세트' (리뷰 11/02 #6)
  String get dose => lines.isEmpty ? '$weight · $reps × $sets세트' : doseLines(lines).join('\n');
}

class LogVideo {
  const LogVideo(this.name, this.daysLeft, {this.row});
  final String name;
  final int daysLeft;

  /// 일지의 몇 번째 줄(0부터)에 붙은 영상인지. 같은 종목을 두 줄로 적어도 제자리에 붙게 (리뷰 11/29 #2)
  final int? row;

  Map<String, Object?> toJson() => {'name': name, 'daysLeft': daysLeft, 'row': row};

  factory LogVideo.fromJson(Map<String, dynamic> j) => LogVideo(j['name'] as String, j['daysLeft'] as int, row: j['row'] as int?);
}

class WorkoutLog {
  const WorkoutLog(this.date, this.title, this.items, this.videos, this.comment,
      this.stamp, {this.edited = false});
  final String date;
  final String title;
  final List<LogItem> items;
  final List<LogVideo> videos;
  final String comment;
  final String stamp;

  /// 보낸 뒤 선생님이 고쳤는지 (결정 d1104-3)
  final bool edited;

  Map<String, Object?> toJson() => {
        'date': date, 'title': title, 'comment': comment, 'stamp': stamp, 'edited': edited,
        'items': [for (final i in items) i.toJson()], 'videos': [for (final v in videos) v.toJson()],
      };

  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
      j['date'] as String,
      j['title'] as String,
      [for (final i in j['items'] as List) LogItem.fromJson(i as Map<String, dynamic>)],
      [for (final v in j['videos'] as List) LogVideo.fromJson(v as Map<String, dynamic>)],
      j['comment'] as String,
      j['stamp'] as String,
      edited: j['edited'] == true);
}

/// 예시 일지. 날짜는 앱을 연 날에서 거꾸로 센다 (리뷰 12/29 #3)
final workoutLogs = [
  WorkoutLog(
    _daysAgo(6),
    '하체',
    const [
      LogItem('바벨 스쿼트', '60kg', '8개', 4),
      LogItem('루마니안 데드리프트', '50kg', '10개', 3),
      LogItem('레그 프레스', '100kg', '12개', 3),
      LogItem('TRX 로우 (직접 추가)', '체중', '12개', 3),
    ],
    const [LogVideo('바벨 스쿼트 영상 · 0:12', 23), LogVideo('루마니안 데드리프트 영상 · 0:09', 23)],
    '스쿼트 자세가 안정됐어요. 올라올 때 무릎이 안쪽으로 모이지 않게만 신경 써 주세요.',
    '참 잘했어요',
  ),
  WorkoutLog(
    _daysAgo(9),
    '가슴 · 삼두',
    const [
      LogItem('벤치프레스', '45kg', '8개', 4),
      LogItem('인클라인 덤벨 프레스', '16kg', '10개', 3),
      LogItem('트라이셉스 푸시다운', '20kg', '12개', 3),
    ],
    const [LogVideo('벤치프레스 영상 · 0:14', 20)],
    '벤치프레스 무게를 2.5kg 올려도 좋아요. 어깨가 말리지 않게 가슴을 열어 주세요.',
    '꾸준해요',
  ),
  WorkoutLog(
    _daysAgo(12),
    '등 · 이두',
    const [
      LogItem('랫 풀다운', '35kg', '10개', 4),
      LogItem('시티드 로우', '30kg', '12개', 3),
      LogItem('덤벨 컬', '8kg', '12개', 3),
    ],
    const [],
    '등 근육 느낌이 좋아졌어요. 당길 때 팔보다 등으로 당긴다는 느낌을 유지하세요.',
    '자세 좋아요',
  ),
];

/// 회원 한 명에게 준 초대 코드 (결정 d1102-3). 1회용, 7일 유효
class InviteCode {
  const InviteCode(this.memo, this.code, {this.daysLeft = 7});
  final String memo;
  final String code;
  final int daysLeft;
}

const members = ['김지아', '이도현', '박서연'];

/// 오늘 날짜(시각 없이). 앱의 모든 화면이 같이 쓴다. 시험에서는 [dateOverride]로 고정한다 (리뷰 12/29 #3)
DateTime get todayDate {
  final n = dateOverride ?? DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime? dateOverride;

/// '10월 6일'
String logDateLabel(DateTime d) => '${d.month}월 ${d.day}일';

String _daysAgo(int days) {
  final t = todayDate;
  return logDateLabel(DateTime(t.year, t.month, t.day - days));
}

/// 일지 날짜('10월 6일')를 날짜로 바꾼다. 연도가 없어서 오늘보다 뒤면 작년으로 본다: 1월에 본 '12월 29일'은 작년 (리뷰 12/29 #3)
DateTime logDateOf(String date) {
  final m = RegExp(r'(\d+)월 (\d+)일').firstMatch(date);
  if (m == null) return DateTime(0);
  final d = DateTime(todayDate.year, int.parse(m[1]!), int.parse(m[2]!));
  return d.isAfter(todayDate) ? DateTime(d.year - 1, int.parse(m[1]!), int.parse(m[2]!)) : d;
}

/// 회원별 마지막 일지 날짜 (목업). 없으면 아직 일지가 없는 회원
final lastLogDates = {'김지아': _daysAgo(6), '이도현': _daysAgo(10)};
const exerciseNames = ['벤치프레스', '바벨 스쿼트', '랫 풀다운', '오버헤드 프레스', '데드리프트', '레그 프레스'];
const stamps = ['참 잘했어요', '꾸준해요', '자세 좋아요'];

/// 내 기록 달력의 예시 기록: 오늘부터 며칠 전에 운동했는지·쉬었는지. 이번 달 안의 날만 보인다 (리뷰 12/10 #1)
// 7일 전은 비워 둬서 '현재 연속 기록 6일'과 맞춘다 (디자인 리뷰 12/15 #2)
// 18·25일 전은 예시 그래프의 운동 기록과 맞춘 날 (디자인 리뷰 12/26 #2)
const recentDoneDaysAgo = [3, 4, 6, 9, 10, 11, 18, 25];
const recentRestDaysAgo = [1, 2, 5, 8];

/// 지난달까지의 최장 연속 기록 (목업)
const pastLongestStreak = 12;
