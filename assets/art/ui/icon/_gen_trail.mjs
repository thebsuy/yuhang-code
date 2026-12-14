import fs from 'node:fs';

const dir = 'D:/vibe project/yuhang/assets/art/ui/icon';
const base = fs.readFileSync(`${dir}/_icon_b_base.svg.txt`, 'utf8');
const CX = 256, CY = 256;

// ---- 航迹中心线：从门洞 r≈62 起，穿过缺口外侧，收束到 r≈190 ----
const A0 = -44, A1 = -12;          // 起点/终点方向（度）
const R0 = 62, R1 = 178;
const W0 = 46, PW = 0.55;

const center = (t) => {
  const r = R0 + (R1 - R0) * t;
  // 轻微顺时针弧：角度从中段向 -18° 偏再回正
  const bow = Math.sin(Math.PI * t) * 5;
  const th = ((A0 + (A1 - A0) * t - bow) * Math.PI) / 180;
  return [CX + r * Math.cos(th), CY + r * Math.sin(th)];
};
const tangent = (t) => {
  const a = center(Math.max(0, t - 0.002));
  const b = center(Math.min(1, t + 0.002));
  const dx = b[0] - a[0], dy = b[1] - a[1];
  const l = Math.hypot(dx, dy);
  return [dx / l, dy / l];
};
const f = (v) => (Math.round(v * 10) / 10).toString();

function ribbon(t0, t1, w0, exp, lat, divergeDeg) {
  const n = 64;
  const L = [], R = [];
  for (let i = 0; i <= n; i++) {
    const t = t0 + ((t1 - t0) * i) / n;
    const p = center(t);
    const T = tangent(t);
    const prog = (t - t0) / (t1 - t0);
    const a = Math.atan2(T[1], T[0]) + (divergeDeg * prog * Math.PI) / 180;
    const nx = -Math.sin(a), ny = Math.cos(a);
    const w = w0 * Math.pow(Math.max(0, 1 - prog), exp);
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

const p0 = center(0), p1 = center(1);
// 穿过环面（r≈96）与缺口窗的位置
let crossT = 0;
for (let i = 0; i <= 400; i++) { const t = i / 400; const p = center(t); if (Math.hypot(p[0]-CX, p[1]-CY) >= 96) { crossT = t; break; } }
const pc = center(crossT);
const wCross = W0 * Math.pow(1 - crossT, PW);
console.log(`head r=62 (${p0[0].toFixed(1)},${p0[1].toFixed(1)})  end r=190 (${p1[0].toFixed(1)},${p1[1].toFixed(1)})`);
console.log(`cross gate face r=96 at t=${crossT.toFixed(3)} angle=${((Math.atan2(pc[1]-CY, pc[0]-CX))*180/Math.PI).toFixed(1)}° width=${wCross.toFixed(1)}px`);

const main = ribbon(0, 0.9, W0, PW, 0, 0);
const core = ribbon(0.02, 0.55, W0 * 0.30, 0.75, 0, 0);
const f1 = ribbon(0.84, 0.94, 12.0, 1.0, 10, 15);
const f2 = ribbon(0.88, 0.97, 9.0, 1.0, -10, -14);
const f3 = ribbon(0.92, 1.0, 6.5, 1.0, 2, 6);

const trail = `    <!-- 航迹：起点在门洞 r=62（宽 ${W0}px、不透明度 1），穿过 ${A0}° 缺口甩出，到 r=190 宽 0、不透明度 0；铜 #B8703F → 象牙 #D9B183 → 青绿 #7FE7DC -->
    <g id="trail">
      <linearGradient id="trailGrad" gradientUnits="userSpaceOnUse" x1="${f(p0[0])}" y1="${f(p0[1])}" x2="${f(p1[0])}" y2="${f(p1[1])}">
        <stop offset="0" stop-color="#C0743F" stop-opacity="1"/>
        <stop offset="0.20" stop-color="#DE9E63" stop-opacity="1"/>
        <stop offset="0.46" stop-color="#E0BE8E" stop-opacity="0.95"/>
        <stop offset="0.60" stop-color="#CBE7D9" stop-opacity="0.96"/>
        <stop offset="0.74" stop-color="#A2EFE3" stop-opacity="0.88"/>
        <stop offset="0.88" stop-color="#7FE7DC" stop-opacity="0.58"/>
        <stop offset="0.95" stop-color="#7FE7DC" stop-opacity="0.28"/>
        <stop offset="1" stop-color="#6FDFD2" stop-opacity="0"/>
      </linearGradient>
      <ellipse cx="${f(p0[0]+14)}" cy="${f(p0[1]-10)}" rx="46" ry="34" fill="#E0A46B" opacity="0.16" filter="url(#mistB)"/>
      <path d="${main}" fill="#D89A62" opacity="0.20" filter="url(#softB)"/>
      <path d="${main}" fill="url(#trailGrad)"/>
      <path d="${core}" fill="#FFF0D6" opacity="0.42"/>
      <path d="${f1}" fill="#9FE0D2" opacity="0.62"/>
      <path d="${f2}" fill="#7FE7DC" opacity="0.42"/>
      <path d="${f3}" fill="#7FE7DC" opacity="0.26"/>
    </g>`;

const pEnd = center(0.985);
const Te = tangent(0.985);
const rot = (Math.atan2(Te[1], Te[0]) * 180) / Math.PI;
const ship = `    <!-- 极小船位（船影长 35px，32px 下自然消失） -->
    <g id="ship-mark" transform="translate(${f(pEnd[0])} ${f(pEnd[1])}) rotate(${Math.round(rot * 10) / 10})">
      <circle cx="-18" cy="0" r="6" fill="#7FE7DC" opacity="0.4" filter="url(#glowNode)"/>
      <path d="M 20 0 L 9 -5.5 L -10 -6.5 L -15 -3.5 L -15 3.5 L -10 6.5 L 9 5.5 Z"
            fill="#F4ECDD" stroke="#070B12" stroke-width="1.6" stroke-linejoin="round"/>
      <circle cx="-16.8" cy="0" r="2.1" fill="#7FE7DC"/>
    </g>`;

fs.writeFileSync(`${dir}/icon_b_gate_trail.svg`, base.replace('    <!--TRAIL-->', trail).replace(/\n    <!--SHIP-->\n/, '\n'), 'utf8');
fs.writeFileSync(`${dir}/icon_b_gate_trail_ship.svg`, base.replace('    <!--TRAIL-->', trail).replace('    <!--SHIP-->', ship), 'utf8');
console.log('written 2 svg');
