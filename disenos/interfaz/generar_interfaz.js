// Dibuja los iconos y los retratos de la interfaz. Uso: node disenos/interfaz/generar_interfaz.js
// iconos.png: una fila de dibujos de 32x32. En orden: 5 tropas, 5 campamentos, nivel, armas, resistencia, instinto
// 5 heroes (Ruk, Gorak, Zara, Uma y Bruk), 5 bendiciones de tribu y 5 poderes, en el orden de juego/bendiciones.gd.
// retratos.png: 64x64 por fotograma. 8 columnas: 4 respirando, 1 parpadeo y 3 hablando.
// Filas: 5 tropas, 5 campamentos, hoguera, velocirraptor, triceratops, 5 heroes, Matriarca y lobo.
import fs from 'node:fs';
import zlib from 'node:zlib';
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const pal = l => l.split(' ').map(rgb);
// Los mismos colores que las unidades
const PIEL = pal('7a4630 a8653f c98455 e0a473'), PELO = pal('24191a 382523 503430 6b4638'), CUERO = pal('5a3c26 7d5733 a07846 bf9a62');
const MADERA = pal('4a2f1f 6b4529 8d6038 ad7f4e'), MARFIL = pal('9c8b6c cbbb94 e9dfbd fbf6e0'), ROJO = pal('7a2420 a83428 cf4c35 e8714c');
const MAMUT = pal('3a2420 573629 774b35 966545'), PIEDRA = pal('4b4a4c 6b6966 8f8c85 b7b3a7'), LOBO = pal('55565e 7b7d84 a3a5a8 c9cac8');
const RAPTOR = pal('5c1f2e 8c2f38 b9473f d96f4e'), TRICE = pal('38344f 504d70 6e6c91 9291b0'), GOLA = pal('8a3d2a bb5a30 de8240 f2ad5c');
const MORADO = pal('38344f 504d70 7d5fa0 a983cf'), MAGIA = pal('1f5a66 2f8f94 62c9b8 d2f7dc'), BRASA = pal('8a2a1e d4502c f29a3c ffe27a');
const ORO = pal('8a5a24 b98234 dda94c f4d07c'), VERDE = pal('2f5a34 44803f 6aa84f a5d46e'), AZUL = pal('2c4460 41658a 6690b5 9dc0dc');
const CASTANO = pal('3a2018 6b3d26 935a35 b97a48'), OSCURO = pal('1d1520 1d1520 2a1c22 38262c');
const BORDE = rgb('1d1520'), OJO = rgb('ffe27a'), BLANCO = rgb('fbf6e0');
const azar = (a, b) => { const h = Math.sin(a * 12.9898 + b * 78.233) * 43758.5453; return h - Math.floor(h); };

class Lienzo {
  constructor(w, h = w) { this.w = w; this.h = h; this.d = Buffer.alloc(w * h * 4); this.m = { x: 0, y: 0, e: 1, a: 0 }; }
  // Lo de dentro se dibuja movido, a otra escala y girado
  con(x, y, e, a, fn) {
    const m = this.m, C = Math.cos(m.a) * m.e, S = Math.sin(m.a) * m.e;
    this.m = { x: m.x + C * x - S * y, y: m.y + S * x + C * y, e: m.e * e, a: m.a + a }; fn(); this.m = m;
  }
  pon(i, j, c) { if (i < 0 || j < 0 || i >= this.w || j >= this.h) return; const p = (j * this.w + i) * 4; this.d.set(c, p); this.d[p + 3] = 255; }
  // dentro(x, y) dice si un punto es de la figura; luz(x, y) da de 0 a 1
  figura(dentro, luz, col, { borde = true, grano = .16 } = {}) {
    const { x: X, y: Y, e, a } = this.m, C = Math.cos(a) / e, S = Math.sin(a) / e, n = new Uint8Array(this.w * this.h), L = [];
    for (let j = 0; j < this.h; j++) for (let i = 0; i < this.w; i++) {
      const px = i + .5 - X, py = j + .5 - Y, x = C * px + S * py, y = C * py - S * px;
      if (dentro(x, y)) { n[j * this.w + i] = 1; L.push([i, j, luz(x, y)]); }
    }
    if (borde) for (const [i, j] of L) for (const [u, v] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const q = i + u, r = j + v; if (q >= 0 && r >= 0 && q < this.w && r < this.h && !n[r * this.w + q]) this.pon(q, r, BORDE);
    }
    for (const [i, j, l] of L) this.pon(i, j, col[Math.max(0, Math.min(3, Math.floor((l + (azar(i >> 1, j) - .5) * grano) * 4)))]);
  }
  bola(x, y, rx, ry, col, o) { this.figura((a, b) => ((a - x) / rx) ** 2 + ((b - y) / ry) ** 2 <= 1, (a, b) => .58 - (a - x) / rx * .28 - (b - y) / ry * .36, col, o); }
  tubo(x1, y1, r1, x2, y2, r2, col, o) {
    const vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy || 1, t = (a, b) => Math.max(0, Math.min(1, ((a - x1) * vx + (b - y1) * vy) / l));
    const r = q => r1 + (r2 - r1) * q;
    this.figura((a, b) => { const q = t(a, b); return Math.hypot(a - x1 - vx * q, b - y1 - vy * q) <= r(q); },
      (a, b) => { const q = t(a, b); return .56 - ((a - x1 - vx * q) * .3 + (b - y1 - vy * q) * .34) / Math.max(.6, r(q)); }, col, o);
  }
  poli(ps, col, o) {
    const xs = ps.map(p => p[0]), ys = ps.map(p => p[1]), x0 = Math.min(...xs), y0 = Math.min(...ys), w = Math.max(...xs) - x0 || 1, h = Math.max(...ys) - y0 || 1;
    this.figura((a, b) => { let d = false; for (let i = 0, j = ps.length - 1; i < ps.length; j = i++) if (ps[i][1] > b !== ps[j][1] > b && a < (ps[j][0] - ps[i][0]) * (b - ps[i][1]) / (ps[j][1] - ps[i][1]) + ps[i][0]) d = !d; return d; },
      (a, b) => .92 - (a - x0) / w * .42 - (b - y0) / h * .36, col, o);
  }
  // Raya fina sin borde, de un solo color
  raya(x1, y1, x2, y2, c, r = .7) { this.tubo(x1, y1, r, x2, y2, r, [c, c, c, c], { borde: false }); }
  fondo(col) { for (let j = 0; j < this.h; j++) for (let i = 0; i < this.w; i++) { const l = 1 - Math.hypot(i - this.w * .4, j - this.h * .35) / this.w; this.pon(i, j, col[Math.max(0, Math.min(3, Math.floor(l * 4 + ((i + j) & 1) * .35)))]); } }
  pega(o, X, Y) { for (let j = 0; j < o.h; j++) o.d.copy(this.d, ((Y + j) * this.w + X) * 4, j * o.w * 4, (j + 1) * o.w * 4); }
}

