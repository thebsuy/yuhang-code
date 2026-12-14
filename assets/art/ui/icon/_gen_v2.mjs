import fs from 'node:fs';

const dir = 'D:/vibe project/yuhang/assets/art/ui/icon';
const base = fs.readFileSync(`${dir}/_icon_b_v2_base.svg.txt`, 'utf8');
const RC = [242, 244];

// ---------- 中心线：Catmull-Rom ----------
const anchors = [
  [267.6, 248.5], // r 26, θ +10°  门洞内起笔
  [311.8, 239.1], // r 70, θ  -4°  内壁，被环遮住
  [332.4, 218.1], // r 94, θ -16°  环面下，被环遮住
  [344.4, 189.5], // r116, θ -28°  缺口外侧，出环
  [377.9, 210.1], // r140, θ -14°  甩出，最宽
  [399.6, 255.0], // r158, θ  +4°
  [404.0, 320.0], // r176, θ +26°  末端
];
function catmull(p0, p1, p2, p3, t) {
  const t2 = t * t, t3 = t2 * t;
  const g = (a, b, c, d) =>
    0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
  return [g(p0[0], p1[0], p2[0], p3[0]), g(p0[1], p1[1], p2[1], p3[1])];
}
const N = 160, pts = [];
for (let i = 0; i <= N; i++) {
  const u = i / N;
  const seg = Math.min(anchors.length - 2, Math.floor(u * (anchors.length - 1)));
  const local = u * (anchors.length - 1) - seg;
  pts.push(catmull(anchors[Math.max(0, seg - 1)], anchors[seg], anchors[seg + 1], anchors[Math.min(anchors.length - 1, seg + 2)], local));
}
const at = (u) => pts[Math.round(Math.max(0, Math.min(1, u)) * N)];
const tangent = (u) => {
  const a = at(Math.max(0, u - 0.005)), b = at(Math.min(1, u + 0.005));
  const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1;
  return [dx / l, dy / l];
};

// ---------- 主航迹宽度（u0.72 最宽）----------
const WMAX = 48;
const WKEY = [[0, 0.16], [0.12, 0.38], [0.30, 0.58], [0.60, 0.80], [0.72, 1.0], [0.80, 0.74], [0.88, 0.42], [0.94, 0.16], [1, 0]];
const width = (u) => {
  for (let i = 1; i < WKEY.length; i++) {
    if (u <= WKEY[i][0]) {
      const [u0, v0] = WKEY[i - 1], [u1, v1] = WKEY[i];
      const t = (u - u0) / (u1 - u0), s = t * t * (3 - 2 * t);
      return WMAX * (v0 + (v1 - v0) * s);
    }
  }
  return 0;
};
const f = (v) => (Math.round(v * 10) / 10).toString();

function ribbon(t0, t1, lat, divergeDeg, opts = {}) {
  const { samples = 56, wmax = null, wexp = 0.55 } = opts;
  const L = [], R = [];
  for (let i = 0; i <= samples; i++) {
    const u = t0 + ((t1 - t0) * i) / samples;
    const p = at(u), T = tangent(u);
    const prog = (u - t0) / (t1 - t0);
    const ang = Math.atan2(T[1], T[0]) + (divergeDeg * prog * Math.PI) / 180;
    const nx = -Math.sin(ang), ny = Math.cos(ang);
    const w = wmax == null ? width(u) : wmax * Math.pow(1 - prog, wexp);
    const off = lat * prog;
    const cx = p[0] + nx * off, cy = p[1] + ny * off;
    L.push([cx + (nx * w) / 2, cy + (ny * w) / 2]);
    R.push([cx - (nx * w) / 2, cy - (ny * w) / 2]);
  }
  let d = `M ${f(L[0][0])} ${f(L[0][1])}`;
  for (let i = 1; i < L.length; i++) d += ` L ${f(L[i][0])} ${f(L[i][1])}`;
  for (let i = R.length - 1; i >= 0; i--) d += ` L ${f(R[i][0])} ${f(R[i][1])}`;
  return d + ' Z';
}

const main = ribbon(0, 0.955, 0, 0);
const fr1 = ribbon(0.79, 0.88, 6, 7, { wmax: 8.0, wexp: 0.7 });
const fr2 = ribbon(0.83, 0.925, -6, -6, { wmax: 6.5, wexp: 0.7 });
const fr3 = ribbon(0.88, 0.975, 1, 3, { wmax: 5.0, wexp: 0.7 });

const p0 = at(0), p1 = at(1);
console.log(`head r=${Math.hypot(p0[0]-RC[0],p0[1]-RC[1]).toFixed(1)}  end r=${Math.hypot(p1[0]-RC[0],p1[1]-RC[1]).toFixed(1)}  plateDist=${Math.hypot(p1[0]-256,p1[1]-256).toFixed(1)}`);
console.log(`W: u0=${width(0).toFixed(1)} 出环u.60=${width(0.6).toFixed(1)} 峰值u.72=${width(0.72).toFixed(1)} u.88=${width(0.88).toFixed(1)} u.94=${width(0.94).toFixed(1)}`);

