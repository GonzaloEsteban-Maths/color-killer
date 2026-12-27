// Dibuja los bocetos de edificios. Uso: node disenos/edificios/generar_edificios.js
// Vistos desde arriba, con la entrada a la derecha. Cada PNG ya lleva su sombra.
// Campamentos: 64x64 (ocupan unos 48). Edificio central: 88x88 (ocupa unos 72).
// central_hoguera_fuego.png es la hoguera animada: 6 columnas (fotogramas) y 3 filas (fuerte, debil y apagada).
import fs from 'node:fs';
import zlib from 'node:zlib';
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const pal = l => l.split(' ').map(rgb);
// Los mismos colores que las unidades
const CUERO = pal('5a3c26 7d5733 a07846 bf9a62'), MADERA = pal('4a2f1f 6b4529 8d6038 ad7f4e'), MARFIL = pal('9c8b6c cbbb94 e9dfbd fbf6e0');
const ROJO = pal('7a2420 a83428 cf4c35 e8714c'), MAMUT = pal('3a2420 573629 774b35 966545'), PIEDRA = pal('4b4a4c 6b6966 8f8c85 b7b3a7');
const LOBO = pal('55565e 7b7d84 a3a5a8 c9cac8'), OSO = pal('2e2024 4a3434 664a42 836254'), MORADO = pal('38344f 504d70 6e6c91 9291b0');
const PAJA = pal('8a6a34 b08d48 cfae62 e8cf8a'), BRASA = pal('8a2a1e d4502c f29a3c ffe27a'), MAGIA = pal('1f5a66 2f8f94 62c9b8 d2f7dc');
const PISADO = pal('86623c 94703f a07a4b'), HUECO = pal('1d1520 1d1520 2a1c22 2a1c22'), BORDE = rgb('1d1520');
const TAU = Math.PI * 2;
const azar = (a, b = 0) => { const h = Math.sin(a * 12.9898 + b * 78.233) * 43758.5453; return h - Math.floor(h); };
const pelaje = (x, y) => { const f = azar(Math.floor(x / 2), Math.round(y)); return f > .84 ? 1 : f < .16 ? -1 : 0; };
const vetas = (x, y) => azar(Math.round(y * 1.3), Math.floor(x / 7)) < .25 ? -1 : 0;

