/// 일지 작성 화면의 값: 종목 한 줄(LogRow)과 임시 저장(LogDraft) (디자인 리뷰 11/28 #3)
library;

import '../../data/exercise_lookup.dart';
import '../../data/exercise_match.dart';
import '../../data/mock_data.dart';
import '../../logic/log_memo.dart';

/// 회원에게 아직 보내지 않은 일지 (결정 d1102-2). 서버에 저장하기 전까지 이 기기에만 둔다 (demo.save)
class LogDraft {
  const LogDraft(this.date, this.rows, this.stamp, this.comment, {this.memo = '', this.memoRead, this.memoReadText = ''});
  final DateTime date;
  final List<LogRow> rows;
  final String stamp;
  final String comment;
  final String memo;

  /// 메모를 정리한 결과. 다시 열어도 다른 회원 이름·모르는 줄 안내가 남게 (리뷰 12/29 #1)
  final MemoResult? memoRead;
  final String memoReadText;

  Map<String, Object?> toJson() => {
        'date': date.toIso8601String(), 'stamp': stamp, 'comment': comment, 'memo': memo,
        'memoReadText': memoReadText,
        'memoRead': memoRead == null ? null : {'member': memoRead!.member, 'unknown': memoRead!.unknown},
        'rows': [for (final r in rows) r.toJson()],
      };

  factory LogDraft.fromJson(Map<String, dynamic> j) => LogDraft(
      DateTime.parse(j['date'] as String),
      [for (final r in j['rows'] as List) LogRow.fromJson(r as Map<String, dynamic>)],
      j['stamp'] as String,
      j['comment'] as String,
      memo: j['memo'] as String,
      memoReadText: j['memoReadText'] as String? ?? '',
      memoRead: _memoReadFrom(j['memoRead'] as Map<String, dynamic>?));

  /// 다시 열었을 때 쓰는 것(적힌 회원 이름, 모르는 줄)만 되살린다. 종목은 이미 [rows]에 들어 있다
  static MemoResult? _memoReadFrom(Map<String, dynamic>? j) => j == null
      ? null
      : (MemoResult()
        ..member = j['member'] as String?
        ..unknown.addAll([for (final u in j['unknown'] as List) u as String]));
}

final Map<String, LogDraft> logDrafts = {};
bool hasLogDraft(String member) => logDrafts.containsKey(member);
void clearLogDraft(String member) => logDrafts.remove(member);
void clearLogDrafts() => logDrafts.clear();

/// 종목 안의 세트 한 줄. 세트마다 무게·횟수가 다르면 줄을 늘린다 (사용자 요청 2026-12-28)
class LogLine {
  LogLine({this.kg = '', this.reps = '', this.sets = '', this.bar = false, this.perSide = false, this.note = ''});
  String kg;
  String reps;
  String sets;
  bool bar;
  bool perSide;
  String note;

  Map<String, Object?> toJson() => {'kg': kg, 'reps': reps, 'sets': sets, 'bar': bar, 'perSide': perSide, 'note': note};

  factory LogLine.fromJson(Map<String, dynamic> j) => LogLine(
      kg: j['kg'] as String, reps: j['reps'] as String, sets: j['sets'] as String,
      bar: j['bar'] == true, perSide: j['perSide'] == true, note: j['note'] as String);

  LogLine copy() => LogLine(kg: kg, reps: reps, sets: sets, bar: bar, perSide: perSide, note: note);
  String get fingerprint => [kg, reps, sets, bar, perSide, note].join(',');

  /// 무게 없이 '한쪽'이면 한 팔·한 다리씩이라는 말이라, 메모처럼 덧붙인 말로 보낸다 (리뷰 12/29 #5)
  bool get _sideNote => perSide && !bar && kg.trim().isEmpty;

  LogSet toLogSet(bool seconds) => LogSet(
        kg: bar ? '' : kg.trim(),
        reps: int.tryParse(reps.trim()) ?? 0,
        sets: int.tryParse(sets.trim()) ?? 1,
        seconds: seconds,
        bar: bar,
        perSide: perSide && !bar && kg.trim().isNotEmpty,
        note: [if (_sideNote) '한쪽', if (note.isNotEmpty) note].join(' '),
      );

