// Los iconos de la interfaz: pinturas rupestres sobre lascas de piedra. Uso: node disenos/pinturas/generar_iconos.js
// A proposito NO son pixel art: se dibujan a TRES veces su tamano y se reducen, para que el trazo quede suave. En el juego los
// pinta _pintar_icono, en juego/interfaz.gd, en una capa suavizada.
// ../interfaz/iconos_rupestres.png: 8 por fila, de 128 de lado. El numero de cada uno es el que usa interfaz.gd:
//  0 tropas (7) · 10 mejoras (4) · 14 heroes (5) · 19 bendiciones de tribu (5) · 24 poderes (5) · 30 chozas de tropa (7)
//  40 choza de madera, muralla, torreta, puerta, torreta 2 y torreta 3 · 46 militares, civiles, volver, trueque, trampero,
//  explorador, estacas, foso, quitar, deshacer, cancelar, construir · 58 hueso, carne y madera (sin lasca: van junto a un numero)
//  61 enemigos a la vista · 62 la estrella de la bolita de las bendiciones, sin lasca. Los demas estan libres.
// Cada dibujo va centrado en (0, 0) y cabe en 64 x 64. El azul es solo de la tribu.
import { fileURLToPath } from 'node:url';
import { png, hx, az, ns, fb, Pared, mamut, triceratops, raptor, mano, fogata, lobo } from './lapiz.js';
const LADO = 128, VECES = 3, G = LADO * VECES, POR_FILA = 8, FILAS = 8, SALE = fileURLToPath(new URL('../interfaz/iconos_rupestres.png', import.meta.url));
const TINTA = { negro: hx('1c1211'), rojo: hx('8f2415'), ocre: hx('9a4d12'), azul: hx('1f62ad'), blanco: hx('fbf0d6') }, CAPAS = Object.keys(TINTA);
const PIEDRA = { tropa: 'cfab7d', choza: 'c0945f', mejora: 'b9a894', heroe: 'd6a552', tribu: 'c98f5a', poder: '7a3423' };

// ---- Piezas que se repiten ----
const N = 'negro', R = 'rojo', B = 'blanco', A = 'azul', O = 'ocre';
const rayos = (d, c, x, y, r1, r2, n, g = 1.2, gira = .2) => { for (let k = 0; k < n; k++) { const a = k * 6.283 / n + gira; d.tu(c, x + Math.cos(a) * r1, y + Math.sin(a) * r1, g, x + Math.cos(a) * r2, y + Math.sin(a) * r2, g * .55); } };
const flecha = (d, c, x1, y1, x2, y2, g = 2.6, p = 8) => { const a = Math.atan2(y2 - y1, x2 - x1), q = s => [x2 - Math.cos(a + s) * p * 1.25, y2 - Math.sin(a + s) * p * 1.25]; d.tu(c, x1, y1, g, x2 - Math.cos(a) * p * .8, y2 - Math.sin(a) * p * .8, g); d.po(c, [[x2, y2], q(.6), q(-.6)]); };
/** Cazador que mira a la derecha. */
const cabeza = d => { d.el(N, 1, -18, 4.8, 5.2); d.tu(A, -2, -21, 1.3, -9, -27, .7); d.tu(A, -3, -19, 1.2, -11, -22, .6); };
const tronco = d => { d.tu(N, 0, -10, 4.6, -1, 3, 3.4); d.tu(A, -4.2, -2.6, 1.5, 3.4, -2, 1.5); };
const piernas = d => { d.ca(N, [[-1, 3], [7, 10], [5, 24]], 3.4, 2.1); d.ca(N, [[-1, 3], [-7, 13], [-16, 21]], 3.4, 2); d.tu(N, 5, 24, 2, 10, 24.5, 1.4); };
const cuerpo = d => { cabeza(d); tronco(d); piernas(d); };
const guerrero = d => { cuerpo(d); d.ca(N, [[0, -10], [-9, -5], [-12, 3]], 2.6, 1.9); d.ca(N, [[1, -10], [10, -10], [14, -17]], 2.7, 2); d.tu(R, 11.5, -10, 1.7, 21, -27, 2.4); d.el(R, 21.5, -26, 6.4, 5.6, -1); for (const [x, y] of [[15, -30], [22, -34], [28.5, -28], [27, -20.5]]) d.tu(B, 21.5 + (x - 21.5) * .62, -26 + (y + 26) * .62, 1.7, x, y, .7); };
const lancero = d => { cuerpo(d); d.tu(N, -29, -19, 1.3, 20, -26, 1.3); d.po(B, [[17, -31.5], [32, -28], [19, -21]]); d.tu(R, 13, -25, 2.2, 17, -25.6, 2.2); d.ca(N, [[0, -10], [-10, -13], [-9, -21]], 2.7, 2); d.ca(N, [[1, -10], [11, -9], [19, -12]], 2.6, 1.8); };
const arquero = d => { cuerpo(d); d.ca(N, [[1, -11], [20, -12]], 2.6, 2); d.ca(R, [[12, -32], [19, -25], [22, -12], [19, 1], [12, 8]], 2, 2); d.tu(N, 12, -32, .8, -8, -12, .8); d.tu(N, 12, 8, .8, -8, -12, .8); d.tu(N, -8, -12, 1.1, 26, -12, 1.1); d.po(B, [[24, -16.5], [33, -12], [24, -7.5]]); d.ca(N, [[0, -11], [-14, -7], [-8, -12]], 2.6, 2); };
const hechicero = d => { d.po(N, [[-5, -13], [5, -13], [10, 25], [-13, 25]]); d.tu(A, -7, 8, 1.7, 7.4, 8, 1.7); cabeza(d); for (const s of [-1, 1]) { d.ca(N, [[1 + s * 3, -22], [1 + s * 8, -26], [1 + s * 8, -32]], 1.5, .9); d.tu(N, 1 + s * 7, -26, 1.1, 1 + s * 12, -29, .7); }
  d.ca(N, [[1, -10], [11, -5], [18, -9]], 2.6, 1.9); d.tu(R, 19, -20, 1.6, 17, 25, 1.6); d.el(B, 19.4, -24, 5.6, 5.6); d.el(A, 19.4, -24, 3.6, 3.6); rayos(d, B, 19.4, -24, 7.4, 11, 9, 1); };
