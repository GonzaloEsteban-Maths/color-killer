// Dibuja los bocetos de unidades. Uso: node disenos/unidades/generar_unidades.js
// Cada unidad sale en una hoja de 6 columnas y 4 filas, vista desde arriba y mirando a la derecha.
// Filas: caminar (6 fotogramas), atacar (6), recibir dano (3) y morir (6).
import fs from 'node:fs';
import zlib from 'node:zlib';
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const pal = l => l.split(' ').map(rgb);
const PIEL = pal('7a4630 a8653f c98455 e0a473'), PELO = pal('24191a 382523 503430 6b4638'), CUERO = pal('5a3c26 7d5733 a07846 bf9a62');
const MADERA = pal('4a2f1f 6b4529 8d6038 ad7f4e'), MARFIL = pal('9c8b6c cbbb94 e9dfbd fbf6e0'), ROJO = pal('7a2420 a83428 cf4c35 e8714c');
const MAMUT = pal('3a2420 573629 774b35 966545'), PIEDRA = pal('4b4a4c 6b6966 8f8c85 b7b3a7');
const RAPTOR = pal('5c1f2e 8c2f38 b9473f d96f4e'), TRICE = pal('38344f 504d70 6e6c91 9291b0'), GOLA = pal('8a3d2a bb5a30 de8240 f2ad5c');
const CLARA = pal('9c5a3c cc8558 eaae7c f9cfa0'), CASTANO = pal('3a2018 6b3d26 935a35 b97a48'), LOBO = pal('55565e 7b7d84 a3a5a8 c9cac8'), OSO = pal('2e2024 4a3434 664a42 836254');
const CIERVO = pal('6e3f22 98592d bd7c42 dda868'), LEON = pal('8a5a24 b98234 dda94c f4d07c'), GAMUZA = pal('7f7350 a89a6c cbbd8c e6dcb2');
const TEJON = pal('3b3f47 5a616b 7f8892 a9b1b8'), MORADO = pal('38305a 544a86 776cb0 a096d2'), MAGIA = pal('1f5a66 2f8f94 62c9b8 d2f7dc'), CANAS = pal('8d8a94 b3b1b8 d6d4d8 f4f2ee');
const BORDE = rgb('1d1520'), OJO = rgb('ffe27a');

class Lienzo {
  constructor(w, h) { this.w = w; this.h = h; this.d = Buffer.alloc(w * h * 4); this.m = { a: 0, e: 1, x: 0, y: 0 }; }
  // Dibuja lo de dentro girado (ang) alrededor de px,py, movido (dx,dy) y escalado (e)
  con({ ang = 0, px = 0, py = 0, dx = 0, dy = 0, e = 1 }, fn) {
    const m = this.m, C = Math.cos(ang) * e, S = Math.sin(ang) * e, [x, y] = this.lleva(px + dx - C * px + S * py, py + dy - S * px - C * py);
    this.m = { a: m.a + ang, e: m.e * e, x, y }; fn(); this.m = m;
  }
  lleva(x, y) { const { a, e, x: X, y: Y } = this.m, C = Math.cos(a) * e, S = Math.sin(a) * e; return [X + C * x - S * y, Y + S * x + C * y]; }
  trae(x, y) { const { a, e, x: X, y: Y } = this.m, C = Math.cos(a) / e, S = Math.sin(a) / e; x -= X; y -= Y; return [C * x + S * y, C * y - S * x]; }
  tinte(col, k) { for (let p = 0; p < this.d.length; p += 4) if (this.d[p + 3]) for (let i = 0; i < 3; i++) this.d[p + i] = Math.round(this.d[p + i] * (1 - k) + col[i] * k); }
  trama() { for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (x + y & 1) this.d[(y * this.w + x) * 4 + 3] = 0; }
  pon(x, y, c, a = 255) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const p = (y * this.w + x) * 4; this.d.set(c, p); this.d[p + 3] = a; }
  lee(x, y) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return [0, 0, 0, 0]; const p = (y * this.w + x) * 4; return [...this.d.subarray(p, p + 4)]; }
  // Bulto alargado entre dos puntos, con grosor en cada extremo y luz de arriba a la izquierda
  tubo(x1, y1, r1, x2, y2, r2, col, dibujo) {
    [x1, y1] = this.lleva(x1, y1); [x2, y2] = this.lleva(x2, y2); if (this.volteado) { y1 = -y1; y2 = -y2; } r1 *= this.m.e; r2 *= this.m.e;
    const c = this.w / 2 - .5, vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy || 1;
    for (let j = 0; j < this.h; j++) for (let i = 0; i < this.w; i++) {
      const x = i - c, y = j - c, t = Math.max(0, Math.min(1, ((x - x1) * vx + (y - y1) * vy) / l)), r = r1 + (r2 - r1) * t;
      const nx = (x - x1 - vx * t) / r, ny = (y - y1 - vy * t) / r, d = nx * nx + ny * ny;
      if (d > 1) continue;
      let luz = -.45 * nx - .6 * ny + .62 * Math.sqrt(1 - d);
      let n = luz > .78 ? 3 : luz > .38 ? 2 : luz > -.05 ? 1 : 0;
      if (dibujo) n += dibujo(...this.trae(x, this.volteado ? -y : y), d);
      this.pon(i, j, col[Math.max(0, Math.min(3, n))]);
    }
  }
  punto(x, y, c) { [x, y] = this.lleva(x, y); if (this.volteado) y = -y; this.pon(Math.floor(x + this.w / 2), Math.floor(y + this.h / 2), c); }
  contorno() {
    const o = Buffer.from(this.d), hay = (x, y) => x >= 0 && y >= 0 && x < this.w && y < this.h && o[(y * this.w + x) * 4 + 3];
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (!hay(x, y) && (hay(x - 1, y) || hay(x + 1, y) || hay(x, y - 1) || hay(x, y + 1))) this.pon(x, y, BORDE);
  }
  pega(o, X, Y, e = 1, espejo = false) { for (let y = 0; y < o.h * e; y++) for (let x = 0; x < o.w * e; x++) { const c = o.lee(espejo ? o.w - 1 - (x / e | 0) : x / e | 0, y / e | 0); if (c[3]) this.pon(X + x, Y + y, c); } }
  sombra(o, X, Y, espejo) { for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) if (o.lee(espejo ? o.w - 1 - x : x, y)[3]) { const c = this.lee(X + x + 2, Y + y + 3); this.pon(X + x + 2, Y + y + 3, [c[0] * .62, c[1] * .66, c[2] * .76].map(Math.round)); } }
}
const LADOS = [-1, 1];
const pelaje = (x, y) => { const h = Math.sin(Math.floor(x / 2) * 12.9 + Math.round(y) * 78.2) * 43758.5; const f = h - Math.floor(h); return f > .82 ? 1 : f < .2 ? -1 : 0; };

