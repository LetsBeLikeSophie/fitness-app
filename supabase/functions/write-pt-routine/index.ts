// 배운 운동으로 PT 회원의 일주일 개인운동 루틴을 짠다 (docs/AI_일지_설계.md 2·5번).
// 선생님 계정만 부를 수 있다. 회원 이름과 기록은 받지 않고, 받은 내용과 답은 로그에 남기지 않는다.
import Anthropic from 'npm:@anthropic-ai/sdk@1';
import { createClient } from 'npm:@supabase/supabase-js@2';
import { type Input, parseInput, type Plan, problemsOf, systemPrompt, userPrompt } from './rules.ts';

// 서버 비밀 값 PT_ROUTINE_MODEL로 바꿔 견줄 수 있다
const MODEL = Deno.env.get('PT_ROUTINE_MODEL') ?? 'claude-haiku-5-5';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const schema = {
  type: 'object',
  properties: {
    days: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'integer' },
          part: { type: 'string' },
          groups: { type: 'array', items: { type: 'array', items: { type: 'integer' } } },
        },
        required: ['id', 'part', 'groups'],
        additionalProperties: false,
      },
    },
    reason: { type: 'string' },
  },
  required: ['days', 'reason'],
  additionalProperties: false,
};

// 첫 답은 빠르게(low), 규칙에 어긋나 다시 짤 때만 더 생각하게(medium) 한다. 처음부터 medium이면 1분 넘게 걸렸다
async function write(client: Anthropic, prompt: string, effort: 'low' | 'medium'): Promise<Plan> {
  const res = await client.messages.create({
    model: MODEL,
    max_tokens: 12000, // 생각하는 양도 여기에 들어간다
    system: systemPrompt,
    messages: [{ role: 'user', content: prompt }],
    output_config: { effort, format: { type: 'json_schema', schema } },
  });
  if (res.stop_reason !== 'end_turn') throw new Error('incomplete');
  return JSON.parse(res.content.flatMap((b) => (b.type === 'text' ? [b.text] : [])).join(''));
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return reply(405, { error: 'method' });

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const jwt = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  const { data } = await admin.auth.getUser(jwt);
  if (data.user?.app_metadata?.role !== 'trainer') return reply(403, { error: 'not_trainer' });

  let input: Input;
  try {
    input = parseInput(await req.json());
  } catch {
    return reply(400, { error: 'bad_request' });
  }

  const apiKey = Deno.env.get('ANTHROPIC_API_KEY');
  if (!apiKey) return reply(503, { error: 'no_key' });

  const client = new Anthropic({ apiKey, maxRetries: 1, timeout: 60_000 });
  try {
    let plan = await write(client, userPrompt(input), 'low');
    const why = problemsOf(plan, input);
    if (why.length > 0) {
      try {
        const again = await write(client, `${userPrompt(input)}\n\n앞서 짠 루틴: ${JSON.stringify(plan.days)}\n규칙에 맞지 않는 데가 있어요. 고쳐서 전체를 다시 짜 주세요.\n${why.join('\n')}`, 'medium');
        if (problemsOf(again, input).length <= why.length) plan = again;
      } catch { /* 처음 답을 준다. 앱이 다시 검사해 고치고 알린다 */ }
    }
    return reply(200, plan);
  } catch (e) {
    const status = e instanceof Anthropic.APIError ? e.status : undefined;
    console.error('write-pt-routine failed', status ?? 'no status'); // 내용 없이 번호만
    if (status === 401 || status === 403) return reply(503, { error: 'bad_key' });
    if (status === 429 || status === 529) return reply(503, { error: 'busy' });
    return reply(502, { error: 'failed' });
  }
});
