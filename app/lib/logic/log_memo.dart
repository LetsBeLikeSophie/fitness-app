/// 선생님이 카톡 메모처럼 적은 글을 종목과 세트로 푼다 (사용자 요청 2026-12-28, docs/AI_일지_설계.md 5번)
library;

import '../data/exercise_match.dart';
import '../data/mock_data.dart';

/// 메모에서 찾은 종목 하나
class MemoItem {
  MemoItem(this.name, {this.linked = false});
  final String name;

  /// 앞 종목과 '+'로 이어졌는지
  final bool linked;
  final List<MemoSet> sets = [];
  final List<String> desc = [];

  /// 앱이 짐작한 데가 있어 확인이 필요한지
  bool unsure = false;
}

class MemoSet {
  String kg = '';
  int? reps;
  int? sets;
  bool seconds = false;
  bool bar = false;
  bool perSide = false;
  bool body = false;
  String note = '';
  bool get hasWeight => kg.isNotEmpty || bar || body;

  LogSet toLogSet() => LogSet(kg: kg, reps: reps ?? 0, sets: sets ?? 1, seconds: seconds, bar: bar, perSide: perSide && kg.isNotEmpty, note: note);
}

class MemoResult {
  final List<MemoItem> items = [];

  /// 알아듣지 못한 줄. 말없이 버리지 않고 화면에 보여 준다
  final List<String> unknown = [];

  /// 메모에 적힌 회원 이름 ('김지아님' → '김지아')
  String? member;
}

final _number = RegExp(r'^(?:\(?\d{1,2}\s*[.)]\s*(?=\D)|[①-⑳]\s*|\d{1,2}\s+(?=[가-힣A-Za-z])(?!개|회|번|키로|킬로|kg|세트|셋|초|분|x|X))');

/// 줄 앞에 붙인 '-', '•' 같은 기호
final _bullet = RegExp(r'^[-–—•·∙▪◦‣▶*]+\s*');

/// 앞 종목의 세트에 붙이는 말. '워밍업 10분'은 따로 한 운동이라 뺀다 (리뷰 12/29 #6)
const _setLabel = r'(?:워밍업|웜업|본세트|메인세트|탑세트|드롭세트)(?=\s*(?:\d|빈바|한쪽|양쪽|무게없이|맨몸))(?!\s*\d+\s*분)';
final _labelOnly = RegExp(r'^(?:워밍업|웜업|본세트|메인세트|탑세트|드롭세트)$');
final _doseWord = RegExp(r'^(?:' + _setLabel + r'|\d|빈바|한쪽|양쪽|무게없이|맨몸|-?\s*보조)');
final _doseInside = RegExp(r'(?<![(\d.])\d|\s' + _setLabel + r'|\s(?:빈바|한쪽|양쪽|무게없이|맨몸)');
final _skip = RegExp(r'하셨던.*운동|고생\s*많|수고\s*많|^운동\s*일지|^수업\s*루틴|^개인\s*운동|(?:써|작성해|짜|해)\s*줘|^\d{1,2}월\s*\d{1,2}일');
final _member = RegExp(r'^([가-힣A-Za-z]{2,10}?)\s*(?:회원)?\s*님(?:\s*\(.*\))?$');
final _sentenceEnd = RegExp(r'[요다죠]\s*(?:[.!?~]|$)');

bool _isSentence(String s) => s.length >= 12 && _sentenceEnd.hasMatch(s);

