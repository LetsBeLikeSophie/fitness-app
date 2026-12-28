/// 자주 먹는 음식의 대략 칼로리. '먹었어요 > 직접 입력'에서 쓴다 (사용자 요청 2026-12-28)
/// 공개된 칼로리표를 참고한 어림값이라 화면에는 늘 '약'을 붙인다. 식약처 식품영양성분 DB(기획서 D1)를 붙이면 바꾼다
library;

class FoodKcal {
  const FoodKcal(this.group, this.name, this.unit, this.kcal, {this.alias = ''});
  final String group;
  final String name;

  /// 1개로 세는 양. 예: '1공기(210g)'
  final String unit;

  /// 그 양의 칼로리
  final int kcal;

  /// 다른 이름으로도 찾게
  final String alias;
}

const foodGroups = ['밥·빵', '고기·생선', '국·찌개', '한 그릇', '분식·배달', '간식·음료'];

const foodCalories = <FoodKcal>[
  FoodKcal('밥·빵', '흰쌀밥', '1공기(210g)', 310, alias: '공깃밥 공기밥 쌀밥 백미밥'),
  FoodKcal('밥·빵', '현미밥', '1공기(210g)', 320),
  FoodKcal('밥·빵', '잡곡밥', '1공기(210g)', 320),
  FoodKcal('밥·빵', '고구마', '1개(150g)', 210),
  FoodKcal('밥·빵', '감자', '1개(150g)', 100),
  FoodKcal('밥·빵', '식빵', '1장(35g)', 100, alias: '토스트'),
  FoodKcal('밥·빵', '통밀빵', '1장(35g)', 90),
  FoodKcal('밥·빵', '오트밀', '1그릇(40g)', 150, alias: '귀리'),
  FoodKcal('밥·빵', '시리얼', '1그릇(40g)', 150, alias: '그래놀라'),
  FoodKcal('밥·빵', '샌드위치', '1개', 350),
  FoodKcal('고기·생선', '닭가슴살', '100g', 110),
  FoodKcal('고기·생선', '삶은 달걀', '1개', 80, alias: '계란'),
  FoodKcal('고기·생선', '달걀프라이', '1개', 95, alias: '계란 후라이'),
  FoodKcal('고기·생선', '달걀말이', '1접시(100g)', 150, alias: '계란말이'),
  FoodKcal('고기·생선', '두부', '반 모(150g)', 130),
  FoodKcal('고기·생선', '소불고기', '1인분(200g)', 380),
  FoodKcal('고기·생선', '제육볶음', '1인분(200g)', 420, alias: '돼지고기'),
  FoodKcal('고기·생선', '삼겹살', '1인분(200g)', 700, alias: '돼지고기'),
  FoodKcal('고기·생선', '소고기 우둔살', '100g', 160),
  FoodKcal('고기·생선', '연어', '100g', 180),
  FoodKcal('고기·생선', '고등어구이', '1토막(100g)', 220),
  FoodKcal('고기·생선', '참치캔', '1캔(100g)', 200),
  FoodKcal('국·찌개', '김치찌개', '1그릇', 300),
  FoodKcal('국·찌개', '된장찌개', '1그릇', 240),
  FoodKcal('국·찌개', '순두부찌개', '1그릇', 310),
  FoodKcal('국·찌개', '미역국', '1그릇', 100),
  FoodKcal('국·찌개', '설렁탕', '1그릇', 420, alias: '곰탕'),
  FoodKcal('국·찌개', '국밥', '1그릇(밥 포함)', 650, alias: '돼지국밥 순대국밥 소고기국밥 순댓국'),
  FoodKcal('국·찌개', '삼계탕', '1그릇', 900),
  FoodKcal('국·찌개', '김치', '1접시(50g)', 15),
  FoodKcal('국·찌개', '잡채', '1접시(150g)', 220, alias: '반찬'),
  FoodKcal('국·찌개', '나물', '1접시(70g)', 50, alias: '반찬'),
  FoodKcal('한 그릇', '비빔밥', '1그릇', 600),
  FoodKcal('한 그릇', '제육덮밥', '1그릇', 750),
  FoodKcal('한 그릇', '볶음밥', '1그릇', 650),
  FoodKcal('한 그릇', '카레라이스', '1그릇', 650),
  FoodKcal('한 그릇', '짜장면', '1그릇', 750, alias: '자장면'),
  FoodKcal('한 그릇', '짬뽕', '1그릇', 650),
  FoodKcal('한 그릇', '냉면', '1그릇', 500),
  FoodKcal('한 그릇', '칼국수', '1그릇', 550),
  FoodKcal('한 그릇', '우동', '1그릇', 450),
  FoodKcal('한 그릇', '파스타', '1그릇', 650, alias: '스파게티'),
  FoodKcal('한 그릇', '샐러드', '1접시(드레싱 빼고)', 50),
  FoodKcal('분식·배달', '김밥', '1줄', 480),
  FoodKcal('분식·배달', '라면', '1봉지', 500),
  FoodKcal('분식·배달', '떡볶이', '1인분(250g)', 380),
  FoodKcal('분식·배달', '순대', '1인분(200g)', 360),
  FoodKcal('분식·배달', '군만두', '6개', 400, alias: '만두'),
  FoodKcal('분식·배달', '돈까스', '1장(200g)', 520, alias: '돈가스'),
  FoodKcal('분식·배달', '치킨', '1조각(100g)', 270, alias: '프라이드 후라이드'),
  FoodKcal('분식·배달', '피자', '1조각', 270),
  FoodKcal('분식·배달', '햄버거', '1개', 520),
  FoodKcal('분식·배달', '감자튀김', '1봉지(중간)', 330),
  FoodKcal('간식·음료', '바나나', '1개', 100),
  FoodKcal('간식·음료', '사과', '1개(200g)', 100),
  FoodKcal('간식·음료', '그릭요거트', '100g', 100, alias: '요구르트'),
  FoodKcal('간식·음료', '아몬드', '한 줌(15g)', 90, alias: '견과류'),
  FoodKcal('간식·음료', '단백질 음료', '1잔(분말 30g)', 120, alias: '프로틴 쉐이크 단백질 분말'),
  FoodKcal('간식·음료', '우유', '1컵(200ml)', 130),
  FoodKcal('간식·음료', '두유', '1팩(190ml)', 120),
  FoodKcal('간식·음료', '아메리카노', '1잔', 10, alias: '커피'),
  FoodKcal('간식·음료', '카페라떼', '1잔', 180, alias: '커피 라테'),
  FoodKcal('간식·음료', '콜라', '1캔(250ml)', 110, alias: '탄산음료 사이다'),
  FoodKcal('간식·음료', '과자', '1봉지(60g)', 300),
  FoodKcal('간식·음료', '아이스크림', '1개', 200),
  FoodKcal('간식·음료', '맥주', '1캔(500ml)', 200),
  FoodKcal('간식·음료', '소주', '1잔(50ml)', 60),
];