// Aliados con 3 versiones segun su experiencia (n): 1 novato, 2 veterano, 3 leyenda
// Persona caida boca arriba, con la cabeza hacia atras
function tumbado(z, n, maza, capa = [CUERO, LOBO, OSO][n - 1]) {
  if (maza) z.con({ ang: .5, px: 10, py: 14, dx: -2, dy: 1 }, () => { z.tubo(4, 14, 1.3, 13, 14, 1.5, MADERA); if (n < 3) z.tubo(13, 14, 2.3, 16.5, 14, n === 1 ? 2.9 : 3.5, MADERA); else z.tubo(15, 11, 3.2, 15, 17, 3.2, PIEDRA); if (n === 2) for (const [x, y] of [[15, 10], [19, 12], [19, 16], [15, 18]]) z.tubo(x, y, .8, x, y, .8, MARFIL); });
  if (n > 1) for (const a of n === 3 ? [-1, -.5, 0, .5, 1] : [-.4, .4]) z.tubo(-12, 0, 1.2, -12 - Math.cos(a) * 8, Math.sin(a) * 9, 1.1, Math.abs(a) === .5 || a === .4 ? ROJO : MARFIL);
  z.tubo(-5, -6, 4.6, -5, 6, 4.6, capa, pelaje);
  for (const s of LADOS) { z.tubo(5, s * 2.6, 2.6, 14, s * 5, 2, CLARA); z.tubo(-4, s * 6.5, 2.7, 1.5, s * 12.5, 2, CLARA); }
  z.tubo(-4, -3.8, 4, -4, 3.8, 4, CLARA); z.tubo(-2, 0, 4.6, 3, 0, 3.8, CLARA);
  z.tubo(4, -2.6, 2.6, 4, 2.6, 2.6, capa, pelaje);
  if (n === 2) for (const s of LADOS) z.tubo(-6, s * 5, .7, -3, s * 6, .7, ROJO);
  if (n === 3) for (const s of LADOS) z.tubo(-5.5, s * 7, 2.8, -5, s * 8, 2.8, MARFIL);
  z.tubo(-11.5, 0, 4.4, -12, 0, 4.4, CASTANO); z.tubo(-10, 0, 3.4, -10.4, 0, 3.2, CLARA);
  if (n > 1) z.tubo(-13, -3, .8, -13, 3, .8, n === 2 ? ROJO : MARFIL);
  for (const s of LADOS) { z.punto(-11, s * 1.6, BORDE); z.punto(-10, s * 1.6, BORDE); }
}
const guerrero = n => [64, (z, p, q) => { // p: paso, de -1 a 1
  const capa = [CUERO, LOBO, OSO][n - 1], m = -p * 1.2;
  for (const s of LADOS) z.tubo(-1, s * 3.6, 2.2, 2.5 + p * s * 4.5, s * 3.6, 2.1, CLARA);
  z.con({ ang: q.g, px: 0, py: 8.6 }, () => {
  // maza: palo, con pinchos de hueso, con cabeza de piedra
  z.tubo(6, 9.5 + m, 1.3, 13, 10.5 + m, 1.5, MADERA);
  if (n < 3) z.tubo(13, 10.5 + m, 2.3, 16.5, 11 + m, n === 1 ? 2.9 : 3.5, MADERA);
  else { z.tubo(16, 7.5 + m, 3.4, 16, 14 + m, 3.4, PIEDRA); z.tubo(16, 10.8 + m, 1.3, 19, 11 + m, 1.3, CUERO); z.tubo(12.6, 9.4 + m, .9, 12.6, 11.6 + m, .9, ROJO); }
  if (n === 2) for (const [x, y] of [[15, 6], [19, 7], [21, 11], [18, 15], [14, 14]]) z.tubo(x - .5, y + m, .8, x, y + m, .8, MARFIL);
  });
  z.con({ ang: q.g, px: 0, py: 8.6 }, () => z.tubo(0, 8.6, 3, 6, 9.4 + m, 2.3, CLARA)); z.tubo(0, -8.6, 3, 6.5, -7 - m, 2.3, CLARA); // brazos
  z.tubo(-.5, -7, 4.3, -.5, 7, 4.3, CLARA);                         // hombros y pecho
  z.tubo(-3, -5.5, 4.2, -3, 5.5, 4.2, capa, pelaje);                // capa de piel
  if (n === 3) { z.tubo(-5, 0, 5.4, -9, 0, 4, capa, pelaje); for (const s of LADOS) { z.tubo(-1, s * 8.2, 3.6, 0, s * 8.8, 3.3, MARFIL); z.tubo(0, s * 11, 1.4, 1, s * 13.5, .7, MARFIL); } }
  if (n === 2) for (const s of LADOS) for (const x of [1, 3]) z.tubo(x, s * 7.5, .7, x, s * 10.5, .7, ROJO); // pintura
  if (n > 1) for (const y of [-3, -1, 1, 3]) z.punto(4 - Math.abs(y) * .3, y, MARFIL[3]); // collar
  if (n === 2) for (const s of LADOS) z.tubo(-3, s, 1, -9.5, s * 3, .9, s < 0 ? MARFIL : ROJO);
  if (n === 3) for (const [i, a] of [-1.1, -.55, 0, .55, 1.1].entries()) { const X = Math.cos(a), Y = Math.sin(a); z.tubo(-2 - X * 2, Y * 3, 1.3, -2 - X * 9, Y * 9.5, 1.2, i % 2 ? MARFIL : ROJO); z.tubo(-2 - X * 8.5, Y * 9, .9, -2 - X * 9.5, Y * 10, .8, PELO); }
  z.tubo(.4, 0, 4.7, .8, 0, 4.7, CASTANO.map(() => CASTANO[0]));
  z.tubo(3, 0, 2.6, 4.4, 0, 1.9, CLARA);                            // cara
  z.tubo(0, 0, 4.1, .6, 0, 3.9, CASTANO);                           // pelo
  if (n === 1) z.tubo(-3.5, 0, 1.6, -5.5, 0, 1.1, CASTANO);
  if (n > 1) z.tubo(1.8, -3.2, .9, 1.8, 3.2, .9, n === 2 ? ROJO : MARFIL); // cinta
}, z => tumbado(z, n, true)];
// Lancero: mas delgado que el guerrero, con carcaj a la espalda y una jabalina que lanza por encima del hombro
const PIEL_LANCERO = [GAMUZA, CIERVO, LEON];
const motas = (x, y) => (Math.round(x) + Math.round(y) * 2) % 5 === 0 ? 2 : 0;
function jabalina(z, n, x1, x2, y) {
  z.tubo(x1, y, 1, x2 - 4, y, 1, MADERA);
  z.tubo(x2 - 4.5, y, 1.7 + n * .25, x2, y, .6, n === 2 ? MARFIL : PIEDRA);
  z.tubo(x2 - 6, y, 1.3, x2 - 5.4, y, 1.3, n === 1 ? CUERO : ROJO);
  if (n === 3) for (const s of LADOS) z.tubo(x1 + 1, y, .8, x1 - 2, y + s * 2.2, .8, s < 0 ? ROJO : MARFIL); // plumas de la cola
}
const asta = (z, s) => { z.tubo(-1, s * 3, 1.1, -6, s * 7.5, 1, MARFIL); z.tubo(-6, s * 7.5, 1, -5, s * 13, .8, MARFIL); z.tubo(-6, s * 7.5, .9, -11.5, s * 9, .7, MARFIL); };
const lancero = n => [64, (z, p, q) => {
  const capa = PIEL_LANCERO[n - 1], m = -p * 1.2, l = q.lanza;
  for (const s of LADOS) z.tubo(-1, s * 3, 2, 2.5 + p * s * 4.8, s * 3, 1.9, CLARA);
  z.tubo(0, -6.8, 2.5, 4.5 - l * .3, -6.8 - m, 1.9, CLARA);             // brazo que apunta
  z.tubo(-.5, -6.2, 3.6, -.5, 6.2, 3.6, CLARA);                      // hombros
  z.tubo(-3.4, -5, 3.8, -3.4, 5, 3.8, capa, n === 2 ? motas : pelaje);   // piel
  if (n === 3) { z.tubo(-4, 0, 5, -8, 0, 3.2, capa, pelaje); z.tubo(-8, 0, 1.2, -13, p * 1.5, 1, LEON); z.tubo(-13, p * 1.5, 1.6, -14, p * 1.5, 1.4, PELO); }
  for (const [x, y] of [[-9, -9], [-11.5, -8], [-7, -9.5]].slice(0, n === 1 ? 2 : 3)) z.tubo(-8, -4, .8, x, y, 1, n === 2 ? MARFIL : PIEDRA); // puntas de repuesto
  z.tubo(-8.4, -4.5, 2, -7.4, 4, 1.7, n === 3 ? ROJO : CUERO, (x, y) => Math.abs(y + 3) < .8 ? 2 : 0); // carcaj
  if (n > 1) for (const s of LADOS) z.tubo(1.5, s * 6, .7, 1.5, s * 9, .7, ROJO);   // pintura
  if (!q.suelta) jabalina(z, n, -14 + l, 21 + l, 8.6 + m * .5);
  z.tubo(-1, 6.8, 2.6, q.suelta ? 8 : 2 + l, q.suelta ? 5.5 : 8.4 + m * .5, 2.1, CLARA); // brazo que lanza
  z.tubo(.4, 0, 4.4, .8, 0, 4.4, CASTANO.map(() => CASTANO[0]));
  z.tubo(3, 0, 2.5, 4.2, 0, 1.8, CLARA);                             // cara
  z.tubo(0, 0, 3.8, .5, 0, 3.6, CASTANO);                            // pelo
  z.tubo(-3.6, 0, 1.4, -5.4, p * .6, 1, CASTANO); // coleta
  if (n === 2) for (const s of LADOS) z.tubo(-2, s * 2.4, .9, -8.5, s * 6, .9, s < 0 ? MARFIL : ROJO); // plumas
  if (n === 3) for (const s of LADOS) asta(z, s);                    // astas de ciervo
  z.tubo(1.8, -2.9, .8, 1.8, 2.9, .8, [GAMUZA, ROJO, MARFIL][n - 1]); // cinta
}, z => {
  z.con({ ang: .35, dx: 0, dy: 2 }, () => jabalina(z, n, -14, 21, 15));
  tumbado(z, 1, false, PIEL_LANCERO[n - 1]);
  if (n === 3) z.con({ dx: -11 }, () => LADOS.forEach(s => asta(z, s)));
  if (n === 2) z.tubo(-13, -3, .8, -13, 3, .8, ROJO);
}];
// Lanzapiedras: ancho y con los brazos al aire, con una honda y una bolsa llena de piedras
const PIEL_PIEDRAS = [TEJON, TEJON, MAMUT];
const raya = (x, y) => Math.abs(Math.abs(y) - 3.4) < .9 ? 3 : Math.abs(y) > 5.6 ? -1 : 0;
function honda(z, n, x, y, ang, cargada) {
  const l = cargada ? 9 : 10, X = x + Math.cos(ang) * l, Y = y + Math.sin(ang) * l, a = Math.sin(ang), b = -Math.cos(ang);
  for (const s of LADOS) z.tubo(x, y, .7, X + a * s * 1.6, Y + b * s * 1.6, .7, n === 3 ? ROJO : CUERO);
  z.tubo(X - a * 1.6, Y - b * 1.6, 1.3, X + a * 1.6, Y + b * 1.6, 1.3, CUERO);
  if (cargada) z.tubo(X, Y, 2.3 + n * .35, X + .5, Y, 2.3 + n * .35, PIEDRA);
  if (cargada && n === 3) z.tubo(X - 1, Y, .8, X + 1.5, Y, .8, ROJO);
}
const cuerno = (z, s) => { z.tubo(1, s * 3.2, 1.7, 5, s * 5.6, 1.4, MARFIL); z.tubo(5, s * 5.6, 1.3, 10.5, s * 4, .7, MARFIL); };
const lanzapiedras = n => [64, (z, p, q) => {
  const capa = PIEL_PIEDRAS[n - 1], m = -p * 1.2, mano = [q.suelta ? 8 : 4, 8.6 + m * .5];
  for (const s of LADOS) z.tubo(-1, s * 3.6, 2.2, 2.5 + p * s * 4.5, s * 3.6, 2.1, CLARA);
  z.tubo(0, -8, 3, 5.5, -7 - m, 2.4, CLARA);
  z.tubo(-.5, -7, 4.2, -.5, 7, 4.2, CLARA);                          // hombros
  z.tubo(-3, -4.4, 4.2, -3, 4.4, 4.2, capa, n === 2 ? raya : pelaje); // piel
  if (n === 3) for (const s of LADOS) z.tubo(-2.5, s * 7.5, 3, -1.5, s * 8.5, 2.6, MAMUT, pelaje);
  z.tubo(-7.5, -5.5, 3.6, -7, -4.5, 3.6, CUERO);                      // bolsa
  for (const [x, y] of [[-8.6, -6.8], [-6, -6.4], [-7.6, -4], [-5, -4]].slice(0, n + 1)) z.tubo(x, y, 1.5, x + .4, y, 1.5, PIEDRA);
  if (n > 1) for (const s of LADOS) for (const x of [1, 3]) z.tubo(x, s * 8, .7, x, s * 10.5, .7, n === 2 ? ROJO : MARFIL); // pintura
  z.tubo(-.5, 8, 3, ...mano, 2.4, CLARA);                            // brazo de la honda
  z.tubo(.4, 0, 4.6, .8, 0, 4.6, CASTANO.map(() => CASTANO[0]));
  z.tubo(3, 0, 2.6, 4.4, 0, 1.9, CLARA);                             // cara
  z.tubo(0, 0, 4, .6, 0, 3.8, CASTANO);                              // pelo
  if (n === 2) { z.tubo(-3.4, 0, 1.6, 1, 0, 1.2, MARFIL); }          // cresta de tejon
  if (n === 3) for (const s of LADOS) cuerno(z, s);                  // cuernos de bisonte
  z.tubo(1.8, -3, .9, 1.8, 3, .9, [TEJON, ROJO, MARFIL][n - 1]);     // cinta
  honda(z, n, ...mano, q.honda ?? .15 + p * .15, !q.suelta);
}, z => {
  honda(z, n, 4, 16, .3, true);
  tumbado(z, 1, false, PIEL_PIEDRAS[n - 1]);
  if (n === 3) z.con({ dx: -11 }, () => LADOS.forEach(s => cuerno(z, s)));
  if (n === 2) z.tubo(-13, -3, .8, -13, 3, .8, ROJO);
}];
// Hechicero: capa redonda y larga, pelo blanco y un baston con un cristal que brilla al atacar
const estrellas = (x, y) => (Math.round(x) * 3 + Math.round(y) * 5) % 17 === 0 ? 3 : 0;
function baston(z, n, x, y, brillo) {
  z.tubo(x - 17, y, 1, x, y, 1.1, n === 3 ? MARFIL : MADERA);
  for (const s of LADOS) z.tubo(x - 1, y, 1, x + 3, y + s * 2.8, .8, n === 1 ? MADERA : MARFIL); // horquilla
  if (n > 1) { z.tubo(x - 4, y, 1.4, x - 3, y, 1.4, ROJO); z.tubo(x - 4, y + 1, .8, x - 6.5, y + 3.4, .7, MARFIL); }
  if (brillo >= 0) z.tubo(x + 3, y, 1.8 + n * .25 + brillo, x + 3.4, y, 1.8 + n * .25 + brillo, brillo > 1 ? MAGIA.slice(1).concat([rgb('ffffff')]) : MAGIA);
}
const hechicero = n => [64, (z, p, q) => {
  const m = -p, l = q.lanza;
  for (const s of LADOS) z.tubo(-1, s * 3, 1.9, 2 + p * s * 3.6, s * 3, 1.8, CLARA);
  if (n === 3) for (const a of [-1.2, -.8, -.4, 0, .4, .8, 1.2]) z.tubo(-4, Math.sin(a) * 5, 1.4, -4 - Math.cos(a) * 9, Math.sin(a) * 12, 1.2, Math.round(a * 5) % 4 ? MAGIA : MARFIL); // abanico de plumas
  z.tubo(0, -6.4, 2.6, 5 + l * .5, -5.6 - m, 1.9, MORADO); z.tubo(5 + l * .5, -5.6 - m, 1.7, 6.5 + l * .5, -5.4 - m, 1.5, CLARA); // mano que conjura
  z.tubo(-1, -5.2, 4.4, -1, 5.2, 4.4, MORADO, n > 1 ? estrellas : pelaje);
  z.tubo(-3, 0, 6.6, -7, p * .8, 5, MORADO, n > 1 ? estrellas : pelaje); // capa
  if (n > 1) for (const y of [-6, -3.5, 3.5, 6]) z.tubo(-1, y, 1.1, .6, y, 1, MARFIL); // collar de colmillos
  baston(z, n, 13 + l, 8.4 + m * .5, q.brillo ?? 0);
  z.tubo(-.5, 6.6, 2.7, 3.4 + l, 8 + m * .5, 2, MORADO); z.tubo(3.4 + l, 8.2 + m * .5, 1.8, 4.4 + l, 8.4 + m * .5, 1.7, CLARA);
  z.tubo(.4, 0, 4.5, .8, 0, 4.5, MORADO.map(() => MORADO[0]));
  z.tubo(3, 0, 2.5, 4.4, 0, 1.8, CLARA); z.tubo(5, 0, 1.5, 6.6, p * .4, .9, CANAS); // cara y barba
  z.tubo(0, 0, 3.9, .5, 0, 3.7, CANAS);                              // pelo blanco
  if (n === 2) for (const s of LADOS) z.tubo(-1, s * 2.4, 1, -8, s * 6, .9, s < 0 ? MAGIA : MARFIL); // plumas
  if (n === 3) { z.tubo(-1.5, 0, 3.5, 3.6, 0, 2.3, MARFIL); for (const s of LADOS) { z.tubo(4, s * 1.8, .8, 7.5, s * 2.2, .6, MARFIL); z.punto(2.4, s * 1.8, MAGIA[2]); z.punto(1.4, s * 1.8, BORDE); } } // craneo de dientes de sable
  else z.tubo(1.8, -3, .8, 1.8, 3, .8, n === 1 ? MORADO : MAGIA);     // cinta
}, z => {
  z.con({ ang: .3, dy: 2 }, () => baston(z, n, 11, 15, 0));
  z.tubo(-4, 0, 8, 5, 0, 6.5, MORADO, n > 1 ? estrellas : pelaje);
  tumbado(z, 1, false, MORADO);
  z.tubo(-13, 0, 3.6, -13.4, 0, 3.6, CANAS); z.tubo(-7.6, 0, 1.6, -5.6, 0, 1, CANAS);
  if (n === 3) z.tubo(-17, -2, 2.6, -17, 1, 2.4, MARFIL);
  if (n === 2) z.tubo(-14, -3, .8, -14, 3, .8, MAGIA);
}];
const jinete = n => [80, (z, p, q) => {
  const cabeza = { ang: q.cab, px: 8, py: 0, dx: q.emb };
  z.tubo(-17, 0, 1.6, -22, p * 2, .9, MAMUT);
  for (const s of LADOS) { z.tubo(-11, s * 7.5, 3.4, -11 - p * s * 3, s * 8.6, 3.2, MAMUT); z.tubo(4, s * 7.5, 3.2, 5 + p * s * 3, s * 8.4, 3.1, MAMUT); }
  z.con(cabeza, () => {
  z.tubo(18, 0, 2.4, 23, p * 1.5, 1.7, MAMUT); z.tubo(23, p * 1.5, 1.7, 26, p * 3, 1.2, MAMUT);
  for (const s of LADOS) { // colmillos: crecen con la experiencia
    if (n === 1) z.tubo(15, s * 4, 1.4, 21, s * 5.5, .9, MARFIL);
    else { const l = n === 3 ? 1.25 : 1; z.tubo(15, s * 4, 1.4 * l, 21, s * 7 * l, 1.4 * l, MARFIL); z.tubo(21, s * 7 * l, 1.4 * l, 21 + 5 * l * l, s * 5, .9, MARFIL); }
    if (n === 3) { z.tubo(18, s * 6.2, 1.9, 19, s * 6.8, 1.9, ROJO); z.tubo(22.5, s * 8, 1.9, 23.2, s * 7.6, 1.8, ROJO); }
  }
  });
  z.tubo(-9, 0, 9.5, 3, 0, 8.6, MAMUT, pelaje);
  z.con(cabeza, () => {
  for (const s of LADOS) z.tubo(10, s * 5.5, 2.6, 7.5, s * 8.5 + p * .6, 2, MAMUT);
  z.tubo(11, 0, 6, 15.5, 0, 4.4, MAMUT, pelaje);
  if (n < 3) z.tubo(11.5, 0, 3, 13, 0, 2.6, MAMUT.slice(1).concat([rgb('b48058')]));
  else { z.tubo(10, 0, 4.4, 16.5, 0, 2.6, MARFIL); z.tubo(9.5, 0, .8, 17, 0, .8, ROJO); for (const s of LADOS) z.tubo(12.5, s * 2.4, .8, 13.5, s * 2.4, .8, PELO); } // testera de hueso
  });
  if (n === 1) z.tubo(-5, -5.6, 3.2, -5, 5.6, 3.2, CUERO, pelaje);
  else {
    const w = n === 3 ? 4.6 : 3.4;
    z.tubo(-5, -7.4, w, -5, 7.4, w, ROJO, (x, y) => Math.abs(Math.abs(y) - 5) < .6 ? 2 : 0); // manta
    for (const s of LADOS) for (const x of n === 3 ? [-9, -7, -5, -3, -1] : [-8, -5, -2]) z.punto(x, s * 9, MARFIL[3]);
    if (n === 3) { for (const x of [-16, -12.5]) z.tubo(x, -4.5, 1.3, x, 4.5, 1.3, MARFIL); }
  }
  const pt = n === 3 ? 21 : n === 2 ? 15 : 13;
  z.con({ dx: q.lanza }, () => {
  z.tubo(-10, 6.2, 1, pt - 4, 6.2, 1, MADERA); z.tubo(pt - 4, 6.2, 1.4 + n * .4, pt, 6.2, .6, PIEDRA); // lanza
  if (n === 3) z.tubo(pt - 6, 5, .9, pt - 6, 7.4, .9, ROJO);
  });
  z.tubo(-5, 4.5, 1.8, -1 + q.lanza * .6, 5.8, 1.5, CLARA); z.tubo(-5, -4.5, 1.8, 0, -3.6, 1.5, CLARA);
  z.tubo(-5, -4, 2.5, -5, 4, 2.5, CLARA);                           // jinete
  z.tubo(-6.8, -2.4, 2.3, -6.8, 2.4, 2.3, [CUERO, LOBO, OSO][n - 1], pelaje);
  if (n === 3) for (const s of LADOS) z.tubo(-5.5, s * 4.8, 2, -5, s * 5, 2, MARFIL);
  for (const a of [[], [-.4, .4], [-1, -.5, 0, .5, 1]][n - 1]) z.tubo(-6, Math.sin(a) * 2, .95, -4 - Math.cos(a) * 8, Math.sin(a) * 8, .9, Math.abs(a) === .5 ? ROJO : MARFIL); // plumas
  z.tubo(-3.8, 0, 3.8, -3.8, 0, 3.8, CASTANO.map(() => CASTANO[0]));
  z.tubo(-1.6, 0, 1.8, -1, 0, 1.6, CLARA);
  z.tubo(-4.2, 0, 3.3, -3.9, 0, 3, CASTANO);
}, z => { // mamut de lado y jinete en el suelo
  z.tubo(-18, -4, 1.6, -23, 1, .9, MAMUT);
  for (const [x, X] of [[-14, -22], [-8, -11], [3, 7], [8, 17]]) { z.tubo(x, 2, 3.6, X, 14, 3, MAMUT); z.tubo(X, 14.5, 2.6, X, 15.5, 2.6, MAMUT.map(c => c.map(v => v * .7 | 0))); }
  z.tubo(18, -2, 2.6, 25, 4, 1.8, MAMUT); z.tubo(25, 4, 1.8, 23, 10, 1.3, MAMUT);
  z.tubo(-9, -4, 10, 4, -4, 9.4, MAMUT, pelaje);
  if (n > 1) { z.tubo(-5, -11, 3 + n * .5, -5, 3, 3 + n * .5, ROJO, (x, y) => Math.abs(y - 2) < .7 ? 2 : 0); for (const x of [-8, -5, -2]) z.punto(x, 5, MARFIL[3]); }
  else z.tubo(-5, -10, 3.2, -5, 1, 3.2, CUERO, pelaje);
  z.tubo(12, -4, 6.4, 17, -3, 4.8, MAMUT, pelaje); z.tubo(9.5, -5, 3.4, 9, 0, 2.6, MAMUT);
  if (n === 3) z.tubo(15, -7, 2, 20, -5, 1.6, MARFIL);
  z.tubo(18, 1, 1.5, 24, -1, 1.5, MARFIL); if (n > 1) z.tubo(24, -1, 1.5, 28, -5, .9, MARFIL);
  z.punto(16, -3, BORDE); z.punto(17, -3, BORDE);
  z.con({ dx: 2, dy: -23, e: .78, ang: .15 }, () => tumbado(z, n, false));
}];
const UNIDADES = {
  guerrero_maza_1: guerrero(1), guerrero_maza_2: guerrero(2), guerrero_maza_3: guerrero(3),
  lancero_1: lancero(1), lancero_2: lancero(2), lancero_3: lancero(3),
  lanzapiedras_1: lanzapiedras(1), lanzapiedras_2: lanzapiedras(2), lanzapiedras_3: lanzapiedras(3),
  hechicero_1: hechicero(1), hechicero_2: hechicero(2), hechicero_3: hechicero(3),
  jinete_mamut_1: jinete(1), jinete_mamut_2: jinete(2), jinete_mamut_3: jinete(3),
  velocirraptor: [72, (z, p, q) => {
    const raya = (x) => Math.abs(((x + 40) % 4) - 2) < .7 ? -2 : 0;
    z.tubo(-7, 0, 2.6, -14, p * .8, 1.6, RAPTOR, raya); z.tubo(-14, p * .8, 1.6, -23, p * 3, .6, RAPTOR, raya);
    for (const s of LADOS) {
      const f = -1 + p * s * 4;
      z.tubo(-5, s * 3, 2.3, f, s * 6, 1.4, RAPTOR); z.tubo(f, s * 6, 1.3, f + 3, s * 6.4, 1, RAPTOR);
      for (const k of [-1, 1]) z.punto(f + 4.5, s * 6.4 + k, MARFIL[3]);
      const b = q.garras, bx = 5 + b * 5, by = s * (4.4 + b * 1.6); z.tubo(2, s * 2, 1.1, bx, by, .9, RAPTOR); for (const k of b ? [-1, 0, 1] : [0]) z.punto(bx + 1.5, by + k, MARFIL[3]);
    }
    z.tubo(-6, 0, 3.8, 1, 0, 3, RAPTOR, (x, y) => Math.abs(y) < 2.8 ? raya(x) : 0);
    z.con({ ang: q.cab, dx: q.emb }, () => {
  z.tubo(2, 0, 2.1, 9, -p * .7, 1.5, RAPTOR, raya);                // cuello
    const c = -p * .7;
    for (const s of LADOS) z.tubo(10.5, c, 1.1, 6, c + s * 3.2, .7, GOLA); // plumas de la nuca
    z.tubo(10, c, 1.1, 5, c, .8, GOLA);
    z.tubo(12, c, 3.2, 14, c, 2.6, RAPTOR); z.tubo(14, c, 2.2, 20, c, 1.3, RAPTOR); // cabeza
    for (const s of LADOS) { z.punto(13.5, Math.round(c) + s * 2, OJO); z.punto(14.5, Math.round(c) + s * 2, BORDE); z.punto(20, Math.round(c) + s, BORDE); }
});
    }, z => {
    const raya = (x) => Math.abs(((x + 40) % 4) - 2) < .7 ? -1 : 0;
    z.tubo(-8, -1, 2.6, -16, -3, 1.6, RAPTOR, raya); z.tubo(-16, -3, 1.6, -23, 2, .6, RAPTOR, raya);
    for (const [x, X] of [[-6, -13], [-2, 3]]) { z.tubo(x, 1, 2.5, X + 2, 7, 1.5, RAPTOR); z.tubo(X + 2, 7, 1.3, X, 12, 1, RAPTOR); z.tubo(X, 12, 1, X + 3, 13, .8, RAPTOR); z.punto(X + 4, 13, MARFIL[3]); }
    z.tubo(3, 1, 1.1, 6, 5, .9, RAPTOR); z.punto(7, 6, MARFIL[3]);
    z.tubo(-6, -1, 4.2, 2, -1, 3.2, RAPTOR, raya); z.tubo(-5, 1.6, 1.7, 2, 1.2, 1.3, RAPTOR.slice(2).concat([RAPTOR[3], GOLA[3]]));
    z.tubo(3, -1, 2.2, 10, -4, 1.5, RAPTOR); z.tubo(9, -5, 1, 4, -5.5, .7, GOLA); z.tubo(10, -5.5, 1, 6, -8, .7, GOLA);
    z.tubo(12, -4, 3, 14, -3.5, 2.4, RAPTOR); z.tubo(14, -3.5, 2, 20, -1.5, 1.2, RAPTOR);
    z.punto(13, -4, BORDE); z.punto(14, -4, BORDE);
  }],
  triceratops: [76, (z, p, q) => {
    const manchas = (x, y) => Math.sin(x * .9) * Math.sin(y * 1.1 + x * .3) > .62 ? -1 : 0;
    z.tubo(-15, 0, 4.4, -25, p * 2.5, 1, TRICE, manchas);
    for (const s of LADOS) { z.tubo(-11, s * 6.5, 3.2, -10 - p * s * 3, s * 8.6, 2.9, TRICE); z.tubo(2, s * 6, 2.9, 3 + p * s * 3, s * 8.4, 2.7, TRICE); for (const k of [-1, 1]) z.punto(6 + p * s * 3, s * 8.4 + k, MARFIL[2]); }
    z.tubo(-9, 0, 9, 1, 0, 7.4, TRICE, manchas);
    for (const x of [-15, -11, -7, -3]) z.tubo(x, 0, 1.3, x + 1.4, 0, .9, TRICE.slice(1).concat([rgb('b9b8cf')]));
    z.con({ ang: q.cab, px: 4, dx: q.emb }, () => {
  for (let a = -1.25; a <= 1.26; a += .417) z.tubo(8, Math.sin(a) * 7, 1.3, 8 - Math.cos(a) * 6, Math.sin(a) * 11, 1.2, MARFIL); // puas
    z.tubo(7.5, -5, 5.4, 7.5, 5, 5.4, GOLA, (x, y) => Math.abs(Math.hypot((x - 9) * 1.3, y) - 7.4) < .75 ? -2 : 0);               // gola
    z.tubo(11, 0, 4.8, 17, 0, 3, TRICE); z.tubo(18, 0, 2.3, 21, 0, 1.2, MARFIL.slice(0, 3).concat([MARFIL[2]]));
    for (const s of LADOS) { z.tubo(12, s * 3.4, 1.7, 22, s * 5.6, .7, MARFIL); z.punto(14, s * 2.4, OJO); }
    z.tubo(15.5, 0, 1.2, 18.5, 0, .7, MARFIL);
});
    }, z => {
    z.tubo(-15, -4, 4.6, -25, 0, 1, TRICE);
    for (const [x, X] of [[-13, -21], [-8, -10], [-1, 2], [4, 11]]) { z.tubo(x, 2, 3.4, X, 12, 2.7, TRICE); for (const k of [-1, 1]) z.punto(X + k, 14, MARFIL[2]); }
    z.tubo(-9, -4, 9.4, 2, -4, 8, TRICE, (x, y) => y > 1 ? 1 : 0);
    for (let a = -2.3; a <= .4; a += .45) z.tubo(9 + Math.cos(a) * 6, -4 + Math.sin(a) * 8, 1.3, 9 + Math.cos(a) * 9, -4 + Math.sin(a) * 11, 1, MARFIL);
    z.tubo(9, -8, 5.2, 9, -1, 5.2, GOLA, (x, y) => Math.abs(Math.hypot(x - 10, y + 4.5) - 6) < .8 ? -2 : 0);
    z.tubo(13, -3, 4.8, 19, 0, 3, TRICE); z.tubo(20, .5, 2.2, 23, 2, 1.2, MARFIL);
    z.tubo(15, -6, 1.7, 25, -9, .7, MARFIL); z.tubo(17, -5, 1.5, 27, -5, .7, MARFIL); z.tubo(20, -2, 1.2, 23, -3.5, .7, MARFIL);
    z.punto(16, -2, BORDE); z.punto(17, -2, BORDE);
  }],
};