const escudo = (d, x, y, e) => d.con(x, y, e, p => { p.el(N, 0, 0, 13, 19); p.el(A, 0, 0, 10.6, 16.4); p.tu(B, 0, -14, 1.7, 0, 14, 1.7); for (const v of [-7.5, 0, 7.5]) p.ca(B, [[-8, v - 3.5], [0, v], [8, v - 3.5]], 1.6, 1.6); });
const guardian = d => { cuerpo(d); d.tu(R, -10, 14, 1.8, -20, -20, 1.8); d.po(B, [[-24, -17], [-22.5, -31], [-15.5, -20]]); d.ca(N, [[0, -10], [-9, -8], [-15, -4]], 2.7, 2); escudo(d, 11, 1, 1.06); };
const montado = (d, x, y, e) => d.con(x, y, e, p => { cabeza(p); tronco(p); p.ca(N, [[-1, 3], [6, 7], [3, 13]], 3.2, 2); p.ca(N, [[1, -10], [9, -9], [14, -14]], 2.6, 1.9); p.tu(R, 2, -4, 1.5, 27, -25, 1.5); p.po(B, [[23, -26], [34, -31], [28, -20]]); });
const mamutero = d => { d.con(-6, 7, .64, p => mamut(p, N)); montado(d, -11, -13, .74); };
const jinete = d => { d.con(0, 10, 1.06, p => raptor(p, N), -1); d.tu(R, 13, -4, 1, 20, -2, 1); montado(d, -3, -5, .82); };