// ---- Simbolos: centrados en 0,0 y de unos 28 de lado ----
const maza = L => {
  L.tubo(-10, 11, 1.8, 1, 0, 2.2, MADERA); L.tubo(1, 0, 3.4, 7, -7, 5.6, MADERA);
  L.tubo(-8.5, 9.5, 2.2, -6, 7, 2.3, ROJO, { borde: false });
  for (const [x, y] of [[3, -10], [10, -3], [7, -7], [2, -2.5]]) L.bola(x, y, 1.6, 1.6, MARFIL);
};
const punta = (L, x, y, e) => L.con(x, y, e, 0, () => { L.poli([[0, -7], [4, 0], [1.5, 4], [-1.5, 4], [-4, 0]], PIEDRA); L.raya(0, -4, 0, 2, PIEDRA[3], .5); });
const lanza = L => L.con(0, 0, 1, Math.PI / 4, () => {
  L.tubo(0, 16, 1.2, 0, -8, 1.2, MADERA); punta(L, 0, -11, 1.1); L.tubo(0, -6, 1.8, 0, -4, 1.8, ROJO, { borde: false });
  L.poli([[1, -4], [6, 0], [4, 4], [1, 0]], ROJO); L.poli([[-1, -4], [-6, 0], [-4, 4], [-1, 0]], MARFIL);
});
const honda = L => {
  L.tubo(-10, 11, 1.1, -6, -4, 1.1, CUERO); L.tubo(-10, 11, 1.1, 6, 7, 1.1, CUERO);
  L.tubo(-6, -4, 1.4, 1, 3, 4, CUERO); L.tubo(1, 3, 4, 6, 7, 1.4, CUERO);
  L.bola(4, -3, 7, 6.4, PIEDRA); L.raya(2, -6, 5, -3, PIEDRA[0], .5); L.raya(5, -3, 4, 0, PIEDRA[0], .5);
};
const baston = L => {
  L.tubo(-7, 13, 1.5, 1, -3, 1.7, MADERA); L.tubo(1, -3, 1.6, -4, -10, 1.1, MADERA); L.tubo(1, -3, 1.6, 9, -7, 1.1, MADERA);
  L.bola(3, -8, 4.4, 4.4, MAGIA); L.raya(1.5, -10, 2, -9.5, BLANCO, .8);
  for (const [x, y] of [[11, -12], [-7, -5], [9, 1]]) L.raya(x, y, x, y, MAGIA[2], 1);
};
const mamut = L => {
  L.bola(-10, -1, 4.5, 6.5, MAMUT); L.bola(10, -1, 4.5, 6.5, MAMUT); L.bola(0, -3, 9, 10, MAMUT);
  L.tubo(0, 2, 3.6, 0, 12, 2, MAMUT); L.bola(0, -11, 5, 3, CASTANO, { borde: false });
  for (const s of [-1, 1]) { L.tubo(s * 5, 4, 1.8, s * 9, 9, 1.5, MARFIL); L.tubo(s * 9, 9, 1.5, s * 6, 13, .7, MARFIL); L.raya(s * 4, -2, s * 4, -2, OJO, 1); }
};
const SIMBOLOS = [maza, lanza, honda, baston, mamut];
const TELAS = [CUERO, ROJO, AZUL, MORADO, MAMUT];

// Una tienda de frente, distinta para cada tropa. t mueve la tela de la bandera
const tienda = (L, i, t = 0) => {
  const T = TELAS[i];
  L.tubo(-3, -11, 1, 2, -2, 1, MADERA); L.tubo(3, -11, 1, -2, -2, 1, MADERA);
  if (i === 4) for (const s of [-1, 1]) { L.tubo(s * 12, 13, 2, s * 14, 2, 1.6, MARFIL); L.tubo(s * 14, 2, 1.6, s * 9, -6, .7, MARFIL); }
  if (i === 2) L.bola(0, 5, 13, 11, T); else if (i === 4) L.bola(0, 6, 12, 12, T); else L.poli([[0, -9], [14, 13], [-14, 13]], T);
  if (i === 2) for (const x of [-12, -7, 7, 12]) L.bola(x, 13, 3, 2.4, PIEDRA);
  L.poli([[0, 1], [5, i === 2 ? 17 : 13.5], [-5, i === 2 ? 17 : 13.5]], OSCURO);
  if (i === 0) for (const s of [-1, 1]) L.raya(s * 5, 1, s * 8, 6, CUERO[0], .8);
  if (i === 1) { L.raya(-8, 4, -5, 4, MARFIL[2], .9); L.raya(5, 4, 8, 4, MARFIL[2], .9); L.tubo(12, 13, .8, 12, -7, .8, MADERA); punta(L, 12, -9, .6); }
  if (i === 3) { L.bola(-7, 7, 1.4, 1.4, MAGIA, { borde: false }); L.bola(7, 7, 1.4, 1.4, MAGIA, { borde: false }); L.bola(0, -4, 2, 2, MAGIA); }
  if (i !== 3) L.poli([[1, -13], [9, -12 + t], [8, -8 - t], [1, -9]], i === 1 ? ORO : ROJO);
};
const nivel = L => { L.poli([[0, -13], [11, -2], [5, -2], [5, 4], [-5, 4], [-5, -2], [-11, -2]], VERDE); L.poli([[-5, 7], [5, 7], [5, 12], [-5, 12]], VERDE); };
const armas = L => { for (const s of [-1, 1]) { L.tubo(s * -9, 12, 1.5, s * 6, -7, 1.5, MADERA); L.con(s * 7, -8, 1, s * .65, () => L.poli([[-6, -5], [6, -4], [7, 3], [-6, 3]], PIEDRA)); } };
const resistencia = L => { L.poli([[-10, -10], [0, -13], [10, -10], [9, 4], [0, 13], [-9, 4]], CUERO); L.poli([[-6, -6], [0, -8], [6, -6], [5, 2], [0, 8], [-5, 2]], ROJO); L.bola(0, -1, 2.5, 2.5, MARFIL); };
const instinto = L => { L.poli([[-14, 0], [-6, -8], [6, -8], [14, 0], [6, 8], [-6, 8]], MARFIL); L.bola(0, 0, 6.5, 7, ORO); L.bola(0, 0, 2, 5.5, OSCURO, { borde: false }); };

