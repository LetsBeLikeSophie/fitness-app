// 원본 그림의 자세를 고친다. 좌표는 모두 원본 480px 기준
const lerp = (a, b, t) => a + (b - a) * t;
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const ease = t => { t = clamp(t); return t * t * (3 - 2 * t); };
/// 표에서 장면 f의 값을 앞뒤 장면 사이로 이어서 구한다. 표는 [장면, 값...] 줄, 장면 순서대로
function at(table, f) {
  if (f <= table[0][0]) return table[0].slice(1);
  for (let i = 1; i < table.length; i++) {
    const [a, b] = [table[i - 1], table[i]];
    if (f <= b[0]) { const t = (f - a[0]) / (b[0] - a[0]); return a.slice(1).map((v, k) => lerp(v, b[k + 1], t)); }
  }
  return table.at(-1).slice(1);
}
/// 네 점을 섞어 색을 읽는다 (투명도까지)
function sample(src, x, y, out) {
  const { data: p, width: w, height: h } = src, x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0;
  let r = 0, g = 0, b = 0, a = 0;
  for (const [dx, dy, k] of [[0, 0, (1 - fx) * (1 - fy)], [1, 0, fx * (1 - fy)], [0, 1, (1 - fx) * fy], [1, 1, fx * fy]]) {
    const X = x0 + dx, Y = y0 + dy;
    if (X < 0 || Y < 0 || X >= w || Y >= h) continue;
    const i = (Y * w + X) * 4, q = p[i + 3] * k;
    r += p[i] * q; g += p[i + 1] * q; b += p[i + 2] * q; a += q;
  }
  out[0] = a ? r / a : 0; out[1] = a ? g / a : 0; out[2] = a ? b / a : 0; out[3] = a;
}

// ── 런지: 원본 78(가장 낮음)~104(서 있음) 장면의 관절 위치 [장면, x, y]
const HIP = [[78, 251, 298], [82, 251, 298], [85, 252, 293], [88, 252, 262], [91, 251, 240], [94, 253, 211], [98, 252, 201], [104, 251, 202]];
const KNEE_F = [[78, 153, 310], [85, 153, 308], [88, 160, 312], [91, 166, 323], [94, 176, 315], [98, 214, 310], [104, 226, 315]];
const FOOT_F = [[78, 165, 425], [85, 163, 425], [88, 145, 425], [91, 133, 425], [94, 165, 403], [98, 234, 408], [104, 246, 415]];
const KNEE_R = [[78, 239, 405], [82, 239, 405], [85, 230, 398], [88, 224, 365], [91, 219, 338], [94, 241, 325], [98, 262, 325], [104, 264, 320]];
const FOOT_R = [[78, 332, 395], [85, 332, 395], [88, 315, 400], [91, 294, 408], [94, 277, 418], [98, 272, 420], [104, 272, 420]];
const TOE_F = [[78, 125, 438], [85, 123, 438], [88, 112, 438], [91, 105, 437], [94, 115, 422], [98, 191, 428], [104, 203, 427]];
const TOE_R = [[78, 350, 418], [85, 347, 420], [88, 302, 430], [91, 265, 437], [94, 238, 440], [98, 229, 440], [104, 229, 440]];
/// 바지 가랑이 끝 [장면, 허리에서의 x, y]
const CROTCH = [[78, -29, 40], [88, -28, 50], [91, -26, 56], [94, -20, 55], [98, -12, 62], [104, -10, 62]];
const jointF = ([x, y]) => [x - 18, y + 25], jointR = ([x, y]) => [x + 12, y + 30];

/// 제자리 런지: 두 발은 그 자리에, 몸은 위아래로만
const staticLunge = f => ({ hip: [251, at(HIP, f)[1]], front: [165, 425], rear: at([[78, 322, 398], [85, 322, 398], [88, 340, 396], [91, 352, 396]], f) });
/// 리버스 런지: 앞발은 그 자리에, 뒷발이 뒤로 빠지면서 몸이 내려간다
const reverseLunge = f => {
  const y = at(HIP, f)[1], drop = clamp((y - 202) / 96), dx = -62;
  return { hip: [251 + dx + 79 * drop, y - 10 * drop], front: [246 + dx, 415],
    rear: at([[78, 411, 385], [85, 411, 385], [88, 403, 390], [91, 386, 391], [94, 353, 391], [98, 311, 398], [101, 285, 411], [104, 272, 420]], f).map((v, i) => i ? v : v + dx) };
};