// ---- Lo que se pinta en la puerta de cada choza ----
const E = {
  maza: (d, c) => { d.tu(c, -8, 9, 1.7, 4, -4, 2.1); d.el(c, 6.4, -6.6, 5.6, 5); }, lanza: (d, c) => { d.tu(c, -10, 10, 1.4, 6, -6, 1.4); d.po(c, [[1.5, -8.5], [13, -13], [8.5, -1.5]]); },
  arco: (d, c) => { d.ca(c, [[-3, -12], [4, -7], [6, 0], [4, 7], [-3, 12]], 1.8, 1.8); d.tu(c, -3, -12, .8, -3, 12, .8); d.tu(c, -10, 0, 1.1, 10, 0, 1.1); d.po(c, [[9, -4], [15.5, 0], [9, 4]]); },
  orbe: (d, c) => { d.tu(c, 0, 12, 1.5, 0, -3, 1.5); d.el(c, 0, -5, 4.4, 4.4); rayos(d, c, 0, -5, 6.4, 10.5, 8, 1.1); }, colmillos: (d, c) => { for (const s of [-1, 1]) d.ca(c, [[s * 3, -10], [s * 11, -1], [s * 9, 8], [s * 1.5, 11.5]], 3, 1); },
  escudo: (d, c) => { d.el(c, 0, 0, 8.6, 12.4); for (const v of [-5, 0, 5]) d.ca(N, [[-5.4, v - 2], [0, v], [5.4, v - 2]], .9, .9); d.tu(N, 0, -9.4, .9, 0, 9.4, .9); }, garra: (d, c) => { for (const x of [-7.5, 0, 7.5]) d.ca(c, [[x + 1, -11], [x + 3, -1], [x - 4, 11]], 2.5, .6); } };
/** Tienda de pieles de frente, con sus palos y la franja azul de la tribu. */
const tienda = d => { for (const [a, b] of [[-7, 4], [7, -4], [0, 0]]) d.tu(N, a, -30, 1.5, b, -15, 1.7); d.po(N, [[-2.5, -23], [2.5, -23], [29, 25], [-29, 25]]); d.po(A, [[-6.4, -14.6], [6.4, -14.6], [9.4, -9], [-9.4, -9]]); };
const choza = cual => d => { tienda(d); d.con(0, 9.5, .98, p => E[cual](p, B)); };
/** Cabana de troncos, sin franja: es para los servicios del poblado. */
const cabana = d => { d.po(N, [[0, -25], [31, -2], [24, -2], [24, 25], [-24, 25], [-24, -2], [-31, -2]]); };
const cruz = (d, c, x, y, r, g = 3.4) => { d.tu(c, x - r, y - r, g, x + r, y + r, g * .8); d.tu(c, x + r, y - r, g, x - r, y + r, g * .8); };
const estacas = (d, xs, alto, pie = 25) => { for (const [k, x] of xs.entries()) { const h = alto + (k % 2) * 4; d.po(N, [[x - 4.6, pie], [x - 4.6, pie - h], [x, pie - h - 9], [x + 4.6, pie - h], [x + 4.6, pie]]); d.tu(O, x - 1.4, pie - h + 3, 1, x - 1.4, pie - 5, .8); } };
const muralla = d => { estacas(d, [-24, -12, 0, 12, 24], 33); for (const y of [-2, 14]) d.tu(R, -29, y, 2, 29, y + 1, 2); };
const torreta = nivel => d => { d.tu(N, -13, -4, 2.6, -21, 26, 2.8); d.tu(N, 13, -4, 2.6, 21, 26, 2.8); d.tu(N, -17, 10, 1.6, 17, 22, 1.6); d.tu(N, 17, 10, 1.6, -17, 22, 1.6); d.po(N, [[-20, -8], [20, -8], [18, 0], [-18, 0]]); d.po(N, [[-17, -8], [-17, -17], [17, -17], [17, -8]]); d.tu(A, -16, -12.5, 1.9, 16, -12.5, 1.9);
  if (nivel < 3) d.po(N, [[-23, -20], [0, -33], [23, -20]]); else { d.po(R, [[-25, -20], [0, -34], [25, -20]]); for (const s of [-1, 1]) d.ca(B, [[s * 20, -19], [s * 29, -22], [s * 29, -31]], 2.3, .7); } if (nivel > 1) for (let k = 0; k < nivel; k++) d.el(B, (k - (nivel - 1) / 2) * 9, 5.5, 3.2, 3.2); };
