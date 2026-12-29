// 선생님이 적은 기록으로 운동일지의 종목 설명을 쓴다 (docs/AI_일지_설계.md 1·5번).
// 선생님 계정만 부를 수 있다. 회원 이름은 받지 않고, 받은 내용과 답은 로그에 남기지 않는다.
import Anthropic from 'npm:@anthropic-ai/sdk@1';
import { createClient } from 'npm:@supabase/supabase-js@2';
import { cueMap, type Item, parseItems, problemsOf, systemPrompt, userPrompt } from './rules.ts';

// 사용자가 고른 모델 (2026-12-02). 서버 비밀 값 PT_LOG_MODEL로 바꿔 견줄 수 있다
const MODEL = Deno.env.get('PT_LOG_MODEL') ?? 'claude-haiku-5-5';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const schema = {
  type: 'object',
  properties: {
    items: {
      type: 'array',
      items: {
        type: 'object',
        properties: { id: { type: 'integer' }, desc: { type: 'string' } },
        required: ['id', 'desc'],
        additionalProperties: false,
      },
    },
  },
  required: ['items'],
  additionalProperties: false,
};

async function write(client: Anthropic, system: string, prompt: string): Promise<Map<number, string>> {
  const res = await client.messages.create({
    model: MODEL,
    max_tokens: 12000, // 생각하는 양도 여기에 들어간다
    system,
    messages: [{ role: 'user', content: prompt }],
    output_config: { format: { type: 'json_schema', schema } },
  });
  if (res.stop_reason !== 'end_turn') throw new Error('incomplete');
  const text = res.content.flatMap((b) => (b.type === 'text' ? [b.text] : [])).join('');
  return new Map((JSON.parse(text).items as { id: number; desc: string }[]).map((x) => [x.id, x.desc.trim()]));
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

  let items: Item[];
  try {
    items = parseItems(await req.json());
  } catch {
    return reply(400, { error: 'bad_request' });
  }

  const apiKey = Deno.env.get('ANTHROPIC_API_KEY');
  if (!apiKey) return reply(503, { error: 'no_key' });

  const { data: styles } = await admin.from('ai_style_examples').select('body').eq('kind', 'log').order('id').limit(3);
  const { data: cueRows } = await admin.from('ai_style_examples').select('body').eq('kind', 'cue');
  const cues = cueMap((cueRows ?? []).map((x) => x.body as string));
  const system = systemPrompt((styles ?? []).map((x) => x.body as string));
  const client = new Anthropic({ apiKey, maxRetries: 1, timeout: 60_000 });
  try {
    const out = await write(client, system, userPrompt(items, cues));
    // 규칙에 안 맞는 종목만 한 번 다시 쓴다
    const bad = items.filter((x) => problemsOf(out.get(x.id) ?? '').length > 0);
    if (bad.length > 0) {
      const why = bad.map((x) => `id ${x.id}: ${problemsOf(out.get(x.id) ?? '').join(', ')}`).join('\n');
      try {
        const again = await write(client, system, `${userPrompt(bad, cues)}\n\n앞서 쓴 글이 규칙에 맞지 않았어요. 고쳐서 다시 써 주세요.\n${why}`);
        for (const x of bad) {
          const next = again.get(x.id);
          if (next && problemsOf(next).length <= problemsOf(out.get(x.id) ?? '').length) out.set(x.id, next);
        }
      } catch { /* 처음 쓴 글을 그대로 준다. 앱이 어디가 모자란지 알려 준다 */ }
    }
    return reply(200, { items: items.flatMap((x) => (out.get(x.id) ? [{ id: x.id, desc: out.get(x.id) }] : [])) });
  } catch (e) {
    const status = e instanceof Anthropic.APIError ? e.status : undefined;
    console.error('write-pt-log failed', status ?? 'no status'); // 내용 없이 번호만
    if (status === 401 || status === 403) return reply(503, { error: 'bad_key' });
    if (status === 429 || status === 529) return reply(503, { error: 'busy' });
    return reply(502, { error: 'failed' });
  }
});
