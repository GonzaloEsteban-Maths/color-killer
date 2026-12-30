// Dibuja la cueva del menu de inicio. Uso: node disenos/menu/generar_menu.js
// Cada pixel ocupa 2 puntos de la pantalla de 1280x720, como en el resto de la interfaz.
// cueva.png: 1710x540. Los dibujos se colocan con las medidas de antes (paredes de 320x240, a 1,5): la del titulo, a la
// izquierda; un pasadizo, y la de los niveles, a la derecha. Alrededor sobra roca, para las pantallas mas grandes.
// mano.png: senala la opcion elegida. nivel_1.png...: la pintura de cada nivel. aro.png: la elegida.
import { fileURLToPath } from 'node:url';
import { png, hx, cl, az, ns, fb, by, roca, grano, ROCA, PIGMENTO, Pared, mamut, triceratops, raptor, persona, mano, palmera } from '../pinturas/lapiz.js';
const D = fileURLToPath(new URL('.', import.meta.url));
const E = 1.5, W = 1710, H = 540, X0 = 240, Y0 = 90, NIVELES = 500;      // NIVELES: donde empieza la segunda pared
const d = new Pared(W, H), en = (x, y, e, f, s) => d.con(X0 + x * E, Y0 + y * E, e * E, f, s);
en(92, 128, 1.12, mamut);
for (const [x, y] of [[352, 136], [374, 154], [28, 142], [46, 158], [163, 154]]) en(x, y, 1, persona);
en(262, 122, 1, triceratops); for (const [x, y, e] of [[222, 153, 1], [248, 163, .85], [293, 166, .8]]) en(x, y, e, raptor);
en(430, 140, .8, mamut); en(470, 168, .9, d => persona(d, 'arco')); en(-52, 150, .9, raptor, -1); en(890, 150, .8, triceratops);
// Manos en negativo: pigmento soplado alrededor.
for (const [x, y, e, s] of [[30, 46, 1.1, 1], [292, 44, 1.15, -1], [341, 196, .8, 1], [392, 72, .75, -1], [NIVELES + 24, 42, 1, 1], [NIVELES + 297, 40, 1.05, -1], [-70, 60, .9, 1], [NIVELES + 380, 70, .9, -1]]) {
  en(x, y, e, d => mano(d, 'hueco'), s); const X = X0 + x * E, Y = Y0 + y * E;
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) { const r = Math.hypot(i - X, (j - Y) * .95) / (25 * e * E); if (r < 1.2) d.halo[j * W + i] = Math.max(d.halo[j * W + i], cl(1.35 - r * 1.15, 0, .9)); }
}
png(D + 'cueva.png', W, H, (x, y) => { const u = (x - X0) / E, v = (y - Y0) / E, vi = Math.min(Math.hypot((u - 160) / 230, (v - 118) / 165), Math.hypot((u - NIVELES - 160) / 230, (v - 118) / 165)); return [...d.color(x, y, ROCA[roca(x / E, y / E, Math.min(vi, 2.4) * 1.5)]), 255]; });
const m = new Pared(48, 60); m.con(21, 28.5, 1.5, d => mano(d, 'blanco'));
png(D + 'mano.png', 48, 60, (x, y) => m.blanco[y * 48 + x] && az(x + 3, y) * .6 + ns(x / 3, y / 3) * .4 > .18 ? [240, 226, 190, 255] : [0, 0, 0, 0]);
// Las pinturas de los niveles: una mancha redonda de color con su escena encima. Se disenan a 92x92 y se pintan a 138x138.
const nivel = (n, mancha, escena) => {
  const L = 138, d = new Pared(L, L, true); d.con(0, 0, 1.5, escena);
  png(D + `nivel_${n}.png`, L, L, (x, y) => { const i = y * L + x, g = grano(x, y), r = 63 + (ns(Math.atan2(y - 69, x - 69) * 4 + 20, 3) - .5) * 7 - Math.hypot(x - 69, y - 69); if (r < 0) return [0, 0, 0, 0];
    for (const c of ['blanco', 'negro', 'rojo', 'ocre']) if (d[c][i] && g > .16) return [...PIGMENTO[c], 255];
    return r < 7 && g < .6 - r * .055 ? [0, 0, 0, 0] : [...hx(mancha[by(x, y) < fb(x / 30 + n * 9, y / 30) * 1.3 - .15 ? 1 : 0]), g > .12 ? 235 : 130]; });
};
nivel(1, ['5f6b34', '74803f'], d => { d.el('ocre', 64, 22, 7, 7); d.con(18, 60, 1, d => palmera(d, 30)); d.con(76, 64, 1, d => palmera(d, 24)); d.con(42, 54, .62, mamut); d.ca('blanco', [[8, 80], [24, 77], [40, 81], [58, 77], [84, 80]], 1.3, 1.3); });
nivel(2, ['7f97a8', '9db3c1'], d => { d.po('negro', [[4, 62], [26, 20], [44, 62]]); d.po('negro', [[34, 62], [60, 12], [88, 62]]); d.po('blanco', [[26, 20], [18, 35], [24, 32], [28, 37], [34, 35]]); d.po('blanco', [[60, 12], [49, 32], [56, 29], [61, 35], [66, 29], [71, 34]]); d.con(42, 63, .55, mamut); for (let i = 0; i < 34; i++) d.el('blanco', 6 + az(i, 1) * 80, 8 + az(i, 2) * 76, 1, 1); });
nivel(3, ['3a2322', '4f2c26'], d => { d.po('negro', [[8, 66], [34, 30], [56, 30], [84, 66]]); d.ca('rojo', [[45, 32], [42, 42], [47, 52], [42, 66]], 3.4, 2.2); d.ca('ocre', [[45, 31], [50, 42], [56, 50], [58, 62]], 2.2, 1.4); d.el('ocre', 45, 29, 10, 2.6); for (let i = 0; i < 26; i++) { const a = -Math.PI * (.12 + az(i, 5) * .76), r = 5 + az(i, 6) * 20; d.el(i % 3 ? 'rojo' : 'ocre', 45 + Math.cos(a) * r, 27 + Math.sin(a) * r, 1.5, 1.5); } d.con(48, 70, .55, triceratops); });
nivel(4, ['5b6350', '757a6c'], d => { d.ca('blanco', [[12, 14], [17, 30], [12, 46], [16, 62], [13, 78]], 3, 3); d.po('negro', [[24, 16], [40, 16], [40, 25], [24, 25]]); d.po('negro', [[52, 16], [66, 16], [82, 32], [82, 40], [72, 40], [72, 35], [62, 25], [52, 25]]); d.po('negro', [[72, 52], [82, 52], [82, 60], [66, 76], [56, 76], [56, 67], [62, 67], [72, 57]]); d.po('negro', [[24, 67], [44, 67], [44, 76], [24, 76]]); d.el('ocre', 42, 46, 8, 8); d.el('rojo', 42, 46, 4.5, 4.5); d.con(76, 46, .42, raptor); });
png(D + 'aro.png', 150, 150, (x, y) => { const a = Math.atan2(y - 75, x - 75), k = Math.round(a / (Math.PI / 15)) * (Math.PI / 15); return Math.hypot(x + .5 - 75 - Math.cos(k) * 69.5, y + .5 - 75 - Math.sin(k) * 69.5) < 4.3 && az(x, y) > .12 ? [...hx('ffc766'), 255] : [0, 0, 0, 0]; });
