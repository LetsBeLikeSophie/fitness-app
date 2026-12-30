/// 움직이는 그림(assets/figures/운동 id.webp)이 있는 운동. 여기 없는 운동은 앱에서 그린 그림을 쓴다.
/// 한 운동만 예전 그림으로 되돌리려면 그 줄을 지운다 (사용자 확인 2026-12-30).
/// 그림은 OpenReps(CC BY 4.0)를 tools/figures/build.py로 줄이고, 같은 동작이 없거나 자세가 다른 것은 고쳐 만든 것
const exercisePictures = {
  'bench', // 벤치프레스
  'incline', // 인클라인 덤벨 프레스
  'floorpress', // 바닥 덤벨 프레스
  'crossover', // 케이블 크로스오버
  'pushup', // 푸시업
  'chestpress', // 체스트 프레스 머신
  'pecdeck', // 펙 덱 플라이
  'dbfly', // 덤벨 플라이
  'deadlift', // 데드리프트
  'row', // 바벨 로우
  'pullup', // 풀업
  'chinup', // 친업
  'lat', // 랫 풀다운
  'seatedrow', // 시티드 로우
  'dbrow', // 덤벨 로우
  'tbarrow', // 티바 로우
  'facepull', // 페이스 풀
  'ohp', // 오버헤드 프레스
  'latraise', // 사이드 레터럴 레이즈
  'dbpress', // 덤벨 숄더 프레스
  'shoulderpressm', // 숄더 프레스 머신
  'pushdown', // 트라이셉스 푸시다운
  'kickback', // 트라이셉스 킥백
  'chairdip', // 의자 딥스
  'dbcurl', // 덤벨 컬
  'hammercurl', // 해머 컬
  'cablecurl', // 케이블 컬
  'squat', // 스쿼트
  'goblet', // 고블릿 스쿼트
  'bwsquat', // 맨몸 스쿼트
  'hacksquat', // 핵 스쿼트
  'smithsquat', // 스미스 머신 스쿼트
  'sumosquat', // 덤벨 스모 스쿼트
  'bulg', // 한 다리 스플릿 스쿼트
  'rdl', // 루마니안 데드리프트
  'dbrdl', // 덤벨 루마니안 데드리프트
  'legpress', // 레그 프레스
  'legcurl', // 레그 컬
  'legext', // 레그 익스텐션
  'hipabd', // 힙 어브덕션 머신
  'bridge', // 힙 브릿지
  'singlebridge', // 싱글 레그 브릿지
  'donkeykick', // 덩키 킥
  'burpee', // 버피
  'mclimber', // 마운틴 클라이머
  'plank', // 플랭크
  'sideplank', // 사이드 플랭크
  'deadbug', // 데드버그
  'birddog', // 버드독
  'superman', // 슈퍼맨
  'crunch', // 크런치
  'legraise', // 레그 레이즈
  'russiantwist', // 러시안 트위스트
  'lunge', // 제자리 런지
  'reverselunge', // 리버스 런지
  'jumplunge', // 점프 런지
  'jumpsquat', // 점프 스쿼트
  'stepup', // 스텝업
  'calfraise', // 카프 레이즈
  'bandrow', // 밴드 로우
  'kpush', // 무릎 푸시업
  'wallpushup', // 벽 푸시업
  'wallsit', // 월 싯
  'hipthrust', // 힙 쓰러스트
  'trxrow', // TRX 로우
  'jumpingjack', // 점핑 잭
  'stepjack', // 스텝 잭
  'bandfacepull', // 밴드 페이스 풀
  'bandpulldown', // 밴드 랫 풀다운
  'bandpress', // 밴드 체스트 프레스
  'bandpullapart', // 밴드 풀 어파트
};