  LogLine.from(LogSet s)
      : kg = s.kg,
        reps = s.reps == 0 ? '' : '${s.reps}',
        sets = '${s.sets}',
        bar = s.bar,
        // 덧붙인 말 '한쪽'은 [한쪽] 칩으로 되돌려 같은 칩이 두 개 보이지 않게
        perSide = s.perSide || _hasSideNote(s),
        note = _hasSideNote(s) ? s.note.substring(2).trim() : s.note;

  static bool _hasSideNote(LogSet s) => s.kg.isEmpty && !s.bar && (s.note == '한쪽' || s.note.startsWith('한쪽 '));
}

/// 일지의 종목 한 줄 (결정 dd1101-logwrite: '+ 종목 추가'로 줄을 늘린다)
class LogRow {
  /// 고른 종목. 미리 채워 두면 다른 운동을 그대로 저장하기 쉬워서 비워 둔다 (리뷰 11/06 #1)
  String? exercise;
  bool custom = false;

  // 적은 값을 상태에 남긴다 (리뷰 11/02 #2). 직접 입력한 종목 이름은 칩을 껐다 켜도 남는다 (#7)
  String customName = '';
  final List<LogLine> lines = [LogLine()];

  // 첫 세트 줄
  String get kg => lines.first.kg;
  set kg(String v) => lines.first.kg = v;
  String get reps => lines.first.reps;
  set reps(String v) => lines.first.reps = v;
  String get sets => lines.first.sets;
  set sets(String v) => lines.first.sets = v;

  /// 초로 적은 운동인지 (메모의 '40초')
  bool seconds = false;

  /// 앞 종목과 묶어서 했는지 (슈퍼세트)
  bool linked = false;

  /// 자세 설명. 회원에게 종목 아래에 보인다
  String desc = '';

  /// 메모에서 정리한 종목은 접어서 짧게 보여 주고, 고칠 때만 펼친다
  bool folded = false;

  /// 설명을 AI가 썼고 아직 선생님이 고치지 않았는지. 보내기 전에 다 읽을 수 있게 펼쳐 보인다
  bool aiWritten = false;

  /// 앱이 짐작한 데가 있어 확인이 필요한지
  bool unsure = false;

  /// 보낸 일지의 한 줄에서 만든다 (지난 수업 불러오기, 일지 고치기)
  LogRow.fromItem(LogItem item) {
    if (exerciseByName(item.name) != null) {
      exercise = item.name;
    } else {
      custom = true;
      customName = item.name;
    }
    _fill(item.records);
    linked = item.linked;
    desc = item.desc;
  }

  /// 메모에서 찾은 종목으로 만든다. 앱 종목과 이름이 같으면 그 종목, 아니면 선생님이 적은 이름 그대로
  LogRow.fromMemo(MemoItem item) {
    final same = matchExercise(item.name);
    if (same != null && same.name.replaceAll(' ', '') == item.name.replaceAll(' ', '')) {
      exercise = same.name;
    } else {
      custom = true;
      customName = item.name;
    }
    if (item.sets.isNotEmpty) _fill([for (final s in item.sets) s.toLogSet()]);
    linked = item.linked;
    desc = item.desc.join('\n');
    unsure = item.unsure;
    folded = problem == null;
  }

  void _fill(List<LogSet> records) {
    lines
      ..clear()
      ..addAll(records.map(LogLine.from));
    seconds = records.any((s) => s.seconds);
  }

  LogRow();

  Map<String, Object?> toJson() => {
        'exercise': exercise, 'custom': custom, 'customName': customName, 'seconds': seconds, 'linked': linked,
        'desc': desc, 'folded': folded, 'unsure': unsure, 'aiWritten': aiWritten, 'videos': videos, 'lines': [for (final l in lines) l.toJson()],
      };

  factory LogRow.fromJson(Map<String, dynamic> j) => LogRow()
    ..exercise = j['exercise'] as String?
    ..custom = j['custom'] == true
    ..customName = j['customName'] as String
    ..lines.clear()
    ..lines.addAll([for (final l in j['lines'] as List) LogLine.fromJson(l as Map<String, dynamic>)])
    ..seconds = j['seconds'] == true
    ..linked = j['linked'] == true
    ..desc = j['desc'] as String
    ..folded = j['folded'] == true
    ..unsure = j['unsure'] == true
    ..aiWritten = j['aiWritten'] == true
    ..videos.addAll([for (final v in j['videos'] as List) v as String]);