class Lienzo {
  constructor(w, h = w) { this.w = w; this.h = h; this.d = Buffer.alloc(w * h * 4); }
  pon(x, y, c, a = 255) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const p = (y * this.w + x) * 4; this.d.set(c, p); this.d[p + 3] = a; }
  lee(x, y) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return [0, 0, 0, 0]; const p = (y * this.w + x) * 4; return [...this.d.subarray(p, p + 4)]; }
  // Recorre los pixeles con el 0,0 en el centro
  todo(fn) { for (let j = 0; j < this.h; j++) for (let i = 0; i < this.w; i++) fn(i, j, i - this.w / 2 + .5, j - this.h / 2 + .5); }
  punto(x, y, c) { this.pon(Math.floor(x + this.w / 2), Math.floor(y + this.h / 2), c); }
  // Bulto alargado entre dos puntos, con luz de arriba a la izquierda
  tubo(x1, y1, r1, x2, y2, r2, col, dibujo) {
    const vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy || 1;
    this.todo((i, j, x, y) => {
      const t = Math.max(0, Math.min(1, ((x - x1) * vx + (y - y1) * vy) / l)), r = r1 + (r2 - r1) * t;
      const nx = (x - x1 - vx * t) / r, ny = (y - y1 - vy * t) / r, d = nx * nx + ny * ny;
      if (d > 1) return;
      const luz = -.45 * nx - .6 * ny + .62 * Math.sqrt(1 - d);
      const n = (luz > .78 ? 3 : luz > .38 ? 2 : luz > -.05 ? 1 : 0) + (dibujo ? dibujo(x, y) : 0);
      this.pon(i, j, col[Math.max(0, Math.min(3, n))]);
    });
  }
  // Tejado en punta visto desde arriba. pinta(a, t, x, y): devuelve un color propio o un cambio de tono
  cono(cx, cy, r, col, { borde = () => 1, sx = 1, sy = 1, pinta = () => 0 } = {}) {
    this.todo((i, j, X, Y) => {
      const x = (X - cx) / sx, y = (Y - cy) / sy, a = Math.atan2(y, x), t = Math.hypot(x, y) / (r * borde(a));
      if (t > 1) return;
      const luz = .54 - .46 * (Math.cos(a) * .6 + Math.sin(a) * .8) * Math.min(1, t * 2.5) - (t > .9 ? .16 : 0);
      const p = pinta(a, t, x, y); if (Array.isArray(p)) return this.pon(i, j, p);
      this.pon(i, j, col[Math.max(0, Math.min(3, Math.floor(luz * 4) + p))]);
    });
  }
  contorno() {
    const o = Buffer.from(this.d), hay = (x, y) => x >= 0 && y >= 0 && x < this.w && y < this.h && o[(y * this.w + x) * 4 + 3];
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (!hay(x, y) && (hay(x - 1, y) || hay(x + 1, y) || hay(x, y - 1) || hay(x, y + 1))) this.pon(x, y, BORDE);
  }
  // Pieza suelta: con contorno y con sombra sobre lo que tiene debajo
  pieza(fn, alto = 1) {
    const z = new Lienzo(this.w, this.h); fn(z); z.contorno();
    const dx = 1 + alto, dy = 2 + alto;
    for (let y = 0; y < z.h; y++) for (let x = 0; x < z.w; x++) if (z.lee(x, y)[3]) {
      const c = this.lee(x + dx, y + dy);
      if (c[3] === 255) this.pon(x + dx, y + dy, [c[0] * .62, c[1] * .66, c[2] * .76].map(Math.round));
      else this.pon(x + dx, y + dy, [20, 15, 38], 90);
    }
    this.pega(z, 0, 0);
  }
  // Suelo pisado, con el borde deshecho para que se funda con el mapa
  suelo(r, col = PISADO) {
    this.todo((i, j, x, y) => {
      const a = Math.atan2(y, x), d = Math.hypot(x, y) / (r * (.95 + .05 * Math.sin(a * 5 + 1) + .03 * Math.sin(a * 9)));
      if (d > 1 || d > .9 && (i + j & 1)) return;
      const f = azar(i >> 1, j >> 1); this.pon(i, j, col[f > .8 ? 2 : f < .25 ? 0 : 1]);
    });
  }
  pega(o, X, Y, e = 1) {
    for (let y = 0; y < o.h * e; y++) for (let x = 0; x < o.w * e; x++) {
      const c = o.lee(x / e | 0, y / e | 0); if (!c[3]) continue;
      if (c[3] === 255) this.pon(X + x, Y + y, c.slice(0, 3));
      else { const b = this.lee(X + x, Y + y), k = c[3] / 255; if (b[3]) this.pon(X + x, Y + y, [0, 1, 2].map(q => Math.round(b[q] * (1 - k) + c[q] * k))); else this.pon(X + x, Y + y, c.slice(0, 3), c[3]); }
    }
  }
}

