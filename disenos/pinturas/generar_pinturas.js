// Las pinturas rupestres del juego. Uso: node disenos/pinturas/generar_pinturas.js
// pared.png: 960x540, la roca lisa que hay detras del final.
// bendiciones.png: 19 pinturas de 104x104, en 4 filas (tribu, poderes, heroes y tropas; en la ultima solo hay 4), en el orden de juego/bendiciones.gd.
// plaquetas.png: 3 losas de caliza de 168x216, una distinta por bendicion. Abajo, las mismas, repasadas con ocre: la que se senala.
// mural.png: figuras de 48x36 para contar cada oleada al final: ver las constantes de juego/mural.gd.
// Cada pixel ocupa 2 puntos de la pantalla de 1280x720. El azul es solo de la tribu.
import { fileURLToPath } from 'node:url';
import { png, hx, az, ns, fb, by, roca, grano, ROCA, PIGMENTO, Pared, mamut, triceratops, raptor, persona, mano, fogata } from './lapiz.js';
const D = fileURLToPath(new URL('.', import.meta.url));
png(D + 'pared.png', 960, 540, (x, y) => [...ROCA[roca((x + 1400) / 1.5, (y + 60) / 1.5, Math.hypot((x - 480) / 520, (y - 270) / 330) * 1.3)], 255]);

