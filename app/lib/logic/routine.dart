import '../data/exercise_lookup.dart';
import '../data/exercise_models.dart';
import '../data/exercises.dart';
import '../data/mock_data.dart';
import 'intensity.dart';

/// 집에 있는지 물어보는 장비 (결정 d1027-home-gear)
const homeGearOptions = ['덤벨', '밴드', '문 고정 고리', '튼튼한 의자'];

/// 운동 데이터의 필요 기구 → 집 장비 질문의 답. 벽은 어느 집에나 있어서 묻지 않는다
const _gearAnswer = {
  '덤벨': '덤벨',
  '저항 밴드': '밴드',
  '밴드 고정 고리(문·기둥)': '문 고정 고리',
  '튼튼한 의자·계단': '튼튼한 의자',
};

/// 지금 강도가 낮은 사람인지
bool isBeginner(String currentIntensity) => currentIntensity == '안 함' || currentIntensity == '하';

/// 이 종목을 이 조건에서 써도 되는지 (기획서 6번 '홈트 조건 필터', 16번 안전 규칙).
/// - 아픈 부위에 무리가 가는 종목은 장소와 상관없이 뺀다.
/// - 집에서 하는 날: 헬스장 전용 종목, 가진 장비가 아닌 종목, (조용히일 때) 점프·소음 종목을 뺀다
bool exerciseAllowed(
  ExerciseInfo e, {
  required bool atHome,
  required List<String> homeGear,
  required bool quiet,
  required List<String> painAreas,
  bool beginner = false,
}) {
  if (e.avoidFor.any(painAreas.contains)) return false;
  // 지금 강도가 낮으면 루틴·대체 후보에서 상급은 뺀다. 직접 고르는 목록에는 '상급' 표시만 (결정 d1027-level)
  if (beginner && e.level == 3) return false;
  if (!atHome) return true;
  if (e.place == 'gym') return false;
  if (quiet && (e.impact == 'high' || e.noise == 'loud')) return false;
  // 꼭 필요한 기구를 모두 가졌을 때만 (없는 장비로 하는 운동이 추천되지 않게)
  return e.gear.every((g) => g == '벽' || homeGear.contains(_gearAnswer[g]));
}

/// 한 번에 운동할 시간에 맞는 최대 종목 수. 트레이너 검수(rv-7, 2026-11-19): 15분 2~3종목, 30분 3~4종목, 45분 이상 5종목 이상.
/// 강도별 휴식이 길면 시간에 맞게 더 줄어든다(최소 2종목)
int maxExercisesFor(String minutes) => switch (minutes) {
      '15분' => 3,
      '30분' => 4,
      _ => 7,
    };

/// 안전망: 루틴에서 조건에 맞지 않는 종목을 빼고 시간에 맞게 줄인다.
/// AI가 만든 루틴도 저장하기 전에 반드시 이 함수를 거친다. 목록에 없는 종목도 뺀다.
WorkoutDay enforceConditions(
  WorkoutDay day, {
  required List<String> homeGear,
  required bool quiet,
  required List<String> painAreas,
  required String minutes,
  bool beginner = false,
}) {
  bool fits(Exercise x, {required bool beginner}) {
    final info = exerciseByName(x.name);
    return info != null && exerciseAllowed(info, atHome: day.atHome, homeGear: homeGear, quiet: quiet, painAreas: painAreas, beginner: beginner);
  }

  final kept = [for (final x in day.items) if (fits(x, beginner: beginner)) x];
  // 화면에 실제 이유를 적으려고 '어려워서 뺀 것'을 따로 센다 (리뷰 12/28 #2)
  final tooHard = day.items.where((x) => !fits(x, beginner: beginner) && fits(x, beginner: false)).length;
  final trimmed = kept.take(maxExercisesFor(minutes)).toList();
  return WorkoutDay(day.title, trimmed, atHome: day.atHome, removed: day.items.length - kept.length, tooHard: tooHard, substitutes: day.substitutes);
}

/// 일주일 중 운동하는 요일 (0=월 … 6=일). 쉬는 날이 몰리지 않게 띄운다.
/// 주 2~3일은 하루씩 쉬어 회복 시간을 두고, 주 6일은 일요일 하루를 쉰다.
const trainingDays = {
  2: [0, 3], // 월 목
  3: [0, 2, 4], // 월 수 금
  4: [0, 1, 3, 4], // 월 화 목 금
  5: [0, 1, 2, 3, 4], // 월~금
  6: [0, 1, 2, 3, 4, 5], // 월~토
};

