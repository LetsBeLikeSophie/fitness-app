import 'package:fitness_app/data/exercise_lookup.dart';
import 'package:fitness_app/data/mock_data.dart';
import 'package:fitness_app/logic/routine.dart';
import 'package:flutter_test/flutter_test.dart';

/// 아픈 부위 때문에 빠진 자리를 안 아픈 운동으로 채운다 (사용자 결정 2026-12-28)
void main() {
  const areas = ['목', '어깨', '팔꿈치', '허리', '손목', '무릎', '발목'];
  List<List<String>> pains() => [
        for (final a in areas) [a],
        for (final a in areas)
          for (final b in areas)
            if (areas.indexOf(a) < areas.indexOf(b)) [a, b],
      ];

  test('한두 부위가 아파도 운동 수가 줄지 않고, 무리가 가는 운동·겹치는 운동·거친 운동이 없다', () {
    for (final place in ['헬스장', '집', '둘 다']) {
      for (final gear in [<String>[], homeGearOptions]) {
        for (final current in ['안 함', '중']) {
          List<WorkoutDay> make(List<String> pain) => demoWeek(
              place: place, homeGear: gear, noise: '예', minutes: '60분', painAreas: pain, daysPerWeek: '6일', currentIntensity: current);
          final base = make(const []);
          for (final pain in pains()) {
            final week = make(pain);
            for (var i = 0; i < 6; i++) {
              final names = [for (final x in week[i].items) x.name];
              final why = '$place $gear $current $pain ${week[i].title} $names';
              expect(names.length, greaterThanOrEqualTo(base[i].items.length), reason: why);
              expect({for (final n in names) exerciseByName(n)!.id}.length, names.length, reason: why);
              for (final n in names) {
                final e = exerciseByName(n)!;
                expect(e.avoidFor.any(pain.contains), isFalse, reason: '$why $n');
                if (week[i].substitutes.contains(n)) {
                  expect(e.level < 3 && e.impact == 'low' && e.noise == 'quiet', isTrue, reason: '$why $n');
                }
              }
            }
          }
        }
      }
    }
  });

  test('같은 부위 운동으로 먼저 채운다: 무릎이 아프면 하체 날은 하체 운동', () {
    final week = demoWeek(place: '헬스장', homeGear: const [], noise: '예', minutes: '45분', painAreas: ['무릎'], daysPerWeek: '5일');
    final legs = week.firstWhere((d) => d.title == '하체');
    expect(legs.swapped, greaterThan(0));
    for (final x in legs.items) {
      expect(exerciseByName(x.name)!.part, '하체', reason: x.name);
    }
  });

  test('초보에게 어려워서 뺀 운동은 조건 때문에 뺀 것과 따로 센다 (리뷰 12/28 #2)', () {
    final week = demoWeek(
        place: '헬스장', homeGear: const [], noise: '예', minutes: '60분', painAreas: const [], daysPerWeek: '5일', currentIntensity: '안 함');
    expect(week.map((d) => d.tooHard).reduce((a, b) => a + b), greaterThan(0));
    for (final d in week) {
      expect(d.removed, d.tooHard, reason: d.title);
    }
  });

  test('채운 날의 제목은 실제 들어 있는 부위다 (리뷰 12/28 #6)', () {
    List<WorkoutDay> make(String place, String pain) => demoWeek(
        place: place, homeGear: const [], noise: '예', minutes: '60분', painAreas: [pain], daysPerWeek: '5일');
    expect(make('헬스장', '어깨').map((d) => d.title), isNot(contains('어깨 · 복부')));
    for (final place in ['헬스장', '집']) {
      for (final pain in areas) {
        for (final d in make(place, pain).where((d) => !d.isRest)) {
          final parts = {for (final x in d.items) exerciseByName(x.name)!.part};
          expect(d.title, isNotEmpty);
          for (final p in ['가슴', '등', '어깨', '이두', '삼두', '하체']) {
            if (d.title.split(' · ').contains(p)) expect(parts, contains(p), reason: '$place $pain ${d.title}');
          }
        }
      }
    }
  });

  test('아픈 데가 없으면 바꾼 운동도 없다', () {
    for (final d in demoWeek(place: '둘 다', homeGear: const [], noise: '예', minutes: '45분', painAreas: const [], daysPerWeek: '6일')) {
      expect(d.swapped, 0);
    }
  });
}
