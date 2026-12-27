-- 아픈 부위에 '팔꿈치'를 추가 (사용자 요청 2026-12-28). 팔꿈치를 굽히고 펴는 힘이 크거나 팔꿈치로 버티는 운동을 뺀다
update public.exercises
set avoid_for = array_append(avoid_for, '팔꿈치'), updated_at = now()
where id in ('pushdown','kickback','chairdip','dbcurl','cablecurl','hammercurl','pullup','chinup','bench','incline',
             'floorpress','pushup','kpush','ohp','dbpress','burpee','plank','sideplank')
  and not ('팔꿈치' = any(avoid_for));