// ---- Piezas que se repiten ----
// Choza redonda de pieles cosidas, con palos asomando en la punta y puerta a la derecha
function choza(z, cx, cy, r, col, { gajos = 8, pinta = () => 0, palos = 6, puerta = true } = {}) {
  z.pieza(p => { // puntas de los palos por debajo de las pieles
    for (let i = 0; i < gajos; i++) { const a = (i + .5) * TAU / gajos; p.tubo(cx, cy, 1, cx + Math.cos(a) * (r + 1.5), cy + Math.sin(a) * (r + 1.5), 1.1, MADERA); }
  }, 1);
  z.pieza(p => {
    p.cono(cx, cy, r, col, {
      borde: a => .97 + .04 * Math.cos(a * gajos + Math.PI),
      pinta: (a, t, x, y) => {
        const c = pinta(a, t, x, y); if (c) return c;
        const g = ((a / TAU * gajos) % 1 + 1) % 1, lado = Math.min(g, 1 - g) * TAU / gajos * t * r;
        return lado < .55 && t > .2 ? -1 : pelaje(x, y) * (azar(x | 0, y | 0) > .45 ? 1 : 0);
      },
    });
    if (puerta) { p.tubo(cx + r * .62, cy, 1.6, cx + r * .98, cy, 3.8, HUECO); for (const s of [-1, 1]) p.tubo(cx + r * .55, cy + s * 1.2, 1, cx + r, cy + s * 5, 1.5, col.slice(1).concat([col[3]])); }
  }, 3);
  z.pieza(p => {
    for (let i = 0; i < palos; i++) { const a = i * TAU / palos + .3; p.tubo(cx, cy, 1, cx + Math.cos(a) * r * .3, cy + Math.sin(a) * r * .3, .9, MADERA); }
    p.tubo(cx, cy, 1.7, cx, cy, 1.7, HUECO);
  }, 1);
}
// fase: momento de la animacion, de 0 a TAU. estado: 0 fuerte, 1 debil, 2 apagada
function hoguera(z, cx, cy, r, col = BRASA, fase = 0, estado = 0) {
  const n = r > 8 ? 13 : 9, piedra = (p, i) => { const a = i * TAU / n; roca(p, cx + Math.cos(a) * r, cy + Math.sin(a) * r, r * .25 + .5 + azar(i, r) * .6); };
  if (r > 8) for (let i = 0; i < n; i++) z.pieza(p => piedra(p, i), 0);
  else z.pieza(p => { for (let i = 0; i < n; i++) piedra(p, i); }, 0);
  z.todo((i, j, x, y) => { if (Math.hypot(x - cx, y - cy) < r * .8) z.pon(i, j, HUECO[2]); });
  for (let i = 0; i < 5; i++) { const a = i * TAU / 5 + .4; z.tubo(cx, cy, r * .13 + .4, cx + Math.cos(a) * r * .72, cy + Math.sin(a) * r * .72, r * .13 + .4, estado ? OSO : MADERA); }
  if (estado) z.todo((i, j, x, y) => { // ceniza, y brasas que laten si aun queda fuego
    if (Math.hypot(x - cx, y - cy) > r * .74) return; const q = azar(i, j);
    if (q > .86) z.pon(i, j, LOBO[q > .93 ? 1 : 0]); else if (estado === 1 && q < .12) z.pon(i, j, BRASA[Math.sin(fase + q * 90) > 0 ? 1 : 0]);
  });
  // llamas: de fuera adentro, cada vez mas claras
  const fuerza = [1, .6, 0][estado];
  if (fuerza) [.74, .56, .38, .2].forEach((k, n) => z.todo((i, j, x, y) => {
    x -= cx; y -= cy; const a = Math.atan2(y, x), late = fase + n * .9;
    const punta = .22 * Math.sin(a * 5 + n * 1.3 + .7 * Math.sin(late)) * (1 + .35 * Math.cos(late)) + .11 * Math.sin(a * 8 - n) * Math.cos(fase + n) + .07 * Math.sin(a * 3 - 1 + fase);
    if (Math.hypot(x, y) < r * k * fuerza * (1 + punta)) z.pon(i, j, col[n]);
  }));
}
const lanza = (p, x1, y1, x2, y2) => { const l = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / l, uy = (y2 - y1) / l; p.tubo(x1, y1, .9, x2, y2, .9, MADERA); p.tubo(x2, y2, 1.7, x2 + ux * 4, y2 + uy * 4, .6, PIEDRA); p.tubo(x2 - ux * 2, y2 - uy * 2, 1, x2 - ux * 2, y2 - uy * 2, 1, ROJO); };
const maza = (p, x1, y1, x2, y2) => { p.tubo(x1, y1, 1.1, x2, y2, 1.4, MADERA); p.tubo(x2, y2, 2.2, x2 + (x2 - x1) * .35, y2 + (y2 - y1) * .35, 2.9, MADERA); };
const roca = (p, x, y, r) => p.tubo(x - r * .2, y, r, x + r * .2, y, r * .92, PIEDRA);
// Colmillo curvo que pasa por tres puntos
function colmillo(p, a, b, c, g) { for (let t = 0; t < 1; t += .1) { const q = u => [0, 1].map(k => (1 - u) ** 2 * a[k] + 2 * u * (1 - u) * b[k] + u * u * c[k]); const [x1, y1] = q(t), [x2, y2] = q(t + .1); p.tubo(x1, y1, g * (1 - t * .7), x2, y2, g * (1 - (t + .1) * .7), MARFIL); } }
function craneoMamut(p, x, y, e = 1) { // mira a la derecha
  for (const s of [-1, 1]) colmillo(p, [x + 3 * e, y + s * 3 * e], [x + 11 * e, y + s * 10 * e], [x + 15 * e, y + s * 2.5 * e], 1.9 * e);
  p.tubo(x - 2 * e, y, 5 * e, x + 4 * e, y, 3.2 * e, MARFIL);
  for (const s of [-1, 1]) p.tubo(x + 1.5 * e, y + s * 2.4 * e, 1.1 * e, x + 2.4 * e, y + s * 2.2 * e, 1 * e, HUECO);
}

