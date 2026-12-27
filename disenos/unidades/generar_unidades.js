// Dibuja los bocetos de unidades. Uso: node disenos/unidades/generar_unidades.js
// Cada unidad sale en una tira de 4 fotogramas andando, vista desde arriba y mirando a la derecha.
import fs from 'node:fs';
import zlib from 'node:zlib';
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const pal = l => l.split(' ').map(rgb);
const PIEL = pal('7a4630 a8653f c98455 e0a473'), PELO = pal('24191a 382523 503430 6b4638'), CUERO = pal('5a3c26 7d5733 a07846 bf9a62');
const MADERA = pal('4a2f1f 6b4529 8d6038 ad7f4e'), MARFIL = pal('9c8b6c cbbb94 e9dfbd fbf6e0'), ROJO = pal('7a2420 a83428 cf4c35 e8714c');
const MAMUT = pal('3a2420 573629 774b35 966545'), PIEDRA = pal('4b4a4c 6b6966 8f8c85 b7b3a7');
const RAPTOR = pal('5c1f2e 8c2f38 b9473f d96f4e'), TRICE = pal('38344f 504d70 6e6c91 9291b0'), GOLA = pal('8a3d2a bb5a30 de8240 f2ad5c');
const BORDE = rgb('1d1520'), OJO = rgb('ffe27a'), SOMBRA = pal('1d1520 1d1520 1d1520 1d1520');

class Lienzo {
  constructor(w, h) { this.w = w; this.h = h; this.d = Buffer.alloc(w * h * 4); }
  pon(x, y, c, a = 255) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const p = (y * this.w + x) * 4; this.d.set(c, p); this.d[p + 3] = a; }
  lee(x, y) { if (x < 0 || y < 0 || x >= this.w || y >= this.h) return [0, 0, 0, 0]; const p = (y * this.w + x) * 4; return [...this.d.subarray(p, p + 4)]; }
  // Bulto alargado entre dos puntos, con grosor en cada extremo y luz de arriba a la izquierda
  tubo(x1, y1, r1, x2, y2, r2, col, dibujo) {
    const c = this.w / 2 - .5, vx = x2 - x1, vy = y2 - y1, l = vx * vx + vy * vy || 1;
    for (let j = 0; j < this.h; j++) for (let i = 0; i < this.w; i++) {
      const x = i - c, y = j - c, t = Math.max(0, Math.min(1, ((x - x1) * vx + (y - y1) * vy) / l)), r = r1 + (r2 - r1) * t;
      const nx = (x - x1 - vx * t) / r, ny = (y - y1 - vy * t) / r, d = nx * nx + ny * ny;
      if (d > 1) continue;
      let luz = -.45 * nx - .6 * ny + .62 * Math.sqrt(1 - d);
      let n = luz > .78 ? 3 : luz > .38 ? 2 : luz > -.05 ? 1 : 0;
      if (dibujo) n += dibujo(x, y, d);
      this.pon(i, j, col[Math.max(0, Math.min(3, n))]);
    }
  }
  punto(x, y, c) { this.pon(Math.floor(x + this.w / 2), Math.floor(y + this.h / 2), c); }
  contorno() {
    const o = Buffer.from(this.d), hay = (x, y) => x >= 0 && y >= 0 && x < this.w && y < this.h && o[(y * this.w + x) * 4 + 3];
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (!hay(x, y) && (hay(x - 1, y) || hay(x + 1, y) || hay(x, y - 1) || hay(x, y + 1))) this.pon(x, y, BORDE);
  }
  pega(o, X, Y, e = 1, espejo = false) { for (let y = 0; y < o.h * e; y++) for (let x = 0; x < o.w * e; x++) { const c = o.lee(espejo ? o.w - 1 - (x / e | 0) : x / e | 0, y / e | 0); if (c[3]) this.pon(X + x, Y + y, c); } }
  sombra(o, X, Y, espejo) { for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) if (o.lee(espejo ? o.w - 1 - x : x, y)[3]) { const c = this.lee(X + x + 2, Y + y + 3); this.pon(X + x + 2, Y + y + 3, [c[0] * .62, c[1] * .66, c[2] * .76].map(Math.round)); } }
}
const LADOS = [-1, 1];
const pelaje = (x, y) => { const h = Math.sin(Math.floor(x / 2) * 12.9 + Math.round(y) * 78.2) * 43758.5; const f = h - Math.floor(h); return f > .82 ? 1 : f < .2 ? -1 : 0; };