const puerta = d => { for (const s of [-1, 1]) { d.po(N, [[s * 28, 26], [s * 28, -16], [s * 23, -26], [s * 18, -16], [s * 18, 26]]); d.tu(R, s * 28, -7, 1.8, s * 18, -7, 1.8); } d.po(N, [[-24, -15], [24, -15], [24, -9], [-24, -9]]); d.po(O, [[-15, -6], [-4, -1], [-4, 26], [-15, 26]]); for (const y of [2, 16]) d.tu(N, -15, y, 1.3, -4, y + 1.5, 1.3); d.con(8.5, 12, .58, cuerpo); };
const hacha = (d, x, y, e) => d.con(x, y, e, p => { p.tu(R, -11, 15, 2, 6, -9, 2.2); p.po(B, [[-1, -13], [6, -19], [17, -9], [13, 1], [5, -5]]); });
const lenador = d => { cabana(d); for (const y of [4, 11, 18]) d.tu(O, -20, y, 1, 20, y, 1); hacha(d, -1, 8, .98); };
const huella = (d, c, x, y, e, a = 0) => d.con(x, y, e, p => { for (const g of [-.62, 0, .62]) { const q = a + g - 1.571; p.tu(c, 0, 0, 3.2, Math.cos(q) * 14, Math.sin(q) * 14, .8); } p.tu(c, 0, 0, 2.6, Math.cos(a + 1.571) * 6, Math.sin(a + 1.571) * 6, 1); });
const ojo = (d, iris) => { d.po(N, [[-30, 0], [-17, -13], [0, -18], [17, -13], [30, 0], [17, 13], [0, 18], [-17, 13]]); d.po(B, [[-24, 0], [-14, -9], [0, -13], [14, -9], [24, 0], [14, 9], [0, 13], [-14, 9]]); d.el(iris, 0, 0, 10, 11); d.el(N, 0, 0, 3.4, 9.4); };
const vuelta = d => { const p = []; for (let a = -2.5; a <= 1.9; a += .2) p.push([Math.cos(a) * 18 + 3, Math.sin(a) * 18 + 2]); d.ca(N, p, 4.2, 3); d.po(N, [[-23, -1], [-20, -21], [-3, -9]]); };
const martillo = d => { d.tu('madera', -19, 25, 3.6, 5, -6, 4); d.po('piedra', [[-14, -17], [-1, -31], [27, -9], [25, 3], [14, 8]]); d.po(B, [[-8, -17], [-1, -25], [22, -8], [19, -3]]); for (const [a, b] of [[-3, -9], [2, -5]]) d.tu(N, a, b, 1.5, a + 10, b + 5, 1.5); };
const meteoro = (d, x, y, r) => { for (let k = -1; k < 2; k++) d.tu(O, x + k * r * .5, y - r * .4, r * .42, x + 15 + k * 4, y - 26 + k * 4, .7); d.el(B, x, y, r * 1.12, r * 1.05); d.el(N, x, y, r * .8, r * .76); };
const copo = (d, x, y, r, g) => { for (let k = 0; k < 6; k++) { const a = k * 1.0472 + .5236, X = Math.cos(a), Y = Math.sin(a); d.tu(B, x, y, g, x + X * r, y + Y * r, g * .8); for (const s of [-.75, .75]) d.tu(B, x + X * r * .58, y + Y * r * .58, g * .8, x + X * r * .58 + Math.cos(a + s) * r * .34, y + Y * r * .58 + Math.sin(a + s) * r * .34, g * .5); } };