// Animaciones. Cada fotograma: paso, giro del arma (g), cabeza, empuje, lanza, garras y movimiento del cuerpo.
const LUCHA = {
  guerrero: [[0, .4, 0, 0], [-.3, 1, -1, .12], [-.5, 1.5, -2, .22], [.6, -.1, 3, -.12], [1, -1, 4, -.25], [.4, -.5, 1, -.08]].map(([p, g, dx, ang], i) => ({ p, q: { g }, T: { dx, ang }, estela: i === 3 ? [1.3, .15] : i === 4 ? [.5, -.85] : null })),
  // Apunta, echa el brazo atras, suelta la jabalina en el cuarto fotograma y coge otra
  lancero: [[0, -1, 0, 0, 0], [-.3, -5, 0, -1, .12], [-.6, -8, 0, -3, .24], [.7, 0, 1, 3, -.22], [1, 0, 1, 4, -.28], [.3, -6, 0, 1, -.05]].map(([p, lanza, suelta, dx, ang]) => ({ p, q: { lanza, suelta }, T: { dx, ang } })),
  // Da una vuelta a la honda y suelta la piedra en el cuarto fotograma
  lanzapiedras: [[0, 1.2, 0, 0, 0], [-.3, 2.7, 0, -1, .1], [-.6, 4.4, 0, -2, .2], [.7, -.1, 1, 3, -.2], [1, .7, 1, 4, -.26], [.3, .4, 0, 1, -.05]].map(([p, honda, suelta, dx, ang]) => ({ p, q: { honda, suelta }, T: { dx, ang } })),
  // El cristal se carga y dispara en el cuarto fotograma (brillo -1: apagado)
  hechicero: [[0, 0, .4, 0], [-.2, -3, 1.2, -1], [-.3, -5, 2, -2], [.5, 4, 2.4, 2], [.6, 4, -1, 2], [.2, 1, -.4, 0]].map(([p, lanza, brillo, dx]) => ({ p, q: { lanza, brillo }, T: { dx } })),
  jinete: [[0, 0, 0, 0, 0], [-.4, -2, .12, -1, -3], [-.8, -4, .25, -2, -5], [.6, 3, -.05, 2, 4], [1, 5, -.3, 2, 6], [.4, 2, -.12, 0, 2]].map(([p, dx, cab, emb, lanza]) => ({ p, q: { cab, emb, lanza }, T: { dx } })),
  velocirraptor: [[0, 0, 0, 0, 0, 1], [-.5, -3, 0, -1, 0, .96], [-.8, -6, .1, -2, 0, .92], [.9, 5, -.1, 1, 1, 1.12], [1, 9, .22, 2, 1, 1.08], [.4, 4, 0, 0, .4, 1]].map(([p, dx, cab, emb, garras, e]) => ({ p, q: { cab, emb, garras }, T: { dx, e } })),
  triceratops: [[0, 0, 0, 0], [-.5, -3, .1, -1], [-1, -6, .2, -2], [.8, 4, 0, 2], [1, 8, -.28, 2], [.4, 4, -.1, 0]].map(([p, dx, cab, emb]) => ({ p, q: { cab, emb }, T: { dx } })),
};
const BLANCO = rgb('fff6e0'), GRANA = rgb('d8352a'), GRIS = rgb('4a4450');
const animaciones = nombre => ({
  caminar: [0, 1, 2, 3, 4, 5].map(i => ({ p: Math.sin(i / 3 * Math.PI) })),
  atacar: LUCHA[nombre.split('_')[0]],
  dano: [{ p: -.4, T: { dx: -3, ang: -.1 }, tinte: [BLANCO, .75] }, { p: -.7, T: { dx: -4, ang: -.14 }, tinte: [GRANA, .4] }, { p: -.2, T: { dx: -1, ang: -.05 } }],
  morir: [{ p: -.4, T: { dx: -3, ang: -.12 }, tinte: [BLANCO, .75] }, { p: -1, q: { g: .8, cab: .2 }, T: { dx: -4, ang: .2 }, tinte: [GRANA, .3] }, { p: 1, q: { g: 1.4, cab: .4 }, T: { dx: -4, dy: 2, ang: .42, e: .95 } }, { caido: 1 }, { caido: 1, tinte: [GRIS, .35] }, { caido: 1, tinte: [GRIS, .5], trama: 1 }],
});