MemoResult parseLogMemo(String memo) {
  final out = MemoResult();
  final lines = [
    for (final raw in memo.split('\n'))
      if (raw.trim().isNotEmpty)
        _tidyLabel(raw.trim().replaceFirst(_bullet, '')).replaceAll('，', ',').replaceAll(RegExp(r'빈\s+바(?![가-힣])'), '빈바').replaceAll(RegExp(r'무게\s+없이'), '무게없이'),
  ];
  // 지금 채우는 종목들. 슈퍼세트면 둘 이상
  var group = <MemoItem>[];
  var numbered = false;
  var turn = 0;

  for (var n = 0; n < lines.length; n++) {
    final full = lines[n];
    final prefix = _number.firstMatch(full);
    final line = prefix == null ? full : full.substring(prefix.end).trim();
    if (line.isEmpty) continue;
    // '본세트'만 적은 줄은 바로 다음 세트 줄에 붙인다
    if (prefix == null && group.isNotEmpty && _labelOnly.hasMatch(line) && n + 1 < lines.length && _doseWord.hasMatch(lines[n + 1])) {
      lines[n + 1] = '$line ${lines[n + 1]}';
      continue;
    }
    if (prefix == null) {
      if (_skip.hasMatch(line)) continue;
      final who = _member.firstMatch(line);
      if (who != null) {
        out.member ??= who[1];
        continue;
      }
      // 번호로 나눈 일지에서 설명이 시작되면, 다음 번호 전까지는 설명이다
      if (group.isNotEmpty && ((numbered && group.last.desc.isNotEmpty) || (group.last.sets.isNotEmpty && _isSentence(line)))) {
        group.last.desc.add(line);
        continue;
      }
      // '맨몸 스쿼트 20개'처럼 무게 말로 시작하는 종목 이름도 있다
      if (_doseWord.hasMatch(line) && matchExercise(_split(line).$1) == null) {
        if (group.isEmpty) {
          out.unknown.add(full);
        } else {
          turn = _addDose(group, line, turn);
        }
        continue;
      }
    }
    final parts = _titleParts(line);
    final split = [for (final p in parts) _split(p)];
    final known = split.any((s) => matchExercise(s.$1) != null);
    final hasDose = split.any((s) => s.$2.isNotEmpty);
    final doseNext = n + 1 < lines.length && _doseWord.hasMatch(lines[n + 1]) && !_number.hasMatch(lines[n + 1]);
    if (prefix == null && !known && !hasDose && !doseNext) {
      out.unknown.add(full);
      continue;
    }
    // 묶은 종목 이름으로 시작하는 줄은 새 종목이 아니라 그 종목의 세트
    if (prefix == null && group.length > 1 && split.length == 1 && hasDose) {
      final same = group.where((g) => _same(g.name, split.single.$1)).firstOrNull;
      if (same != null) {
        same.sets.addAll(parseDose(split.single.$2));
        continue;
      }
    }
    numbered = prefix != null;
    turn = 0;
    group = [for (var i = 0; i < split.length; i++) MemoItem(_cleanName(split[i].$1), linked: i > 0)..sets.addAll(parseDose(split[i].$2))];
    if (group.length > 1) _shareSets([for (final g in group) g.sets]);
    out.items.addAll(group);
  }
  return out;
}

/// '워밍업 세트:', '본 세트 -' → '워밍업 ', '본세트 '
String _tidyLabel(String s) => s
    .replaceAll(RegExp(r'(?<![가-힣])워밍\s*업(?:\s*세트)?(?![가-힣])'), '워밍업')
    .replaceAll(RegExp(r'(?<![가-힣])웜\s*업(?:\s*세트)?(?![가-힣])'), '웜업')
    .replaceAllMapped(RegExp(r'(?<![가-힣])(본|메인|탑|드롭)\s*세트(?![가-힣])'), (m) => '${m[1]}세트')
    .replaceAllMapped(RegExp(r'(워밍업|웜업|본세트|메인세트|탑세트|드롭세트)\s*[:：\-]\s*'), (m) => '${m[1]} ')
    .trim();

bool _same(String a, String b) {
  if (a.replaceAll(' ', '') == b.replaceAll(' ', '')) return true;
  final x = matchExercise(a);
  return x != null && x.id == matchExercise(b)?.id;
}

/// '+'로 이은 종목을 나눈다. '프론트+백런지'와 '보수 + 스쿼트'는 한 동작이다 (사용자 확인 2026-12-08)
List<String> _titleParts(String line) => line
    .replaceAll(RegExp(r'프론트\s*\+\s*백\s*런지'), '프론트 백 런지')
    .replaceAllMapped(RegExp(r'보수\s*\+\s*'), (_) => '보수 ')
    .replaceAll(RegExp(r'\s*\+\s*만세'), ' 만세')
    .split('+')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