// ---- Numero -> [piedra, dibujo]. Sin piedra, la figura lleva un ribete oscuro ----
const ICONOS = {
  0: ['tropa', d => d.con(-3, 3, 1, guerrero)], 1: ['tropa', d => d.con(-1, 3, .98, lancero)], 2: ['tropa', d => d.con(-5, 4, .96, arquero)], 3: ['tropa', d => d.con(-4, 3, 1, hechicero)], 4: ['tropa', mamutero], 5: ['tropa', d => d.con(-1, 3, 1, guardian)], 6: ['tropa', jinete],
  10: ['mejora', d => { flecha(d, R, 0, 25, 0, -26, 6.5, 19); }],
  11: ['mejora', d => { d.tu(N, 19, 24, 2.4, -13, -14, 2.4); d.po(B, [[-20, -9], [-24, -29], [-7, -20]]); d.tu(R, -19, 24, 2.6, 11, -12, 2.8); d.po(N, [[0, -19], [13, -30], [29, -13], [22, -1], [11, -10]]); }],
  12: ['mejora', d => { d.el(N, 0, 0, 23, 29); d.el(R, 0, 0, 18.5, 24.5); for (const y of [-13, 0, 13]) d.ca(B, [[-13, y + 3], [-6.5, y - 4], [0, y + 3], [6.5, y - 4], [13, y + 3]], 1.9, 1.9); }],
  13: ['mejora', d => ojo(d, R)],
  14: ['heroe', d => d.con(-3, 2, 1.3, p => lobo(p))], 15: ['heroe', d => { d.con(-3, -1, .98, guerrero); d.ca(R, [[-29, 28], [-20, 24], [-11, 29], [0, 24.5], [11, 29], [20, 24], [29, 28]], 1.8, 1.8); }],
  16: ['heroe', d => { cuerpo(d); d.ca(N, [[0, -10], [-9, -5], [-12, 3]], 2.6, 1.9); d.ca(N, [[1, -10], [10, -9], [16, -12]], 2.7, 2); d.tu(N, 15, 2, 1.8, 18, -15, 2); d.po(R, [[10, -15], [8, -25], [13, -22], [18, -34], [22, -23], [28, -27], [26, -15]]); d.po(O, [[14, -15], [14, -21], [18, -27], [22, -20], [22.5, -15]]); }],
  17: ['heroe', d => { d.con(0, 2, 1.35, p => mano(p, R)); for (let k = 0; k < 22; k++) { const a = k * 6.283 / 22; d.el(B, Math.cos(a) * 27, Math.sin(a) * 27, 1.5, 1.5); } }],
  18: ['heroe', d => { d.con(3, 9, .6, p => triceratops(p, B, N), -1); montado(d, -4, -9, .74); }],
  19: ['tribu', d => { d.con(-6, -4, .6, p => mamut(p, N)); for (const x of [-18, -4, 10]) { d.el(R, x, 25, 2.8, 3.2); d.tu(R, x, 18, .6, x, 24, 2); } }], 20: ['tribu', d => { d.con(-3, 6, .82, guerrero); rayos(d, R, -3, -9, 22, 28, 13, 1.4); }],
  21: ['tribu', d => { const p = []; for (let a = 0; a < 17; a += .3) p.push([Math.cos(a) * a * 1.55, Math.sin(a) * a * 1.55]); d.ca(R, p, 2.3, 2.3); }], 22: ['tribu', d => { d.con(2, 5, 1.05, p => raptor(p, N)); d.tu(R, -8, -27, 1.4, 6, 2, 1.4); d.po(B, [[1, 0], [10, 10], [10, -3]]); }], 23: ['tribu', d => d.con(0, 1, 1.45, p => mano(p, A))],
  24: ['poder', d => { meteoro(d, -15, 7, 8.5); meteoro(d, 6, 17, 10); meteoro(d, 15, -8, 6.5); }], 25: ['poder', d => { d.po(B, [[9, -30], [-15, 4], [-2, 3], [-10, 30], [17, -7], [3, -6], [17, -30]]); }],
  26: ['poder', d => { d.ca(N, [[-23, -15], [-11, -22], [2, -17], [13, -23], [24, -15]], 6, 6); for (const [x, y] of [[-19, 2], [-6, 9], [7, 1], [19, 8], [-13, 20], [2, 24], [14, 21]]) { d.el(B, x, y, 2.7, 3.2); d.tu(B, x, y - 7.5, .6, x, y - 1, 2); } }],
  27: ['poder', d => copo(d, 0, 0, 27, 2.5)], 28: ['poder', d => { d.con(-7, -12, .42, p => mamut(p, B)); d.con(-7, 13, .5, p => mamut(p, B)); for (const y of [-18, -6, 4, 18]) d.tu(O, -31, y, 1.3, -24, y, .6); }],
  30: ['choza', choza('maza')], 31: ['choza', choza('lanza')], 32: ['choza', choza('arco')], 33: ['choza', choza('orbe')], 34: ['choza', choza('colmillos')], 35: ['choza', choza('escudo')], 36: ['choza', choza('garra')],
  40: ['choza', lenador], 41: ['choza', muralla], 42: ['choza', torreta(1)], 43: ['choza', puerta], 44: ['choza', torreta(2)], 45: ['choza', torreta(3)],
  46: ['choza', d => { for (const s of [-1, 1]) { d.tu(R, s * 27, 27, 1.8, s * -20, -22, 1.8); d.po(B, [[s * -25, -17], [s * -28, -31], [s * -15, -25]]); } d.con(0, 7, .74, tienda); }],
  47: ['choza', d => { cabana(d); d.con(0, 13, .92, fogata); }], 48: ['mejora', d => flecha(d, N, 26, 0, -27, 0, 5.5, 18)],
  49: ['choza', d => { cabana(d); flecha(d, B, -16, 4, 17, 4, 2.4, 8); flecha(d, B, 16, 17, -17, 17, 2.4, 8); }], 50: ['choza', d => { cabana(d); for (const x of [-13, 0, 13]) d.po(B, [[x - 4.6, 21], [x, -1], [x + 4.6, 21]]); d.tu(B, -18, 21, 1.5, 18, 21, 1.5); }],
  51: ['choza', d => { cabana(d); d.con(0, 10, .62, p => ojo(p, A)); }], 52: ['choza', d => { for (const [x, a] of [[-20, -7], [-7, -3], [7, 3], [20, 7]]) { d.po(N, [[x - 5, 21], [x + a - .5, -25 + Math.abs(a)], [x + 5, 21]]); d.tu(R, x - 3, 10, 1.5, x + 4, 11, 1.5); } d.tu(N, -29, 23, 3, 29, 23, 3); }],
  53: ['choza', d => { d.el(N, 0, 5, 29, 19); d.el(R, 0, 7, 23, 13.5); d.el(N, 0, 9, 21, 11.5); for (const x of [-12, 0, 12]) d.po(B, [[x - 3.6, 16], [x, -5], [x + 3.6, 16]]); }],
  54: ['mejora', d => { d.con(0, 0, .8, p => estacas(p, [-18, -6, 6, 18], 30)); cruz(d, R, 0, 1, 22, 4.4); }], 55: ['mejora', vuelta], 56: ['mejora', d => cruz(d, R, 0, 0, 20, 6)], 57: [null, martillo],
  58: [null, d => { d.tu(B, -13, 13, 5, 13, -13, 5); for (const [x, y] of [[-21, 12], [-12, 21], [12, -21], [21, -12]]) d.el(B, x, y, 7.4, 7.4); }],
  59: [null, d => { d.tu(B, -10, 13, 3.4, -20, 21, 3.4); d.el(B, -24, 18, 4.6, 4.6); d.el(B, -18, 25, 4.6, 4.6); d.el('carne', 6, -5, 22, 18, -.7); d.el('grasa', 12, -12, 8, 4.6, -.7); }],
  60: [null, d => { for (const [x, y] of [[-12, 13], [13, 13], [0, -9]]) { d.el('madera', x, y, 13.4, 12.6); d.el('corte', x, y, 9.6, 8.8); d.el('madera', x, y, 5.4, 4.8); d.el('corte', x, y, 2.8, 2.4); } }],
  61: ['mejora', d => { huella(d, R, -9, 12, 1.25, .25); huella(d, N, 14, -9, 1.05, .25); }],
  62: [null, d => { d.el(B, 0, 1, 9, 9); for (let k = 0; k < 5; k++) { const a = -1.5708 + k * 1.2566; d.tu(B, 0, 1, 9.5, Math.cos(a) * 25, 1 + Math.sin(a) * 25, 2.2); } }],
};
Object.assign(TINTA, { carne: hx('c43a22'), grasa: hx('f0a583'), madera: hx('8a5327'), corte: hx('e3b06b'), piedra: hx('a89c8c') });