/// 허벅지·정강이 길이를 지키는 무릎 위치 (무릎은 앞쪽=왼쪽으로 굽는다)
function knee(h, k, a, H, A) {
  const l1 = Math.hypot(k[0] - h[0], k[1] - h[1]), l2 = Math.hypot(a[0] - k[0], a[1] - k[1]);
  const dx = A[0] - H[0], dy = A[1] - H[1], d = Math.hypot(dx, dy), s = Math.max(1, d / (l1 + l2) * 1.0001);
  const p = l1 * s, q = l2 * s, m = clamp((p * p - q * q + d * d) / (2 * d), -p, p), n = Math.sqrt(Math.max(0, p * p - m * m));
  return [H[0] + dx / d * m - dy / d * n, H[1] + dy / d * m + dx / d * n];
}

/// 원본 장면 f의 그림을 target이 정한 자리로 옮긴다
function lungePose(src, f, t) {
  const w = src.width, h = src.height, out = new ImageData(w, h), hip = at(HIP, f);
  const dh = [t.hip[0] - hip[0], t.hip[1] - hip[1]];
  const legs = [[jointF, KNEE_F, FOOT_F, TOE_F, t.front], [jointR, KNEE_R, FOOT_R, TOE_R, t.rear]].map(([j, K, F, T, A]) => {
    const a = j(hip), k = at(K, f), c = at(F, f), H = [a[0] + dh[0], a[1] + dh[1]], N = knee(a, k, c, H, A);
    const df = [A[0] - c[0], A[1] - c[1]];
    return { p: [a, k, c, at(T, f)], d: [dh, [N[0] - k[0], N[1] - k[1]], df, df] };
  });
  // 뼈에서 가장 가까운 곳의 이동량. 관절 근처는 부드럽게 섞는다
  const near = (leg, x, y) => {
    let W = 0, dx = 0, dy = 0, best = 1e9;
    for (let s = 0; s < 3; s++) {
      const [ax, ay] = leg.p[s], [bx, by] = leg.p[s + 1], ux = bx - ax, uy = by - ay;
      const m = clamp(((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy));
      const r = Math.hypot(x - ax - ux * m, y - ay - uy * m), k = 1 / (r * r * r + 60);
      best = Math.min(best, r); W += k;
      dx += k * lerp(leg.d[s][0], leg.d[s + 1][0], m); dy += k * lerp(leg.d[s][1], leg.d[s + 1][1], m);
    }
    return [dx / W, dy / W, best];
  };
  const top = hip[1] + 14, c = [0, 0, 0, 0];
  // 앞다리(멀리) → 몸통 → 뒷다리(가까이) 순서로 겹친다
  const put = (i, k) => {
    const a = c[3] / 255 * k, b = out.data[i + 3] / 255, o = a + b * (1 - a);
    if (!o) return;
    for (let j = 0; j < 3; j++) out.data[i + j] = (c[j] * a + out.data[i + j] * b * (1 - a)) / o;
    out.data[i + 3] = o * 255;
  };
  // 0보다 작으면 앞다리. 가까운 허벅지가 더 굵게 보이므로 경계를 앞다리 쪽으로 민다
  const side = (x, y) => near(legs[0], x, y)[2] - near(legs[1], x, y)[2] + 9 * clamp((legs[1].p[1][1] - y) / 40) * clamp((97 - f) / 4);
  // 두 다리 사이가 벌어지면 생기는 틈은 바지색으로 메운다
  const [cx, cy] = at(CROTCH, f).map((v, i) => v + hip[i]), m0 = near(legs[0], cx, cy), m1 = near(legs[1], cx, cy);
  const gap = [[hip[0] - 14, hip[1] + 13], [hip[0] + 12, hip[1] + 13]].map(q => [q[0] + dh[0], q[1] + dh[1]]).concat([[cx + Math.max(m0[0], m1[0]) , cy + m1[1] - 3], [cx + Math.min(m0[0], m1[0]), cy + m0[1] - 3]]);
  const inGap = (x, y) => { let s = 0; for (let i = 0; i < 4; i++) { const [ax, ay] = gap[i], [bx, by] = gap[(i + 1) % 4]; s += Math.sign((bx - ax) * (y - ay) - (by - ay) * (x - ax)); } return Math.abs(s) === 4; };
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (inGap(x, y)) { const i = (y * w + x) * 4; out.data[i] = out.data[i + 1] = 47; out.data[i + 2] = 49; out.data[i + 3] = 255; }
  for (const layer of [0, 2, 1]) for (let y = layer < 2 ? Math.floor(top + dh[1] - 2) : 0; y < (layer < 2 ? h : top + dh[1] + 2); y++) for (let x = 0; x < w; x++) {
    let sx = x - dh[0], sy = y - dh[1];
    if (layer < 2) {
      for (let n = 0; n < 14; n++) { const [dx, dy] = near(legs[layer], sx, sy); sx = lerp(sx, x - dx, .8); sy = lerp(sy, y - dy, .8); }
      if (sy < top - 1) continue;
      if (sx < 0 || sy < 0 || sx > w - 1 || sy > h - 1) continue;
      if (!src.data[((Math.round(sy) * w + Math.round(sx)) * 4) + 3]) continue;
      const s = side(sx, sy), cut = f < 97 && sy > cy - 12 ? 5 : -2.5, k = layer ? clamp((s - cut) / 2) : clamp((3 - s) / 2);
      if (!k) continue;
      sample(src, sx, sy, c);
      // 앞다리 조각에 딸려 온 가까운 허벅지의 빨간색은 바지색으로
      if (!layer && f < 97 && c[0] - c[1] > 25 && sx > cx - 4 && sy > hip[1] + 14 && sy < cy + 14) { c[0] = c[1] = 47; c[2] = 49; }
      put((y * w + x) * 4, k);
    } else if (sy < top + 1) { sample(src, sx, sy, c); if (c[3]) put((y * w + x) * 4, 1); }
  }
  return out;
}

// ── 로우: 당길 때 어깨뼈가 등 가운데로 모인다. 등줄기 [장면, 위 x, y, 가운데 x, y, 아래 x, y]
const SPINE = [[0, 274, 205, 288, 227, 308, 287], [8, 283, 205, 293, 228, 304, 287], [16, 298, 212, 300, 237, 304, 291], [24, 304, 216, 307, 241, 304, 295]];
function inside(poly, x, y) {
  let on = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [ax, ay] = poly[i], [bx, by] = poly[j];
    if (ay > y !== by > y && x < (bx - ax) * (y - ay) / (by - ay) + ax) on = !on;
  }
  return on;
}