// ---- Bendiciones: una mancha de pigmento y la escena encima ----
const L = 104, MANCHA = [['8a6a34', '9c7a40'], ['6b2a1e', '7d3524'], ['8f8468', 'a39776'], ['86725a', '9a856a']];
const gota = (d, x, y, r = 2.4) => { d.el('rojo', x, y, r, r * 1.2); d.tu('rojo', x, y - r * 2.4, .4, x, y, r * .7); };
const espiral = (d, c, x, y, r, vueltas = 2.6) => { const p = []; for (let a = 0; a < vueltas * 6.283; a += .35) p.push([x + Math.cos(a) * r * a / (vueltas * 6.283), y + Math.sin(a) * r * a / (vueltas * 6.283)]); d.ca(c, p, 1.1, 1.1); };
const rayos = (d, c, x, y, r1, r2, n, g = 1) => { for (let k = 0; k < n; k++) { const a = k * 6.283 / n + .2; d.tu(c, x + Math.cos(a) * r1, y + Math.sin(a) * r1, g, x + Math.cos(a) * r2, y + Math.sin(a) * r2, g * .7); } };
const lobo = d => { d.el('negro', 0, 0, 12, 5); d.el('negro', 11, -5, 5, 4); d.tu('negro', 13, -5, 2.6, 20, -3, 1.4); d.po('negro', [[8, -8], [10, -14], [13, -8]]); d.ca('negro', [[-11, -1], [-17, -5], [-23, -4]], 2, .8); for (const [x, g] of [[-9, -12], [-5, -4], [6, 9], [10, 15]]) d.ca('negro', [[x, 2], [(x + g) / 2, 8], [g, 14]], 1.8, .9); };
const ESCENAS = [
  d => { d.con(50, 48, .92, mamut); for (const [x, y] of [[30, 84], [42, 90], [54, 85], [66, 91], [78, 84]]) gota(d, x, y); },
  d => { d.con(48, 64, 2.2, p => persona(p, 'maza', 'rojo')); rayos(d, 'negro', 48, 35, 11, 19, 11, 1); d.ca('ocre', [[20, 92], [40, 88], [64, 93], [86, 88]], 1.4, 1.4); },
  d => { espiral(d, 'rojo', 66, 36, 21); d.con(34, 60, 2, p => persona(p, 'baston')); d.con(72, 82, 1, p => persona(p, 'nada')); d.con(86, 80, .85, p => persona(p, 'nada')); },
  d => { d.con(68, 40, 1.15, p => raptor(p), -1); d.con(26, 72, 1.3, persona); d.con(52, 82, 1.2, p => persona(p, 'arco')); d.tu('negro', 58, 58, .8, 74, 45, .8); d.po('blanco', [[72, 43], [80, 40], [76, 48]]); },
  d => { d.con(52, 52, 1.9, p => mano(p, 'azul')); for (let k = 0; k < 26; k++) { const a = k * 6.283 / 26; d.el('blanco', 52 + Math.cos(a) * 40, 52 + Math.sin(a) * 40, 1.5, 1.5); } },
  d => { for (const [x, y, r] of [[30, 58, 8], [58, 40, 10], [80, 64, 7]]) { for (let k = -1; k < 2; k++) d.tu('ocre', x, y, r * .55, x + 16 + k * 5, y - 30 + k * 6, .6); d.el('negro', x, y, r, r * .92); d.el('ocre', x - 1, y + 1, r * .55, r * .5); } d.con(28, 86, .7, raptor); d.con(66, 88, .7, raptor); },
  d => { d.po('blanco', [[56, 8], [36, 48], [50, 46], [40, 78], [70, 38], [56, 40], [68, 10]]); d.con(56, 84, 1, raptor); d.con(24, 84, .7, raptor); d.ca('negro', [[14, 16], [30, 10], [46, 14], [64, 8], [90, 14]], 3.4, 3.4); },
  d => { for (let k = 0; k < 30; k++) { const x = 14 + az(k, 3) * 78, y = 14 + az(k, 8) * 44; d.tu('blanco', x, y, 1, x - 2, y + 7, .7); } d.con(34, 78, 1.2, persona); d.con(56, 80, 1.2, p => persona(p, 'maza')); d.con(78, 78, 1.2, p => persona(p, 'arco')); d.ca('negro', [[16, 14], [34, 8], [54, 12], [74, 7], [90, 13]], 3.6, 3.6); },
  d => { for (const [x, y, r] of [[52, 38, 25], [22, 24, 9], [84, 26, 9]]) for (let k = 0; k < 3; k++) { const a = k * 1.047 + .52, X = Math.cos(a) * r, Y = Math.sin(a) * r; d.tu('blanco', x - X, y - Y, 1.2, x + X, y + Y, 1.2); for (const s of [-1, 1]) for (const g of [-.5, .5]) d.tu('blanco', x + X * s * .62, y + Y * s * .62, .9, x + X * s * .62 + Math.cos(a + g + (s < 0 ? Math.PI : 0)) * r * .3, y + Y * s * .62 + Math.sin(a + g + (s < 0 ? Math.PI : 0)) * r * .3, .8); } d.con(50, 84, 1.1, raptor); },
  d => { for (const [x, y, e] of [[66, 28, .56], [36, 50, .66], [60, 76, .74]]) d.con(x, y, e, p => mamut(p, 'negro')); for (let k = 0; k < 14; k++) d.el('blanco', 6 + az(k, 1) * 20, 36 + az(k, 2) * 58, 1.3, 1.3); },
  d => { d.con(44, 66, 1.7, lobo); d.con(42, 45, 1.5, p => persona(p, 'maza')); d.con(82, 84, .7, lobo); d.con(82, 32, .7, lobo); },
  d => { d.con(44, 64, 2.5, p => persona(p, 'maza')); d.ca('ocre', [[14, 96], [26, 90], [36, 97], [52, 90], [66, 97], [80, 90], [92, 96]], 1.4, 1.4); for (const [x, y] of [[86, 74], [92, 62], [80, 84]]) d.el('ocre', x, y, 2, 2); },
  d => { d.con(34, 60, 2.2, p => persona(p, 'nada')); d.con(66, 46, 1.35, fogata); d.con(80, 82, .8, fogata); d.ca('negro', [[34, 32], [28, 40], [27, 50]], 2.2, 1); },
  d => { d.con(38, 56, 2.3, p => persona(p, 'baston')); d.con(74, 74, 1.1, p => persona(p, 'nada')); d.con(88, 78, .8, p => persona(p, 'nada')); rayos(d, 'blanco', 56.4, 5.4, 6, 11, 8, .9); d.ca('blanco', [[62, 54], [70, 48], [80, 48], [92, 56]], 1, 1); },
  d => { d.con(54, 62, 1.08, triceratops); d.con(58, 40, 1.4, persona, -1); },
  // Tropas: hechicero con su orbe, jinete de mamut, guardian con escudo de costillas y jinete de raptor
  d => { d.con(36, 60, 2.2, p => persona(p, 'baston')); d.el('blanco', 76, 40, 9, 9); d.el('azul', 76, 40, 6, 6); rayos(d, 'blanco', 76, 40, 12, 19, 10, 1); d.ca('ocre', [[52, 48], [60, 52], [67, 46]], 1.2, .8); d.con(82, 86, .8, raptor); },
  d => { d.con(48, 64, .98, mamut); d.con(44, 32, 1.35, persona); },
  d => { d.con(42, 58, 2.3, p => persona(p, 'maza')); d.el('negro', 68, 62, 17, 26); d.el('azul', 68, 62, 14, 23); d.tu('blanco', 68, 42, 1.7, 68, 82, 1.7); for (const y of [50, 60, 70]) d.ca('blanco', [[57, y - 4], [68, y], [79, y - 4]], 1.7, 1.7); },
  d => { d.con(54, 66, 1.75, p => raptor(p, 'azul')); d.con(54, 42, 1.4, persona, -1); d.ca('ocre', [[20, 95], [40, 92], [62, 96], [86, 92]], 1.4, 1.4); },
];
png(D + 'bendiciones.png', L * 5, L * 4, (() => {
  const celdas = ESCENAS.map((f, n) => { const d = new Pared(L, L, true); f(d); return d; });
  return (X, Y) => { const n = (Y / L | 0) * 5 + (X / L | 0), x = X % L, y = Y % L, d = celdas[n], g = grano(X, Y); if (!d) return [0, 0, 0, 0];
    const borde = 48 + (ns(Math.atan2(y - 52, x - 52) * 3 + n * 7 + 20, 3) - .5) * 9 + (ns(x / 4, y / 4 + n) - .5) * 5 - Math.hypot(x - 52, y - 52); if (borde < 0) return [0, 0, 0, 0];
    const c = d.color(x, y); if (c && borde > 2) return [...c, 255];
    if (borde < 9 && g < .72 - borde * .06) return [0, 0, 0, 0];
    return [...hx(MANCHA[Y / L | 0][by(x, y) < fb(x / 22 + n * 9, y / 22) * 1.3 - .15 ? 1 : 0]), g > .14 ? 225 : 110]; };
})());

