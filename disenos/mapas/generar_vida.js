// Lo que da vida al mapa RTS. Uso: node disenos/mapas/generar_vida.js
// humo.png: 6 bocanadas de 32x32, de la mas nueva a la mas gastada; la fila de abajo es el humo negro de la hoguera apagada.
// pterosaurio.png: 6 posturas de 176x112, volando hacia la izquierda; la fila de abajo es su sombra.
// poblado.png: lo que cada campamento deja en el suelo, en casillas de 256x176 y en el orden de las tarjetas. La sexta casilla
// son cuatro trozos de senda pisada (64x44). La fila de arriba es la selva y la de abajo, el valle nevado.
// Los colores salen de disenos/modelos/paleta.json, para que sean los mismos que los del suelo.
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
import { png, hx, az, ns, by, cl } from '../pinturas/lapiz.js';
const D = fileURLToPath(new URL('.', import.meta.url)), PALETA = JSON.parse(fs.readFileSync(D + '../modelos/paleta.json', 'utf8'));
const CARBON = hx('1b1517');
class Hoja {
  constructor(w, h) { this.w = w; this.h = h; this.c = Array(w * h).fill(null); this.x = 0; this.y = 0; }
  punto(x, y, c) { x = Math.round(x + this.x); y = Math.round(y + this.y); if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.c[y * this.w + x] = c; }
  leer(x, y) { x = Math.round(x + this.x); y = Math.round(y + this.y); return x < 0 || y < 0 || x >= this.w || y >= this.h ? null : this.c[y * this.w + x]; }
  /** Rellena donde f(x, y) dice que color va; null deja lo que habia. */
  zona(x0, y0, x1, y1, f) { for (let y = Math.floor(y0); y <= y1; y++) for (let x = Math.floor(x0); x <= x1; x++) { const c = f(x, y); if (c) this.punto(x, y, c); } }
  poli(p, c) { const xs = p.map(v => v[0]), ys = p.map(v => v[1]); this.zona(Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys), (a, b) => { let d = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) if (p[i][1] > b !== p[j][1] > b && a < (p[j][0] - p[i][0]) * (b - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) d = !d; return d ? (typeof c === 'function' ? c(a, b) : c) : null; }); }
  linea(x1, y1, x2, y2, g, c) { const m = g + 1, vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy || 1; this.zona(Math.min(x1, x2) - m, Math.min(y1, y2) - m, Math.max(x1, x2) + m, Math.max(y1, y2) + m, (x, y) => { const t = cl(((x - x1) * vx + (y - y1) * vy) / l, 0, 1); return Math.hypot(x - x1 - vx * t, y - y1 - vy * t) <= g ? c : null; }); }
  bola(x, y, a, b, tonos) { this.zona(x - a, y - b, x + a, y + b, (i, j) => { const u = (i - x) / a, v = (j - y) / b; return u * u + v * v > 1 ? null : tonos[cl(Math.floor((1 - (u + v * 1.4) * .5) * tonos.length * .62), 0, tonos.length - 1)]; }); }
  /** Un objeto con su borde de carbon y una sombra corta hacia la derecha. */
  objeto(f) { const o = new Hoja(this.w, this.h); o.x = this.x; o.y = this.y; f(o); const n = o.c, W = this.w, sale = this.c.slice();
    for (let y = 0; y < this.h; y++) for (let x = 0; x < W; x++) if (n[y * W + x]) for (const [a, b] of [[2, 1], [3, 2], [4, 2]]) { const i = (y + b) * W + x + a; if (y + b < this.h && x + a < W && sale[i]) sale[i] = sale[i].map(v => Math.round(v * .72)); }
    for (let y = 0; y < this.h; y++) for (let x = 0; x < W; x++) { const i = y * W + x; if (n[i]) sale[i] = n[i]; else if ((x && n[i - 1]) || (x < W - 1 && n[i + 1]) || (y && n[i - W]) || (y < this.h - 1 && n[i + W])) sale[i] = CARBON; }
    this.c = sale; }
}
const guardar = (nombre, h) => png(D + nombre, h.w, h.h, (x, y) => { const c = h.c[y * h.w + x]; return c ? (c.length === 4 ? c : [...c, 255]) : [0, 0, 0, 0]; });