const lobo = (L, ojosAbiertos = 1, abre = 0) => {
  for (const s of [-1, 1]) { L.poli([[s * 3, -7], [s * 9, -14], [s * 11, -3]], LOBO); L.poli([[s * 6, -7], [s * 8.5, -11], [s * 9, -5]], PELO, { borde: false }); L.poli([[s * 8, -4], [s * 14, 4], [s * 7, 8]], LOBO); }
  L.bola(0, -1, 10, 9, LOBO); if (abre) L.bola(0, 10 + abre, 3.5, 3, ROJO); L.tubo(0, 2, 5, 0, 8, 3.6, [LOBO[2], LOBO[3], LOBO[3], MARFIL[3]]); L.bola(0, 6, 2.4, 1.7, OSCURO, { borde: false });
  L.tubo(0, -8, 1.5, 0, -2, 1.2, LOBO.slice(0, 1).concat(LOBO), { borde: false });
  for (const s of [-1, 1]) if (ojosAbiertos) { L.bola(s * 5, -2, 1.9, 1.4, [OJO, OJO, OJO, OJO]); } else L.raya(s * 3.5, -2, s * 6.5, -2, BORDE, .6);
};
const martillo = L => {
  L.tubo(-9, 13, 1.8, 3, -4, 2, MADERA); L.con(5, -6, 1, .62, () => { L.poli([[-10, -6], [9, -7], [11, 0], [9, 6], [-10, 6]], PIEDRA); L.raya(-3, -6, -1, -1, PIEDRA[0], .6); L.raya(-1, -1, -4, 3, PIEDRA[0], .6); L.tubo(-1, 6, 1.4, 4, 6, 1.4, CUERO); });
  for (const [x, y] of [[-10, -9], [-7, -12], [-12, -5]]) L.raya(x, y, x - 1.5, y - 1.5, ORO[3], .8);
};
const fuego = L => {
  const f = (w, h, c) => L.poli([[0, 13], [-w, 9], [-w * 1.1, 2], [-w * .5, 13 - h * .72], [-w * .25, 13 - h * .5], [w * .2, 13 - h], [w * .75, 13 - h * .55], [w * 1.1, 3], [w, 9]], [c, c, c, c], { borde: w > 9 });
  f(10, 26, BRASA[1]); f(7, 18, BRASA[2]); f(4, 10, BRASA[3]);
};
const curacion = L => {
  for (const s of [-1, 1]) L.con(0, 9, 1, s * .85, () => { L.poli([[0, 3], [5, -5], [3.5, -13], [0, -17], [-3.5, -13], [-5, -5]], VERDE); L.raya(0, 0, 0, -13, VERDE[0], .5); });
  L.bola(-3.6, -5, 4.4, 4.2, ROJO); L.bola(3.6, -5, 4.4, 4.2, ROJO); L.poli([[-7.6, -4], [7.6, -4], [0, 6]], ROJO, { borde: false }); L.raya(-4.5, -7, -4, -7, BLANCO, .8);
};
const tricornio = L => {
  for (let k = -3; k <= 3; k++) L.con(Math.sin(k * .42) * 12, 1 - Math.cos(k * .42) * 12, 1, k * .42, () => L.poli([[-2, 2], [2, 2], [0, -3]], MARFIL, { borde: false }));
  L.bola(0, 0, 12.5, 12, GOLA); L.bola(0, 5, 7, 7.5, TRICE); L.poli([[-3, 10], [3, 10], [0, 14]], MARFIL);
  for (const s of [-1, 1]) { L.tubo(s * 4, 1, 2, s * 8, -11, .6, MARFIL); L.raya(s * 4, 5, s * 4, 5, OJO, .9); }
  L.poli([[-1.8, 8], [1.8, 8], [0, 2]], MARFIL);
};