// ── 로우의 팔 펴기: 원본은 앞에서도 팔꿈치가 굽어 있다. 0번 장면의 팔을 떼어 내고, 편 팔을 새로 그린다
const REACH = 8; // 0번 장면 앞에 더하는 장면 수. 장면 번호 -8(다 편 자세)~-1
const SHOULDER = [232, 216], ELBOW = [221, 263], WRIST = [191, 243], WRIST_OUT = [150, 238], TIP = [-23, -12.5];
const ARM = [[236, 200], [234, 222], [239, 241], [240.5, 248], [238, 259], [231, 269], [223, 275.5], [211, 275.5], [203, 270], [188, 252], [185, 246], [191, 236], [196, 243], [200, 248], [212, 251], [214, 247], [216, 240], [216.5, 226], [218, 213], [226, 204]];
const stretch = f => f < 0 ? Math.sin(Math.PI / 2 * -f / REACH) : 0;
const wristAt = f => WRIST.map((v, i) => lerp(v, WRIST_OUT[i], stretch(f)));
function reachArm(src, f) {
  const w = src.width, h = src.height, out = new ImageData(new Uint8ClampedArray(src.data), w, h), o = out.data, p = src.data, W = wristAt(f), e = stretch(f);
  const [dx, dy] = [W[0] - WRIST[0], W[1] - WRIST[1]], [sx, sy] = SHOULDER;
  const l1 = Math.hypot(ELBOW[0] - sx, ELBOW[1] - sy), l2 = Math.hypot(WRIST[0] - ELBOW[0], WRIST[1] - ELBOW[1]);
  const vx = W[0] - sx, vy = W[1] - sy, d = Math.hypot(vx, vy), k = Math.max(1, d / (l1 + l2)), m = clamp(((l1 * k) ** 2 - (l2 * k) ** 2 + d * d) / (2 * d), 0, l1 * k), n = Math.sqrt(Math.max(0, (l1 * k) ** 2 - m * m));
  const E = [sx + vx / d * m + vy / d * n, sy + vy / d * m - vx / d * n];
  // 몸만 남긴다
  const thigh = x => at([[188, 287], [196, 281], [203, 275.5], [210, 273.5], [220, 274], [232, 274.5], [242, 276.5]], x)[0];
  for (let y = 200; y < 290; y++) for (let x = 120; x < 242; x++) {
    const i = (y * w + x) * 4;
    const front = x < 217.5 && y < 264, under = y > 229 + (x - 217.5) * .62 && x < 240 && inside(ARM, x, y), low = x > 187 && x < 231 && y >= 262 && y < thigh(x);
    if (front || under && y < thigh(x) || low) o[i + 3] = 0;
    else if (x > 200 && x < 236 && y < 283) { // 팔꿈치 그늘이 졌던 허벅지
      const j = (284 * w + x) * 4, q = ease((284 - y) / 5) * ease((x - 200) / 5) * ease((236 - x) / 6);
      if (y >= thigh(x) && y > 270) for (let c = 0; c < 3; c++) o[i + c] = lerp(o[i + c], p[j + c], q);
    }
  }
  const put = (x, y, col, a) => {
    const i = (y * w + x) * 4, b = o[i + 3] / 255, t = a + b * (1 - a); if (!(a > 0)) return;
    for (let c = 0; c < 3; c++) o[i + c] = (col[c] * a + o[i + c] * b * (1 - a)) / t;
    o[i + 3] = t * 255;
  };
  // 둥근 팔 한 토막까지의 거리와 방향. 굵기는 a → b
  const seg = (P, Q, ra, rb, x, y) => {
    const ux = Q[0] - P[0], uy = Q[1] - P[1], t = clamp(((x - P[0]) * ux + (y - P[1]) * uy) / (ux * ux + uy * uy)), r = lerp(ra, rb, t);
    const qx = x - P[0] - ux * t, qy = y - P[1] - uy * t, q = Math.hypot(qx, qy);
    return [q - r, qx / r, qy / r];
  };
  const skin = (nx, ny, base) => { const v = base - 62 * Math.max(0, ny) ** 1.8 + 8 * Math.max(0, -ny) - 16 * Math.max(0, nx) - 14 * Math.max(0, nx * nx + ny * ny - .6); return [v, v, v]; };
  const each = (x0, x1, y0, y1, fn) => { for (let y = Math.floor(y0); y < y1; y++) for (let x = Math.floor(x0); x < x1; x++) fn(x, y); };
  const box = [W[0] - 14, 252, 196, 284];
  // 먼 쪽 팔
  const body = new Uint8ClampedArray(o), F = [208 + dx, 234 + dy];
  each(...box, (x, y) => { const [s, a, b] = seg(F, [236, 214], 8, 9, x, y); put(x, y, skin(a, b, 150), clamp(.5 - s) * (1 - body[(y * w + x) * 4 + 3] / 255)); });
  // 손과 손잡이는 원본에서 옮긴다
  const c = [0, 0, 0, 0];
  const hand = near => each(166 + dx, 219 + dx, 214 + dy, 254 + dy, (x, y) => {
    const X = x - dx, Y = y - dy;
    if (X < 167 || X > (near ? 193 : 217) || Y > 253 || !near && X > 205 && Y < 225 || inside(ARM, X, Y) || near && X > 188 && Y < 227) return;
    sample(src, X, Y, c); put(x, y, c, c[3] / 255);
  });
  hand(false);
  // 가까운 팔: 두 토막을 부드럽게 잇는다
  const re = lerp(10.5, 9, e);
  each(...box, (x, y) => {
    const A = seg(SHOULDER, E, 12, re, x, y), B = seg(E, W, re, 6, x, y), g = 5, u = clamp(.5 + .5 * (B[0] - A[0]) / g), s = lerp(B[0], A[0], u) - g * u * (1 - u);
    if (s > 1) return;
    let nx = lerp(B[1], A[1], u), ny = lerp(B[2], A[2], u);
    // 어깨 쪽은 원래 어깨에 스며들게
    const near = body[(y * w + x) * 4 + 3] / 255 * (1 - ease((Math.hypot(x - sx, y - sy) - 5) / 15));
    put(x, y, skin(nx, ny, 178), clamp(.5 - s) * (1 - near));
  });
  hand(true);
  // 줄
  const [tx, ty] = [W[0] + TIP[0], W[1] + TIP[1]], y0 = 227.4;
  each(120, tx + 1, 218, 240, (x, y) => put(x, y, [70, 70, 70], clamp(1.4 - Math.abs(y - lerp(y0, ty, (x - 120) / Math.max(1, tx - 120))))));
  return out;
}