// ---- Plaquetas: losas de caliza gris, como las grabadas del Paleolitico. Contorno de lasca, canto grueso e incisiones finas ----
const [PA, PB, CANTO] = [168, 216, 11], CALIZA = ['4a443e', '6f675d', '8f8679', 'aaa090', 'bfb6a4', 'd8d0bf'].map(hx), OCRE = hx('d07a22');
// Las esquinas de cada una, en el sentido del reloj. Tienen que ser convexas y dejar sitio al texto por abajo.
const LOSAS = [
  [[30, 6], [118, 2], [152, 14], [165, 52], [162, 178], [146, 201], [52, 203], [10, 194], [3, 120], [7, 38]],
  [[16, 14], [60, 3], [140, 5], [162, 30], [165, 130], [160, 192], [108, 203], [24, 200], [5, 178], [3, 70]],
  [[12, 26], [40, 5], [104, 3], [156, 18], [164, 84], [165, 176], [150, 198], [80, 203], [18, 201], [4, 150]]];
png(D + 'plaquetas.png', PA * 3, PB * 2, (() => {
  /** Lo que falta hasta el canto, hacia dentro. */
  const hondo = (n, x, y) => { const q = LOSAS[n]; let m = 99; for (let k = 0; k < q.length; k++) { const [a, b] = q[k], [c, d] = q[(k + 1) % q.length]; m = Math.min(m, ((c - a) * (y - b) - (d - b) * (x - a)) / Math.hypot(c - a, d - b)); }
    return m - (ns(x / 9 + n * 30, y / 9) - .3) * 3.4 - (ns(x / 3, y / 3 + n * 30) - .5) * 1.8; };
  // Lascas saltadas del borde: cada una es un hueco redondo con el filo claro.
  const lascas = LOSAS.map((q, n) => q.flatMap(([a, b], k) => { const [c, d] = q[(k + 1) % q.length], l = Math.hypot(c - a, d - b), v = []; for (let s = 6; s < l; s += 15 + az(k, s) * 16) if (az(k + n * 9, s) > .34) v.push([a + (c - a) * s / l, b + (d - b) * s / l, 5 + az(s, k + n) * 7]); return v; }));
  /** Rayas grabadas en el borde, en haces casi paralelos. No molestan a la pintura ni al texto. */
  const raya = (n, x, y, h) => { if (h < 7 || h > 14 || y > 170) return false; const haz = Math.floor((x + y * 1.3) / 40), si = az(haz, n + 3); if (si < .5) return false;
    return Math.abs(((x + y * (si > .75 ? .45 : -.6) + 400) % 5) - 2.5) < .5; };
  return (X, Y) => { const n = X / PA | 0, x = X % PA, y = Y % PB, senal = Y >= PB, h = hondo(n, x, y);
    if (h < 0) { let k = 1; while (k <= CANTO && hondo(n, x, y - k) < 0) k++;
      if (k <= CANTO) { const fin = hondo(n, x, y + 1 - CANTO) < 0; let l = 1.9 - k / CANTO * 1.5 + (ns(x / 6 + n * 40, y / 3) - .5) * 1.8; if (ns(x / 3, 70 + n) > .74) l -= 1;      // el grosor, en capas
        return [...(k === CANTO || fin ? hx('17100f') : CALIZA[Math.max(0, Math.min(2, Math.floor(l + by(x, y) * .7)))]), 255]; }
      return hondo(n, x - 5, y - CANTO - 4) >= 0 ? [8, 5, 5, 140] : [0, 0, 0, 0]; }
    if (h < 1) return [...(senal ? hx('5e2a10') : hx('17100f')), 255];
    const f = fb((x + n * 200) / 34, y / 26), r = fb((x + n * 200) / 34 + .07, y / 26 + .07); let l = 2.5 + f * 1.7 + (f - r) * 9;
    const luz = hondo(n, x + 2, y + 2) - h;      // de que lado esta el borde
    if (h < 3) l += luz > 0 ? 1.5 : -1.6;
    for (const [a, b, q] of lascas[n]) { const d = q - Math.hypot(x - a, (y - b) * 1.15); if (d > 0) l = d < 1.6 ? l + .9 : l - 1.1 + (x - a + y - b) / q * .7; }
    if (Math.abs(fb((x + n * 90) / 70 + 5, y / 64) - .5) < .0035) l -= 1.3;      // una grieta natural
    if (az(x + n * 7, y) > .985) l -= 1; if (raya(n, x, y, h)) l = 1.4;
    let c = CALIZA[Math.max(0, Math.min(5, Math.floor(l + by(x, y) * .6)))];
    if (senal && h > 3 && h < 8 && grano(x + 3, y + n * 9) > .24) c = OCRE;      // la que se senala: el borde, repasado con ocre
    return [...c, 255]; }; })());