// ---- Humo ----
{ const h = new Hoja(32 * 6, 64), T = [['d8d0c4', 'b3aba1', '8d867f'], ['756c6e', '4b4347', '2b2529']].map(t => t.map(hx));
  for (let f = 0; f < 2; f++) for (let k = 0; k < 6; k++) { const r = [5, 7, 9, 11, 13, 14][k], queda = [1.6, 1.5, 1.3, 1, .7, .42][k];
    for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) { const u = x - 15.5, v = y - 15.5, a = Math.atan2(v, u), d = Math.hypot(u, v * 1.1) / (r * (.82 + ns(a * 2.1 + 9 + k * 5, f * 7) * .4)); if (d > 1 || by(x, y) > queda * (1.25 - d * .5)) continue;
      h.c[(f * 32 + y) * h.w + k * 32 + x] = [...T[f][u * .5 + v < -r * .35 ? 0 : u * .4 + v < r * .3 ? 1 : 2], f ? 235 : 215]; } }
  guardar('humo.png', h); }

// ---- Pterosaurio, visto desde arriba y un poco de lado ----
{ const W = 176, H = 112, h = new Hoja(W * 6, H * 2), OCRE = ['5a2c1c', '8a4726', 'b8681f', 'd69340'].map(hx), PIEL = ['3c211c', '5d3222', '7d4729'].map(hx), HUESO = hx('e6d4a8');
  const giro = [1, .82, .5, .28, .52, .84];      // lo abiertas que se ven las alas en cada postura
  for (let k = 0; k < 6; k++) { const g = giro[k], sube = [0, 5, 9, 6, -3, -5][k], v = new Hoja(W, H); v.x = 78; v.y = 56;
    for (const s of [-1, 1]) { const Y = q => s * q * g + (s < 0 ? -sube : sube * .4), punta = [34, Y(52)], codo = [-12, Y(23)], muneca = [-10, Y(33)];
      v.poli([[-10, Y(3)], codo, muneca, punta, [18, Y(29)], [15, Y(15)], [20, Y(3)]], (x, y) => (Math.abs(((x + 60) * .45 + Math.abs(y) * .9) % 9) < 1.1 ? PIEL[0] : PIEL[by(x, y) < .5 + s * .3 ? 1 : 2]));
      v.linea(-6, Y(2), ...codo, 2.4, OCRE[s < 0 ? 3 : 1]); v.linea(...codo, ...muneca, 2, OCRE[s < 0 ? 3 : 2]); v.linea(...muneca, ...punta, 1.3, OCRE[s < 0 ? 2 : 1]); }
    v.linea(16, 4, 34, 9, 1, OCRE[0]); v.linea(16, -3, 34, -5, 1, OCRE[1]); v.bola(4, 0, 17, 5.6, OCRE); v.linea(-10, 0, -25, -1, 2.6, OCRE[2]);
    v.bola(-31, -1, 7, 3.6, OCRE); v.poli([[-35, -3], [-66, 0], [-35, 2]], HUESO); v.linea(-35, 1, -60, 1, .5, OCRE[0]); v.poli([[-30, -3], [-8, -11], [-24, 1]], hx('a3341f')); v.punto(-34, -2, CARBON);
    const f = new Hoja(W, H); f.objeto(o => { o.c = v.c; }); f.c.forEach((c, i) => { if (!c) return; const x = i % W, y = i / W | 0; h.c[y * h.w + k * W + x] = c; h.c[(H + y) * h.w + k * W + x] = [14, 11, 24, 255]; }); }
  guardar('pterosaurio.png', h); }