function squeezeBack(src, f, to = f) {
  if (to < 0) src = reachArm(src, to);
  const n = f > 24 ? 48 - f : f, [x1, y1, x2, y2, x3, y3] = at(SPINE, n), w = src.width, h = src.height;
  const s = to < 0 ? lerp(-.35, -.65, stretch(to)) : lerp(-.35, 1, ease((n - 3) / 19)), out = new ImageData(new Uint8ClampedArray(src.data), w, h), c = [0, 0, 0, 0];
  const spine = y => y < y2 ? lerp(x1, x2, (y - y1) / (y2 - y1)) : lerp(x2, x3, (y - y2) / (y3 - y2));
  const mid = y2 - 6;
  const tall = y => y < mid ? ease((y - (y1 - 14)) / (mid - y1 + 14)) : ease(1 - (y - mid) / 48);
  for (let y = Math.floor(y1 - 14); y < mid + 48; y++) {
    const v = tall(y), cx = spine(y); if (!v) continue;
    const move = d => { // 등줄기까지 거리 d(왼쪽이 음수) → 옮길 거리
      const q = Math.abs(d), A = (d < 0 ? 16.5 : 10.5) * s * v, far = d < 0 ? 90 : 50;
      return -Math.sign(d) * A * ease(q / 27) * (1 - ease((q - 27) / (far - 27)));
    };
    for (let x = Math.floor(cx - 86); x < Math.min(w, cx + 48); x++) {
      let sx = x; for (let k = 0; k < 14; k++) sx = lerp(sx, x - move(sx - cx), .7);
      sample(src, sx, y, c);
      const i = (y * w + x) * 4, d = Math.abs(x - cx), z = Math.max(0, s) * v;
      // 가운데는 눌린 그늘, 양옆은 도드라진 근육
      const light = 1 - .5 * z * Math.exp(-d * d / 7) + .26 * z * Math.exp(-((d - 9) ** 2) / 22) - .2 * z * Math.exp(-((d - 19) ** 2) / 14);
      for (let j = 0; j < 3; j++) out.data[i + j] = c[j] * light;
      out.data[i + 3] = c[3];
    }
  }
  return out;
}

