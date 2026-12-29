/// AI에게 운동일지 설명을 부탁할 때 보내는 값과, 받은 글을 다시 살피는 규칙 (docs/AI_일지_설계.md 1·5번)
library;

import '../data/exercise_match.dart';
import '../data/mock_data.dart';
import 'log_memo.dart';
import 'pt_records.dart';

/// 회원 이름은 보내지 않는다. 지난 설명에 이름이 있으면 '회원'으로 바꾼다
List<Map<String, Object>> logAiRequest(List<LogItem> items, List<WorkoutLog> past, String member) {
  final groups = {
    for (final (at, size) in groupsOf(items.length, (i) => items[i].linked))
      for (var i = at; i < at + size; i++) i: superSetLabel(size),
  };
  String dose(LogSet? s) => s == null ? '' : doseLines([s], kakao: true).join();
  return [
    for (final (i, x) in items.indexed)
      () {
        final record = checkRecord(x, past);
        final info = matchExercise(x.name);
        final lastDesc = [
          for (final log in past)
            for (final old in log.items)
              if (old.desc.isNotEmpty && exerciseKey(old.name) == exerciseKey(x.name)) old.desc,
        ].firstOrNull;
        return <String, Object>{
          'name': _cut(x.name, 60),
          'dose': [for (final line in doseLines(x.records, kakao: true).take(12)) _cut(line, 200)],
          'group': groups[i] ?? '',
          'first': record.first,
          'best': dose(record.improved),
          'before': dose(record.before),
          'guide': info == null ? '' : _cut('${info.howTo.join('. ')}. ${info.caution}', 800),
          'lastDesc': _cut((lastDesc ?? '').replaceAll(member, '회원'), 1500),
        };
      }(),
  ];
}

String _cut(String s, int max) => s.length <= max ? s : s.substring(0, max);

/// 선생님이 정한 규칙에 맞지 않는 데. 서버(write-pt-log/rules.ts problemsOf)와 같은 규칙
List<String> descProblems(String desc) => [
      if (desc.split(RegExp(r'[.!?]+(?=\s|$)')).where((s) => s.trim().isNotEmpty).length < 5) '5문장보다 짧아요',
      for (final w in const ['해내셨', '이어가셨'])
        if (desc.contains(w)) "'$w'은 쓰지 않는 말이에요",
    ];
