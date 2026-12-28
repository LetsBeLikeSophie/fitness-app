-- 빌려 쓰던 동작 그림 4개를 그 운동 전용 그림으로 바꾼다 (사용자 요청 2026-12-28)
update public.exercises set figure_id = id
where id in ('legext', 'dbpress', 'chairdip', 'crunch');