const trail = `    <!-- 航迹：门洞内起笔（宽 ${width(0).toFixed(0)}px）→ 被环体遮住 r62–108 → 307°–333° 缺口外出环（宽 ${width(0.6).toFixed(0)}px）→ u0.72 最宽 ${WMAX}px → 收细并散成 3 段短痕，末端宽 0 / 不透明度 0 -->
    <g id="trail">
      <linearGradient id="trailGradV2" gradientUnits="userSpaceOnUse" x1="${f(p0[0])}" y1="${f(p0[1])}" x2="${f(p1[0])}" y2="${f(p1[1])}">
        <stop offset="0" stop-color="#B0663A" stop-opacity="1"/>
        <stop offset="0.18" stop-color="#D08F58" stop-opacity="1"/>
        <stop offset="0.38" stop-color="#DA9C63" stop-opacity="1"/>
        <stop offset="0.60" stop-color="#CBBE9A" stop-opacity="0.97"/>
        <stop offset="0.66" stop-color="#88DAC6" stop-opacity="0.9"/>
        <stop offset="0.76" stop-color="#6FDCCB" stop-opacity="0.72"/>
        <stop offset="0.88" stop-color="#7FE7DC" stop-opacity="0.5"/>
        <stop offset="0.95" stop-color="#7FE7DC" stop-opacity="0.16"/>
        <stop offset="1" stop-color="#6FDFD2" stop-opacity="0"/>
      </linearGradient>
      <path d="${main}" fill="#D89A62" opacity="0.12" filter="url(#softV2)"/>
      <path d="${main}" fill="url(#trailGradV2)"/>
      <path d="${fr1}" fill="#9FE0D2" opacity="0.5"/>
      <path d="${fr2}" fill="#7FE7DC" opacity="0.34"/>
      <path d="${fr3}" fill="#7FE7DC" opacity="0.2"/>
    </g>`;

// ---------- 船影：俯视运输舰（纺锤船体 + 两侧货舱肩/尾喷舱），长 44px ----------
const us = 0.90;
const ps = at(us), Ts = tangent(us);
const rot = (Math.atan2(Ts[1], Ts[0]) * 180) / Math.PI;
const ship = `    <!-- 船影：长 44px（画布宽 8.6%）、高 15.2px（约 2.9:1），机头朝飞行方向；中央纺锤船体 + 两侧货舱肩（兼尾喷舱）+ 两个青绿喷口，无窗线无文字 -->
    <g id="ship-mark" transform="translate(${f(ps[0])} ${f(ps[1])}) rotate(${Math.round(rot * 10) / 10})">
      <ellipse cx="-4" cy="0" rx="25" ry="13" fill="#070B12" opacity="0.5" filter="url(#glowV2)"/>
      <ellipse cx="-6" cy="0" rx="17" ry="9" fill="#7FE7DC" opacity="0.16" filter="url(#glowV2)"/>
      <rect x="-21.0" y="-7.6" width="13.0" height="3.1" rx="1.2" fill="#59637A" stroke="#070B12" stroke-width="1.0"/>
      <rect x="-21.0" y="4.5" width="13.0" height="3.1" rx="1.2" fill="#59637A" stroke="#070B12" stroke-width="1.0"/>
      <rect x="-19.2" y="-6.9" width="5.2" height="1.5" rx="0.5" fill="#9FB0C4" opacity="0.6"/>
      <rect x="-19.2" y="5.4" width="5.2" height="1.5" rx="0.5" fill="#9FB0C4" opacity="0.6"/>
      <path d="M 21.5 0 L 17 -2.8 L 12 -4.0 L 2 -5.0 L -12 -5.0 L -17 -4.0 L -20.5 -2.2 L -20.5 2.2 L -17 4.0 L -12 5.0 L 2 5.0 L 12 4.0 L 17 2.8 Z"
            fill="#F4ECDD" stroke="#070B12" stroke-width="1.2" stroke-linejoin="round"/>
      <rect x="-12.5" y="-3.9" width="9.2" height="7.8" rx="1.0" fill="#E4D8C0" stroke="#070B12" stroke-width="0.9"/>
      <circle cx="-22.2" cy="-6.1" r="2.0" fill="#7FE7DC"/>
      <circle cx="-22.2" cy="6.1" r="2.0" fill="#7FE7DC"/>
    </g>`;

fs.writeFileSync(`${dir}/icon_b_gate_v2.svg`, base.replace('    <!--TRAIL-->', trail).replace(/\n    <!--SHIP-->\n/, '\n'), 'utf8');
fs.writeFileSync(`${dir}/icon_b_gate_v2_ship.svg`, base.replace('    <!--TRAIL-->', trail).replace('    <!--SHIP-->', ship), 'utf8');
console.log('written 2 svg');