/// 띄어쓰기를 무시하고 이름이나 다른 이름으로 찾는다
List<FoodKcal> searchFoods(String query) {
  String squash(String s) => s.replaceAll(RegExp(r'\s+'), '');
  final q = squash(query);
  if (q.isEmpty) return const [];
  return [
    for (final f in foodCalories)
      if (squash(f.name).contains(q) || squash(f.alias).contains(q)) f,
  ];
}

/// 직접 적은 먹은 음식 하나: 1개의 양·칼로리와 몇 개 먹었는지
class EatenFood {
  const EatenFood(this.name, this.unit, this.kcal, {this.count = 1});
  final String name;
  final String unit;
  final int kcal;
  final double count;

  EatenFood withCount(double n) => EatenFood(name, unit, kcal, count: n);

  /// 2 → '2', 1.5 → '1.5'
  String get countText => count == count.roundToDouble() ? '${count.round()}' : '$count';

  Map<String, Object?> toJson() => {'name': name, 'unit': unit, 'kcal': kcal, 'count': count};
  factory EatenFood.fromJson(Map<String, dynamic> j) =>
      EatenFood(j['name'] as String, j['unit'] as String, j['kcal'] as int, count: (j['count'] as num).toDouble());
}

int eatenFoodsKcal(Iterable<EatenFood> foods) => foods.fold<double>(0, (t, f) => t + f.kcal * f.count).round();