/** Una casilla a tamano triple: la lasca, su canto y la pintura, algo temblona y gastada como la de verdad. */
function casilla(n) {
  const [piedra, dibuja] = ICONOS[n], d = new Pared(G, G, true); for (const c of ['carne', 'grasa', 'madera', 'corte', 'piedra']) d[c] = new Float32Array(G * G);
  const todas = [...CAPAS, 'carne', 'grasa', 'madera', 'corte', 'piedra'], une = d.pinta.bind(d);
  d.pinta = (c, x0, y0, x1, y1, f) => { const antes = d[c]; une(c, x0, y0, x1, y1, f); for (let y = Math.max(0, Math.floor(y0)); y < Math.min(G, y1 + 1); y++) for (let x = Math.max(0, Math.floor(x0)); x < Math.min(G, x1 + 1); x++) { const i = y * G + x; if (antes[i] === 1 && f(x + .5, y + .5)) for (const k of todas) if (k !== c) d[k][i] = 0; } };
  d.con(G / 2, G / 2, G / 64 * (piedra ? .80 : .92), dibuja);
  const base = piedra && hx(PIEDRA[piedra]), quien = new Uint8Array(G * G); todas.forEach((c, k) => { for (let i = 0; i < quien.length; i++) if (d[c][i]) quien[i] = k + 1; });
  const figura = (x, y) => x < 0 || y < 0 || x >= G || y >= G ? 0 : quien[(y | 0) * G + (x | 0)];
  /** Lo que falta hasta el borde de la lasca, en puntos de la casilla: un canto de ocho lados con mellas. Lejos del borde no hace falta afinar. */
  const hondo = (x, y) => { const u = Math.abs(x - 64), v = Math.abs(y - 64), h = 61 - Math.max(u, v, (u + v) * .735); if (h > 14) return h; const a = Math.atan2(y - 64, x - 64); return h - (ns(a * 5 + n * 7 + 40, 3) - .35) * 5 - (ns(a * 17 + n * 3 + 60, 8) - .5) * 2.4; };
  const px = new Uint8ClampedArray(LADO * LADO * 4);
  for (let y = 0; y < LADO; y++) for (let x = 0; x < LADO; x++) {
    // El temblor del trazo, las manchas de la piedra y el desgaste cambian despacio: basta mirarlos una vez por punto.
    const wx = (ns(x / 5 + n * 9, y / 5) - .5) * 7, wy = (ns(x / 5 + 50, y / 5 + n * 9) - .5) * 7, g = ns(x / 2.2 + n * 11, y / 2.2) * .6 + ns(x / 6, y / 6 + n) * .4, suma = [0, 0, 0]; let cuantos = 0;
    let tono = 1; if (base) { const h = hondo(x + .5, y + .5); tono = .86 + fb((x + n * 60) / 30, y / 24) * .26 + (az(x, y + n) - .5) * .03; if (h < 7) tono += hondo(x - 1.5, y - 1.5) < hondo(x + 2.5, y + 2.5) ? .2 * (1 - h / 7) : -.34 * (1 - h / 7); }
    for (let k = 0; k < VECES * VECES; k++) {
      const X = x * VECES + k % VECES, Y = y * VECES + (k / VECES | 0), q = figura(X + wx, Y + wy); let c = null;
      const h = base ? hondo((X + .5) / VECES, (Y + .5) / VECES) : 99;
      if (base && h > 0) { const l = h < 1.8 ? tono * .38 : tono; c = [base[0] * l, base[1] * l, base[2] * l]; }
      if (q && h > 3) { const p = TINTA[todas[q - 1]]; if (base) { const v = g < .2 ? .55 : .93; c = c.map((w, i) => w * (1 - v) + p[i] * v); } else c = p.map(w => w * (.9 + g * .2)); }
      else if (!base) for (let j = 0; j < 16 && !c; j++) { const a = j * .3927, C = Math.cos(a), S = Math.sin(a); if (figura(X + wx + C * 9, Y + wy + S * 9) || figura(X + wx + C * 5, Y + wy + S * 5)) c = [24, 15, 13]; }
      if (c) { cuantos++; for (let i = 0; i < 3; i++) suma[i] += c[i]; }
    }
    if (cuantos) { const i = (y * LADO + x) * 4; for (let k = 0; k < 3; k++) px[i + k] = suma[k] / cuantos; px[i + 3] = cuantos / (VECES * VECES) * 255; }
  }
  return px;
}
const hechas = {}; for (const n in ICONOS) hechas[n] = casilla(+n);
png(SALE, LADO * POR_FILA, LADO * FILAS, (X, Y) => { const c = hechas[(Y / LADO | 0) * POR_FILA + (X / LADO | 0)], i = ((Y % LADO) * LADO + X % LADO) * 4; return c ? [c[i], c[i + 1], c[i + 2], c[i + 3]] : [0, 0, 0, 0]; });
console.log('iconos_rupestres.png', Object.keys(ICONOS).length, 'iconos');