function guarda(nombre, z) {
  const d = Buffer.alloc((z.w * 4 + 1) * z.h);
  for (let y = 0; y < z.h; y++) z.d.copy(d, y * (z.w * 4 + 1) + 1, y * z.w * 4, (y + 1) * z.w * 4);
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(z.w); cab.writeUInt32BE(z.h, 4); cab[8] = 8; cab[9] = 6;
  fs.writeFileSync(new URL(nombre, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
// Flecha con punta de hueso y dos plumas. El juego la orienta hacia el blanco.
const flecha = new Lienzo(32, 32);
flecha.tubo(-12, 0, .8, 8, 0, .8, MADERA);
flecha.tubo(7, 0, 2.2, 14, 0, .35, MARFIL);
for (const lado of LADOS) flecha.tubo(-6, 0, 1, -12, lado * 2.5, .8, MARFIL);
flecha.contorno();
guarda('flecha.png', flecha);
if (process.argv.includes('--solo-flecha')) process.exit(0);
const FOT = {}, ANIM = {};
for (const [nombre, [tam, dibuja, caido]] of Object.entries(UNIDADES)) {
  const hoja = new Lienzo(tam * 6, tam * 4); ANIM[nombre] = {};
  Object.entries(animaciones(nombre)).forEach(([anim, fotos], fila) => {
    ANIM[nombre][anim] = fotos.map((k, i) => {
      const z = new Lienzo(tam, tam), gira = k.caido && !/^(guerrero|lancero|lanzapiedras|hechicero)/.test(nombre); z.volteado = gira; const q = { g: 0, cab: 0, emb: 0, lanza: 0, garras: 0, ...k.q };
      z.con(gira ? { ang: -.22, dy: -2 } : k.T ?? {}, () => k.caido ? caido(z) : dibuja(z, k.p, q));
      if (k.tinte) z.tinte(...k.tinte);
      z.contorno();
      if (k.estela) z.con(k.T, () => { const [a, b] = k.estela; for (let u = 0; u <= 1; u += .012) for (let r = 21 - u * 3; r <= 22.5; r += .5) z.punto(Math.cos(a + (b - a) * u) * r, 8.6 + Math.sin(a + (b - a) * u) * r, u > .5 ? BLANCO : MARFIL[1]); });
      if (k.trama) z.trama();
      hoja.pega(z, i * tam, fila * tam); return z;
    });
  });
  FOT[nombre] = ANIM[nombre].caminar;
  guarda(nombre + '.png', hoja);
}
// Lo que vuela por el aire: el juego lo mueve desde la tropa hasta el enemigo
const vuela = new Lienzo(40, 40); jabalina(vuela, 1, -17, 17, 0); vuela.contorno(); guarda('jabalina.png', vuela);
const canto = new Lienzo(16, 16); canto.tubo(0, 0, 3.4, .8, 0, 3.2, PIEDRA); canto.contorno(); guarda('piedra.png', canto);
const orbe = new Lienzo(28, 28); orbe.tubo(-10, 0, .8, 3, 0, 3.4, MAGIA); orbe.tubo(3, 0, 4, 3.6, 0, 4, MAGIA.slice(1).concat([BLANCO])); orbe.contorno(); guarda('orbe.png', orbe);
// Laminas: cada unidad en grande y sus fotogramas
function lamina(archivo, filas) {
  const col = filas[0].length, lam = new Lienzo(600 * col, 500 * filas.length);
  filas.forEach((fila, j) => fila.forEach((n, i) => {
    const f = FOT[n], X = i * 600, Y = j * 500, t = f[0].w, fondo = /raptor|trice/.test(n) ? rgb('b08a57') : rgb('83994c');
    for (let y = 0; y < 500; y++) for (let x = 0; x < 600; x++) lam.pon(X + x, Y + y, x < 4 || y < 4 || x > 595 || y > 495 ? BORDE : fondo);
    const e = Math.floor(400 / t); lam.pega(f[0], X + (600 - t * e >> 1), Y + 5, e);
    f.slice(0, 4).forEach((z, k) => lam.pega(z, X + 20 + k * 140 + (140 - t * 2 >> 1), Y + 425 - t, 2));
  }));
  guarda(archivo, lam);
}
lamina('lamina_unidades.png', [['guerrero_maza_1', 'jinete_mamut_1'], ['velocirraptor', 'triceratops']]);
lamina('lamina_experiencia.png', [['guerrero_maza_1', 'guerrero_maza_2', 'guerrero_maza_3'], ['lancero_1', 'lancero_2', 'lancero_3'], ['lanzapiedras_1', 'lanzapiedras_2', 'lanzapiedras_3'], ['hechicero_1', 'hechicero_2', 'hechicero_3'], ['jinete_mamut_1', 'jinete_mamut_2', 'jinete_mamut_3']]);
// Escena: las unidades a su tamano real sobre la parte central del mapa, ampliada x4
const m = fs.readFileSync(new URL('../mapas/mapa_01.png', import.meta.url));
let q = 8; const idat = []; while (q < m.length) { const l = m.readUInt32BE(q); if (m.toString('latin1', q + 4, q + 8) === 'IDAT') idat.push(m.subarray(q + 8, q + 8 + l)); q += l + 12; }
const cr = zlib.inflateSync(Buffer.concat(idat)), mapa = new Lienzo(480, 270);
for (let y = 0; y < 270; y++) for (let x = 0; x < 480; x++) { const p = (y + 138) * (960 * 3 + 1) + 1 + (x + 215) * 3; mapa.pon(x, y, [cr[p], cr[p + 1], cr[p + 2]]); }
[['guerrero_maza_1', 250, 96, 0], ['guerrero_maza_2', 258, 126, 1], ['guerrero_maza_3', 250, 158, 3], ['jinete_mamut_1', 200, 95, 0], ['jinete_mamut_2', 196, 130, 1], ['jinete_mamut_3', 200, 165, 3],
 ['velocirraptor', 300, 100, 1, 1], ['velocirraptor', 318, 118, 3, 1], ['velocirraptor', 302, 136, 0, 1], ['triceratops', 304, 168, 1, 1]]
  .forEach(([n, x, y, f, esp]) => { const z = FOT[n][f]; mapa.sombra(z, x - z.w / 2, y - z.h / 2, esp); mapa.pega(z, x - z.w / 2, y - z.h / 2, 1, esp); });
const esc = new Lienzo(1920, 1080); esc.pega(mapa, 0, 0, 4); guarda('escena_prueba.png', esc);

// GIF para ver las animaciones. Una fila por unidad; columnas: caminar, atacar, recibir dano y morir.
function gif(archivo, nombres, e) {
  const lado = Math.max(...nombres.map(n => UNIDADES[n][0])), W = lado * 4 * e, H = lado * nombres.length * e, colores = [], indice = new Map();
  const color = c => { const k = c[0] << 16 | c[1] << 8 | c[2]; if (!indice.has(k)) { if (colores.length < 256) { indice.set(k, colores.length); colores.push(c); } else { let m = 0, md = 1e9; colores.forEach((o, i) => { const d = (o[0] - c[0]) ** 2 + (o[1] - c[1]) ** 2 + (o[2] - c[2]) ** 2; if (d < md) { md = d; m = i; } }); indice.set(k, m); } } return indice.get(k); };
  const bloques = [], MORIR = [-1, -1, 0, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 5, 5, -2, -2, -2, -2, -1, -1];
  for (let k = 0; k < 24; k++) {
    const z = new Lienzo(lado * 4, lado * nombres.length);
    nombres.forEach((n, j) => { for (let i = 0; i < 4; i++) {
      const A = ANIM[n], quieto = A.caminar[0], h = k % 12, fondo = rgb(i + j & 1 ? '7c9449' : '83994c'), t = quieto.w;
      for (let y = 0; y < lado; y++) for (let x = 0; x < lado; x++) z.pon(i * lado + x, j * lado + y, fondo);
      const foto = [A.caminar[k % 6], A.atacar[h - 3] ?? quieto, A.dano[h - 4] ?? quieto, MORIR[k] === -1 ? quieto : A.morir[MORIR[k]]][i];
      if (foto) z.pega(foto, i * lado + (lado - t >> 1), j * lado + (lado - t >> 1));
    } });
    const px = new Uint8Array(W * H);
    for (let y = 0; y < z.h; y++) for (let x = 0; x < z.w; x++) { const c = color(z.lee(x, y).slice(0, 3)); for (let v = 0; v < e; v++) px.fill(c, (y * e + v) * W + x * e, (y * e + v) * W + x * e + e); }
    // Compresion LZW del formato GIF
    const sale = []; let bits = 0, nb = 0, tam = 9, sig = 258, tabla = new Map(), pre = px[0];
    const emite = c => { bits |= c << nb; nb += tam; while (nb >= 8) { sale.push(bits & 255); bits >>>= 8; nb -= 8; } };
    emite(256);
    for (let i = 1; i < px.length; i++) {
      const clave = pre << 8 | px[i], ya = tabla.get(clave);
      if (ya !== undefined) { pre = ya; continue; }
      emite(pre);
      if (sig < 4096) { if (sig === 1 << tam) tam++; tabla.set(clave, sig++); } else { emite(256); tabla = new Map(); tam = 9; sig = 258; }
      pre = px[i];
    }
    emite(pre); if (sig === 1 << tam && tam < 12) tam++; emite(257); if (nb) sale.push(bits & 255);
    const cab = Buffer.from([0x21, 0xF9, 4, 4, 11, 0, 0, 0, 0x2C, 0, 0, 0, 0, W & 255, W >> 8, H & 255, H >> 8, 0, 8]);
    bloques.push(cab); for (let i = 0; i < sale.length; i += 255) { const s = sale.slice(i, i + 255); bloques.push(Buffer.from([s.length, ...s])); } bloques.push(Buffer.from([0]));
  }
  const paleta = Buffer.alloc(768); colores.forEach((c, i) => paleta.set(c, i * 3));
  fs.writeFileSync(new URL(archivo, import.meta.url), Buffer.concat([Buffer.from('GIF89a'), Buffer.from([W & 255, W >> 8, H & 255, H >> 8, 0xF7, 0, 0]), paleta, Buffer.from([0x21, 0xFF, 11]), Buffer.from('NETSCAPE2.0'), Buffer.from([3, 1, 0, 0, 0]), ...bloques, Buffer.from([0x3B])]));
}
gif('animaciones_guerrero.gif', ['guerrero_maza_1', 'guerrero_maza_2', 'guerrero_maza_3'], 4);
gif('animaciones_lancero.gif', ['lancero_1', 'lancero_2', 'lancero_3'], 4);
gif('animaciones_lanzapiedras.gif', ['lanzapiedras_1', 'lanzapiedras_2', 'lanzapiedras_3'], 4);
gif('animaciones_hechicero.gif', ['hechicero_1', 'hechicero_2', 'hechicero_3'], 4);
gif('animaciones_jinete.gif', ['jinete_mamut_1', 'jinete_mamut_2', 'jinete_mamut_3'], 4);
gif('animaciones_enemigos.gif', ['velocirraptor', 'triceratops'], 4);