  /// 임시 저장과 화면이 같은 줄을 쓰지 않게 복사한다 (리뷰 11/07 #4)
  LogRow copy() => LogRow()
    ..exercise = exercise
    ..custom = custom
    ..customName = customName
    ..lines.clear()
    ..lines.addAll(lines.map((l) => l.copy()))
    ..seconds = seconds
    ..linked = linked
    ..desc = desc
    ..folded = folded
    ..unsure = unsure
    ..aiWritten = aiWritten
    ..videos.addAll(videos);

  /// 바뀌었는지 비교할 값
  String get fingerprint => [exercise, custom, customName, linked, desc.trim(), ...lines.map((l) => l.fingerprint), ...videos].join('|');

  /// 종목을 바꾸면 영상 이름도 따라 바뀐다 (리뷰 11/07 #7)
  String videoLabel(String v) {
    final at = v.indexOf(' 영상');
    // 종목 이름이 비었으면 ' 영상 · 0:11'처럼 보이지 않게 원래 이름 그대로 (리뷰 11/29 #3)
    return at < 0 || name.isEmpty ? v : '$name${v.substring(at)}';
  }

  /// 영상 이름에서 종목 이름만 ('바벨 스쿼트 영상 · 0:12' → '바벨 스쿼트'). ' 영상'이 없는 이름도 맞게 (디자인 리뷰 11/28 #1)
  static String videoExercise(String v) {
    final at = v.indexOf(' 영상');
    if (at >= 0) return v.substring(0, at);
    final dot = v.indexOf(' · ');
    return dot < 0 ? v : v.substring(0, dot);
  }

  /// 이 종목에 붙인 영상 (결정 d1106-1)
  final List<String> videos = [];

  String get name => custom ? customName.trim() : (exercise ?? '');

  /// 플랭크처럼 시간으로 하는 운동이면 칸 이름과 단위가 바뀐다 (결정 d1106-2)
  bool get isHold => seconds || matchExercise(name)?.kind == 'hold';
  bool get hasInput =>
      exercise != null ||
      videos.isNotEmpty ||
      lines.length > 1 ||
      lines.first.bar ||
      [customName, kg, reps, sets, desc].any((v) => v.trim().isNotEmpty);

  /// 저장하기 전에 채워야 할 것. 없으면 null. 횟수·세트는 1 이상의 정수만 (리뷰 11/06 #2)
  String? get problem {
    if (name.isEmpty) return custom ? '종목 이름을 적어 주세요' : '종목을 골라 주세요';
    for (final l in lines) {
      final what = isHold ? '시간' : '횟수';
      final reps = int.tryParse(l.reps.trim());
      if (reps == null || reps < 1) return l.reps.trim().isEmpty ? '$what${isHold ? '을' : '를'} 적어 주세요' : '$what${isHold ? '은' : '는'} 1 이상으로 적어 주세요';
      final sets = int.tryParse(l.sets.trim());
      if (sets == null || sets < 1) return l.sets.trim().isEmpty ? '세트를 적어 주세요' : '세트는 1 이상으로 적어 주세요';
    }
    return null;
  }

  /// 늘어난 기록 줄에 '(최고)'를 붙인다. 이미 붙어 있던 것은 떼고 다시 본다
  void markBest(LogSet? best) {
    for (final l in lines) {
      l.note = l.note.replaceAll('최고', '').replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    if (best == null) return;
    for (final l in lines) {
      final s = l.toLogSet(isHold);
      if (s.kg == best.kg && s.bar == best.bar && s.reps == best.reps && !l.note.contains('보조')) {
        l.note = '${l.note} 최고'.trim();
        return;
      }
    }
  }

  /// AI가 쓰기 전 설명과 표시로 되돌린다
  void restoreText(LogRow old) {
    desc = old.desc;
    aiWritten = old.aiWritten;
    for (final (i, l) in lines.indexed) {
      if (i < old.lines.length) l.note = old.lines[i].note;
    }
  }

  LogItem toItem() => LogItem.of(name, [for (final l in lines) l.toLogSet(isHold)], linked: linked, desc: desc.trim());
}