// ---- Bendiciones de tribu ----
const sangre = L => {
  for (const s of [-1, 1]) { L.tubo(s * 5, 11, 2.2, s * 12, 6, 1.9, MARFIL); L.tubo(s * 12, 6, 1.9, s * 12, -4, .7, MARFIL); }
  L.poli([[0, -14], [4, -6], [7.5, 1], [7.5, 6], [4, 10.5], [-4, 10.5], [-7.5, 6], [-7.5, 1], [-4, -6]], ROJO); L.raya(-3.5, 1, -3.5, 5, ROJO[3], 1); L.raya(-2, -3, -2, -2, BLANCO, .7);
};
const furia = L => {
  for (const [x, y, u, v] of [[-12, -8, -9, -5], [0, -14, 0, -11], [12, -8, 9, -5]]) L.raya(x, y, u, v, ORO[3], 1);
  L.poli([[-5, 5], [6, 5], [7, 14], [-6, 14]], PIEL); L.tubo(-6, 11, 1.6, 7, 11, 1.6, ROJO);
  L.poli([[-9, -4], [9, -4], [9, 4], [6, 8], [-6, 8], [-9, 4]], PIEL); for (const x of [-7, -2.4, 2.4, 7]) L.bola(x, -4, 2.8, 4, PIEL);
  L.tubo(-8, 3, 2.4, 2, 2, 2.4, PIEL);
};
const sabiduria = L => {
  L.poli([[-10, -11], [-3, -13], [9, -11], [12, 2], [9, 12], [-7, 13], [-12, 5]], PIEDRA);
  // Mano pintada, como en las cuevas
  const o = [ROJO[1], ROJO[1], ROJO[2], ROJO[2]], b = { borde: false };
  L.bola(0, 5, 4.6, 4.6, o, b); for (const [x, y] of [[-4.5, -4], [-1.6, -7], [1.6, -7], [4.6, -4.5]]) L.tubo(x * .7, 3, 1.3, x, y, 1.1, o, b); L.tubo(-3, 6, 1.3, -8, 2, 1.1, o, b);
  for (const [x, y] of [[-7, -8], [8, -7], [8, 7]]) L.raya(x, y, x, y, ORO[2], 1);
};
const caza = L => {
  L.tubo(4, 4, 2, 10, 10, 1.8, MARFIL); L.bola(12, 9, 2.5, 2.5, MARFIL); L.bola(9, 12, 2.5, 2.5, MARFIL);
  L.bola(-2, -2, 9.5, 8.5, CASTANO); L.bola(-4, -4, 5, 4, GOLA, { borde: false }); L.raya(-6, -6, -4, -7, ORO[3], .8);
  L.bola(-9, 9, 4.4, 4.4, ORO); L.raya(-9, 7.5, -9, 10.5, ORO[0], .7);
};
const espiritu = L => {
  L.poli([[-10, 5], [-12, -3], [-8, -7], [-8, -13], [-3, -9], [1, -15], [4, -9], [9, -12], [9, -6], [12, -2], [10, 5]], MAGIA);
  L.bola(0, 0, 8, 7.5, MARFIL); L.poli([[-5, 5], [5, 5], [4, 12], [-4, 12]], MARFIL); L.raya(-4, 6, 4, 6, MARFIL[2], 1);
  for (const s of [-1, 1]) { L.bola(s * 3.4, 1, 2.4, 2.4, OSCURO, { borde: false }); L.raya(s * 3.4, 1, s * 3.4, 1, MAGIA[2], .8); L.raya(s * 1.4, 9, s * 1.4, 11, BORDE, .5); }
  L.raya(0, 4, 0, 5, BORDE, .7);
};
// ---- Poderes ----
const nube = (L, col) => { L.bola(-7, -5, 5.5, 4.8, col); L.bola(7, -5, 6, 4.8, col); L.bola(0, -8, 7, 6, col); L.poli([[-9, -5], [10, -5], [9, -1], [-8, -1]], col, { borde: false }); };
const meteoritos = L => {
  const r = { borde: false };
  L.poli([[14, -14], [6, 7], [-7, -6]], [BRASA[1], BRASA[1], BRASA[1], BRASA[1]]); L.poli([[11, -11], [3, 6], [-6, -3]], [BRASA[2], BRASA[2], BRASA[2], BRASA[2]], r); L.poli([[6, -6], [1, 4], [-4, -1]], [BRASA[3], BRASA[3], BRASA[3], BRASA[3]], r);
  L.bola(-4, 5, 7.5, 7.5, PIEDRA); L.bola(-6, 3, 1.8, 1.6, OSCURO, r); L.bola(-2, 8, 1.5, 1.3, OSCURO, r);
  L.bola(9, 10, 2.6, 2.6, PIEDRA); L.raya(12, 5, 11, 7, BRASA[2], .8);
};
const rayo = L => { nube(L, PIEDRA); L.poli([[2, -3], [-7, 6], [-1, 6], [-4, 15], [8, 3], [2, 3], [6, -3]], [BRASA[2], ORO[3], BRASA[3], BRASA[3]]); };
const lluvia = L => {
  nube(L, LOBO); for (const [x, y] of [[-11, 5], [11, 5], [-9, 12], [9, 12]]) L.poli([[x, y - 4], [x + 2.4, y + 1], [x, y + 3], [x - 2.4, y + 1]], VERDE);
  L.poli([[-2, 1], [2, 1], [2, 5], [6, 5], [6, 9], [2, 9], [2, 13], [-2, 13], [-2, 9], [-6, 9], [-6, 5], [-2, 5]], [VERDE[2], VERDE[3], VERDE[3], BLANCO]);
};
const invierno = L => {
  for (let pasada = 0; pasada < 2; pasada++) for (let k = 0; k < 6; k++) L.con(0, 0, 1, k * Math.PI / 3, () => {
    const c = [MARFIL[1], MARFIL[2], MARFIL[3], BLANCO], o = { borde: !pasada };
    L.tubo(0, 0, 1.3, 0, -13, 1.1, c, o); for (const s of [-1, 1]) L.tubo(0, -7, .9, s * 4, -11, .8, c, o);
  });
  L.bola(0, 0, 3, 3, ORO);
};
const espectro = L => {
  const V = pal('684333 a66840 dfab69 ffe5aa');
  for (const [x, y, l] of [[-15, -7, 5], [-15, -1, 3], [-15, 5, 4]]) L.raya(x, y, x + l, y, V[2], .8);
  for (const x of [-6, 0, 5]) L.tubo(x, 4, 2.4, x - 1.5, 12, 2, V); L.bola(-2, -1, 9, 7.5, V); L.bola(7, -4, 5.5, 6.5, V);
  L.tubo(11, -1, 2.2, 13, 9, 1.3, V); L.tubo(8, 2, 1.5, 12, 6, 1.2, MARFIL); L.tubo(12, 6, 1.2, 15, 3, .6, MARFIL);
  L.bola(3, -3, 2.6, 4, V); L.raya(9, -5, 9, -5, BLANCO, 1);
};

