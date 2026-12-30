// 똑같은 동작이 없는 11개를 비슷한 그림 여러 장에서 만들어 낸다 (사용자 요청 2026-12-30). 좌표는 480px 기준
const BAND = '#0E9F8E', TAU = Math.PI * 2, rad = d => d * Math.PI / 180;
const rot = ([x, y], [cx, cy], a) => { const c = Math.cos(a), s = Math.sin(a); return [cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c]; };
const copy = m => new ImageData(new Uint8ClampedArray(m.data), m.width, m.height);

const box = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
/// 사람만 남긴다. 피부는 밝기로, 바지는 dark(여러 다각형) 안에서만, 빨간 근육은 색으로 알아본다
function person(m, { skin = [96, 118], dark = [], drop = [], keep = [], bad, within, darkMax = 255, blob = 300, thin = 0 }) {
  const o = copy(m), p = o.data, w = o.width, h = o.height;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4; if (!p[i + 3]) continue;
    const l = (p[i] + p[i + 1] + p[i + 2]) / 3;
    let k = clamp((l - skin[0]) / (skin[1] - skin[0]));
    if (p[i] - p[i + 1] > 22 || bad && !bad.some(q => inside(q, x, y)) || keep.some(q => inside(q, x, y))) k = 1; // 기구가 없는 곳은 그대로
    if (k < 1 && l < darkMax && dark.some(q => inside(q, x, y))) k = 1;
    if (within && !within.some(q => inside(q, x, y)) || drop.some(q => inside(q, x, y))) k = 0;
    p[i + 3] *= k;
  }
  if (thin) { // 줄처럼 가는 것을 지운다: 깎았다가 다시 불린다
    const on = new Uint8Array(w * h), a = new Uint8Array(w * h), b = new Uint8Array(w * h);
    for (let i = 0; i < w * h; i++) on[i] = p[i * 4 + 3] > 90;
    const r = thin, R = thin + 2;
    for (let y = R; y < h - R; y++) for (let x = R; x < w - R; x++) { let v = 1; for (let j = -r; j <= r && v; j++) for (let k = -r; k <= r; k++) if (j * j + k * k <= r * r && !on[(y + j) * w + x + k]) { v = 0; break; } a[y * w + x] = v; }
    for (let y = R; y < h - R; y++) for (let x = R; x < w - R; x++) if (a[y * w + x]) for (let j = -R; j <= R; j++) for (let k = -R; k <= R; k++) if (j * j + k * k <= R * R) b[(y + j) * w + x + k] = 1;
    for (let i = 0; i < w * h; i++) if (!b[i]) p[i * 4 + 3] = 0;
  }
  blobs(o, blob);
  return o;
}
function blobs(o, min) {
  const p = o.data, w = o.width, h = o.height, seen = new Uint8Array(w * h);
  for (let s = 0; s < w * h; s++) {
    if (seen[s] || p[s * 4 + 3] < 24) continue;
    const g = [s]; seen[s] = 1;
    for (let k = 0; k < g.length; k++) { const x = g[k] % w; for (const j of [x ? g[k] - 1 : -1, x < w - 1 ? g[k] + 1 : -1, g[k] - w, g[k] + w]) if (j >= 0 && j < w * h && !seen[j] && p[j * 4 + 3] >= 24) { seen[j] = 1; g.push(j); } }
    if (g.length < min) for (const j of g) p[j * 4 + 3] = 0;
  }
  return o;
}
/// 다각형 안(또는 fn이 참인 곳)만 남긴 조각
const cut = (m, on) => { const o = copy(m); for (let y = 0; y < o.height; y++) for (let x = 0; x < o.width; x++) if (!on(x, y)) o.data[(y * o.width + x) * 4 + 3] = 0; return o; };
/// 빨간 근육을 지운다: 바지 안이면 바지색, 밖이면 피부색
function unred(m, shorts) {
  const o = copy(m), p = o.data;
  for (let i = 0; i < p.length; i += 4) {
    const d = p[i] - p[i + 1]; if (d < 6 || !p[i + 3]) continue;
    const x = i / 4 % o.width, y = Math.floor(i / 4 / o.width), t = clamp((d - 6) / 30);
    const v = shorts && shorts(x, y) ? 46 + (p[i] - 150) * .06 : Math.min(200, p[i] * .86);
    for (let c = 0; c < 3; c++) p[i + c] = lerp(Math.min(p[i], p[i + 1] + 4), v, t);
  }
  return o;
}
/// 근육에 빨간색을 입힌다. 가운데가 진하고 가장자리는 스며든다
function paintRed(m, cx, cy, rx, ry, deg, amount = 1) {
  const p = m.data, w = m.width, a = rad(-deg);
  for (let y = Math.floor(cy - rx - ry); y < cy + rx + ry; y++) for (let x = Math.floor(cx - rx - ry); x < cx + rx + ry; x++) {
    const [u, v] = rot([x - cx, y - cy], [0, 0], a), d = Math.hypot(u / rx, v / ry), i = (y * w + x) * 4;
    if (d > 1 || !p[i + 3]) continue;
    const t = ease((1 - d) / .28) * amount, l = (p[i] + p[i + 1] + p[i + 2]) / 3, q = l < 90 ? .72 + l / 400 : l / 185;
    p[i] = lerp(p[i], 205 * q, t); p[i + 1] = lerp(p[i + 1], 42 * q, t); p[i + 2] = lerp(p[i + 2], 38 * q, t);
  }
}