/// '3일' → 3. 숫자로 못 바꾸면 3 (디자인 리뷰 12/20 #4)
int perWeekOf(String daysPerWeek) => int.tryParse(daysPerWeek.replaceAll('일', '')) ?? 3;

/// '3일' → 보통 주의 운동 요일 [0, 2, 4]. 표에 없는 값이면 주 3일 요일 (디자인 리뷰 12/20 #4)
List<int> trainingDaysFor(String daysPerWeek) => trainingDays[perWeekOf(daysPerWeek)] ?? trainingDays[3]!;

/// 주 중간에 처음 시작한 주의 운동 요일: 시작한 날([start], 0=월)을 첫 운동일로, 남은 날에 나눠 넣는다 (결정 d1205-1).
/// 다음 주 월요일 운동과 붙지 않게 일요일은 비운다(일요일에 시작했으면 그날만).
/// 주 2~3일은 하루 이상 쉬고, 주 4일은 이틀 하고 하루 쉬고, 주 5~6일은 이어서. 남은 날이 모자라면 줄인다
List<int> firstWeekDays(int perWeek, int start) {
  final full = trainingDays[perWeek] ?? trainingDays[3]!;
  if (start <= 0) return full;
  final left = start >= 6 ? 1 : 6 - start;
  if (full.length >= 4) {
    final open = [for (var i = 0; i < left; i++) if (full.length > 4 || i % 3 != 2) start + i];
    return open.take(full.length).toList();
  }
  final room = (left + 1) ~/ 2;
  final count = room < full.length ? room : full.length;
  return [for (var i = 0; i < count; i++) start + (count == 1 ? 0 : (i * (left - 1) / (count - 1)).round())];
}

/// 목업 루틴: 운동하는 요일마다 세션을 차례로 배치한 7일(월~일)을 만들고 안전망을 거친다.
/// (실제 앱에서는 AI가 만든 루틴이 이 자리에 들어간다)
List<WorkoutDay> demoWeek({
  required String place,
  required List<String> homeGear,
  required String noise,
  required String minutes,
  required List<String> painAreas,
  required String daysPerWeek,
  String desiredIntensity = '중',
  String currentIntensity = '중',
  int? startDay,
}) {
  final quiet = noise == '예';
  final intensity = effectiveIntensity(desired: desiredIntensity, current: currentIntensity);
  final homeBase = homeGear.contains('덤벨') ? homeDumbbellSessions : homeBodyweightSessions;
  // 층간소음 걱정이 없으면 맨몸 루틴의 일부를 점프 동작으로 바꾼다
  final home = [
    for (final d in homeBase)
      WorkoutDay(d.title, [for (final x in d.items) quiet || x.loudAlt == null ? x : Exercise(x.loudAlt!, x.amount, x.sets)],
          atHome: true),
  ];
  // [startDay]가 있으면 처음 시작한 주라 그날부터 남은 날에 운동일을 넣는다 (결정 d1205-1)
  final days = firstWeekDays(perWeekOf(daysPerWeek), startDay ?? 0);
  // 일요일에 시작하면 다음 날 월요일과 같은 부위가 이어지지 않게 두 번째 세션부터
  final first = startDay == 6 ? 1 : 0;
  var gymIndex = first, homeIndex = first;
  WorkoutDay session(int n) => switch (place) {
        '헬스장' => gymSessions[gymIndex++ % gymSessions.length],
        '집' => home[homeIndex++ % home.length],
        // 둘 다: 헬스장 날과 집 날을 번갈아 둔다 (기획서 16번)
        _ => n.isEven ? gymSessions[gymIndex++ % gymSessions.length] : home[homeIndex++ % home.length],
      };
  return [
    for (var weekday = 0; weekday < 7; weekday++)
      days.contains(weekday)
          ? _build(session(days.indexOf(weekday)),
              intensity: intensity, homeGear: homeGear, quiet: quiet, painAreas: painAreas, minutes: minutes,
              beginner: isBeginner(currentIntensity))
          : const WorkoutDay('휴식', []),
  ];
}

