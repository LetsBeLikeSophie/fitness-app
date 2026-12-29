/// 회원의 지난 일지에서 처음 하는 종목과 늘어난 기록을 찾는다 (사용자 자료 2026-12-28, docs/AI_일지_설계.md 5번).
/// AI에게 맡기면 틀릴 수 있어 앱이 계산한다
library;

import '../data/exercise_match.dart';
import '../data/mock_data.dart';

/// 같은 종목인지 견주는 값. '벤치프레스 (숏바)'와 '벤치프레스'는 다른 종목으로 본다
String exerciseKey(String name) {
  final variant = RegExp(r'\(([^)]*)\)')
      .allMatches(name)
      .map((m) => m[1]!.replaceAll(' ', ''))
      .where((v) => v != '직접추가')
      .join('|');
  final base = matchExercise(name)?.id ?? name.replaceAll(RegExp(r'\([^)]*\)|\s'), '');
  return '$base/$variant';
}

/// 어시스트 풀업처럼 기구가 도와주는 운동은 무게가 가벼울수록 힘들다
bool isAssisted(String name) => name.contains('어시스트');

/// 기록의 높고 낮음. 무게가 먼저, 같은 무게면 횟수
int _compare(LogSet a, LogSet b, bool assisted) {
  double kg(LogSet s) => s.bar ? 0 : (double.tryParse(s.kg) ?? 0);
  final byKg = assisted ? kg(b).compareTo(kg(a)) : kg(a).compareTo(kg(b));
  return byKg != 0 ? byKg : a.reps.compareTo(b.reps);
}

LogSet? _bestOf(Iterable<LogSet> sets, bool assisted) =>
    sets.isEmpty ? null : sets.reduce((a, b) => _compare(b, a, assisted) > 0 ? b : a);

/// 한쪽 무게와 전체 무게, 초와 횟수는 서로 견줄 수 없다. 맨몸·빈 바는 0kg이라 어느 쪽과도 견준다
bool _sameKind(LogSet a, LogSet b) => a.seconds == b.seconds && (a.kg.isEmpty || b.kg.isEmpty || a.perSide == b.perSide);

/// 그 종목의 최고 기록과, 선생님이 도와준 세트뿐인지. [newestFirst]는 최근 세트가 앞
/// 재는 방법(한쪽·전체 무게, 초·횟수)이 섞여 있으면 최근 방법으로 고른다. 횟수가 없는 줄은 뺀다
({LogSet set, bool helped})? bestRecord(String name, Iterable<LogSet> newestFirst) {
  final all = newestFirst.where((s) => s.reps > 0).toList();
  if (all.isEmpty) return null;
  final alone = all.where((s) => !s.note.contains('보조')).toList();
  final pool = alone.isEmpty ? all : alone;
  final kind = pool.firstWhere((s) => s.kg.isNotEmpty, orElse: () => pool.first);
  return (set: _bestOf(pool.where((s) => _sameKind(s, kind)), isAssisted(name)) ?? pool.first, helped: alone.isEmpty);
}

class RecordCheck {
  const RecordCheck({required this.first, this.improved, this.before});

  /// 이 회원이 처음 하는 종목
  final bool first;

  /// 지난 최고 기록보다 무게나 횟수가 늘어난 오늘 세트. 같은 기록이면 null
  final LogSet? improved;

  /// 지난 최고 기록
  final LogSet? before;
}

RecordCheck checkRecord(LogItem today, List<WorkoutLog> past) {
  final key = exerciseKey(today.name);
  final old = [
    for (final log in past)
      for (final x in log.items)
        if (exerciseKey(x.name) == key) ...x.records,
  ];
  if (old.isEmpty) return const RecordCheck(first: true);
  final assisted = isAssisted(today.name);
  // 선생님이 도와준 세트는 최고 기록으로 치지 않는다
  final mine = _bestOf(today.records.where((s) => !s.note.contains('보조')), assisted);
  final before = _bestOf(mine == null ? old : old.where((s) => _sameKind(s, mine)), assisted);
  final better = mine != null && before != null && _compare(mine, before, assisted) > 0;
  return RecordCheck(first: false, improved: better ? mine : null, before: before);
}