// ---- Retratos: de frente, en 64x64. f = { r: respira, ojos: abiertos, boca: 0 a 2, t: fotograma } ----
const ojos = (L, y, sep, f, iris, x0 = 32) => { for (const s of [-1, 1]) {
  const x = x0 + s * sep;
  if (!f.ojos) { L.raya(x - 2, y, x + 2, y, BORDE, .6); continue; }
  L.bola(x, y, 2.6, 1.8, [BLANCO, BLANCO, BLANCO, BLANCO], { borde: false }); L.raya(x, y - .5, x, y + .5, iris, .9);
  L.raya(x - 3, y - 2, x + 3, y - 2, BORDE, .6);
} };
const boca = (L, x, y, f) => { if (!f.boca) return L.raya(x - 3, y, x + 3, y, PIEL[0], .6); L.bola(x, y, 3.5, 1 + f.boca, OSCURO, { borde: false }); L.raya(x - 2, y - f.boca + .3, x + 2, y - f.boca + .3, MARFIL[2], .6); };
const persona = (L, f, { ropa, pelo, barba, cejas = pelo }) => {
  L.bola(32, 64 - f.r, 25, 17, ropa); L.tubo(32, 44 - f.r, 6, 32, 52 - f.r, 7, PIEL);
  for (const s of [-1, 1]) L.bola(32 + s * 14, 30 - f.r, 3, 4, PIEL);
  if (barba) L.bola(32, 42 - f.r, 11.5, 11, barba);
  L.bola(32, 29 - f.r, 13, 15, PIEL);
  if (barba) { L.poli([[19, 34 - f.r], [26, 37 - f.r], [38, 37 - f.r], [45, 34 - f.r], [41, 47 - f.r], [32, 52 - f.r], [23, 47 - f.r]], barba); }
  L.tubo(26, 24 - f.r, 1.5, 22, 25 - f.r, 1.2, cejas, { borde: false }); L.tubo(38, 24 - f.r, 1.5, 42, 25 - f.r, 1.2, cejas, { borde: false });
  L.tubo(32, 28 - f.r, 1.5, 32, 33 - f.r, 2.6, PIEL, { borde: false }); L.raya(30, 35.5 - f.r, 34, 35.5 - f.r, PIEL[0], .6);
  boca(L, 32, 40 - f.r, f);
};
const guerrero = (L, f) => {
  L.con(52, 32 - f.r, 1.5, .1, () => maza(L));
  persona(L, f, { ropa: CUERO, barba: CASTANO, pelo: CASTANO }); ojos(L, 28 - f.r, 6, f, PELO[1]);
  for (const [x, y, r] of [[20, 20, 6], [25, 14, 7], [33, 12, 7], [41, 15, 6.5], [45, 22, 5]]) L.bola(x, y - f.r, r, r, CASTANO);
  L.bola(32, 13 - f.r, 11, 5, CASTANO, { borde: false });
  for (const x of [22, 28, 36, 42]) L.poli([[x - 2, 54 - f.r], [x + 2, 54 - f.r], [x, 61 - f.r]], MARFIL);
};
const lancero = (L, f) => {
  L.tubo(54, 64, 1.7, 54, 18 - f.r, 1.7, MADERA); punta(L, 54, 12 - f.r, 1.5); L.tubo(54, 19 - f.r, 2.4, 54, 22 - f.r, 2.4, ROJO);
  // Mono sujeto con un hueso
  L.bola(32, 7 - f.r, 7, 5.5, PELO); L.tubo(21, 9 - f.r, 1.4, 43, 4 - f.r, 1.4, MARFIL); L.bola(43, 4 - f.r, 2.4, 2.4, MARFIL);
  for (const s of [-1, 1]) L.tubo(32 + s * 13, 20 - f.r, 4, 32 + s * 15, 46 - f.r, 3, PELO);
  persona(L, f, { ropa: ORO, pelo: PELO }); ojos(L, 28 - f.r, 6, f, PELO[1]);
  L.bola(32, 15 - f.r, 13.5, 6, PELO); 
  for (const x of [24, 29, 35, 40]) L.bola(x, 56 - f.r + Math.abs(x - 32) * -.3, 2.2, 2.6, MARFIL);
};
const lanzador = (L, f) => {
  persona(L, f, { ropa: LOBO, barba: null, pelo: PELO });
  ojos(L, 28 - f.r, 6, f, AZUL[0]);
  // Capucha de lobo
  for (const s of [-1, 1]) { L.poli([[32 + s * 9, 11 - f.r], [32 + s * 17, 1 - f.r], [32 + s * 18, 16 - f.r]], LOBO); L.tubo(32 + s * 15, 18 - f.r, 4, 32 + s * 17, 46 - f.r, 4, LOBO); }
  L.bola(32, 13 - f.r, 16, 8, LOBO); L.bola(32, 17 - f.r, 6, 4.5, LOBO); L.bola(32, 20 - f.r, 2.5, 1.6, OSCURO, { borde: false });
  for (const s of [-1, 1]) L.raya(32 + s * 8, 13 - f.r, 32 + s * 8, 13 - f.r, OJO, 1);
  for (const x of [22, 27, 37, 42]) L.poli([[x - 1.5, 20 - f.r], [x + 1.5, 20 - f.r], [x, 24 - f.r]], MARFIL, { borde: false });
  L.con(51, 52 - f.r, 1.1, 0, () => honda(L));
};
const hechicero = (L, f) => {
  L.con(54, 34 - f.r, 1.5, .35, () => baston(L));
  for (const s of [-1, 1]) { L.tubo(32 + s * 8, 12 - f.r, 2, 32 + s * 17, 4 - f.r, 1.5, MARFIL); L.tubo(32 + s * 14, 7 - f.r, 1.3, 32 + s * 13, 1 - f.r, .8, MARFIL); L.tubo(32 + s * 17, 4 - f.r, 1.4, 32 + s * 23, 2 - f.r, .7, MARFIL); }
  L.bola(32, 32 - f.r, 19, 24, MORADO);
  persona(L, f, { ropa: MORADO, barba: LOBO, pelo: LOBO });
  L.tubo(19, 28 - f.r, 2.6, 45, 28 - f.r, 2.6, MARFIL, { borde: false });
  for (const s of [-1, 1]) if (f.ojos) L.bola(32 + s * 6, 28 - f.r, 2.4, 1.7, [MAGIA[1], MAGIA[2], MAGIA[3], MAGIA[3]], { borde: false }); else L.raya(30 + s * 6, 28 - f.r, 34 + s * 6, 28 - f.r, BORDE, .6);
  // Craneo de ciervo a modo de gorro
  L.poli([[21, 12], [43, 12], [41, 20], [35, 23], [29, 23], [23, 20]].map(([x, y]) => [x, y - f.r]), MARFIL);
  for (const s of [-1, 1]) L.bola(32 + s * 5, 16 - f.r, 2, 1.6, OSCURO, { borde: false });
  L.bola(32, 56 - f.r, 3, 3, MAGIA);
};
const jinete = (L, f) => {
  // La persona, arriba y pequena; el mamut ocupa el resto
  L.con(17, -3 - f.r * .5, .47, 0, () => { persona(L, { ...f, r: 0 }, { ropa: CUERO, barba: PELO, pelo: PELO }); L.bola(32, 15, 14, 7, PELO); ojos(L, 28, 6, f, PELO[0]); });
  for (const s of [-1, 1]) L.bola(32 + s * (23 + (f.t & 1)), 39, 8, 13, MAMUT);
  L.bola(32, 40 - f.r, 19, 17, MAMUT); L.bola(32, 27 - f.r, 10, 5, CASTANO, { borde: false });
  L.tubo(32, 45 - f.r, 7, 32 + f.boca, 62, 4.5, MAMUT); for (const y of [50, 54, 58]) L.raya(28, y, 36, y, MAMUT[0], .5);
  for (const s of [-1, 1]) {
    L.tubo(32 + s * 11, 50 - f.r, 3.4, 32 + s * 20, 57 - f.r, 3, MARFIL); L.tubo(32 + s * 20, 57 - f.r, 3, 32 + s * 28, 49 - f.r, 1.2, MARFIL);
    if (f.ojos) { L.bola(32 + s * 10, 39 - f.r, 2.4, 2, [OJO, OJO, OJO, OJO]); L.raya(32 + s * 10, 39 - f.r, 32 + s * 10, 39 - f.r, BORDE, .8); } else L.raya(30 + s * 10, 39 - f.r, 34 + s * 10, 39 - f.r, BORDE, .7);
    L.tubo(32 + s * 6, 34 - f.r, 1.2, 32 + s * 13, 35 - f.r, 1.2, MAMUT.slice(0, 1).concat(MAMUT), { borde: false });
  }
};
const collar = (L, f, col) => { for (const x of [23, 28, 36, 41]) L.bola(x, 56 - f.r - Math.abs(x - 32) * .3, 2.2, 2.4, col); };
const melena = (L, f, col, largo) => { for (const s of [-1, 1]) L.tubo(32 + s * 12, 19 - f.r, 5.5, 32 + s * 16, largo - f.r, 4, col); };
const ruk = (L, f) => {
  melena(L, f, PELO, 42); persona(L, f, { ropa: LOBO, barba: PELO, pelo: PELO }); ojos(L, 28 - f.r, 6, f, AZUL[1]);
  L.bola(32, 15 - f.r, 14, 6.5, PELO); L.poli([[21, 17], [26, 22], [30, 17], [35, 22], [40, 17]].map(([x, y]) => [x, y - f.r]), PELO, { borde: false });
  for (const y of [33, 35.5]) L.raya(37, y - f.r, 43, y - 1 - f.r, AZUL[3], .6);
  L.con(50, 50 - f.r * .5, 1.05, 0, () => lobo(L, f.ojos, f.boca));
};
const gorak = (L, f) => {
  L.con(10, 24 - f.r, 1.3, -.95, () => martillo(L));
  L.bola(32, 62 - f.r, 31, 21, CUERO);
  persona(L, f, { ropa: CUERO, barba: GOLA, pelo: GOLA }); ojos(L, 28 - f.r, 6, f, PELO[1]);
  L.bola(32, 18 - f.r, 11, 6, PIEL, { borde: false }); L.raya(27, 14 - f.r, 30, 13.5 - f.r, PIEL[3], .8);
  L.raya(39, 17 - f.r, 42, 32 - f.r, ROJO[1], .7); for (const y of [20, 24, 30]) L.raya(38.5 + (y - 18) * .2, y - f.r, 42 + (y - 18) * .2, y - 1 - f.r, ROJO[1], .4);
  for (const s of [-1, 1]) { L.bola(32 + s * 23, 52 - f.r, 8, 7, MARFIL); L.poli([[32 + s * 19, 47 - f.r], [32 + s * 26, 46 - f.r], [32 + s * 25, 37 - f.r]], MARFIL); L.bola(32 + s * 23, 53 - f.r, 2, 2, OSCURO, { borde: false }); }
};
const zara = (L, f) => {
  const q = k => Math.sin(f.t / 8 * Math.PI * 2 + k) * 1.6;
  for (const [x, h, k] of [[16, 5, 0], [23, -1, 1], [32, -4, 2], [41, 0, 3], [48, 6, 4]]) L.poli([[x - 6, 26], [x - 5, 14], [x + q(k), h], [x + 5, 14], [x + 6, 26]].map(([a, b]) => [a, b - f.r + 2]), ROJO);
  melena(L, f, ROJO, 46); persona(L, f, { ropa: PELO, pelo: ROJO }); ojos(L, 28 - f.r, 6, f, BRASA[1]);
  L.bola(32, 15 - f.r, 13.5, 6, ROJO); for (const [x, k] of [[23, 0], [32, 2], [41, 4]]) L.poli([[x - 3, 16], [x + q(k), 5], [x + 3, 16]].map(([a, b]) => [a, b - f.r]), BRASA.slice(1).concat([BRASA[3]]), { borde: false });
  for (const s of [-1, 1]) L.raya(32 + s * 8, 33 - f.r, 32 + s * 10, 36 - f.r, BRASA[2], .7);
  collar(L, f, BRASA);
  L.tubo(56, 64, 2, 56, 40 - f.r, 2, MADERA); L.con(56, 30 - f.r, .75, q(1) * .06, () => fuego(L));
};
const uma = (L, f) => {
  L.bola(32, 33 - f.r, 18.5, 24, LOBO); persona(L, f, { ropa: VERDE, pelo: LOBO }); ojos(L, 28 - f.r, 6, f, VERDE[0]);
  L.bola(32, 15.5 - f.r, 14, 6, LOBO); L.raya(32, 11 - f.r, 32, 19 - f.r, LOBO[0], .5);
  for (const s of [-1, 1]) { L.raya(32 + s * 9, 32 - f.r, 32 + s * 11, 33 - f.r, PIEL[0], .5); L.raya(32 + s * 5, 37 - f.r, 32 + s * 6, 39 - f.r, PIEL[0], .5); }
  for (let k = -3; k <= 3; k++) L.con(32 + k * 4.4, 15.5 - f.r + k * k * .5, 1, k * .3, () => L.poli([[0, 3], [2.6, -1], [0, -7], [-2.6, -1]], VERDE));
  L.bola(32, 11 - f.r, 2.4, 2.4, ROJO); collar(L, f, MARFIL); L.con(32, 58 - f.r, .5, 0, () => curacion(L));
};
const bruk = (L, f) => {
  for (let k = -4; k <= 4; k++) { const g = k * .33 - Math.PI / 2; L.con(32 + Math.cos(g) * 25, 28 + Math.sin(g) * 25 - f.r, 1, g + Math.PI / 2, () => L.poli([[-3, 2], [3, 2], [0, -5]], MARFIL)); }
  L.bola(32, 28 - f.r, 25, 25, GOLA);
  persona(L, f, { ropa: TRICE, barba: ORO, pelo: ORO }); ojos(L, 28 - f.r, 6, f, TRICE[0]);
  L.poli([[18, 22], [20, 11], [32, 7], [44, 11], [46, 22], [38, 20], [32, 25], [26, 20]].map(([x, y]) => [x, y - f.r]), TRICE);
  for (const s of [-1, 1]) L.tubo(32 + s * 9, 14 - f.r, 3, 32 + s * 17, 1 - f.r, .8, MARFIL);
  L.poli([[29, 19], [35, 19], [32, 9]].map(([x, y]) => [x, y - f.r]), MARFIL);
  for (const s of [-1, 1]) L.tubo(32 + s * 5, 44 - f.r, 2.2, 32 + s * 6, 55 - f.r, 1.6, ORO);
};
const matriarca = (L, f) => {
  for (const [x, y, a] of [[14, 24, -1.1], [18, 17, -.75], [24, 12, -.4], [31, 11, -.1]]) L.con(x, y - f.r, 1, a, () => L.poli([[-3, 3], [3, 3], [1.5, -11], [0, -14], [-1.5, -11]], x % 2 ? BRASA : GOLA));
  raptor(L, f);
  L.raya(36, 18 - f.r, 41, 32 - f.r, MARFIL[2], .8); for (const [x, y] of [[10, 56], [15, 49], [20, 42]]) L.bola(x, y, 2.4, 2.4, MARFIL);
};
const cabezaLobo = (L, f) => { L.bola(32, 66 - f.r, 24, 22, LOBO); L.con(32, 32 - f.r, 2, 0, () => lobo(L, f.ojos, f.boca)); };
const raptor = (L, f) => {
  const a = f.boca * 2.2;
  L.tubo(6, 66, 14, 24, 32 - f.r, 9.5, RAPTOR); for (const [x, y] of [[8, 46], [13, 38], [18, 29]]) L.poli([[x, y], [x - 7, y - 5], [x + 4, y - 7]], GOLA);
  L.tubo(30, 36 - f.r, 5.5, 53, 41 + a - f.r, 3, RAPTOR); L.poli([[33, 33], [57, 33], [55, 38 + a], [34, 38 + a / 2]].map(([x, y]) => [x, y - f.r]), OSCURO);
  L.bola(28, 25 - f.r, 11.5, 10, RAPTOR); L.tubo(31, 25 - f.r, 8, 56, 29 - f.r, 4.5, RAPTOR);
  for (const x of [38, 43, 48, 53, 57]) L.poli([[x - 2, 32.5], [x + 2, 32.5], [x, 37]].map(([u, y]) => [u, y - f.r]), MARFIL, { borde: false });
  for (const x of [40, 46, 52]) L.poli([[x - 1.5, 39 + a], [x + 1.5, 39 + a], [x, 35.5 + a]].map(([u, y]) => [u, y - f.r]), MARFIL, { borde: false });
  L.tubo(24, 18 - f.r, 1.6, 36, 21 - f.r, 1.8, GOLA); L.raya(57, 26 - f.r, 57, 26 - f.r, BORDE, .8);
  if (f.ojos) { L.bola(32, 24.5 - f.r, 3.4, 2.8, [OJO, OJO, OJO, OJO]); L.raya(32.5, 23 - f.r, 32.5, 26 - f.r, BORDE, .6); } else L.raya(29, 25 - f.r, 35, 25 - f.r, BORDE, .7);
};
const triceratops = (L, f) => {
  for (let k = -4; k <= 4; k++) { const g = k * .33 - Math.PI / 2; L.con(32 + Math.cos(g) * 27, 34 + Math.sin(g) * 27 - f.r, 1, g + Math.PI / 2, () => L.poli([[-3, 2], [3, 2], [0, -5]], MARFIL)); }
  L.bola(32, 34 - f.r, 27, 27, GOLA); L.bola(32, 36 - f.r, 21, 21, ROJO, { borde: false });
  L.bola(32, 41 - f.r, 15, 16, TRICE); L.bola(32, 54 + f.boca - f.r, 8, 7, TRICE); L.poli([[26, 52], [38, 52], [34, 61 + f.boca], [30, 61 + f.boca]].map(([x, y]) => [x, y - f.r]), MARFIL);
  for (const s of [-1, 1]) {
    L.tubo(32 + s * 9, 31 - f.r, 4, 32 + s * 17, 8 - f.r, .9, MARFIL);
    if (f.ojos) { L.bola(32 + s * 9, 41 - f.r, 2.6, 2.2, [OJO, OJO, OJO, OJO]); L.raya(32 + s * 9, 41 - f.r, 32 + s * 9, 41 - f.r, BORDE, .8); } else L.raya(30 + s * 9, 41 - f.r, 34 + s * 9, 41 - f.r, BORDE, .7);
  }
  L.poli([[28, 48], [36, 48], [32, 34]].map(([x, y]) => [x, y - f.r]), MARFIL);
};
const suelo = L => L.bola(32, 63, 40, 12, CASTANO, { borde: false });
const campamento = i => (L, f) => { suelo(L); L.con(32, 34, 1.9, 0, () => tienda(L, i, [0, .8, 1.4, .6, 0, -.8, -1.2, -.5][f.t])); };
const hoguera = (L, f) => {
  suelo(L); L.tubo(14, 55, 4, 48, 47, 3.5, MADERA); L.tubo(50, 55, 4, 16, 47, 3.5, MADERA);
  const q = k => Math.sin(f.t / 8 * Math.PI * 2 + k * 2.1) * 3;
  const llama = (x, y, w, h, k, col) => L.poli([[x - w, y], [x - w * 1.1, y - h * .35], [x - w * .55 + q(k) * .4, y - h * .72], [x + q(k), y - h], [x + w * .5 + q(k) * .4, y - h * .62], [x + w * 1.1, y - h * .3], [x + w, y]], [col, col, col, col], { borde: false });
  llama(32, 51, 16, 46, 0, BRASA[0]); llama(23, 51, 9, 31, 1, BRASA[1]); llama(41, 51, 9, 34, 2, BRASA[1]); llama(32, 51, 12, 37, .5, BRASA[1]); llama(32, 51, 9, 27, 1.5, BRASA[2]); llama(32, 51, 5, 16, 2.5, BRASA[3]);
  for (const x of [9, 20, 32, 44, 55]) L.bola(x, 57 - Math.abs(x - 32) * .12, 6.5, 5, PIEDRA);
};

