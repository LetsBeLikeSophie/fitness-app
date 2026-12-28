import 'package:fitness_app/data/exercises.dart';
import 'package:fitness_app/widgets/exercise_figure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 운동 전용 그림 (사용자 요청 2026-12-28)
void main() {
  const own = ['chestpress', 'pecdeck', 'dbfly', 'trxrow', 'shoulderpressm', 'hipabd', 'donkeykick', 'bandpress', 'legraise', 'russiantwist', 'stepjack', 'legext', 'dbpress', 'chairdip', 'crunch', 'burpee'];

  test('요청한 운동은 다른 운동 그림을 빌려 쓰지 않는다', () {
    for (final id in own) {
      expect(exerciseById(id)!.figureId, id);
      expect(exerciseFigures[id], isNotNull, reason: id);
    }
  });

  test('둥글게 도는 팔다리는 처음과 끝이 맞고, 중간에도 길이가 줄지 않는다', () {
    for (final id in own) {
      for (final limb in exerciseFigures[id]!.limbs.where((l) => l.swing)) {
        for (final (p, want) in [(0.0, limb.a), (1.0, limb.b)]) {
          final got = limb.at(p);
          for (var i = 0; i < want.length; i++) {
            expect((got[i] - want[i]).distance, lessThan(.01), reason: '$id $p');
          }
        }
        final half = limb.at(.5);
        for (var i = 1; i < half.length; i++) {
          final length = ((limb.a[i] - limb.a[i - 1]).distance + (limb.b[i] - limb.b[i - 1]).distance) / 2;
          expect((half[i] - half[i - 1]).distance, closeTo(length, .01), reason: id);
        }
      }
    }
  });

  test('그림이 칸 밖으로 나가지 않는다', () {
    for (final id in own) {
      final f = exerciseFigures[id]!;
      for (final fig in [f, ?f.other]) {
        for (final limb in fig.limbs) {
          for (final p in [0.0, .25, .5, .75, 1.0]) {
            for (final o in limb.at(p)) {
              expect(o.dx >= 4 && o.dx <= 96 && o.dy >= 4 && o.dy <= 92, isTrue, reason: '$id $p $o');
            }
          }
        }
      }
    }
  });

  test('버피는 점프한 뒤 쪼그려 앉기를 거쳐 엎드리고, 두 동작이 서 있는 자세로 이어진다', () {
    final jump = exerciseFigures['burpee']!, down = jump.other!;
    expect(down.headAt(0), jump.headAt(0));
    for (var i = 0; i < jump.limbs.length; i++) {
      expect(down.limbs[i].at(0), jump.limbs[i].at(0));
      expect(down.limbs[i].at(.5), down.limbs[i].via);
    }
    expect(jump.limbs.first.b.first.dy, lessThan(jump.limbs.first.a.first.dy)); // 발이 뜬다
    expect(down.headAt(.5), down.headVia);
  });

  testWidgets('스텝 잭은 한 번씩 번갈아 반대쪽 다리를 옮기고, 운동이 바뀌어도 그려진다', (tester) async {
    final f = exerciseFigures['stepjack']!;
    expect(f.other!.limbs[2].b.last.dx, lessThan(f.limbs[2].b.last.dx));
    for (final id in ['stepjack', 'bench', 'burpee', 'stepjack']) {
      await tester.pumpWidget(MaterialApp(home: ExerciseFigureView(id)));
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