const UNIDADES = {
  guerrero_maza: [32, (z, p) => { // p: paso, de -1 a 1
    for (const s of LADOS) z.tubo(-1, s * 2.6, 1.6, 1.5 + p * s * 3.5, s * 2.6, 1.6, PIEL);
    z.tubo(4.5, 6.5 - p, 1, 8, 7.5 - p, 1.2, MADERA);               // maza con pinchos de hueso
    z.tubo(9, 7.7 - p, 2, 12, 8.3 - p, 2.8, MADERA);
    for (const [x, y] of [[13, 6], [14, 9], [11, 10], [10, 5]]) z.punto(x, y - p, MARFIL[3]);
    z.tubo(-1, 6, 2, 3.5, 6.6 - p, 1.6, PIEL); z.tubo(-1, -6, 2, 3.5, -5.5 - p, 1.6, PIEL); // brazos
    z.tubo(-1, -5, 2.8, -1, 5, 2.8, PIEL);                          // hombros
    z.tubo(-2.5, -3, 2.9, -2.5, 3, 2.9, CUERO, pelaje);             // capa de piel
    for (const s of LADOS) for (const x of [-2, 0]) z.punto(x, s * 6.5, ROJO[2]);
    z.tubo(.5, 0, 4.1, .5, 0, 4.1, SOMBRA);
    z.tubo(2.6, 0, 1.9, 3.2, 0, 1.6, PIEL.slice(2).concat(PIEL.slice(2)));
    z.tubo(0, 0, 3.4, .4, 0, 3.1, PELO);                            // cabeza
    z.tubo(-3, 0, 1.3, -5, 0, .9, PELO);                            // coleta
    z.tubo(-2.6, -.4, .8, -2.6, .4, .8, ROJO);
  }],
  jinete_mamut: [60, (z, p) => {
    z.tubo(-17, 0, 1.6, -22, p * 2, .9, MAMUT);
    for (const s of LADOS) { z.tubo(-11, s * 7.5, 3.4, -11 - p * s * 3, s * 8.6, 3.2, MAMUT); z.tubo(4, s * 7.5, 3.2, 5 + p * s * 3, s * 8.4, 3.1, MAMUT); }
    z.tubo(18, 0, 2.4, 23, p * 1.5, 1.7, MAMUT); z.tubo(23, p * 1.5, 1.7, 26, p * 3, 1.2, MAMUT);
    for (const s of LADOS) { z.tubo(15, s * 4, 1.5, 21, s * 7, 1.4, MARFIL); z.tubo(21, s * 7, 1.4, 26, s * 5, .9, MARFIL); }
    z.tubo(-9, 0, 9.5, 3, 0, 8.6, MAMUT, pelaje);
    for (const s of LADOS) z.tubo(10, s * 5.5, 2.6, 7.5, s * 8.5 + p * .6, 2, MAMUT);
    z.tubo(11, 0, 6, 15.5, 0, 4.4, MAMUT, pelaje);
    z.tubo(11.5, 0, 3, 13, 0, 2.6, MAMUT.slice(1).concat([rgb('b48058')]));
    z.tubo(-5, -7.4, 3.4, -5, 7.4, 3.4, ROJO, (x, y) => Math.abs(Math.abs(y) - 5) < .6 ? 2 : 0); // manta
    for (const s of LADOS) for (const x of [-8, -5, -2]) z.punto(x, s * 9, MARFIL[3]);
    z.tubo(-10, 6.2, 1, 11, 6.2, 1, MADERA); z.tubo(11, 6.2, 2, 15, 6.2, .6, PIEDRA); // lanza
    z.tubo(-5, 4.5, 1.8, -1, 5.8, 1.5, PIEL); z.tubo(-5, -4.5, 1.8, 0, -3.6, 1.5, PIEL);
    z.tubo(-5, -4, 2.5, -5, 4, 2.5, PIEL);                          // jinete
    z.tubo(-6.8, -2.4, 2.3, -6.8, 2.4, 2.3, CUERO, pelaje);
    z.tubo(-3.8, 0, 4.1, -3.8, 0, 4.1, SOMBRA);
    z.tubo(-1.6, 0, 1.8, -1.2, 0, 1.6, PIEL.slice(2).concat(PIEL.slice(2)));
    z.tubo(-4.2, 0, 3.3, -3.9, 0, 3, PELO);
    z.tubo(-6.5, 0, .9, -11, 2.4, .8, MARFIL); z.tubo(-6.5, 0, .9, -11, -2.4, .8, MARFIL); // plumas
  }],
  velocirraptor: [52, (z, p) => {
    const raya = (x) => Math.abs(((x + 40) % 4) - 2) < .7 ? -2 : 0;
    z.tubo(-7, 0, 2.6, -14, p * .8, 1.6, RAPTOR, raya); z.tubo(-14, p * .8, 1.6, -23, p * 3, .6, RAPTOR, raya);
    for (const s of LADOS) {
      const f = -1 + p * s * 4;
      z.tubo(-5, s * 3, 2.3, f, s * 6, 1.4, RAPTOR); z.tubo(f, s * 6, 1.3, f + 3, s * 6.4, 1, RAPTOR);
      for (const k of [-1, 1]) z.punto(f + 4.5, s * 6.4 + k, MARFIL[3]);
      z.tubo(2, s * 2, 1.1, 5, s * 4.4, .9, RAPTOR); z.punto(6.5, s * 4.4, MARFIL[3]);
    }
    z.tubo(-6, 0, 3.8, 1, 0, 3, RAPTOR, (x, y) => Math.abs(y) < 2.8 ? raya(x) : 0);
    z.tubo(2, 0, 2.1, 9, -p * .7, 1.5, RAPTOR, raya);                // cuello
    const c = -p * .7;
    for (const s of LADOS) z.tubo(10.5, c, 1.1, 6, c + s * 3.2, .7, GOLA); // plumas de la nuca
    z.tubo(10, c, 1.1, 5, c, .8, GOLA);
    z.tubo(12, c, 3.2, 14, c, 2.6, RAPTOR); z.tubo(14, c, 2.2, 20, c, 1.3, RAPTOR); // cabeza
    for (const s of LADOS) { z.punto(13.5, Math.round(c) + s * 2, OJO); z.punto(14.5, Math.round(c) + s * 2, BORDE); z.punto(20, Math.round(c) + s, BORDE); }
  }],
  triceratops: [60, (z, p) => {
    const manchas = (x, y) => Math.sin(x * .9) * Math.sin(y * 1.1 + x * .3) > .62 ? -1 : 0;
    z.tubo(-15, 0, 4.4, -25, p * 2.5, 1, TRICE, manchas);
    for (const s of LADOS) { z.tubo(-11, s * 6.5, 3.2, -10 - p * s * 3, s * 8.6, 2.9, TRICE); z.tubo(2, s * 6, 2.9, 3 + p * s * 3, s * 8.4, 2.7, TRICE); for (const k of [-1, 1]) z.punto(6 + p * s * 3, s * 8.4 + k, MARFIL[2]); }
    z.tubo(-9, 0, 9, 1, 0, 7.4, TRICE, manchas);
    for (const x of [-15, -11, -7, -3]) z.tubo(x, 0, 1.3, x + 1.4, 0, .9, TRICE.slice(1).concat([rgb('b9b8cf')]));
    for (let a = -1.25; a <= 1.26; a += .417) z.tubo(8, Math.sin(a) * 7, 1.3, 8 - Math.cos(a) * 6, Math.sin(a) * 11, 1.2, MARFIL); // puas
    z.tubo(7.5, -5, 5.4, 7.5, 5, 5.4, GOLA, (x, y) => Math.abs(Math.hypot((x - 9) * 1.3, y) - 7.4) < .75 ? -2 : 0);               // gola
    z.tubo(11, 0, 4.8, 17, 0, 3, TRICE); z.tubo(18, 0, 2.3, 21, 0, 1.2, MARFIL.slice(0, 3).concat([MARFIL[2]]));
    for (const s of LADOS) { z.tubo(12, s * 3.4, 1.7, 22, s * 5.6, .7, MARFIL); z.punto(14, s * 2.4, OJO); }
    z.tubo(15.5, 0, 1.2, 18.5, 0, .7, MARFIL);
  }],
};