/// 아픈 부위 때문에 빠질 운동 자리를 안 아픈 운동으로 채운다 (사용자 결정 2026-12-28).
/// 같은 부위 → 그날 하는 다른 부위 → 코어 → 나머지 순서로 찾고, 찾지 못하면 그대로 두어 안전망이 뺀다.
WorkoutDay _fillForPain(WorkoutDay day, List<String> painAreas, bool Function(ExerciseInfo) allowed) {
  bool hurts(ExerciseInfo e) => e.avoidFor.any(painAreas.contains);
  final infos = [for (final x in day.items) exerciseByName(x.name)];
  if (!infos.any((e) => e != null && hurts(e))) return day;
  final used = {for (final e in infos) ?e?.id};
  final dayParts = {for (final e in infos) ?e?.part};
  final substitutes = <String>{};

  // 숫자가 작을수록 먼저 고른다
  int score(ExerciseInfo e, ExerciseInfo from) =>
      (e.part == from.part ? 0 : dayParts.contains(e.part) ? 100 : e.part == '코어' ? 200 : 300) +
      // 헬스장에서는 헬스장 기구를 먼저
      (!day.atHome && e.place != 'gym' ? 20 : 0) +
      (e.kind == from.kind ? 0 : 2) +
      (e.equipment == from.equipment ? 0 : 1);

  final items = <Exercise>[];
  for (var i = 0; i < day.items.length; i++) {
    final from = infos[i];
    if (from == null || !hurts(from)) {
      items.add(day.items[i]);
      continue;
    }
    // 아픈 사람에게 점프처럼 거친 동작이나 상급 운동을 대신 넣지 않는다
    ExerciseInfo? best;
    for (final e in exercises) {
      if (used.contains(e.id) || e.impact == 'high' || e.noise == 'loud' || e.level == 3 || !allowed(e)) continue;
      if (best == null || score(e, from) < score(best, from)) best = e;
    }
    if (best == null) {
      items.add(day.items[i]);
      continue;
    }
    used.add(best.id);
    substitutes.add(best.name);
    items.add(Exercise(best.name, day.items[i].amount, day.items[i].sets));
  }
  return WorkoutDay(day.title, items, atHome: day.atHome, substitutes: substitutes);
}

/// 한 운동일: 강도에 맞는 동작으로 바꾸기 → 아픈 부위 자리 채우기 → 안전망 → 개수·세트와 시간 맞추기
WorkoutDay _build(
  WorkoutDay day, {
  required String intensity,
  required List<String> homeGear,
  required bool quiet,
  required List<String> painAreas,
  required String minutes,
  bool beginner = false,
}) {
  bool allowed(ExerciseInfo e) =>
      exerciseAllowed(e, atHome: day.atHome, homeGear: homeGear, quiet: quiet, painAreas: painAreas, beginner: beginner);
  final varied = WorkoutDay(
      day.title, [for (final x in day.items) Exercise(variantFor(x.name, intensity, allowed), x.amount, x.sets)],
      atHome: day.atHome);
  final safe = enforceConditions(_fillForPain(varied, painAreas, allowed), homeGear: homeGear, quiet: quiet, painAreas: painAreas, minutes: minutes, beginner: beginner);
  return _retitle(applyIntensity(safe, intensity: intensity, minutes: minutes));
}

const _upperParts = {'가슴', '등', '어깨', '이두', '삼두'};

/// 아픈 부위 자리를 다른 부위로 채운 날은 실제 들어 있는 부위로 제목을 다시 짓는다.
/// 어깨가 아픈데 '어깨 · 복부'로 보이지 않게 (리뷰 12/28 #6)
WorkoutDay _retitle(WorkoutDay day) {
  if (day.swapped == 0) return day;
  final parts = {for (final x in day.items) exerciseByName(x.name)!.part};
  final groups = {for (final p in parts) _upperParts.contains(p) ? '상체' : p};
  Set<String> covers(String label) => switch (label) {
        '상체' => _upperParts,
        '복부' => {'코어'},
        '전신' || '전신 서킷' => groups.length > 1 || parts.contains('전신') ? parts : {},
        _ => {label},
      };
  // '상체 (밴드·덤벨)'의 괄호는 부위가 아니라 빼고 본다
  final kept = [for (final l in day.title.split(' · ')) if (covers(l.split(' (').first).any(parts.contains)) l];
  final covered = {for (final l in kept) ...covers(l.split(' (').first)};
  final added = {for (final x in day.items) if (day.substitutes.contains(x.name)) exerciseByName(x.name)!.part}.difference(covered);
  var labels = [...kept, ...added];
  // 부위가 셋 이상이면 상체·하체·코어로 묶어 짧게
  if (labels.length > 2) labels = groups.toList();
  return WorkoutDay(labels.join(' · '), day.items,
      atHome: day.atHome, removed: day.removed, tooHard: day.tooHard, substitutes: day.substitutes);
}
