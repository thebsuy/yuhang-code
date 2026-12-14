// 把一张方形 PNG 母版打包成 Windows .ico（多尺寸，内含 PNG 数据块）
// 用法：node make_icon_ico.mjs <母版.png> <输出.ico> [inkscape.com 路径]
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { execFileSync } from 'node:child_process';

const [, , src, out, smallSrcArg, inkscapeArg] = process.argv;
if (!src || !out) {
  console.error('用法: node make_icon_ico.mjs <母版.svg|png> <输出.ico> [小尺寸专用母版] [inkscape.com]');
  process.exit(1);
}

const smallSrc = smallSrcArg && /\.(svg|png)$/i.test(smallSrcArg) ? smallSrcArg : '';
const inkscape = inkscapeArg || 'D:\\vibe project\\Inkscape\\bin\\inkscape.com';
const SIZES = [16, 24, 32, 48, 64, 128, 256];
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'ico-'));

const pngs = SIZES.map((size) => {
  const target = path.join(tmp, `icon-${size}.png`);
  // 16/24/32 用专门简化过的母版，避免细节糊成一团
  const source = smallSrc && size <= 48 ? smallSrc : src;
  execFileSync(inkscape, [
    source,
    '--export-type=png',
    `--export-filename=${target}`,
    `--export-width=${size}`,
    `--export-height=${size}`,
  ], { stdio: 'ignore' });
  return { size, data: fs.readFileSync(target) };
});

// ICONDIR + ICONDIRENTRY*n + 每张 PNG 原始字节
const header = Buffer.alloc(6);
header.writeUInt16LE(0, 0);            // reserved
header.writeUInt16LE(1, 2);            // type = 1 (icon)
header.writeUInt16LE(pngs.length, 4);  // count

const entries = [];
let offset = 6 + 16 * pngs.length;
for (const { size, data } of pngs) {
  const e = Buffer.alloc(16);
  e.writeUInt8(size === 256 ? 0 : size, 0); // width (0 表示 256)
  e.writeUInt8(size === 256 ? 0 : size, 1); // height
  e.writeUInt8(0, 2);                       // 调色板数
  e.writeUInt8(0, 3);                       // reserved
  e.writeUInt16LE(1, 4);                    // color planes
  e.writeUInt16LE(32, 6);                   // bpp
  e.writeUInt32LE(data.length, 8);          // 数据长度
  e.writeUInt32LE(offset, 12);              // 数据偏移
  entries.push(e);
  offset += data.length;
}

const ico = Buffer.concat([header, ...entries, ...pngs.map((p) => p.data)]);
fs.mkdirSync(path.dirname(path.resolve(out)), { recursive: true });
fs.writeFileSync(out, ico);
console.log(`已写出 ${out}（${SIZES.join('/')}，共 ${(ico.length / 1024).toFixed(1)} KB）`);
fs.rmSync(tmp, { recursive: true, force: true });