// ---- El suelo de cada campamento ----
const CW = 256, CH = 176, MADERA = ['3b2418', '5e3b24', '835835', 'a87a4a'].map(hx), HUESO = ['8d8064', 'bcab84', 'e3d3a8'].map(hx), PIEDRA = ['3f3a38', '5f5751', '837970', 'a89c8d'].map(hx), PAJA = ['6d5426', '96772f', 'c19f47', 'dcc06b'].map(hx), OCRE = hx('b8681f'), ROJO = hx('8c2a1c'), BLANCO = hx('e6d9b8'), AZUL = hx('2f6aa8');
const poblado = new Hoja(CW * 6, CH * 2);
['suelo', 'suelo_nieve'].forEach((cual, fila) => {
  const S = PALETA[cual].sendero.map(hx), C = PALETA[cual].ceniza.map(hx), T = PALETA[cual].tierra.map(hx);
  /** Tierra muy pisada, que se deshace en el borde. */
  const pisado = (h, cx, cy, a, b, k, tonos = fila ? [C[1], S[0], S[0]] : [T[1], T[2], S[0]]) => h.zona(cx - a * 1.1, cy - b * 1.1, cx + a * 1.1, cy + b * 1.1, (x, y) => { const r = Math.hypot((x - cx) / a, (y - cy) / b) + (ns(x / 13 + k * 9, y / 9) - .5) * .5 + (ns(x / 4, y / 4 + k * 5) - .5) * .22; return r > 1 || by(x, y) > (1 - r) * 5 ? null : tonos[cl(Math.floor(ns(x / 17 + k, y / 11 + 30) * 3.4 - .2 + (by(x, y) - .5) * .5), 0, 2)]; });
  const casilla = (n, f) => { const h = new Hoja(CW, CH); h.x = 128; h.y = 80; f(h); h.c.forEach((c, i) => { if (c) poblado.c[(fila * CH + (i / CW | 0)) * poblado.w + n * CW + i % CW] = c; }); };
  const piedra = (h, x, y, r) => h.objeto(o => o.bola(x, y, r, r * .78, PIEDRA));
  const sembrar = (h, n, k, f) => { for (let i = 0; i < n; i++) { const a = az(i, k) * 6.283, r = .62 + az(i, k + 1) * .3; f(Math.cos(a) * 112 * r, Math.sin(a) * 66 * r + 12, i); } };
  casilla(0, h => {      // guerreros: el corro de entrenar y las lascas de tallar mazas
    pisado(h, 0, 14, 116, 74, 1); sembrar(h, 26, 3, (x, y, i) => { h.punto(x, y, PIEDRA[2 + i % 2]); h.punto(x + 1, y, PIEDRA[1]); if (i % 3 === 0) h.punto(x, y - 1, PIEDRA[3]); });
    h.objeto(o => { o.linea(-104, 28, -88, 40, 1.4, MADERA[2]); o.bola(-105, 27, 5, 4.4, PIEDRA); }); h.objeto(o => { o.linea(66, 72, 86, 66, 1.4, MADERA[1]); o.bola(88, 65, 5, 4.4, PIEDRA); });
    h.objeto(o => { o.linea(-52, 82, -52, 60, 3, MADERA[1]); o.linea(-53, 80, -53, 60, 1, MADERA[3]); o.linea(-56, 66, -48, 64, .6, CARBON); o.linea(-56, 72, -48, 71, .6, CARBON); }); });
  casilla(1, h => {      // lanceros: lanzas clavadas, virutas y un haz de varas
    pisado(h, 0, 14, 116, 74, 2); sembrar(h, 30, 13, (x, y, i) => { for (let k = 0; k < 2 + i % 3; k++) h.punto(x + k, y + (i % 2 ? k >> 1 : 0), MADERA[2 + i % 2]); });
    for (const [x, y] of [[-108, 34], [-98, 40], [-88, 45]]) h.objeto(o => { o.linea(x, y, x + 5, y - 32, .9, MADERA[2]); o.poli([[x + 3, y - 31], [x + 7, y - 42], [x + 9, y - 30]], HUESO[2]); });
    h.objeto(o => { for (let k = 0; k < 4; k++) o.linea(38 + k * 2, 70 + k * 3, 90 + k * 2, 62 + k * 3, 1.1, MADERA[3 - k % 3]); o.linea(62, 65, 68, 78, 1.2, HUESO[1]); }); });
  casilla(2, h => {      // arqueros: la diana de paja, con sus flechas, y plumas
    pisado(h, 0, 14, 116, 74, 3); h.objeto(o => { o.linea(-100, 52, -96, 30, 1.6, MADERA[1]); o.linea(-78, 52, -82, 30, 1.6, MADERA[1]); o.bola(-89, 28, 15, 16, PAJA); o.zona(-104, 12, -74, 44, (x, y) => { const r = Math.hypot(x + 89, y - 28); return r > 8.5 && r < 10.5 ? ROJO : r < 3.4 ? ROJO : null; }); });
    for (const [x, y] of [[-86, 25], [-93, 33]]) { h.linea(x, y, x + 13, y - 5, .6, MADERA[3]); h.linea(x + 12, y - 6, x + 15, y - 5, 1, BLANCO); }
    sembrar(h, 9, 23, (x, y, i) => { h.linea(x, y, x + 4, y - 2, .6, i % 3 ? BLANCO : AZUL); }); h.objeto(o => { o.linea(24, 82, 50, 77, .8, MADERA[2]); o.linea(28, 86, 54, 82, .8, MADERA[3]); o.linea(49, 77, 53, 76, 1, BLANCO); }); });
  casilla(3, h => {      // hechiceros: una espiral de ocre y un corro de piedras
    pisado(h, 0, 14, 116, 74, 4, [C[1], C[2], fila ? S[0] : T[1]]); for (let a = 0; a < 15; a += .09) { const r = 3 + a * 1.75; h.zona(-4 + Math.cos(a) * r - 1, 74 + Math.sin(a) * r * .5 - .5, -4 + Math.cos(a) * r + 1, 74 + Math.sin(a) * r * .5 + .5, (x, y) => az(Math.round(x), Math.round(y)) > .22 ? (a > 11 ? BLANCO : OCRE) : null); }
    for (let k = 0; k < 13; k++) { const a = 2.75 + k * .38; if (Math.abs(Math.sin(a) * 70 + 12) < 82) piedra(h, Math.cos(a) * 108, Math.sin(a) * 62 + 16, 4 + az(k, 4) * 2.5); } });
  casilla(4, h => {      // mamuts: pisadas enormes, paja y bostas
    pisado(h, 0, 14, 116, 78, 5, fila ? [C[0], C[2], S[0]] : [T[0], T[1], T[2]]); for (const [x, y] of [[-104, 12], [-92, 34], [-108, 48], [-86, 64], [96, 6], [106, 30], [90, 50], [68, 74], [30, 78], [-46, 80]]) { h.zona(x - 8, y - 6, x + 8, y + 6, (i, j) => { const r = Math.hypot((i - x) / 8, (j - y) / 5.4); return r > 1 ? null : r > .74 ? (j > y ? S[2] : (fila ? C : T)[0]) : (fila ? C : T)[0]; }); }
    sembrar(h, 42, 33, (x, y, i) => { for (let k = 0; k < 3 + i % 3; k++) h.punto(x + k, y - (i % 2 ? k >> 1 : -(k >> 1)), PAJA[1 + i % 3]); });
    h.objeto(o => { o.bola(-70, 78, 6, 4, MADERA); o.bola(-62, 80, 5, 3.6, MADERA); }); });
  casilla(5, h => { for (let k = 0; k < 4; k++) { h.x = 32 + k * 64; h.y = 22; pisado(h, 0, 0, 30, 19, 11 + k * 3, fila ? [S[0], S[1], S[0]] : [S[0], S[1], T[2]]); for (let q = 0; q < 3; q++) { const x = -14 + q * 13 + az(k, q) * 4, y = (q % 2 ? 4 : -4) + az(k, q + 5) * 3; h.zona(x - 2, y - 1, x + 2, y + 1, () => (fila ? C : T)[0]); h.punto(x + 3, y, (fila ? C : T)[1]); } } });
});
guardar('poblado.png', poblado);