const cielo = l => pal(l);
const RETRATOS = [
  [guerrero, cielo('2b2024 3a2a2a 4c3630 5f4437')], [lancero, cielo('2b2024 422629 583031 6d3d38')], [lanzador, cielo('1c2430 26343f 334a56 44606b')],
  [hechicero, cielo('1f1a2c 2b233e 3a3052 4c4068')], [jinete, cielo('26303a 354650 4a6068 667d80')],
  ...[0, 1, 2, 3, 4].map(i => [campamento(i), cielo('23283a 34405a 4f5f78 74808e')]),
  [hoguera, cielo('1a1522 2a1c26 40242a 5a3029')], [raptor, cielo('1c2a22 27392b 354d35 48643f')], [triceratops, cielo('1c2a22 27392b 354d35 48643f')],
  [ruk, cielo('1a2438 243450 35506e 4a6d8c')], [gorak, cielo('33201c 4a2d22 6b402a 8a5834')], [zara, cielo('22141c 351a20 4d2324 6b3129')],
  [uma, cielo('1a2e2a 254238 365c48 4e7a5a')], [bruk, cielo('2e2a1c 453d24 625630 80723f')], [matriarca, cielo('2c1220 44182a 621f30 802c36')], [cabezaLobo, cielo('1a2438 243450 35506e 4a6d8c')],
];
const FOTOGRAMAS = [{ r: 0, ojos: 1, boca: 0 }, { r: .5, ojos: 1, boca: 0 }, { r: 1, ojos: 1, boca: 0 }, { r: .5, ojos: 1, boca: 0 }, { r: 0, ojos: 0, boca: 0 }, { r: 0, ojos: 1, boca: 1 }, { r: 1, ojos: 1, boca: 2 }, { r: .5, ojos: 1, boca: 1 }];

