import 'exercise_lookup.dart';
import 'exercise_models.dart';
import 'exercises.dart';

/// 선생님이 줄여 쓰거나 다르게 쓰는 종목 이름을 앱 종목과 잇는다.
/// 카톡 일지를 정리할 때 확인받은 대응표(tools/kakao_logs/canon_kakao.py)를 옮겼다 (2026-12-28)
const _sameName = <String, String>{
  '원암덤벨로우': 'dbrow', '밀리터리프레스': 'ohp', '사이드레터럴': 'latraise', '사레레': 'latraise',
  '케이블푸시다운': 'pushdown', '푸시다운': 'pushdown', '바벨스쿼트': 'squat', '벤치': 'bench', '바벨벤치프레스': 'bench',
  '체스트프레스': 'chestpress', '크로스오버': 'crossover', '스미스스쿼트': 'smithsquat',
  '아웃타이': 'hipabd', '백런지': 'reverselunge', '불가리안스플릿스쿼트': 'bulg', '런지': 'lunge', '원레그브릿지': 'singlebridge',
  '데드': 'deadlift', '브릿지': 'bridge',
};

const _spelling = <(String, String)>[
  ('렛', '랫'), ('푸쉬', '푸시'), ('스쾃', '스쿼트'), ('오버해드', '오버헤드'), ('팩덱', '펙덱'), ('팩댁', '펙덱'),
  ('레이드', '레이즈'), ('쓰러스터', '쓰러스트'), ('풀다은', '풀다운'),
];

String _plain(String name) {
  // 괄호 속 변형('뒤', '숏바')과 띄어쓰기는 빼고 견준다
  var s = name.replaceAll(RegExp(r'\([^)]*\)?'), '').replaceAll(RegExp(r'[\s·.\-_/]'), '');
  for (final (from, to) in _spelling) {
    s = s.replaceAll(from, to);
  }
  return s;
}

final _byPlain = {for (final e in exercises) _plain(e.name): e.id};

/// 일지에 적힌 이름으로 앱 종목을 찾는다. 앱에 없는 종목이면 null
ExerciseInfo? matchExercise(String name) {
  final exact = exerciseByName(name);
  if (exact != null) return exact;
  final p = _plain(name);
  final id = _byPlain[p] ?? _sameName[p];
  return id == null ? null : exerciseById(id);
}