// ---- La luz de los fuegos en el suelo ----
// Un solo color y siempre igual de transparente: lo que se apaga hacia fuera es la trama, a escalones. Tres tamanos en cada fila.
{ const FILAS = [[400, 264, 178, 112], [144, 100, 62, 40]], h = new Hoja(1200, 364), LUZ = [...hx('ffa640'), 78], CENTRO = [...hx('ffc268'), 100];
  FILAS.forEach(([w, a, rx, ry], fila) => { for (let k = 0; k < 3; k++) { const crece = [.88, .95, 1.02][k];
    for (let y = 0; y < a; y++) for (let x = 0; x < w; x++) { const u = (x + .5 - w / 2) / rx / crece, v = (y + .5 - a / 2) / ry / crece, g = Math.atan2(v, u), d = Math.hypot(u, v) * (1.06 - ns(Math.cos(g) * 2.2 + 7 + k * .35, Math.sin(g) * 2.2 + 7) * .24);
      const queda = d < .4 ? 1 : d < .6 ? .75 : d < .8 ? .5 : d < 1 ? .25 : 0;
      if (by(x, y) < queda) h.c[(fila * 264 + y) * h.w + k * w + x] = d < .22 ? CENTRO : LUZ; } } });
  guardar('luz.png', h); }

// ---- Lo que cae del cielo: arriba, hojas de la selva (cuatro posturas de dos colores) y abajo, copos ----
{ const h = new Hoja(64, 16), VERDE = ['3e4a24', '66742f', '8d9440'].map(hx), SECA = ['6b3f1f', '9c6428', 'c8913f'].map(hx), NIEVE = ['8ba2b3', 'f6fbfb'].map(hx);
  const HOJAS = [['........', '....ab..', '..abbc..', '.abccb..', '.bcba...', '.aa.....'], ['........', '........', '.aabbb..', 'abcccba.', '.abbaa..'], ['........', '.aa.....', '.bcba...', '.abccb..', '..abbc..', '....ab..'], ['........', '...b....', '..bc....', '..bc....', '..ab....', '...a....']];
  HOJAS.forEach((f, k) => f.forEach((r, y) => [...r].forEach((l, x) => { const n = 'abc'.indexOf(l); if (n >= 0) { h.c[y * 64 + k * 8 + x] = VERDE[n]; h.c[y * 64 + (k + 4) * 8 + x] = SECA[n]; } })));
  [['.bb.', 'bbbb', 'bbba', '.aa.'], ['..b..', '.bbb.', 'bbbbb', '.aba.', '..a..'], ['.b.', 'bbb', '.a.'], ['bb', 'ba']].forEach((f, k) => f.forEach((r, y) => [...r].forEach((l, x) => { const n = 'ab'.indexOf(l); if (n >= 0) h.c[(8 + 2 + y) * 64 + k * 8 + 2 + x] = NIEVE[n]; })));
  guardar('caen.png', h); }

