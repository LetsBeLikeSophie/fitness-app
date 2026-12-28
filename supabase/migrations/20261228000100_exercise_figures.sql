-- 빌려 쓰던 동작 그림 10개를 그 운동 전용 그림으로 바꾼다 (사용자 요청 2026-12-28)
update public.exercises set figure_id = id
where id in ('chestpress', 'pecdeck', 'shoulderpressm', 'hipabd', 'donkeykick', 'dbfly', 'bandpress', 'legraise', 'russiantwist', 'stepjack');

update public.exercises set how_to[1] = '누워서 양손을 엉덩이 밑에 깔고 다리를 뻗어요' where id = 'legraise';