// ---- Figuras del mural: 8 por fila ----
const F = [d => raptor(d), d => d.con(2, 1, .6, triceratops), d => d.con(2, 1, .62, p => triceratops(p, 'rojo')), d => { d.con(0, 2, 1.25, raptor); for (let k = 0; k < 5; k++) d.tu('rojo', -22 + k * 3.4, -14, 1, -20 + k * 4.4, -22 + k * 1.1, .6); d.ca('ocre', [[-2, 3], [3, 1], [8, 3]], 1, 1); },
  d => persona(d), d => persona(d, 'maza'), d => persona(d, 'arco'), d => persona(d, 'baston'),
  d => d.con(-4, -1, .62, mamut), d => d.con(0, 6, .95, fogata), d => d.con(0, 8, .95, p => fogata(p, false)), d => d.con(0, -2, 1, p => mano(p, 'azul')),
  d => { d.el('rojo', -13, 5, 2.6, 2.6); d.tu('rojo', -10, 5, 2, 1, 6, 1.6); d.ca('rojo', [[1, 6], [7, 4], [13, 7]], 1.3, 1); d.ca('rojo', [[-7, 6], [-3, 1], [3, 2]], 1, .8); },
  d => { for (const a of [-.6, 0, .6]) d.tu('ocre', 0, 4, 2.4, Math.sin(a) * 15, 4 - Math.cos(a) * 15, 1.2); d.el('ocre', 0, 6, 4, 4); }, d => d.con(0, 0, 1, lobo), d => rayos(d, 'ocre', 0, 0, 7, 14, 12, 1.2),
  // Pterodactilo: alas de punta a punta, pico y cresta. Mira a la izquierda, como los demas animales.
  d => { d.po('rojo', [[0, 1], [-5, -7], [-13, -13], [-9, -2], [-4, 5]]); d.po('rojo', [[0, 1], [8, -8], [22, -13], [15, -3], [10, 0], [4, 6]]); d.el('negro', 0, 2, 7, 3.2); d.tu('negro', 5, 3, 1.4, 14, 7, .6);
    d.ca('negro', [[-5, 1], [-9, -1], [-12, 1]], 2, 1.8); d.el('negro', -13, 1, 3.4, 2.6); d.tu('negro', -14, 1, 1.8, -25, 5, .5); d.tu('negro', -12, 0, 1.6, -4, -6, .6); },
  // Gallimimus: cuello de avestruz, cola recta y zancada larga.
  d => { d.el('ocre', 0, 1, 9, 4.6); d.ca('ocre', [[7, 0], [17, -1], [28, -2]], 3, .6); d.ca('ocre', [[-7, -1], [-12, -7], [-11, -14], [-13, -18]], 2.6, 1.5); d.el('rojo', -15, -18, 3.4, 2.2); d.tu('negro', -17, -18, 1.1, -22, -16.5, .4);
    d.ca('negro', [[2, 3], [-6, 9], [-13, 12], [-18, 17]], 2.2, .8); d.ca('negro', [[4, 3], [11, 8], [10, 14], [18, 16]], 2.2, .8); for (const x of [-3, 1, 5]) d.tu('negro', x, -3, .9, x + 1, 3, .5); },
  // Anquilosaurio: bajo y ancho, con puas en el lomo y la maza de la cola en alto.
  d => { d.el('rojo', 0, 2, 14, 7); d.el('rojo', -16, 5, 5, 3.6); d.tu('negro', -18, 5, 1.4, -22, 7, .6); d.ca('negro', [[12, 3], [20, 1], [26, -4]], 2.4, 1.2); d.el('negro', 28, -6, 4.2, 3.6);
    for (const x of [-9, -4, 1, 6]) d.tu('negro', x, -3, 1.6, x + 2, -10, .4); for (const x of [-9, -4, 5, 10]) d.tu('negro', x, 7, 2, x, 15, 1.5); },
  // Guardian con escudo ovalado y costillas.
  d => {
    persona(d, 'maza');
    d.el('negro', 8, 1, 9, 14);
    d.el('azul', 8, 1, 7, 12);
    d.tu('ocre', 8, -9, 1, 8, 11, 1);
    for (const y of [-4, 1, 6]) d.ca('ocre', [[3,y-2],[8,y],[13,y-2]], 1, 1);
  },
  // Paquicefalosaurio: a dos patas, cola recta y la cupula por delante, con sus picos.
  d => { d.el('negro', 1, 0, 11, 6.4); d.ca('negro', [[9, -1], [19, -4], [29, -6]], 4, .7); d.tu('negro', -8, -2, 4, -14, -4, 3.4); d.tu('negro', -15, -1, 2.6, -21, 3, 1.4); d.el('ocre', -16, -8, 6.6, 6);
    for (const [x, y] of [[-9, -11], [-8, -7], [-12, -14]]) d.tu('ocre', x, y, 1.6, x + 4, y - 2, .5); for (const x of [-3, 2, 7]) d.tu('rojo', x, -5, 1.2, x + 1, 1, .7);
    d.ca('negro', [[-1, 4], [-5, 10], [-3, 14], [-9, 17]], 3, 1.2); d.ca('negro', [[5, 4], [10, 9], [8, 14], [13, 17]], 3, 1.2); },
  d => { d.con(0, 6, .9, p => raptor(p, 'azul')); d.con(0, -6, .64, p => persona(p)); },
  // Dilofosaurio con gola y doble cresta.
  d => {
    d.po('rojo', [[-8, -4], [-4, -15], [2, -11], [10, -2]]);
    d.el('rojo', -10, -7, 8, 12);
    for (const z of [-14, -10, -6, -2]) d.tu('ocre', -11, -7, 1, -6, z, .6);
    raptor(d);
    for (const x of [-19, -15]) d.tu('rojo', x, -12, 1.6, x + 3, -17, .8);
  }
];
const [A, B] = [48, 36], figuras = F.map(f => { const d = new Pared(A, B); d.con(A / 2, B / 2, .72, f); return d; });
png(D + 'mural.png', A * 8, B * 3, (X, Y) => { const v = figuras[(Y / B | 0) * 8 + (X / A | 0)]?.color(X % A, Y % B); return v ? [...v, 255] : [0, 0, 0, 0]; });