/// 그림을 잘게 나눈 그물로 옮긴다. fn(x, y) → 새 자리. 접히는 관절도 된다
function mesh(m, fn, step = 4) {
  const w = m.width, h = m.height, out = new ImageData(w, h), o = out.data, c = [0, 0, 0, 0];
  const nx = Math.ceil(w / step), ny = Math.ceil(h / step), P = [];
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) P.push(fn(i * step, j * step));
  const tri = (A, B, C, a, b, d) => {
    const det = (B[0] - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (B[1] - A[1]); if (Math.abs(det) < 1e-6) return;
    const x0 = Math.max(0, Math.ceil(Math.min(A[0], B[0], C[0]))), x1 = Math.min(w - 1, Math.floor(Math.max(A[0], B[0], C[0])));
    const y0 = Math.max(0, Math.ceil(Math.min(A[1], B[1], C[1]))), y1 = Math.min(h - 1, Math.floor(Math.max(A[1], B[1], C[1])));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const u = ((x - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (y - A[1])) / det, v = ((B[0] - A[0]) * (y - A[1]) - (x - A[0]) * (B[1] - A[1])) / det;
      if (u < -1e-4 || v < -1e-4 || u + v > 1.0001) continue;
      sample(m, a[0] + u * (b[0] - a[0]) + v * (d[0] - a[0]), a[1] + u * (b[1] - a[1]) + v * (d[1] - a[1]), c);
      const i = (y * w + x) * 4; if (c[3] < o[i + 3]) continue;
      o[i] = c[0]; o[i + 1] = c[1]; o[i + 2] = c[2]; o[i + 3] = c[3];
    }
  };
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const s = [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]].map(([a, b]) => [a * step, b * step]);
    if (!s.some(([a, b]) => { for (let q = 0; q <= step; q++) for (let r = 0; r <= step; r++) { const X = Math.min(w - 1, s[0][0] + q), Y = Math.min(h - 1, s[0][1] + r); if (m.data[(Y * w + X) * 4 + 3]) return true; } return false; })) continue;
    const t = [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]].map(([a, b]) => P[b * (nx + 1) + a]);
    tri(t[0], t[1], t[2], s[0], s[1], s[2]); tri(t[3], t[2], t[1], s[3], s[2], s[1]);
  }
  return out;
}
const put = (ctx, m) => { const t = new OffscreenCanvas(m.width, m.height); t.getContext('2d').putImageData(m, 0, 0); ctx.drawImage(t, 0, 0); };
const poly = (ctx, pts, fill) => { ctx.fillStyle = fill; ctx.beginPath(); pts.forEach(([x, y], k) => k ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.closePath(); ctx.fill(); };
const line = (ctx, pts, color, width) => { ctx.strokeStyle = color; ctx.lineWidth = width; ctx.lineCap = ctx.lineJoin = 'round'; ctx.beginPath(); pts.forEach(([x, y], k) => k ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.stroke(); };
const shadow = (ctx, x, y, rx, ry, a = 0, k = .3) => { ctx.save(); ctx.filter = 'blur(6px)'; ctx.fillStyle = `rgba(0,0,0,${k})`; ctx.beginPath(); ctx.ellipse(x, y, rx, ry, a, 0, TAU); ctx.fill(); ctx.restore(); };
function post(ctx, x, top, bottom, w = 14) {
  const g = ctx.createLinearGradient(x - w / 2, 0, x + w / 2, 0); g.addColorStop(0, '#77777a'); g.addColorStop(.35, '#8d8d90'); g.addColorStop(1, '#4b4b4e');
  ctx.fillStyle = '#4b4b4e'; ctx.beginPath(); ctx.ellipse(x, bottom, 24, 9, 0, 0, TAU); ctx.fill(); ctx.fillStyle = g; ctx.fillRect(x - w / 2, top, w, bottom - top);
}
function mat(ctx, q) { // 왼쪽부터 시계 방향이 아닌 [뒤왼, 뒤오른, 앞오른, 앞왼]
  poly(ctx, q, '#5b5b5e'); const d = ([x, y]) => [x, y + 4];
  poly(ctx, [q[3], q[2], d(q[2]), d(q[3])], '#3f3f42');
}
function wall(ctx, q, edge) { // [위왼, 위오른, 아래오른, 아래왼], 옆면 두께
  const g = ctx.createLinearGradient(q[0][0], 0, q[1][0], 0); g.addColorStop(0, '#8d9396'); g.addColorStop(1, '#7b8184');
  if (edge) poly(ctx, edge, '#4d5154'); poly(ctx, q, g);
}
/// 주먹 하나. 덤벨·손잡이를 지운 자리에 그린다
function fist(ctx, [x, y], deg, r = 9) {
  const g = ctx.createRadialGradient(x - 3, y - 4, 1, x, y, r * 1.4); g.addColorStop(0, '#c4c4c4'); g.addColorStop(.6, '#a9a9a9'); g.addColorStop(1, '#848484');
  ctx.save(); ctx.translate(x, y); ctx.rotate(rad(deg)); ctx.translate(-x, -y); ctx.fillStyle = g; ctx.beginPath(); ctx.ellipse(x, y, r * 1.25, r, 0, 0, TAU); ctx.fill(); ctx.restore();
}
const loop = f => f > 24 ? 48 - f : f;

// ── 점핑 잭 · 스텝 잭 ── 사이드 레터럴 레이즈에서 덤벨을 빼고, 팔은 머리 위까지, 다리는 옆으로
const JACK_L = [[6, 160, 238], [12, 100, 212], [18, 62, 160], [24, 52, 122]], JACK_R = [[6, 322, 250], [12, 368, 227], [18, 396, 172], [24, 414, 126]];
async function jack(ctx, get, arm, left, right, dy = 0, dx = 0) {
  const f = Math.round(lerp(6, 24, clamp(arm / .55))), more = rad(66) * ease((arm - .5) / .5) , low = rad(12) * (1 - ease(arm / .2));
  let m = await get('side-lateral-raise', f);
  const hands = [at(JACK_L, f), at(JACK_R, f)];
  m = person(m, { skin: [112, 132], bad: hands.map(([x, y]) => box(x - 44, y - 26, x + 44, y + 26)), dark: [[[190, 200], [285, 200], [287, 282], [186, 282]]], blob: 900 });
  const turn = p => { const [x, y] = p; if (x < 186 && y < 280) return rot(p, [184, 112], (more - low) * ease((186 - x) / 26)); if (x > 282 && y < 280) return rot(p, [284, 112], (low - more) * ease((x - 282) / 26)); return p; };
  const leg = (a, s) => ([x, y]) => rot([x, y], [236, 246], -s * a * ease((y - 206) / 46));
  ctx.save(); ctx.translate(240 + dx, 470); ctx.scale(.8, .8); ctx.translate(-238, -462 + dy / .8);
  hands.forEach((p, i) => { const q = turn(p), e = turn([p[0] + (i ? -20 : 20), p[1] - (f < 15 ? 20 : 3)]); fist(ctx, q, Math.atan2(q[1] - e[1], q[0] - e[0]) * 180 / Math.PI); });
  const legs = y => y > 206, half = y => 237 + 12 * clamp((y - 380) / 30);
  put(ctx, mesh(blobs(cut(m, (x, y) => legs(y) && x <= half(y) && x > 184), 200), (x, y) => leg(left, -1)([x, y])));
  put(ctx, mesh(blobs(cut(m, (x, y) => legs(y) && x > half(y) && x < 290), 200), (x, y) => leg(right, 1)([x, y])));
  put(ctx, mesh(cut(m, (x, y) => !legs(y) || x <= 184 || x >= 290), (x, y) => turn([x, y])));
  ctx.restore();
}

// ── 푸시업 두 가지 ──
const PUSH_SHORTS = [[[0, 232, 170], [8, 226, 180], [16, 220, 208], [24, 214, 222]], [[0, 312, 238], [8, 310, 250], [16, 306, 268], [24, 306, 282]]];
async function kneePush(ctx, get, f) {
  const n = loop(f), src = await get('push-ups', n);
  const [a, b] = PUSH_SHORTS.map(t => at(t, n));
  const m = person(src, { skin: [100, 122], darkMax: 66, bad: [[[26, 298], [395, 244], [466, 277], [84, 340]]], dark: [box(a[0] - 4, a[1] - 4, b[0] + 4, b[1] + 3)], blob: 700 });
  const SH = at([[0, 212, 192], [8, 212, 206], [16, 212, 236], [24, 208, 250]], n), K = at([[0, 338, 212], [8, 338, 216], [16, 338, 232], [24, 338, 240]], n), T = [336, 270];
  const turn = Math.atan2(T[1] - SH[1], T[0] - SH[0]) - Math.atan2(K[1] - SH[1], K[0] - SH[0]);
  const body = p => rot(p, SH, turn * ease((p[0] - SH[0] - 6) / 50));
  const Kn = body(K), dir = Math.atan2(at([[0, 236], [24, 236]], n)[0] - K[1], 405 - K[0]) + turn, bend = rad(-14) - dir;
  mat(ctx, [[30, 298], [395, 248], [460, 276], [84, 334]]);
  shadow(ctx, 330, 284, 60, 7, -.13, .35); shadow(ctx, 185, 306, 40, 7, -.1, .3);
  if (n > 12) shadow(ctx, 190, 292, 60, 9, -.1, .3 * (n - 12) / 12);
  put(ctx, mesh(m, (x, y) => rot(body([x, y]), Kn, bend * ease((x - K[0] + 9) / 18)), 3));
}
async function wallPush(ctx, get, f) {
  const n = loop(f), k = n / 24, q = [[[250, 150], [340, 150], [340, 270], [315, 262], [232, 224]], [[234, 200], [345, 200], [345, 320], [290, 307], [222, 282]]];
  const m = person(await get('incline-push-up', n), { skin: [124, 146], darkMax: 64, bad: [[[50, 240], [130, 238], [272, 306], [270, 480], [56, 480]]], dark: [q[0].map((p, i) => p.map((v, j) => lerp(v, q[1][i][j], k)))], blob: 700 });
  ctx.save(); ctx.translate(236, 262); ctx.scale(.84, .84); ctx.translate(-270, -205);
  wall(ctx, [[74, -88], [146, -64], [146, 452], [74, 412]], [[66, -86], [74, -88], [74, 412], [66, 408]]);
  shadow(ctx, 318, 424, 62, 8, 0, .3);
  ctx.translate(270, 205); ctx.rotate(rad(38)); ctx.translate(-270, -205);
  put(ctx, m); ctx.restore();
}

// ── 월 싯 ── 벤치에 앉은 그림에서 벤치와 덤벨을 빼고 벽에 기대게. 숨 쉬는 만큼만 움직인다
async function wallSit(ctx, get, t) {
  let m = await get('seated-dumbbell-curl', 0);
  m = person(m, { skin: [104, 124], darkMax: 66, bad: [[[136, 278], [212, 284], [240, 294], [262, 290], [284, 262], [330, 240], [480, 230], [480, 480], [180, 480], [140, 320]]], dark: [[[160, 230], [286, 226], [286, 262], [280, 290], [262, 296], [236, 296], [205, 292], [160, 262]]], drop: [[[140, 284], [204, 292], [204, 330], [150, 312]], [[318, 230], [480, 230], [480, 480], [234, 480], [246, 322], [320, 322]], box(248, 298, 288, 330), box(180, 380, 214, 425)], blob: 700 });
  m = unred(m); paintRed(m, 178, 254, 46, 13, -4, .9); paintRed(m, 248, 266, 19, 27, 8, .9);
  wall(ctx, [[112, 0], [440, 40], [440, 432], [112, 350]], null);
  shadow(ctx, 215, 432, 100, 16, .2, .28);
  
  const k = Math.sin(t * TAU) * .5 + .5;
  put(ctx, mesh(m, (x, y) => { const v = ease((262 - y) / 90) , c = Math.exp(-((y - 150) ** 2) / 2600) * (y < 235 ? 1 : 0); return [x + (x - 235) * .022 * k * c, y - 3 * k * v]; }));
}

// ── 힙 쓰러스트 ── 힙 브릿지의 몸통을 벤치 높이로 세운다
async function hipThrust(ctx, get, f) {
  const n = loop(f), src = await get('glute-bridge', n);
  const under = at([[12, 19], [18, 5], [24, 0]], n)[0]; // 엉덩이와 바닥 사이로 보이는 뒤쪽 팔 조각
  const S0 = [[164, 190], [232, 190], [249, 240], [246, 281], [176, 284]], S1 = [[164, 132], [250, 165], [262, 195], [252, 236], [172, 242]], q = S0.map((p, i) => p.map((v, j) => lerp(v, S1[i][j], ease(n / 24))));
  const m = person(src, { skin: [100, 122], darkMax: 59, keep: [[[226, 196], [264, 214], [264, 274], [240, 276]].map((p, i) => p.map((v, j) => lerp(v, [[240, 165], [264, 180], [264, 228], [246, 230]][i][j], ease(n / 24))))], bad: [[[14, 272], [230, 228], [372, 228], [462, 276], [64, 328]]], dark: [q], drop: [box(0, 0, 60, 480), ...(n > 11 ? [[[238, 238], [256, 238], [262, 243], [271, 253], [271, 262], [230, 262]].map(([x, y], i) => [x, i < 4 ? y + under : y])] : [])], blob: 700 });
  const W = at([[0, 244, 240], [12, 246, 215], [24, 250, 195]], n), a = -rad(lerp(40, 27, ease(n / 24)));
  ctx.save(); ctx.translate(240, 240); ctx.scale(1.12, 1.12); ctx.translate(-222, -210);
  shadow(ctx, 110, 304, 60, 8, -.1, .3); shadow(ctx, 330, 336, 90, 9, 0, .2);
  const leg = (x, y, h) => { poly(ctx, [[x, y], [x + 13, y], [x + 13, y + h], [x, y + h]], '#4b4b4e'); poly(ctx, [[x - 34, y + h + 6], [x + 44, y + h - 6], [x + 44, y + h + 4], [x - 34, y + h + 16]], '#55555a'); };
  leg(286, 236, 70); leg(372, 262, 66);
  poly(ctx, [[262, 226], [346, 208], [440, 234], [352, 256]], '#5f5f62'); poly(ctx, [[262, 226], [352, 256], [352, 273], [262, 243]], '#3f3f42'); poly(ctx, [[352, 256], [440, 234], [440, 251], [352, 273]], '#4b4b4e');
  put(ctx, mesh(m, (x, y) => rot([x, y], W, a * ease((x - W[0] + 14) / 28)), 3));
  ctx.restore();
}

// ── 밴드 운동 ──
async function bandFacePull(ctx, get, f) {
  const n = loop(f), m = person(await get('face-pull', n), { skin: [98, 120], bad: [box(0, 0, 215, 480), box(0, 0, 262, 178)], dark: [[[226, 248], [318, 248], [318, 326], [224, 330]]], drop: [[[0, 0], [174, 0], [174, 480], [0, 480]]], blob: 500, thin: 2 });
  const L = at([[0, 184, 146], [12, 196, 140], [24, 208, 130]], n), Rr = at([[0, 226, 150], [12, 258, 140], [24, 300, 128]], n), A = [104, 112], t = ease(n / 24);
  post(ctx, 96, 40, 420); line(ctx, [[89, 112], [103, 114]], BAND, 6);
  line(ctx, [A, Rr], '#0b8477', lerp(5, 3.6, t)); line(ctx, [A, L], BAND, lerp(5, 3.6, t));
  shadow(ctx, 270, 456, 60, 7, 0, .25); put(ctx, m); fist(ctx, L, 60, 6);
}
async function bandPress(ctx, get, f) {
  // 왼쪽 기둥이 몸 바로 뒤에 있어 몸의 윤곽을 따라 자른다
  const n = loop(f), m = person(await get('standing-cable-chest-press', n), { skin: [112, 134], bad: [box(0, 0, 196, 480), box(0, 184, 480, 226)], within: [[[80, 110], [290, 110], [290, 460], [165, 460], [165, 230], [80, 230]]],
    keep: [[[161, 150], [161, 135], [165, 128], [172, 122], [181, 120], [190, 124], [195, 134], [194, 146], [191, 157], [205, 170], [180, 176], [167, 174], [170, 165], [164, 159]], [[172, 172], [214, 182], [220, 240], [224, 252], [175, 252], [170, 232], [166, 205]], [[171, 300], [222, 304], [212, 330], [208, 340], [220, 360], [193, 362], [189, 341], [180, 328], [175, 312]]],
    dark: [[[173, 249], [224, 238], [234, 262], [232, 282], [226, 305], [218, 309], [200, 303], [171, 302], [169, 290], [170, 268]]],
    drop: [[[0, 0], [156, 0], [156, 166], [148, 173], [126, 184], [100, 190], [0, 190]], box(0, 0, 160.5, 164), [[0, 226], [166, 226], [173, 250], [170, 268], [169, 290], [171, 302], [175, 312], [181, 331], [189, 341], [193, 360], [193, 400], [0, 400]], box(234, 226, 480, 380)], blob: 400, thin: 2 });
  const N = at([[0, 222, 213], [4, 217, 213], [8, 200, 211], [12, 180, 211], [16, 159, 211], [20, 141, 211], [24, 135, 211]], n), F = at([[0, 129, 200], [12, 116, 202], [24, 107, 205]], n), t = ease(n / 24), A = [392, 198];
  ctx.save(); ctx.translate(20, 0); post(ctx, 398, 60, 432);
  line(ctx, [A, F], '#0b8477', lerp(5, 3.4, t)); shadow(ctx, 210, 436, 46, 7, 0, .25);
  put(ctx, m); line(ctx, [A, N], BAND, lerp(5, 3.4, t)); fist(ctx, N, 0, 7); fist(ctx, F, 0, 6);
  line(ctx, [[391, 197], [405, 199]], BAND, 6); ctx.restore();
}
async function pullApart(ctx, get, f) {
  const n = loop(f), m = person(await get('cable-rear-delt-fly', n), { skin: [110, 132], bad: [box(0, 0, 480, 214), box(303, 214, 480, 480), box(0, 214, 200, 480)], drop: [box(300, 354, 480, 400), box(270, 360, 281, 377)], dark: [[[232, 254], [306, 254], [306, 322], [230, 324]]], within: [[[110, 130], [385, 130], [385, 240], [311, 240], [311, 460], [215, 460], [215, 240], [110, 240]]], blob: 500, thin: 2 });
  const L = at([[8, 181, 170], [16, 152, 188], [24, 139, 203]], n), Rr = at([[8, 250, 172], [16, 330, 176], [24, 366, 181]], n), t = ease((n - 8) / 16);
  ctx.save(); ctx.translate(-10, 0); shadow(ctx, 268, 436, 60, 7, 0, .25);
  // 가슴 앞을 지나는 밴드: 뒤에서 보면 팔보다 조금 위로 보인다
  const M = [(L[0] + Rr[0]) / 2, (L[1] + Rr[1]) / 2 - lerp(8, 34, t)];
  line(ctx, Array.from({ length: 21 }, (_, i) => { const s = i / 20; return [0, 1].map(j => (1 - s) ** 2 * L[j] + 2 * s * (1 - s) * M[j] + s * s * Rr[j]); }), BAND, lerp(6, 3.8, t)); put(ctx, m); fist(ctx, L, 0, 7); if (n > 14) fist(ctx, Rr, 0, 6); ctx.restore();
}
async function bandPulldown(ctx, get, f) {
  const n = loop(f), L = at([[0, 174, 196], [12, 176, 238], [24, 174, 274]], n), Rr = at([[0, 294, 162], [12, 294, 197], [24, 298, 235]], n), HD = at([[0, 250, 212], [12, 259, 217], [24, 269, 225]], n), t = ease(n / 24), A = [150, 34];
  let top = person(await get('lat-pulldown', n), { skin: [104, 128], within: [[[150, 140], [325, 140], [325, 328], [226, 328], [212, 316], [150, 316]]], blob: 1, thin: 2 });
  // 손 사이의 바와 줄을 지운다
  const ends = [[158, 203, 306, 158], [162, 246, 308, 193], [160, 283, 312, 230]], bar = at(ends.map((v, i) => [i * 12, ...v]), n), by = x => lerp(bar[1], bar[3], (x - bar[0]) / (bar[2] - bar[0]));
  top = blobs(cut(top, (x, y) => Math.hypot(x - HD[0], y - HD[1]) < 17.5 || x < L[0] + 11 || x > Rr[0] - 9 || y > by(x) + 8 || y > HD[1] + 14 + Math.max(0, HD[0] - 8 - x) * .55), 500);
  let low = await get('floor-glute-ham-raise', 0);
  low = person(low, { skin: [104, 126], darkMax: 70, dark: [[[222, 236], [290, 230], [290, 312], [222, 312]]], drop: [[[0, 0], [480, 0], [480, 238], [262, 236], [226, 246], [0, 246]], box(268, 361, 480, 480), box(364, 300, 480, 480), box(306, 300, 324, 480)], blob: 300 });
  low = unred(low, (x, y) => y < 306);
  mat(ctx, [[90, 392], [250, 372], [450, 420], [290, 446]]);
  shadow(ctx, 310, 420, 70, 9, .08, .35);
  post(ctx, 143, 20, 372); line(ctx, [[136, 33], [151, 35]], BAND, 6);
  line(ctx, [A, Rr], '#0b8477', lerp(5, 4, 1 - t)); line(ctx, [A, L], BAND, lerp(5, 4, 1 - t));
  put(ctx, top); ctx.save(); ctx.translate(4, 74);
  // 발목 위에 있던 받침을 지운 자리
  const skinOf = (a, b, top, low) => { const g = ctx.createLinearGradient(0, a, 0, b); g.addColorStop(0, top); g.addColorStop(.5, '#aeaeae'); g.addColorStop(1, low); return g; };
  poly(ctx, [[305, 324], [330, 327], [358, 327], [352, 340], [330, 346], [305, 342]], skinOf(324, 346, '#b9b9b9', '#8a8a8a'));
  poly(ctx, [[305, 341], [322, 344], [336, 345], [336, 358], [322, 356], [305, 356]], skinOf(341, 358, '#bdbdbd', '#6e6e6e'));
  put(ctx, low); ctx.restore(); fist(ctx, L, 60, 7); fist(ctx, Rr, 60, 7);
}

// ── TRX 로우 ── 로우의 윗몸 + 선 다리를 붙여 뒤로 기울인다
async function trxRow(ctx, get, f) {
  const n = f < 0 ? f : loop(f), k = f < 0 ? 0 : n, row = squeezeBack(await get('seated-cable-row', Math.max(0, f)), Math.max(0, f), f);
  const T = f < 0 ? wristAt(f).map((v, i) => v + TIP[i]) : at([[0, 168, 231], [12, 191, 236], [24, 215, 242]], k);
  // 앉은 허벅지를 뺀다: 팔꿈치와 몸통 사이 [장면, 점 10개]
  const gap = at([[0, 238, 250, 244, 248, 254, 262, 263, 285, 264, 300, 200, 300, 200, 274, 212, 274, 222, 275, 233, 268], [12, 255, 256, 257, 256, 259, 266, 262, 285, 264, 300, 200, 300, 200, 262, 214, 264, 230, 279, 248, 279], [24, 268, 288, 269, 288, 268, 290, 266, 294, 264, 300, 200, 300, 200, 255, 236, 258, 243, 274, 258, 288]], k);
  const G = Array.from({ length: 10 }, (_, i) => [gap[i * 2], gap[i * 2 + 1]]);
  const top = blobs(cut(row, (x, y) => x > T[0] && x > 120 && !(x < 202 && y > 256) && !inside(G, x, y) && y < 296 - Math.max(0, x - 296) * .5), 500);
  const legs = person(await get('face-pull', 0), { skin: [98, 120], bad: [box(0, 0, 215, 480)], drop: [[[0, 0], [480, 0], [480, 252], [300, 252], [236, 262], [0, 262]], box(0, 0, 200, 440)], blob: 500 });
  const lean = rad(f < 0 ? 34 : lerp(33, 14, ease(k / 24))), feet = [236, 462];
  ctx.save(); ctx.translate(176, 440); ctx.scale(.84, .84); ctx.translate(-236, -462);
  // 두 발은 바닥에 나란히 두고 몸만 기울인다
  const move = ([x, y]) => { const u = rot([feet[0], y], feet, lean), q = lean * lerp(.12, 1, ease((462 - y) / 170)); return [u[0] + (x - feet[0]) * Math.cos(q), u[1] + (x - feet[0]) * Math.sin(q)]; }, H = move([T[0] + 6, T[1] - 24]), A = [96, 6];
  shadow(ctx, 276, 468, 66, 8, .05, .3); post(ctx, 88, -34, 430);
  line(ctx, [[81, 5], [96, 7]], '#2f2f32', 6);
  line(ctx, [A, [H[0] + 5, H[1] - 3]], '#6d6d70', 3); line(ctx, [A, H], '#3f3f42', 4);
  const layer = (m, dx, dy) => put(ctx, mesh(m, (x, y) => move([x + dx, y + dy]), 4));
  layer(top, 0, -24); layer(legs, 13, 6);
  ctx.restore();
}

const JACK = (n, ms) => Array.from({ length: n }, (_, i) => ({ f: i, ms }));
const HALF = (a, b, step, ms) => run(a, b, step, ms);
const updown = (from, to, ms, top, bottom) => [...hold(from, bottom), ...run(from + 2, to - 2, 2, ms), ...hold(to, top), ...run(to - 2, from + 2, 2, ms)];
const SCENES = {
  jumpingjack: { steps: JACK(20, 45), draw: async (c, g, i) => { const t = i / 20, u = t < .4 ? ease(t / .4) : t < .5 ? 1 : t < .9 ? 1 - ease((t - .5) / .4) : 0, hop = t < .4 ? Math.sin(t / .4 * Math.PI) : t >= .5 && t < .9 ? Math.sin((t - .5) / .4 * Math.PI) : 0; await jack(c, g, u, rad(15 * u), rad(15 * u), 6 * u - 16 * hop); } },
  stepjack: { steps: JACK(40, 55), draw: async (c, g, i) => { const s = i >= 20, t = i % 20 / 20, u = t < .4 ? ease(t / .4) : t < .55 ? 1 : t < .95 ? 1 - ease((t - .55) / .4) : 0; await jack(c, g, u, rad(s ? 3 * u : 21 * u), rad(s ? 21 * u : 3 * u), 5 * u, (s ? -14 : 14) * u); } },
  kpush: { steps: updown(0, 24, 60, 250, 250), draw: kneePush },
  wallpushup: { steps: updown(0, 24, 60, 250, 250), draw: wallPush },
  wallsit: { steps: JACK(16, 160), draw: (c, g, i) => wallSit(c, g, i / 16) },
  hipthrust: { steps: updown(0, 24, 60, 500, 250), draw: hipThrust },
  bandfacepull: { steps: updown(0, 24, 60, 450, 250), draw: bandFacePull },
  bandpress: { steps: updown(0, 24, 60, 350, 250), draw: bandPress },
  bandpullapart: { steps: updown(8, 24, 80, 450, 250), draw: pullApart },
  bandpulldown: { steps: updown(0, 24, 60, 450, 250), draw: bandPulldown },
  trxrow: { steps: [...hold(-8, 300), ...reach(6, 1, 60), ...run(0, 22, 2, 60), ...hold(24, 500), ...run(22, 0, 2, 60), ...run(-1, -6, 1, 60)], draw: trxRow },
};
async function scene(id, { steps, draw }) {
  const dec = {}, got = {};
  const get = async (name, f) => {
    const key = name + f; if (got[key]) return got[key];
    if (!dec[name]) { dec[name] = new ImageDecoder({ data: await (await fetch('/src/' + name + '.webp')).arrayBuffer(), type: 'image/webp' }); await dec[name].tracks.ready; }
    const { image } = await dec[name].decode({ frameIndex: f }), b = new OffscreenCanvas(480, 480).getContext('2d', { willReadFrequently: true });
    b.drawImage(image, 0, 0, 480, 480); image.close(); return got[key] = b.getImageData(0, 0, 480, 480);
  };
  const seen = {}, frames = [];
  for (const { f, ms } of steps) {
    if (!seen[f]) {
      const big = new OffscreenCanvas(480, 480), c = new OffscreenCanvas(SIZE, SIZE), x = c.getContext('2d');
      await draw(big.getContext('2d'), get, f); x.imageSmoothingQuality = 'high'; x.drawImage(big, 0, 0, SIZE, SIZE); seen[f] = await encode(c);
    }
    frames.push({ ms, webp: seen[f] });
  }
  await save(id, frames);
}