// ---- El trazo de los anuncios: ocre arriba y rojo oxido abajo. Un brochazo seco, de izquierda a derecha ----
{ const W = 280, A = 44, h = new Hoja(W, A * 2);
  [[OCRE, hx('d08a3a'), hx('7a3f1c'), 13], [ROJO, hx('a8452c'), hx('57191a'), 19]].forEach(([medio, claro, oscuro, medida], fila) => {
    for (let y = 0; y < A; y++) { const v = (y + .5 - A / 2) / medida; if (Math.abs(v) > 1) continue;
      // Cada cerda empieza y acaba por su cuenta, y las de los bordes se quedan sin pintura.
      const cerda = az(y >> 1, fila + 3), entra = 3 + az(y, fila) * 9 + v * v * 14 + (cerda > .8 ? 10 : 0), sale = W - 4 - az(y, fila + 9) * 16 - v * v * 20 - (cerda < .35 ? 22 : 0);
      for (let x = 0; x < W; x++) { if (x < entra || x > sale) continue;
        const seco = Math.max(0, (x - W * .72) / (W * .28)) * .55 + v * v * .3, hebra = ns(x / 34 + 3, y * 1.7 + fila * 40), borde = Math.min(x - entra, sale - x);
        if (hebra < seco * .8 - .04 || (borde < 5 && by(x, y) > .5 + borde * .1)) continue;
        h.c[(fila * A + y) * W + x] = hebra > .7 ? claro : hebra < .3 || Math.abs(v) > .86 ? oscuro : medio; } } });
  guardar('anuncio.png', h); }