/// '스쿼트 40키로 15개' → ('스쿼트', '40키로 15개')
(String, String) _split(String line) {
  final at = line.indexOf(_doseInside, 1);
  return at < 1 ? (line, '') : (line.substring(0, at).trim(), line.substring(at).trim());
}

/// '벤치프레스-숏바' → '벤치프레스 (숏바)'
String _cleanName(String s) {
  final t = s.replaceAll(RegExp(r'[\s:\-,/]+$'), '').replaceAll('어시시트', '어시스트').trim();
  final m = RegExp(r'^([^(\-]{2,}?)\s*-\s*([^()\-]+)$').firstMatch(t);
  return m == null ? t : '${m[1]} (${m[2]!.trim()})';
}

/// 세트 줄을 지금 종목에 넣는다. 다음 줄이 들어갈 차례를 돌려준다
int _addDose(List<MemoItem> group, String line, int turn) {
  final parts = line.split('+').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  // '3세트'만 적은 줄은 앞에 적은 줄들의 세트 수
  final only = RegExp(r'^(?:각\s*)?(\d+)\s*(?:세트|셋트|셋)$').firstMatch(line);
  if (only != null && group.any((g) => g.sets.isNotEmpty)) {
    for (final g in group) {
      for (final s in g.sets) {
        s.sets ??= int.parse(only[1]!);
      }
    }
    return turn;
  }
  if (group.length > 1 && parts.length == group.length) {
    final each = [for (final p in parts) parseDose(p)];
    _shareSets(each);
    for (var i = 0; i < group.length; i++) {
      group[i].sets.addAll(each[i]);
    }
    return turn;
  }
  final target = group[turn % group.length];
  target.sets.addAll(parseDose(line));
  // 묶은 종목에 줄을 따로 적으면 차례대로 넣고 확인을 부탁한다
  if (group.length > 1) {
    for (final g in group) {
      g.unsure = true;
    }
  }
  return turn + 1;
}

/// 묶음 끝에만 'n세트'를 적으면 묶음 전체의 세트 수다
void _shareSets(List<List<MemoSet>> each) {
  final sets = each.expand((x) => x).map((s) => s.sets).whereType<int>().lastOrNull;
  if (sets == null) return;
  for (final s in each.expand((x) => x)) {
    s.sets ??= sets;
  }
}

/// '15키로 20개 3세트 -보조', '12개,12개,10개', '40 15 / 50 12'를 세트 줄로 푼다
List<MemoSet> parseDose(String text) {
  final out = <MemoSet>[];
  for (final chunk in text.split(RegExp(r'[,/]'))) {
    if (chunk.trim().isEmpty) continue;
    final s = _parseChunk(chunk);
    if (out.isNotEmpty && !s.hasWeight) {
      // '40kg / 10회 / 3세트'처럼 무게·횟수·세트를 나눠 적으면 한 세트 줄이다 (리뷰 12/29 #6)
      if (s.reps == null && s.sets != null && s.note.isEmpty && out.last.sets == null) {
        for (final x in out) {
          x.sets ??= s.sets;
        }
        continue;
      }
      if (s.reps != null && out.last.hasWeight && out.last.reps == null) {
        out.last
          ..reps = s.reps
          ..seconds = s.seconds
          ..sets ??= s.sets
          ..note = [out.last.note, s.note].where((x) => x.isNotEmpty).join(' ');
        continue;
      }
    }
    // 뒤에 횟수만 적으면 앞과 같은 무게다
    if (out.isNotEmpty && !s.hasWeight) {
      s
        ..kg = out.last.kg
        ..bar = out.last.bar
        ..body = out.last.body
        ..perSide = out.last.perSide;
    }
    out.add(s);
  }
  return out;
}

