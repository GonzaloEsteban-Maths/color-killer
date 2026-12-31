// El lapiz de las pinturas rupestres: lo usan el menu, las bendiciones, el mural del final y los paneles de la interfaz.
// Una Pared tiene una capa por pigmento. Las figuras se dibujan centradas en (0, 0) y se colocan con `con`.
import z from 'node:zlib';
import fs from 'node:fs';
const T = [...Array(256)].map((_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1; return n >>> 0; });
const crc = b => { let c = ~0; for (const x of b) c = T[(c ^ x) & 255] ^ (c >>> 8); return ~c >>> 0; };
const trozo = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), l = Buffer.alloc(4), c = Buffer.alloc(4); l.writeUInt32BE(d.length); c.writeUInt32BE(crc(b)); return Buffer.concat([l, b, c]); };
/** f(x, y) da [r, g, b, a]. veces: cuanto se agranda cada pixel al guardarlo. */
export function png(ruta, w, h, f, veces = 1) {
  const W = w * veces, fila = Buffer.alloc(W * 4 + 1), filas = [];
  for (let y = 0; y < h; y++) { for (let x = 0; x < w; x++) { const c = f(x, y); for (let k = 0; k < veces; k++) fila.set(c, 1 + (x * veces + k) * 4); } for (let k = 0; k < veces; k++) filas.push(Buffer.from(fila)); }
  const i = Buffer.alloc(13); i.writeUInt32BE(W, 0); i.writeUInt32BE(h * veces, 4); i[8] = 8; i[9] = 6;
  fs.writeFileSync(ruta, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', i), trozo('IDAT', z.deflateSync(Buffer.concat(filas), { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
export const hx = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
export const cl = (v, a, b) => Math.max(a, Math.min(b, v));
export const az = (a, b) => { const h = Math.sin(a * 12.9898 + b * 78.233) * 43758.5453; return h - Math.floor(h); };
export const ns = (x, y) => { const i = Math.floor(x), j = Math.floor(y), s = t => t * t * (3 - 2 * t), u = s(x - i), v = s(y - j); return (az(i, j) * (1 - u) + az(i + 1, j) * u) * (1 - v) + (az(i, j + 1) * (1 - u) + az(i + 1, j + 1) * u) * v; };
export const fb = (x, y) => ns(x, y) * .5 + ns(x * 2 + 9, y * 2) * .28 + ns(x * 4, y * 4 + 5) * .15 + ns(x * 8, y * 8) * .07;
const B = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
export const by = (x, y) => (B[(y & 3) * 4 + (x & 3)] + .5) / 16;
/** Los seis tonos de la roca y los pigmentos. El azul es solo de la tribu. */
export const ROCA = ['33261f', '483529', '5f4735', '785b42', '917153', 'a88765'].map(hx);
export const PIGMENTO = { rojo: hx('8c2a1c'), negro: hx('221716'), ocre: hx('b8681f'), blanco: hx('efe2c2'), azul: hx('2f6aa8') };
const ORDEN = ['ocre', 'rojo', 'negro', 'azul', 'blanco'];
export const grano = (x, y) => az(x, y) * .55 + ns(x / 5, y / 5) * .45;
/** La pared de la cueva en un punto: tono de 0 a 5. sombra: cuanto se oscurece. */
export const roca = (x, y, sombra = 0) => { const f = fb(x / 46, y / 34), r = fb(x / 46 + .05, y / 34 + .05); let l = 2.5 + f * 3.2 + (f - r) * 13 - sombra; if (Math.abs(fb(x / 60 + 20, y / 60) - .5) < .006) l -= 1.5; return cl(Math.floor(l + by(x, y) * .8 - .4), 0, 5); };

export class Pared {
  constructor(w, h, tapar = false) { this.W = w; this.H = h; this.tapar = tapar; this.t = { x: 0, y: 0, e: 1, s: 1 }; for (const c of [...ORDEN, 'halo', 'hueco']) this[c] = new Float32Array(w * h); }
  /** Lo de dentro se dibuja movido, a otra escala y, con s = -1, mirando al otro lado. */
  con(x, y, e, f, s = 1) { const t = this.t, [X, Y] = this.p(x, y); this.t = { x: X, y: Y, e: t.e * e, s: t.s * s }; f(this); this.t = t; }
  p(x, y) { const { x: X, y: Y, e, s } = this.t; return [X + x * e * s, Y + y * e]; }
  pinta(c, x0, y0, x1, y1, f) {
    for (let y = Math.max(0, Math.floor(y0)); y < Math.min(this.H, y1 + 1); y++) for (let x = Math.max(0, Math.floor(x0)); x < Math.min(this.W, x1 + 1); x++)
      if (f(x + .5, y + .5)) { const i = y * this.W + x; if (this.tapar) for (const k of ORDEN) this[k][i] = 0; this[c][i] = 1; }
  }
  el(c, x, y, a, b, r = 0) { const [X, Y] = this.p(x, y), { e, s } = this.t, C = Math.cos(r * s), S = Math.sin(r * s), A = Math.max(a * e, .7), D = Math.max(b * e, .7), m = Math.max(A, D); this.pinta(c, X - m, Y - m, X + m, Y + m, (i, j) => { const u = (i - X) * C + (j - Y) * S, v = (j - Y) * C - (i - X) * S; return (u / A) ** 2 + (v / D) ** 2 <= 1; }); }
  tu(c, x1, y1, r1, x2, y2, r2) { const [a, b] = this.p(x1, y1), [d, g] = this.p(x2, y2), e = this.t.e, R = Math.max(r1 * e, .62), Q = Math.max(r2 * e, .62), m = Math.max(R, Q), vx = d - a, vy = g - b, l = vx * vx + vy * vy || 1;
    this.pinta(c, Math.min(a, d) - m, Math.min(b, g) - m, Math.max(a, d) + m, Math.max(b, g) + m, (i, j) => { const q = cl(((i - a) * vx + (j - b) * vy) / l, 0, 1); return Math.hypot(i - a - vx * q, j - b - vy * q) <= R + (Q - R) * q; }); }
  ca(c, p, r1, r2) { const k = p.length - 1; for (let i = 0; i < k; i++) this.tu(c, ...p[i], r1 + (r2 - r1) * i / k, ...p[i + 1], r1 + (r2 - r1) * (i + 1) / k); }
  po(c, q) { const p = q.map(v => this.p(...v)), xs = p.map(v => v[0]), ys = p.map(v => v[1]); this.pinta(c, Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys), (a, b) => { let d = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if (p[i][1] > b !== p[j][1] > b && a < (p[j][0] - p[i][0]) * (b - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) d = !d; return d; }); }
  /** El color de la pintura sobre un fondo, gastada por el tiempo. Sin fondo, null donde no hay pintura. */
  color(x, y, fondo = null) {
    const i = y * this.W + x, gr = grano(x, y); let c = fondo;
    const mez = (q, a) => { c = c ? c.map((v, k) => Math.round(v * (1 - a) + q[k] * a)) : [...q]; };
    if (!this.hueco[i] && this.halo[i] > gr * .7 + .08) mez(PIGMENTO.rojo, .85);
    for (const n of ORDEN) if (this[n][i] && gr > .17) mez(PIGMENTO[n], gr > .3 ? .86 : .6);
    return c;
  }
}

// ---- Figuras. d es la Pared; cada una va centrada en (0, 0) ----
export const mamut = (d, c = 'rojo') => { d.el(c, 0, 0, 27, 17); d.el(c, -8, 2, 20, 18); d.el(c, 12, -9, 15, 13); d.el(c, 29, -12, 12, 14);      // mira a la derecha
  for (const [x, l] of [[-22, 31], [-11, 32], [10, 32], [20, 30]]) d.tu(c, x, 8, 5.5, x + 1, l, 4);
  d.ca(c, [[37, -6], [41, 6], [41, 18], [46, 25], [51, 22]], 5, 1.8); d.ca(c, [[-27, -4], [-32, 6], [-31, 14]], 2, 1); d.ca('blanco', [[33, 1], [38, 11], [48, 14], [56, 7]], 2, .8); d.el('negro', 33, -14, 1.3, 1.3);
  for (let i = 0; i < 9; i++) d.tu('negro', -20 + i * 5, 8, .5, -22 + i * 5, 17, .5); };
export const triceratops = (d, cuerno = 'blanco', c = 'ocre') => { d.el(c, 0, 0, 26, 14); d.ca(c, [[18, -2], [34, 3], [48, 10]], 8, 1); for (const [x, l] of [[-16, 24], [-8, 25], [12, 25], [19, 24]]) d.tu(c, x, 6, 5, x - 1, l, 3.6);      // mira a la izquierda
  d.el('rojo', -24, -9, 8, 16, .35); d.el(c, -34, -1, 13, 7.5, -.35); d.po(c, [[-44, 0], [-50, 9], [-38, 6]]); d.tu(cuerno, -33, -7, 2, -51, -19, .6); d.tu(cuerno, -30, -8, 2, -45, -25, .6); d.tu(cuerno, -43, -1, 1.6, -49, -7, .5); d.el('negro', -34, -3, 1.2, 1.2); };
export const raptor = (d, c = 'negro') => { d.el(c, 0, 0, 10, 5, .15); d.ca(c, [[8, 0], [18, -2], [29, -6]], 3.4, .6); d.ca(c, [[-8, -2], [-13, -9], [-16, -12]], 3, 2.4); d.el(c, -20, -12, 6, 2.8, -.1);      // mira a la izquierda
  d.ca(c, [[2, 2], [-3, 8], [3, 13], [-2, 17]], 2.8, .9); d.ca(c, [[4, 2], [9, 8], [6, 13], [13, 17]], 2.6, .9); d.ca(c, [[-8, 2], [-12, 6], [-15, 4]], 1.1, .6); };
/** Una persona corriendo hacia la derecha. arma: lanza, maza, arco, baston o nada. */
export const persona = (d, arma = 'lanza', c = 'negro') => { d.el(c, 0, -13, 2.6, 2.8); d.tu(c, 0, -10, 2.2, -1, 0, 1.7); d.ca(c, [[-1, 0], [5, 5], [3, 12]], 1.5, 1); d.ca(c, [[-1, 0], [-5, 6], [-10, 10]], 1.5, 1);
  d.ca(c, [[0, -8], [-6, -10], [-4, -14]], 1.1, .9); d.ca(c, [[0, -8], [7, -7]], 1.1, .9); d.tu('azul', -1.6, -5, 1, 1.4, -4.6, 1);
  if (arma === 'lanza') { d.tu(c, -14, -13, .7, 16, -17, .7); d.po(c, [[15, -20], [22, -18], [15, -14.5]]); }
  if (arma === 'maza') { d.tu(c, 7, -7, .9, 12, -17, 1); d.el(c, 13, -19, 3.4, 3); }
  if (arma === 'arco') { d.ca(c, [[7, -15], [11, -11], [11.5, -7], [11, -3], [7, 1]], .8, .8); d.tu(c, 7, -15, .5, 7, 1, .5); d.tu(c, 0, -7, .6, 17, -7, .6); }
  if (arma === 'baston') { d.tu(c, 8, -20, .8, 7, 9, .8); d.el('ocre', 8, -22, 2.6, 2.6); } };
export const mano = (d, c) => { d.el(c, 0, 4, 7, 8); d.tu(c, 0, 9, 5, 0, 18, 4.4); d.tu(c, -5, 0, 2.1, -8, -11, 1.6); d.tu(c, -1.7, -2, 2.2, -2.4, -16, 1.7); d.tu(c, 2, -2, 2.2, 3, -15, 1.7); d.tu(c, 5.5, 0, 2, 8, -10, 1.5); d.tu(c, 5, 7, 2.3, 14, 0, 1.7); };
export const palmera = (d, h = 28) => { d.ca('negro', [[0, 0], [1, -h * .5], [3, -h]], 1.6, 1); for (const [a, b] of [[-9, 3], [-7, -4], [0, -6], [7, -3], [9, 4]]) d.ca('negro', [[3, -h], [3 + a * .6, -h + b - 2], [3 + a, -h + b + 2]], 1.5, .6); };
export const fogata = (d, viva = true) => { d.tu('negro', -13, 9, 2.2, 13, 4, 1.8); d.tu('negro', 13, 9, 2.2, -13, 4, 1.8);
  if (viva) { d.po('rojo', [[-10, 4], [-12, -7], [-7, -3], [-5, -17], [0, -9], [5, -21], [7, -6], [12, -10], [10, 4]]); d.po('ocre', [[-6, 4], [-6, -4], [-2, -1], [1, -11], [5, -1], [7, 4]]); }
  else { d.ca('negro', [[0, 1], [-4, -6], [2, -12], [-2, -19], [4, -26]], 1.2, .6); d.ca('negro', [[6, 1], [9, -5], [5, -10], [9, -16]], .9, .5); } };
export const lobo = d => { d.el('negro', 0, 0, 12, 5); d.el('negro', 11, -5, 5, 4); d.tu('negro', 13, -5, 2.6, 20, -3, 1.4); d.po('negro', [[8, -8], [10, -14], [13, -8]]); d.ca('negro', [[-11, -1], [-17, -5], [-23, -4]], 2, .8); for (const [x, g] of [[-9, -12], [-5, -4], [6, 9], [10, 15]]) d.ca('negro', [[x, 2], [(x + g) / 2, 8], [g, 14]], 1.8, .9); };
