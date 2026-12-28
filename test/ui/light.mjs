// Reads the pictures of drive.mjs and says how well a text stands out from what is behind it.
import zlib from 'node:zlib';
export const png = b => { // 8 bits, RGB or RGBA, as the browser writes them
  const w = b.readUInt32BE(16), h = b.readUInt32BE(20), n = b[25] === 6 ? 4 : 3, parts = []; for (let p = 8; p < b.length; p += 12 + b.readUInt32BE(p)) if (b.toString('latin1', p + 4, p + 8) === 'IDAT') parts.push(b.subarray(p + 8, p + 8 + b.readUInt32BE(p)));
  const raw = zlib.inflateSync(Buffer.concat(parts)), row = w * n, d = Buffer.alloc(row * h);
  for (let y = 0, i = 0; y < h; y++) { const f = raw[i++], at = y * row; for (let x = 0; x < row; x++) { const l = x >= n ? d[at + x - n] : 0, u = y ? d[at + x - row] : 0, c = x >= n && y ? d[at + x - row - n] : 0; let v = raw[i++];
    if (f === 1) v += l; else if (f === 2) v += u; else if (f === 3) v += (l + u) >> 1; else if (f === 4) { const p = l + u - c, a = Math.abs(p - l), e = Math.abs(p - u), g = Math.abs(p - c); v += a <= e && a <= g ? l : e <= g ? u : c; } d[at + x] = v; } }
  return { w, h, n, d };
};
const LIN = Array.from({ length: 256 }, (_, i) => { const c = i / 255; return c <= .04045 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4; }); const lum = (r, g, b) => .2126 * r + .7152 * g + .0722 * b;
const ratio = (a, b) => (Math.max(a, b) + .05) / (Math.min(a, b) + .05);
// What a text needs: 4.5, or 3 if it is large (24, or 18.5 and heavy) or stands for something that is not available now (the colour OFF, or faded to 60 percent and less, or somebody in the group who is dead, away or out of reach).
export const need = t => t.size >= 24 || (t.bold && t.size >= 18.5) || t.col === 0x808080 || t.alpha <= 60 || (t.p.startsWith('/party/') && t.alpha < 80) ? 3 : 4.5;
// pairs: pictures of the same moment over several grounds, each {on, off}, with and without the texts. A letter is where the two differ over any ground (white on white differs nowhere, but does on black).
// The ground of a letter is the seam of a pixel around it, taken without the texts. It is averaged over pieces about as wide as two letters, and the worst piece counts.
export const contrast = (t, pairs) => {
  const { w, h } = pairs[0].on, x0 = Math.max(0, Math.floor(t.x0)), y0 = Math.max(0, Math.floor(t.y0)), x1 = Math.min(w, Math.ceil(t.x1)), y1 = Math.min(h, Math.ceil(t.y1)), W = x1 - x0, H = y1 - y0; if (W < 2 || H < 4) return null;
  const diff = new Uint8Array(W * H); let top = 0; for (const { on, off } of pairs) for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const p = ((y + y0) * w + x + x0), a = p * on.n, b = p * off.n, v = Math.max(Math.abs(on.d[a] - off.d[b]), Math.abs(on.d[a + 1] - off.d[b + 1]), Math.abs(on.d[a + 2] - off.d[b + 2])); if (v > diff[y * W + x]) diff[y * W + x] = v; if (v > top) top = v; }
  if (top < 12) return null; // covered by a window or cut off: not to be seen at all
  const line = H / Math.max(1, Math.round((H / (t.zoom || 1) - 5) / (t.size * 1.25))), wide = Math.max(10, t.size * 1.2 * (t.zoom || 1)), core = v => v > top * .3; const rgb = [t.col >> 16 & 255, t.col >> 8 & 255, t.col & 255], al = t.alpha / 100;
  return pairs.map(({ off }) => { const cells = new Map(); for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { if (core(diff[y * W + x])) continue; let near = false; for (let j = -1; j < 2 && !near; j++) for (let i = -1; i < 2; i++) { const X = x + i, Y = y + j; if (X >= 0 && Y >= 0 && X < W && Y < H && core(diff[Y * W + X])) { near = true; break; } } if (!near) continue;
      const k = Math.floor(y / line) * 1000 + Math.floor(x / wide), c = cells.get(k) || [0, 0, 0, 0], q = ((y + y0) * w + x + x0) * off.n; for (let i = 0; i < 3; i++) c[i] += LIN[off.d[q + i]]; c[3]++; cells.set(k, c); }
    const usual = [...cells.values()].map(c => c[3]).sort((a, b) => a - b)[cells.size >> 1]; let worst = 99, ground = 0, at = ''; for (const [k, c] of cells) { if (c[3] < Math.max(12, usual * .35)) continue; /* the tip of a letter in a corner of its piece */ const g = [c[0] / c[3], c[1] / c[3], c[2] / c[3]], inv = g.map(v => v <= .0031308 ? v * 12.92 : 1.055 * v ** (1 / 2.4) - .055), f = rgb.map((v, i) => LIN[Math.round(v * al + inv[i] * 255 * (1 - al))]), r = ratio(lum(...f), lum(...g)); if (r < worst) { worst = r; at = Math.round(x0 + (k % 1000 + .5) * wide) + ',' + Math.round(y0 + (Math.floor(k / 1000) + .5) * line); ground = inv.reduce((s, v) => s * 256 + Math.round(v * 255), 0); } }
    return { ratio: worst, ground, at }; });
};