MemoSet _parseChunk(String chunk) {
  final s = MemoSet();
  var rest = ' $chunk ';
  String? take(RegExp re) {
    final m = re.firstMatch(rest);
    if (m == null) return null;
    rest = rest.replaceRange(m.start, m.end, ' ');
    return m.groupCount == 0 ? m[0] : m[1];
  }

  s.kg = take(RegExp(r'(\d+(?:\.\d+)?)\s*(?:kg|키로그램|킬로그램|키로|킬로|k(?![a-z]))', caseSensitive: false)) ?? '';
  final sets = take(RegExp(r'(\d+)\s*(?:세트|셋트|셋|sets?)', caseSensitive: false));
  if (sets != null) s.sets = int.parse(sets);
  final min = take(RegExp(r'(\d+)\s*분'));
  final sec = take(RegExp(r'(\d+)\s*초'));
  if (min != null || sec != null) {
    s
      ..seconds = true
      ..reps = (min == null ? 0 : int.parse(min) * 60) + (sec == null ? 0 : int.parse(sec));
  }
  final reps = s.seconds ? null : take(RegExp(r'(\d+)\s*(?:개|회|번)'));
  if (reps != null) s.reps = int.parse(reps);
  s.bar = take(RegExp('빈바')) != null;
  s.body = take(RegExp('무게없이|맨몸')) != null;
  final oneSide = take(RegExp('한쪽')) != null;

  // 단위 없이 숫자만 적으면 무게 → 횟수 → 세트 순서
  final bare = <String>[];
  for (String? v; (v = take(RegExp(r'(?<=[\s×xX*])(\d+(?:\.\d+)?)(?=[\s×xX*])'))) != null;) {
    bare.add(v!);
  }
  if (bare.isNotEmpty && !s.hasWeight && (bare.length > 1 && s.reps == null || s.reps != null && s.sets != null)) s.kg = bare.removeAt(0);
  if (bare.isNotEmpty && s.reps == null && !bare.first.contains('.')) s.reps = int.parse(bare.removeAt(0));
  if (bare.isNotEmpty && s.sets == null && !bare.first.contains('.')) s.sets = int.parse(bare.removeAt(0));

  // 무게 없이 '한쪽 12개'면 한 팔·한 다리씩이라는 말이라 덧붙인 말로 둔다
  s.perSide = oneSide && s.kg.isNotEmpty;
  s.note = [
    if (oneSide && s.kg.isEmpty) '한쪽',
    ...rest.replaceAll(RegExp(r'(?<=\s)[×xX*](?=\s)|[()\-]'), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty && w != '씩'),
    ...bare,
  ].join(' ');
  return s;
}

/// 묶음의 크기에 맞는 이름
String superSetLabel(int size) => switch (size) { < 2 => '', 2 => '슈퍼세트', 3 => '트라이세트', _ => '묶음 세트' };

/// [linkedAt]으로 이어진 묶음들: 시작 줄 번호와 개수
List<(int, int)> groupsOf(int length, bool Function(int) linkedAt) {
  final out = <(int, int)>[];
  for (var i = 0; i < length; i++) {
    if (i > 0 && linkedAt(i)) {
      out.last = (out.last.$1, out.last.$2 + 1);
    } else {
      out.add((i, 1));
    }
  }
  return out;
}

/// 카톡에 바로 붙여 넣는 일지 글. [day]는 '오늘' 또는 '12월 27일에'
String kakaoLogText(List<LogItem> items, String comment, {String day = '오늘'}) {
  final groups = groupsOf(items.length, (i) => items[i].linked);
  final b = StringBuffer('$day 하셨던 운동입니다 !\n');
  for (var g = 0; g < groups.length; g++) {
    final (at, size) = groups[g];
    final part = items.sublist(at, at + size);
    b.write('\n${g + 1}. ${part.map((x) => x.name).join(' + ')}${size > 1 ? ' (${superSetLabel(size)})' : ''}\n');
    for (final x in part) {
      if (size > 1) b.write('${x.name}\n');
      for (final line in doseLines(x.records, kakao: true)) {
        b.write('$line\n');
      }
      if (x.desc.isNotEmpty) b.write('${x.desc}\n');
    }
  }
  if (comment.isNotEmpty) b.write('\n$comment\n');
  // 코멘트에 이미 끝인사가 있으면 두 번 쓰지 않는다
  if (!RegExp(r'고생\s*많|수고\s*많|수고하셨').hasMatch(comment)) b.write('\n${day == '오늘' ? '오늘 ' : ''}고생많으셨습니다 !\n');
  return b.toString().trim();
}