const EDIFICIOS = {
  campamento_guerreros: [64, z => {
    z.suelo(27);
    choza(z, -5, -3, 17.5, CUERO, { pinta: (a, t) => t > .66 && t < .76 ? ROJO[a > -2.6 && a < .6 ? 2 : 1] : 0 });
    z.pieza(p => { maza(p, -19, 20, -9, 17); maza(p, -8, 22, -16, 14.5); }, 0);         // mazas cruzadas
    z.pieza(p => { p.tubo(5, 19, 4.2, 5, 19, 4.2, MADERA, (x, y) => { const d = Math.hypot(x - 5, y - 19); return d > 2 && d < 2.9 ? -1 : d < 1 ? -1 : 1; }); }, 1); // tocon de entrenar
    z.pieza(p => maza(p, 15, 14, 8, 17.5), 1);
    hoguera(z, 19, -2, 4.2);
  }],
  campamento_lanceros: [64, z => {
    z.suelo(27);
    // tienda alargada a dos aguas
    z.pieza(p => { for (const x of [-20, -9, 2, 12]) p.tubo(x, -19, 1.1, x, 9, 1.1, MADERA); }, 1);
    z.pieza(p => {
      p.todo((i, j, x, y) => {
        const v = (y + 5) / 12.5, u = (x + 4) / 18.5; if (Math.abs(v) > 1 - .06 * Math.abs(Math.sin(x * .28)) || Math.abs(u) > 1 - .05 * Math.abs(v)) return;
        let n = v < 0 ? 2 : 1; if (Math.abs(v) > .82) n--; if (v > -.2 && v < 0) n++;
        if (Math.abs(((x + 60) % 9.3) - 4.6) < .5) n--;
        const zig = Math.abs(((x + 60) % 6) - 3); if (Math.abs(Math.abs(v) * 12.5 - 5.2 - zig) < .75) return p.pon(i, j, MARFIL[v < 0 ? 3 : 1]);
        p.pon(i, j, CUERO[Math.max(0, Math.min(3, n + (pelaje(x, y) > 0 ? 1 : 0)))]);
      });
    }, 3);
    z.pieza(p => p.tubo(-23.5, -5, 1, 16, -5, 1, MADERA), 1);
    // armero: lanzas apoyadas en dos troncos
    z.pieza(p => { p.tubo(-15, 13, 1.3, -15, 24, 1.3, MADERA); p.tubo(1, 13, 1.3, 1, 24, 1.3, MADERA); }, 0);
    z.pieza(p => { for (let i = 0; i < 3; i++) lanza(p, -19, 14.5 + i * 4, 5 + i % 2 * 2, 14.5 + i * 4); }, 1);
    // piel tensada para practicar la punteria
    z.pieza(p => { for (const [a, b, c, d] of [[16, 9, 25, 9], [16, 20, 25, 20], [16, 9, 16, 20], [25, 9, 25, 20]]) p.tubo(a, b, 1, c, d, 1, MADERA); p.tubo(20.5, 13, 3.3, 20.5, 16, 3.3, LOBO); p.tubo(20.5, 14.5, 1.4, 20.5, 14.5, 1.4, ROJO); }, 1);
  }],
  campamento_lanzapiedras: [64, z => {
    z.suelo(27);
    // parapeto redondo de rocas, abierto a la derecha
    for (let i = 0; i < 15; i++) { const a = .62 + i * (TAU - 1.24) / 14; z.pieza(p => roca(p, -3 + Math.cos(a) * 20.5, Math.sin(a) * 20.5, 3.7 + azar(i, 3) * 1.1), 1); }
    // toldo de pieles de lobo
    z.pieza(p => { for (const [x, y] of [[-17, -12], [1, -13], [-18, 5], [0, 4]]) p.tubo(-8, -4, 1, x, y, 1.1, MADERA); }, 1);
    z.pieza(p => p.cono(-8.5, -4, 11.5, LOBO, { borde: a => .86 + .1 * Math.cos(a * 4 + Math.PI), pinta: (a, t, x, y) => { const g = Math.abs(Math.sin(a * 2 + .1)) * t * 11.5; return g < .7 ? -1 : t < .16 ? ROJO[2] : pelaje(x, y) > 0 ? 1 : 0; } }), 3);
    // monton de piedras redondas listas para lanzar
    for (const [x, y, r] of [[-7, 12, 3], [-1.5, 13.5, 3], [-4.5, 9, 2.8], [1, 9.2, 2.7], [-3, 11.4, 2.9]]) z.pieza(p => roca(p, x, y, r), 0);
    // honda gigante: horquilla de tronco con correa
    z.pieza(p => { p.tubo(7, 0, 1.8, 17, 0, 2, MADERA); for (const s of [-1, 1]) { p.tubo(17, 0, 2, 20, s * 8, 1.8, MADERA); p.tubo(20, s * 8, 1.8, 25, s * 9, 1.6, MADERA); } }, 1);
    z.pieza(p => { for (const s of [-1, 1]) p.tubo(24, s * 9, .8, 8, s * 1.5, .8, ROJO); roca(p, 7, 0, 3); }, 1);
  }],
  campamento_hechiceros: [64, z => {
    z.suelo(27);
    choza(z, -6, -4, 16.5, MORADO, { gajos: 7, pinta: (a, t, x, y) => { // espiral pintada
      const e = ((t * 16.5 / 5.2 - a / TAU) % 1 + 1) % 1; if (t > .3 && t < .86 && e < .24) return MARFIL[Math.cos(a) * .6 + Math.sin(a) * .8 < .1 ? 3 : 1]; return 0; } });
    z.pieza(p => { for (const s of [-1, 1]) { const y = -4 + s * 9; p.tubo(11, y, 1.2, 13, y, 1.2, MADERA); p.tubo(13, y, 2.1, 15.5, y, 1.4, MARFIL); p.punto(14, y - 1, BORDE); p.punto(14, y + 1, BORDE); } }, 1); // calaveras en la entrada
    // circulo de piedras con fuego magico
    for (let i = 0; i < 9; i++) { const a = i * TAU / 9; z.pieza(p => roca(p, 10 + Math.cos(a) * 9.5, 15 + Math.sin(a) * 8, i % 3 ? 1.5 : 2.2), 0); }
    hoguera(z, 10, 15, 4.4, MAGIA);
    // hierbas y cuencos
    for (const [x, y, c] of [[-13, 18, MAGIA], [-7, 21, ROJO]]) z.pieza(p => { p.tubo(x, y, 2.8, x, y, 2.8, CUERO); p.tubo(x, y, 1.5, x, y, 1.5, c); }, 0);
  }],
  campamento_jinetes: [64, z => {
    z.suelo(28);
    z.todo((i, j, x, y) => { const d = Math.hypot(x + 2, y) + azar(i, j) * 5; if (d < 21 && azar(i >> 2, j) > .3) z.pon(i, j, PAJA[azar(i >> 2, j, 2) > .75 ? 2 : azar(i >> 1, j) > .5 ? 1 : 0]); }); // paja
    // cerca de troncos, abierta a la derecha
    z.pieza(p => { for (let i = 0; i < 9; i++) { const f = k => .62 + k * (TAU - 1.24) / 9, a = f(i), b = f(i + 1); p.tubo(-2 + Math.cos(a) * 24, Math.sin(a) * 24, 1.5, -2 + Math.cos(b) * 24, Math.sin(b) * 24, 1.5, MADERA, vetas); } }, 2);
    for (let i = 0; i < 10; i++) { const a = .62 + i * (TAU - 1.24) / 9; z.pieza(p => p.tubo(-2 + Math.cos(a) * 24, Math.sin(a) * 24, 2.3, -2 + Math.cos(a) * 24, Math.sin(a) * 24, 2.3, MADERA.slice(1).concat([PAJA[2]])), 1); }
    // puerta de colmillos
    z.pieza(p => { for (const s of [-1, 1]) colmillo(p, [16, s * 15], [29, s * 15], [28, s * 4], 2.4); for (const s of [-1, 1]) p.tubo(20.5, s * 14.2, 2.5, 21.5, s * 14.2, 2.5, ROJO); }, 2);
    // cobertizo de piel de mamut
    z.pieza(p => p.cono(-10, -9, 12, MAMUT, { sy: .82, borde: a => .92 + .07 * Math.cos(a * 6), pinta: (a, t, x, y) => t > .3 && t < .42 ? ROJO[2] : Math.abs(Math.sin(a * 3)) * t * 12 < .6 ? -1 : pelaje(x, y) }), 3);
    // comida y abrevadero
    z.pieza(p => { p.tubo(-12, 11, 5, -9, 12, 4.6, PAJA, (x, y) => pelaje(x * 2, y)); }, 1);
    z.pieza(p => { p.tubo(1, 14.5, 2.8, 8, 14, 2.8, MADERA); p.tubo(1.5, 14.5, 1.4, 7.5, 14, 1.4, pal('2f6478 3a788a 4b8f9c 78b3b3')); }, 1);
    z.pieza(p => p.tubo(5, -11, 2.5, 5, -6, 2.5, ROJO, (x, y) => Math.abs(y + 8.5) < .7 ? 2 : 0), 1); // manta de montar
  }],
  central_hoguera: [88, (z, fase = 0, estado = 0) => {
    z.suelo(39);
    // piedras altas pintadas alrededor
    for (let i = 0; i < 12; i++) { const a = (i + .5) * TAU / 12, x = Math.cos(a) * 33, y = Math.sin(a) * 33; z.pieza(p => { roca(p, x, y, i % 3 === 1 ? 5 : 3.8); if (i % 3 === 1) p.tubo(x - 1, y - 1, 1.3, x + .6, y + .6, 1.3, ROJO); }, 2); }
    // troncos para sentarse
    for (let i = 0; i < 4; i++) { const a = i * TAU / 4 + TAU / 8, X = Math.cos(a) * 23, Y = Math.sin(a) * 23, u = -Math.sin(a) * 6.5, v = Math.cos(a) * 6.5; z.pieza(p => { p.tubo(X - u, Y - v, 2.7, X + u, Y + v, 2.7, MADERA, vetas); p.tubo(X, Y, 3, X + u * .1, Y + v * .1, 3, [CUERO, LOBO, ROJO, OSO][i]); }, 1); }
    // totems con calavera en los cuatro lados
    for (let i = 0; i < 4; i++) { const a = i * TAU / 4, x = Math.cos(a) * 25, y = Math.sin(a) * 25; z.pieza(p => { for (const s of [-1, -.5, .5, 1]) p.tubo(x, y, 1, x - Math.cos(a + s) * 6, y - Math.sin(a + s) * 6, 1, Math.abs(s) === 1 ? ROJO : MARFIL); p.tubo(x, y, 2.8, x + Math.cos(a) * 2.5, y + Math.sin(a) * 2.5, 2, MARFIL); for (const s of [-1.4, 1.4]) p.punto(x + Math.cos(a) * 1.5 - Math.sin(a) * s, y + Math.sin(a) * 1.5 + Math.cos(a) * s, BORDE); }, 2); }
    hoguera(z, 0, 0, 14, BRASA, fase, estado);
    const paso = fase / TAU;
    if (estado < 2) for (let i = 0; i < (estado ? 3 : 8); i++) { // chispas que salen volando
      const t = (paso + azar(i, 5)) % 1, a = azar(i, 9) * TAU, d = 4 + t * (estado ? 9 : 17); if (t < .85) z.punto(Math.cos(a + t * .6) * d + t * 2, Math.sin(a + t * .6) * d - t * 4, BRASA[t < .35 ? 3 : t < .6 ? 2 : 1]);
    } else for (let i = 0; i < 3; i++) { // humo que se va con el viento
      const t = (paso + i) / 3, X = t * 13, Y = -t * 21 + Math.sin(t * 5) * 2, R = 2.2 + t * 4.2;
      z.todo((u, v, x, y) => { if (Math.hypot(x - X, y - Y) > R || t > .45 && (u + v & 1) || t > .8 && (u & 1)) return; const b = z.lee(u, v), h = LOBO[y - Y + x - X < -R * .1 ? 3 : 2]; if (b[3]) z.pon(u, v, [0, 1, 2].map(q => Math.round(b[q] * .3 + h[q] * .7))); });
    }
  }],
  central_choza: [88, z => {
    z.suelo(39);
    choza(z, -3, 0, 27, MAMUT, { gajos: 10, palos: 8, puerta: false, pinta: (a, t) => { const o = .7 + .05 * Math.sin(a * 10); return t > o && t < o + .07 ? ROJO[Math.cos(a) * .6 + Math.sin(a) * .8 < .1 ? 2 : 1] : 0; } });
    // pared baja de huesos
    for (let i = 0; i < 20; i++) { const a = .3 + i * (TAU - .6) / 19, x = -3 + Math.cos(a) * 30, y = Math.sin(a) * 30; z.pieza(p => { const u = -Math.sin(a) * 2.6, v = Math.cos(a) * 2.6; p.tubo(x - u, y - v, 2.7, x + u, y + v, 2.2, MARFIL); }, 0); }
    // colmillos que sujetan las pieles
    for (let i = 0; i < 8; i++) { const a = (i + .5) * TAU / 8; if (Math.abs(Math.sin(a)) < .5 && Math.cos(a) > 0) continue; const q = (r, g) => [-3 + Math.cos(a + g) * r, Math.sin(a + g) * r]; z.pieza(p => colmillo(p, q(29, 0), q(21, .22), q(11, 0), 2.3), 1); }
    // entrada con craneo de mamut
    z.pieza(p => { p.tubo(14, 0, 4, 25, 0, 6.5, HUECO); for (const s of [-1, 1]) p.tubo(12, s * 3, 1.5, 27, s * 8, 2.2, OSO); }, 1);
    z.pieza(p => craneoMamut(p, 15, 0, 1.15), 2);
    for (const s of [-1, 1]) hoguera(z, 32, s * 17, 3.8);
  }],
};