/// 밴드 로우: 시티드 로우에서 머신을 지우고, 기둥에 건 밴드를 매트에 앉아 당기게 한다
function bandRow(src, f, ctx, to = f) {
  const img = squeezeBack(src, f, to), p = img.data, w = img.width, h = img.height, n = f > 24 ? 48 - f : f, t = ease(n / 24);
  const [tx, ty] = to < 0 ? wristAt(to).map((v, i) => v + TIP[i]) : at([[0, 168, 231], [12, 191, 236], [24, 215, 242]], n);
  const low = [[234, 298, 300], [241, 316, 316], [257, 326.5, 328], [270, 330.5, 336], [284, 332, 339], [297, 328, 334], [302, 325.5, 333.5], [315, 319, 329], [321, 298, 311]].map(([x, a, b]) => [x, lerp(a, b, t)]);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const i = (y * w + x) * 4; if (!p[i + 3]) continue;
    const lum = (p[i] + p[i + 1] + p[i + 2]) / 3;
    let keep = 1;
    if (x < 126 || y > 341 || (y < 262 && x < tx)) keep = 0;
    else if (x >= 236 && y > 295) keep = x > 322 ? 0 : clamp(at(low, x)[0] - y + .5);
    else if (x < 236 && y > 262) keep = y > 324 ? 0 : x > 197 && y < 290 ? 1 : clamp((lum - (x > 197 ? 70 : 92)) / 26);
    p[i + 3] *= keep;
  }
  // 지우고 남은 작은 조각을 없앤다
  const seen = new Uint8Array(w * h);
  for (let s = 0; s < w * h; s++) {
    if (seen[s] || p[s * 4 + 3] < 8) continue;
    const g = [s]; seen[s] = 1;
    for (let k = 0; k < g.length; k++) for (const j of [g[k] - 1, g[k] + 1, g[k] - w, g[k] + w]) if (j >= 0 && j < w * h && !seen[j] && p[j * 4 + 3] >= 8) { seen[j] = 1; g.push(j); }
    if (g.length < 250) for (const j of g) p[j * 4 + 3] = 0;
  }
  const poly = (pts, fill) => { ctx.fillStyle = fill; ctx.beginPath(); pts.forEach(([x, y], k) => k ? ctx.lineTo(x, y) : ctx.moveTo(x, y)); ctx.closePath(); ctx.fill(); };
  const post = ctx.createLinearGradient(52, 0, 66, 0); post.addColorStop(0, '#77777a'); post.addColorStop(.35, '#8d8d90'); post.addColorStop(1, '#4b4b4e');
  ctx.fillStyle = '#4b4b4e'; ctx.beginPath(); ctx.ellipse(59, 296, 24, 9, 0, 0, 7); ctx.fill();
  ctx.fillStyle = post; ctx.fillRect(52, 74, 14, 222);
  poly([[42, 312], [138, 272], [408, 348], [312, 388]], '#5b5b5e');
  poly([[42, 312], [312, 388], [312, 392], [42, 316]], '#3f3f42'); poly([[312, 388], [408, 348], [408, 352], [312, 392]], '#48484b');
  ctx.save(); ctx.filter = 'blur(7px)'; ctx.fillStyle = 'rgba(0,0,0,.42)';
  ctx.beginPath(); ctx.ellipse(276, 334, 52, 13, .15, 0, 7); ctx.fill(); ctx.beginPath(); ctx.ellipse(172, 322, 26, 6, .1, 0, 7); ctx.fill(); ctx.restore();
  // 밴드: 당길수록 얇아진다
  ctx.strokeStyle = '#0E9F8E'; ctx.lineCap = 'round'; ctx.lineWidth = lerp(5.2, 3.6, t);
  ctx.beginPath(); ctx.moveTo(66, 224); ctx.lineTo(tx + 6, ty); ctx.stroke();
  ctx.lineWidth = 6; ctx.beginPath(); ctx.moveTo(52, 226); ctx.quadraticCurveTo(59, 230, 66, 226); ctx.stroke();
  const tmp = new OffscreenCanvas(w, h); tmp.getContext('2d').putImageData(img, 0, 0); ctx.drawImage(tmp, 0, 0);
}