function png(archivo, L) {
  const fila = L.w * 4 + 1, d = Buffer.alloc(fila * L.h);
  for (let y = 0; y < L.h; y++) L.d.copy(d, y * fila + 1, y * L.w * 4, (y + 1) * L.w * 4);
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(L.w); cab.writeUInt32BE(L.h, 4); cab[8] = 8; cab[9] = 6;
  fs.writeFileSync(new URL(archivo, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
const DIBUJOS = [...SIMBOLOS, ...[0, 1, 2, 3, 4].map(i => L => tienda(L, i)), nivel, armas, resistencia, instinto, lobo, martillo, fuego, curacion, tricornio,
  sangre, furia, sabiduria, caza, espiritu, meteoritos, rayo, lluvia, invierno, espectro].map(fn => L => fn(L));
const iconos = new Lienzo(32 * DIBUJOS.length, 32);
// Luz de la hoguera en el canto superior, sin modificar los retratos.
const canto = rgb('bc8858');
DIBUJOS.forEach((fn, i) => {
  const L = new Lienzo(32);
  L.con(16, 16, 1, 0, () => fn(L));
  for (let y = 0; y < 32; y++) for (let x = 0; x < 32; x++) {
    const p = (y * 32 + x) * 4;
    if (L.d[p + 3] && !L.d[p - 128 + 3] && BORDE.every((v, k) => L.d[p + k] === v))
      L.pon(x, y, canto);
  }
  iconos.pega(L, i * 32, 0);
});
png('iconos.png', iconos);
const retratos = new Lienzo(64 * 8, 64 * RETRATOS.length);
RETRATOS.forEach(([fn, col], j) => FOTOGRAMAS.forEach((f, t) => { const L = new Lienzo(64); L.fondo(col); fn(L, { ...f, t }); retratos.pega(L, t * 64, j * 64); }));
png('retratos.png', retratos);