function guarda(nombre, z) {
  const d = Buffer.alloc((z.w * 4 + 1) * z.h);
  for (let y = 0; y < z.h; y++) z.d.copy(d, y * (z.w * 4 + 1) + 1, y * z.w * 4, (y + 1) * z.w * 4);
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(z.w); cab.writeUInt32BE(z.h, 4); cab[8] = 8; cab[9] = 6;
  fs.writeFileSync(new URL(nombre, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
const FOT = {};
for (const [nombre, [tam, dibuja]] of Object.entries(UNIDADES)) {
  const tira = new Lienzo(tam * 4, tam);
  FOT[nombre] = [0, 1, 0, -1].map((p, i) => { const z = new Lienzo(tam, tam); dibuja(z, p); z.contorno(); tira.pega(z, i * tam, 0); return z; });
  guarda(nombre + '.png', tira);
}
// Lamina: cada unidad en grande y sus fotogramas. Arriba aliados, abajo enemigos.
const lam = new Lienzo(1200, 1000);
Object.values(FOT).forEach((f, n) => {
  const X = (n % 2) * 600, Y = (n >> 1) * 500, t = f[0].w, fondo = n < 2 ? rgb('83994c') : rgb('b08a57');
  for (let y = 0; y < 500; y++) for (let x = 0; x < 600; x++) lam.pon(X + x, Y + y, x < 4 || y < 4 || x > 595 || y > 495 ? BORDE : fondo);
  const e = Math.floor(390 / t); lam.pega(f[1], X + (600 - t * e >> 1), Y + 8, e);
  f.forEach((z, i) => lam.pega(z, X + 70 + i * 125 + (120 - t * 2 >> 1), Y + 365 + (120 - t * 2 >> 1), 2));
});
guarda('lamina_unidades.png', lam);
// Escena: las unidades a su tamano real sobre el mapa, ampliada x4
const m = fs.readFileSync(new URL('../mapas/mapa_01.png', import.meta.url));
let q = 8; const idat = []; while (q < m.length) { const l = m.readUInt32BE(q); if (m.toString('latin1', q + 4, q + 8) === 'IDAT') idat.push(m.subarray(q + 8, q + 8 + l)); q += l + 12; }
const cr = zlib.inflateSync(Buffer.concat(idat)), mapa = new Lienzo(480, 270);
for (let y = 0; y < 270; y++) for (let x = 0; x < 480; x++) { const p = y * 1441 + 1 + x * 3; mapa.pon(x, y, [cr[p], cr[p + 1], cr[p + 2]]); }
[['guerrero_maza', 250, 105, 0], ['guerrero_maza', 256, 125, 1], ['guerrero_maza', 247, 146, 3], ['jinete_mamut', 215, 130, 1],
 ['velocirraptor', 300, 100, 1, 1], ['velocirraptor', 318, 118, 3, 1], ['velocirraptor', 293, 128, 0, 1], ['triceratops', 296, 162, 1, 1]]
  .forEach(([n, x, y, f, esp]) => { const z = FOT[n][f]; mapa.sombra(z, x - z.w / 2, y - z.h / 2, esp); mapa.pega(z, x - z.w / 2, y - z.h / 2, 1, esp); });
const esc = new Lienzo(1920, 1080); esc.pega(mapa, 0, 0, 4); guarda('escena_prueba.png', esc);