// ---- Archivos ----
function guarda(nombre, z) {
  const d = Buffer.alloc((z.w * 4 + 1) * z.h);
  for (let y = 0; y < z.h; y++) z.d.copy(d, y * (z.w * 4 + 1) + 1, y * z.w * 4, (y + 1) * z.w * 4);
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(z.w); cab.writeUInt32BE(z.h, 4); cab[8] = 8; cab[9] = 6;
  fs.writeFileSync(new URL(nombre, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
// Lee un PNG de los que crean nuestros programas (sin filtros)
function abre(ruta) {
  const m = fs.readFileSync(new URL(ruta, import.meta.url)), w = m.readUInt32BE(16), h = m.readUInt32BE(20), n = m[25] === 6 ? 4 : 3, idat = [];
  for (let q = 8; q < m.length;) { const l = m.readUInt32BE(q); if (m.toString('latin1', q + 4, q + 8) === 'IDAT') idat.push(m.subarray(q + 8, q + 8 + l)); q += l + 12; }
  const c = zlib.inflateSync(Buffer.concat(idat)), z = new Lienzo(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const p = y * (w * n + 1) + 1 + x * n; z.pon(x, y, [c[p], c[p + 1], c[p + 2]], n === 4 ? c[p + 3] : 255); }
  return z;
}
const DIB = {};
for (const [nombre, [tam, dibuja]] of Object.entries(EDIFICIOS)) { const z = new Lienzo(tam); dibuja(z); DIB[nombre] = z; guarda(nombre + '.png', z); }

function lamina(archivo, nombres, lado, e) {
  const lam = new Lienzo(lado * nombres.length, lado);
  nombres.forEach((n, i) => {
    for (let y = 0; y < lado; y++) for (let x = 0; x < lado; x++) lam.pon(i * lado + x, y, x < 3 || y < 3 || x > lado - 4 || y > lado - 4 ? BORDE : rgb('b08a57'));
    const z = DIB[n]; lam.pega(z, i * lado + (lado - z.w * e >> 1), lado - z.h * e >> 1, e);
  });
  guarda(archivo, lam);
}
lamina('lamina_campamentos.png', ['campamento_guerreros', 'campamento_lanceros', 'campamento_lanzapiedras', 'campamento_hechiceros', 'campamento_jinetes'], 400, 6);
lamina('lamina_central.png', ['central_hoguera', 'central_choza'], 640, 7);

// Poblado de ejemplo sobre el mapa, a tamano real y ampliado x4
const mapa = abre('../mapas/mapa_01.png');
function escena(archivo, central) {
  const v = new Lienzo(480, 270), X0 = 190, Y0 = 141;
  for (let y = 0; y < 270; y++) for (let x = 0; x < 480; x++) v.pon(x, y, mapa.lee(x + X0, y + Y0).slice(0, 3));
  for (const [n, x, y] of [[central, 430, 276], ['campamento_guerreros', 482, 238], ['campamento_lanceros', 420, 215], ['campamento_hechiceros', 362, 248], ['campamento_lanzapiedras', 488, 306], ['campamento_jinetes', 376, 316]]) v.pega(DIB[n], x - X0 - DIB[n].w / 2, y - Y0 - DIB[n].h / 2);
  for (const [n, t, x, y] of [['guerrero_maza_1', 64, 545, 240], ['guerrero_maza_1', 64, 545, 272], ['jinete_mamut_1', 80, 560, 312]]) {
    const hoja = abre(`../unidades/${n}.png`), u = new Lienzo(t);
    for (let j = 0; j < t; j++) for (let i = 0; i < t; i++) { const c = hoja.lee(i, j); if (c[3]) u.pon(i, j, c.slice(0, 3)); }
    const X = x - X0 - t / 2, Y = y - Y0 - t / 2;
    u.todo((i, j) => { if (u.lee(i, j)[3]) { const c = v.lee(X + i + 2, Y + j + 3); v.pon(X + i + 2, Y + j + 3, [c[0] * .62, c[1] * .66, c[2] * .76].map(Math.round)); } });
    v.pega(u, X, Y);
  }
  const g = new Lienzo(1920, 1080); g.pega(v, 0, 0, 4); guarda(archivo, g);
}
escena('escena_hoguera.png', 'central_hoguera'); escena('escena_choza.png', 'central_choza');

// ---- Hoguera animada ----
const FASES = [0, 1, 2, 3, 4, 5].map(i => i * TAU / 6);
const FUEGO = [0, 1, 2].map(estado => FASES.map(fase => { const z = new Lienzo(88); EDIFICIOS.central_hoguera[1](z, fase, estado); return z; }));
const hojaFuego = new Lienzo(88 * 6, 88 * 3);
FUEGO.forEach((fotos, y) => fotos.forEach((z, x) => hojaFuego.pega(z, x * 88, y * 88)));
guarda('central_hoguera_fuego.png', hojaFuego);

// GIF en bucle, para ver la animacion. pausa: centesimas de segundo por fotograma
function gif(archivo, fotos, e, pausa) {
  const W = fotos[0].w * e, H = fotos[0].h * e, colores = [], indice = new Map(), bloques = [];
  const color = c => { const k = c[0] << 16 | c[1] << 8 | c[2]; if (!indice.has(k)) { if (colores.length < 256) { indice.set(k, colores.length); colores.push(c); } else { let m = 0, md = 1e9; colores.forEach((o, i) => { const d = (o[0] - c[0]) ** 2 + (o[1] - c[1]) ** 2 + (o[2] - c[2]) ** 2; if (d < md) { md = d; m = i; } }); indice.set(k, m); } } return indice.get(k); };
  for (const z of fotos) {
    const px = new Uint8Array(W * H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) px[y * W + x] = color(z.lee(x / e | 0, y / e | 0).slice(0, 3));
    const sale = []; let bits = 0, nb = 0, tam = 9, sig = 258, tabla = new Map(), pre = px[0]; // compresion LZW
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
    bloques.push(Buffer.from([0x21, 0xF9, 4, 4, pausa, 0, 0, 0, 0x2C, 0, 0, 0, 0, W & 255, W >> 8, H & 255, H >> 8, 0, 8]));
    for (let i = 0; i < sale.length; i += 255) { const t = sale.slice(i, i + 255); bloques.push(Buffer.from([t.length, ...t])); }
    bloques.push(Buffer.from([0]));
  }
  const paleta = Buffer.alloc(768); colores.forEach((c, i) => paleta.set(c, i * 3));
  fs.writeFileSync(new URL(archivo, import.meta.url), Buffer.concat([Buffer.from('GIF89a'), Buffer.from([W & 255, W >> 8, H & 255, H >> 8, 0xF7, 0, 0]), paleta, Buffer.from([0x21, 0xFF, 11]), Buffer.from('NETSCAPE2.0'), Buffer.from([3, 1, 0, 0, 0]), ...bloques, Buffer.from([0x3B])]));
}
// Los tres estados, uno al lado del otro
gif('animacion_hoguera.gif', FASES.map((_, k) => {
  const z = new Lienzo(88 * 3, 88); z.todo((i, j) => z.pon(i, j, rgb('b08a57')));
  FUEGO.forEach((fotos, i) => z.pega(fotos[k], i * 88, 0)); return z;
}), 5, 12);
