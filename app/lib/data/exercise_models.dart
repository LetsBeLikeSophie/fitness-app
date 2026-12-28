import 'dart:math' as math;
import 'dart:ui';

/// 운동 종목 (기획서 `exercises` 표와 같은 구성)
class ExerciseInfo {
  const ExerciseInfo({
    required this.id,
    required this.name,
    required this.part,
    required this.equipment,
    required this.place,
    required this.impact,
    required this.noise,
    required this.easierId,
    required this.harderId,
    required this.avoidFor,
    required this.howTo,
    required this.caution,
    required this.figureId,
    required this.kind,
    required this.level,
    required this.gear,
    required this.gearOptional,
  });

  final String id;
  final String name;

  /// 가슴 / 등 / 어깨 / 삼두 / 이두 / 하체 / 코어 / 전신
  final String part;

  /// 바벨 / 덤벨 / 밴드 / 머신 / 케이블 / 맨몸
  final String equipment;

  /// gym = 헬스장 전용(바벨·머신·케이블·고정 기구) / home = 집에서도 가능(맨몸·덤벨·밴드). home은 헬스장에서도 할 수 있다
  final String place;

  /// low / high
  final String impact;

  /// quiet / loud
  final String noise;
  final String? easierId;
  final String? harderId;

  /// 이 부위가 아프면 루틴에서 뺀다 (기획서 16번 안전 규칙)
  final List<String> avoidFor;

  /// 하는 방법 3단계 (트레이너 검수 대상)
  final List<String> howTo;
  final String caution;

  /// 동작 그림 id (비슷한 동작의 그림을 빌려 쓰기도 한다)
  final String figureId;

  /// compound(여러 관절) / isolation(한 관절) / hold(버티기·시간). 강도 규칙의 세트·개수에 쓴다
  final String kind;

  /// 1 초급 · 2 중급 · 3 상급
  final int level;

  /// 꼭 필요한 기구 (예: 바벨, 플랫 벤치, 스쿼트 랙)
  final List<String> gear;

  /// 있으면 좋은 기구 (예: 운동 매트)
  final List<String> gearOptional;
}

/// 움직이는 동작 그림 (100×100 좌표, 프로토타입에서 옮김). 자세 A ↔ 자세 B를 오간다.
class ExerciseFigure {
  const ExerciseFigure({
    required this.head,
    required this.limbs,
    this.props = const [],
    this.cables = const [],
    this.staticLines = const [],
    this.anchors = const [],
    this.bars = const [],
    this.other,
    this.headVia,
  });

  final (Offset, Offset) head;

  /// A와 B 사이에 거쳐 가는 자세의 머리 위치 (버피: 쪼그려 앉기). [FigLimb.via]와 함께 쓴다
  final Offset? headVia;

  Offset headAt(double p) => _through(head.$1, headVia, head.$2, p);
  final List<FigLimb> limbs;

  /// 덤벨·바벨 (원)
  final List<(Offset, Offset)> props;

  /// 케이블 줄: (고정점, A 자세 끝, B 자세 끝)
  final List<(Offset, Offset, Offset)> cables;

  /// 벤치·바 같은 고정된 선
  final List<FigLine> staticLines;

  /// 케이블 고정점 (작은 점)
  final List<Offset> anchors;

  /// 몸과 함께 움직이는 손잡이·패드: (A 자세 시작, 끝, B 자세 시작, 끝)
  final List<(Offset, Offset, Offset, Offset)> bars;

  /// 이어서 보여 줄 두 번째 동작. 한 번씩 번갈아 보여 준다 (스텝 잭: 반대쪽 다리, 버피: 엎드리기)
  final ExerciseFigure? other;
}

/// [via]가 있으면 절반까지는 그 자리로, 그 뒤에는 [b]로 간다
Offset _through(Offset a, Offset? via, Offset b, double p) {
  if (via == null) return Offset.lerp(a, b, p)!;
  return p < .5 ? Offset.lerp(a, via, p * 2)! : Offset.lerp(via, b, p * 2 - 1)!;
}

class FigLimb {
  const FigLimb(this.a, this.b, {required this.highlight, this.swing = false, this.weight = false, this.via});
  final List<Offset> a;
  final List<Offset> b;

  /// 주로 쓰는 근육 (흰색으로 강조)
  final bool highlight;

  /// 관절을 중심으로 둥글게 돌린다. 크게 도는 팔다리가 중간에 짧아 보이지 않게
  final bool swing;

  /// 끝(손)에 덤벨을 든다. 발끝에 쓰면 머신의 둥근 패드
  final bool weight;

  /// A와 B 사이에 거쳐 가는 자세
  final List<Offset>? via;

  /// 자세 A(0)와 B(1) 사이 [p]에서의 관절 위치
  List<Offset> at(double p) {
    if (!swing) return [for (var i = 0; i < a.length; i++) _through(a[i], via?[i], b[i], p)];
    final points = [Offset.lerp(a.first, b.first, p)!];
    for (var i = 1; i < a.length; i++) {
      final from = a[i] - a[i - 1], to = b[i] - b[i - 1];
      var turn = to.direction - from.direction;
      if (turn > math.pi) turn -= 2 * math.pi;
      if (turn < -math.pi) turn += 2 * math.pi;
      points.add(points.last + Offset.fromDirection(from.direction + turn * p, from.distance + (to.distance - from.distance) * p));
    }
    return points;
  }
}

class FigLine {
  const FigLine(this.from, this.to, this.width, this.opacity);
  final Offset from;
  final Offset to;
  final double width;
  final double opacity;
}
