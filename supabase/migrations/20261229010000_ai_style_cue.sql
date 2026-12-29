-- 종목별로 선생님이 가르치는 방법도 같은 표에 둔다 (kind 'cue', 사용자 요청 2026-12-29).
-- 내용은 서버와 운영자 맥북의 private/ai_style/cues.txt에만 있다. 회원 정보는 없다.
alter table public.ai_style_examples drop constraint ai_style_examples_kind_check;
alter table public.ai_style_examples add constraint ai_style_examples_kind_check
  check (kind in ('log', 'class', 'weekly', 'cue')); -- 운동일지, 수업루틴, 개인운동 루틴, 가르치는 방법
