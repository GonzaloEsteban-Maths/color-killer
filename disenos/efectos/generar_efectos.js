// Dibuja la hoja de los efectos de la pelea. Uso: node disenos/efectos/generar_efectos.js
// efectos.png: casillas de 48x48, 8 por fila. Las usa juego/efectos.gd, que las llama por su numero:
//   0 liso (para pruebas) · 1 a 4 destello del golpe de maza · 5 chispa, que vuela hacia la derecha · 6 y 7 esquirlas
//   8 a 11 estallido de magia · 12 chispa magica · 13 mota magica
//   16 a 19 onda de choque en el suelo · 20 y 21 polvo · 22 y 23 piedras
//   24 a 27 zarpazo · 28 a 31 pinchazo, hacia la derecha · 32 a 35 llamarada · 36 ascua · 37 astilla
//   38 gota de sangre, que vuela hacia la derecha · 39 gota redonda · 40 a 42 manchas de sangre en el suelo
//   43 raya de aire, a lo largo del vuelo · 44 a 47 chorro de sangre, hacia la derecha
// A partir del 48, los dibujos estan en archivos aparte, uno por tema, y todos van al pixel del juego (ver "tamano" en juego/efectos_fichas.gd):
//   48 a 63 trozos_golpes.js · 64 a 79 trozos_poderes.js · 80 a 95 trozos_obras.js · 96 a 111 trozos_momentos.js · 112 a 117 trozos_jefes.js · 118 a 126 veneno en trozos_golpes.js
// Lo pequeno (chispas, esquirlas, polvo, piedras...) esta dibujado a lo grande (cada pixel suyo ocupa 6): en el juego se ven muy pequenas.
import fs from 'node:fs';
import zlib from 'node:zlib';
const LADO = 48, COLUMNAS = 8, FILAS = 16;
const W = LADO * COLUMNAS, H = LADO * FILAS, d = Buffer.alloc(W * H * 4);
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
// Los colores de hueso y fuego de disenos/modelos/paleta.json, y un blanco calido para el centro.
const BLANCO = rgb('fffbe8'), HUESO = rgb('f0e6c8'), HUESO_MEDIO = rgb('cdbd98'), HUESO_SOMBRA = rgb('8f7f62');
const FUEGO = [rgb('ffe27a'), rgb('ff942e'), rgb('d9481f')];
const MAGIA = [rgb('e8fff4'), rgb('a6ffdc'), rgb('49c9ae'), rgb('2c8c7c')];
const SANGRE = [rgb('c23a30'), rgb('9a2429'), rgb('6e2028')];
const TIERRA = [rgb('d8c49c'), rgb('b5946c'), rgb('937551'), rgb('6b5236')], ROCA = [rgb('a89783'), rgb('7d6e5e'), rgb('4b4036')];
const pon = (casilla, x, y, c) => {
  if (!c || x < 0 || y < 0 || x >= LADO || y >= LADO) return;
  const p = ((Math.floor(casilla / COLUMNAS) * LADO + y) * W + (casilla % COLUMNAS) * LADO + x) * 4;
  d.set(c, p); d[p + 3] = 255;
};
const pinta = (casilla, fn) => { for (let y = 0; y < LADO; y++) for (let x = 0; x < LADO; x++) pon(casilla, x, y, fn(x + .5 - LADO / 2, y + .5 - LADO / 2)); };

// Rayos: [angulo en grados, largo, ancho]. Desiguales, para que no parezca una estrella de dibujo tecnico.
const RAYOS = [[4, 23, 5], [47, 15, 4], [88, 20, 4.5], [139, 17, 4], [178, 22, 5], [226, 14, 4], [273, 22, 4.5], [318, 18, 4]];
// Lo dentro que esta un punto de un rayo: 1 en el eje, 0 en el borde y menos de 0 fuera.
const enRayo = (x, y, [grados, largo, ancho], desde, crece) => {
  const a = grados * Math.PI / 180, l = x * Math.cos(a) + y * Math.sin(a), t = Math.abs(y * Math.cos(a) - x * Math.sin(a));
  const fin = largo * crece;
  if (l < desde || l > fin) return -1;
  const w = ancho * (1 - l / fin) + .6;
  return 1 - t / w;
};
const rayos = (x, y, desde, crece, cuales = RAYOS) => Math.max(...cuales.map(r => enRayo(x, y, r, desde, crece)));

pinta(0, () => [255, 255, 255]);
// 1: el choque. Punto blanco con cuatro rayos finos.
pinta(1, (x, y) => {
  const r = Math.hypot(x, y), q = rayos(x, y, 0, .8, RAYOS.filter((_, i) => i % 2 === 0));
  return r < 5.5 || q > .55 ? BLANCO : r < 7.5 || q > 0 ? FUEGO[0] : null;
});
// 2: la estrella entera.
pinta(2, (x, y) => {
  const r = Math.hypot(x, y), q = rayos(x, y, 0, 1);
  return r < 6 || q > .7 ? BLANCO : r < 8.5 || q > .4 ? HUESO : r < 10 || q > .2 ? FUEGO[0] : r < 11.5 || q >= 0 ? FUEGO[1] : null;
});
// 3: se vacia por dentro. Queda un aro roto y las puntas de los rayos.
pinta(3, (x, y) => {
  const r = Math.hypot(x, y), a = Math.atan2(y, x), q = rayos(x, y, 13, 1.05);
  const roto = Math.sin(a * 5 + 1) + Math.sin(a * 3) * .6 > -.5;
  if (q >= 0) return q > .5 ? FUEGO[0] : FUEGO[1];
  return roto && r > 9 && r < 12.5 ? (r < 10.5 ? FUEGO[0] : FUEGO[1]) : null;
});
// 4: pavesas sueltas.
pinta(4, (x, y) => {
  const r = Math.hypot(x, y), a = Math.atan2(y, x), q = rayos(x, y, 18, 1.05);
  if (q >= 0) return FUEGO[1];
  return r > 13 && r < 15 && Math.sin(a * 7 + 2) > .72 ? FUEGO[2] : null;
});

const letras = { b: BLANCO, h: HUESO, m: HUESO_MEDIO, s: HUESO_SOMBRA, a: FUEGO[0], n: FUEGO[1], r: FUEGO[2] };
const grande = (casilla, filas) => filas.forEach((fila, j) => [...fila].forEach((l, i) => {
  if (letras[l]) for (let k = 0; k < 36; k++) pon(casilla, i * 6 + k % 6, j * 6 + Math.floor(k / 6), letras[l]);
}));
grande(5, ['........', '........', '........', 'rnnaabb.', '.rnnaab.', '........', '........', '........']);
grande(6, ['........', '........', '..hh....', '..hhm...', '...mms..', '....ss..', '........', '........']);
grande(7, ['........', '........', '........', '..hhmm..', '...mss..', '........', '........', '........']);

// ---- Magia: una bola que revienta en anillo, con brazos que giran ----
[[7, 0, .4, 3], [13, 5, .9, 4], [18, 12, 1.5, 3], [22, 19, 2.1, 1.6]].forEach(([fuera, dentro, giro, grueso], n) => pinta(8 + n, (x, y) => {
  const d = Math.hypot(x, y), a = Math.atan2(y, x), brazo = Math.cos(a * 3 - d * .28 + giro * 2);
  if (n === 3) return d > dentro && d < fuera && brazo > .55 ? (brazo > .85 ? MAGIA[1] : MAGIA[2]) : null;
  if (d < fuera && d > fuera - grueso) return d > fuera - 1.2 ? MAGIA[2] : MAGIA[1];
  if (n < 2 && d < fuera - grueso) return d < fuera * .55 ? MAGIA[0] : MAGIA[1];
  return n === 2 && d > 4 && d < fuera && brazo > .6 ? MAGIA[2] : n === 1 && d < fuera + 7 && brazo > .8 ? MAGIA[2] : null;
}));
// ---- Onda de choque: aplastada, porque el suelo se ve en diagonal ----
[[9, 9], [15, 6], [20, 4], [23, 2]].forEach(([fuera, grueso], n) => pinta(16 + n, (x, y) => {
  const d = Math.hypot(x, y * 1.9), a = Math.atan2(y * 1.9, x), borde = fuera + Math.sin(a * 9 + n) * 1.2;
  if (d > borde || d < borde - grueso || n > 1 && Math.sin(a * 5 + n * 2) < -.55 + (n - 2) * .5) return null;
  return n === 0 && d < 5 ? BLANCO : d > borde - 1.6 ? TIERRA[1] : TIERRA[0];
}));
// ---- Zarpazo: tres tajos curvos, que se abren y se borran desde el principio ----
[[-20, -2], [-20, 16], [-8, 21], [8, 21]].forEach(([desde, hasta], n) => pinta(24 + n, (x, y) => {
  if (y < desde || y > hasta) return null;
  for (const [cx, largo] of [[-10, .8], [0, 1], [10, .8]]) {
    if (Math.abs(y) > 21 * largo) continue;
    const eje = cx + 5 - (y * y) / 60 - y * .12, w = 3.1 * (1 - (y / (21 * largo)) ** 2) * (n === 3 ? .6 : 1) + .4, t = Math.abs(x - eje) / w;
    if (t < 1) return n === 3 ? FUEGO[1] : t < .45 ? BLANCO : t < .75 ? HUESO : FUEGO[1];
  }
  return null;
}));
// ---- Pinchazo: una punta larga hacia delante y un anillo estrecho que se abre ----
[[12, 5, 0], [23, 5, 7], [23, 3, 11], [0, 0, 14]].forEach(([largo, ancho, aro], n) => pinta(28 + n, (x, y) => {
  const t = largo ? Math.abs(y) / (ancho * (x > 0 ? 1 - x / largo : 1 + x / 11) + .3) : 9;
  if (x > (n === 2 ? 6 : -11) && x < largo && t < 1) return t < .5 ? BLANCO : t < .8 ? HUESO : FUEGO[0];
  const d = Math.hypot(x * 2.1, y);
  if (aro && d < aro && d > aro - 2.4 && (n < 3 || Math.sin(Math.atan2(y, x) * 5) > .1)) return n < 2 ? FUEGO[0] : FUEGO[1];
  return null;
}));
// ---- Llamarada: lenguas que suben y se deshacen ----
[[9, 0], [15, 0], [18, 7], [20, 15]].forEach(([alto, hueco], n) => pinta(32 + n, (x, y) => {
  const lengua = Math.sin(x * .55 + n * 1.7) * 3 + Math.sin(x * 1.1 + n) * 1.5;
  const d = Math.hypot(x * 1.15, y < 4 ? (y - 4) * .85 + lengua * .4 : (y - 4) * 1.6);
  if (d > alto || d < hueco || n === 3 && Math.sin(x * .9) + Math.sin(y * .8 + 1) < .35) return null;
  const q = (d - hueco) / (alto - hueco);
  return n < 2 && q < .35 ? BLANCO : q < .6 ? FUEGO[0] : q < .85 ? FUEGO[1] : FUEGO[2];
}));

Object.assign(letras, { 0: MAGIA[0], 1: MAGIA[1], 2: MAGIA[2], 3: MAGIA[3], 4: TIERRA[0], 5: TIERRA[1], 6: TIERRA[2], 7: ROCA[0], 8: ROCA[1], 9: ROCA[2], x: SANGRE[0], y: SANGRE[1], z: SANGRE[2] });
grande(12, ['........', '........', '........', '3221100.', '.322110.', '........', '........', '........']);
grande(13, ['........', '...1....', '..101...', '.10001..', '..101...', '...2....', '........', '........']);
grande(20, ['........', '..444...', '.444455.', '44445555', '44555566', '.555666.', '........', '........']);
grande(21, ['........', '...44...', '..44455.', '.4445556', '.455566.', '..566...', '........', '........']);
grande(22, ['........', '..777...', '.77788..', '.778889.', '.888999.', '..999...', '........', '........']);
grande(23, ['........', '........', '..778...', '..7889..', '...899..', '........', '........', '........']);
grande(36, ['........', '........', '...a....', '..aba...', '..nan...', '...r....', '........', '........']);
grande(37, ['........', '........', '.....h..', '...hm...', '..ms....', '.s......', '........', '........']);

// La gota es fina: una raya que acaba en punta por detras.
pinta(38, (x, y) => { const t = (x + 20) / 38; return t < 0 || t > 1 || Math.abs(y) > 1.5 + t * 3 ? null : t > .65 ? SANGRE[0] : t > .3 ? SANGRE[1] : SANGRE[2]; });
grande(39, ['........', '........', '...xy...', '..xyyz..', '...yz...', '........', '........', '........']);
// ---- Manchas: un charco aplastado de borde desigual y unas gotas sueltas. Pixeles de 3 ----
[[1, 13, -14, 5], [4, 11, 15, -6], [8, 14, 12, 8]].forEach(([semilla, radio, gx, gy], n) => pinta(40 + n, (x, y) => {
  x = Math.floor(x / 3) * 3 + 1.5; y = Math.floor(y / 3) * 3 + 1.5;
  const a = Math.atan2(y * 1.8, x), borde = radio + Math.sin(a * 3 + semilla) * 3 + Math.sin(a * 5 + semilla * 2) * 2;
  const d = Math.hypot(x, y * 1.8), suelta = Math.min(Math.hypot(x - gx, (y - gy) * 1.4), Math.hypot(x + gx * 1.1, (y + gy * 1.3) * 1.4) + 1);
  if (suelta < 3.4) return SANGRE[2];
  return d > borde ? null : d > borde - 3.5 ? SANGRE[2] : SANGRE[1];
}));
// ---- Raya de aire: fina por detras y algo mas gruesa por delante ----
pinta(43, (x, y) => { const t = (x + 24) / 48, w = .8 + t * 2.4; return Math.abs(y) > w ? null : Math.abs(y) < w * .5 ? BLANCO : HUESO; });
// ---- Chorro de sangre: un abanico de hilos finos que avanza y se rompe en gotas. Pixeles de 2 ----
[[0, 16], [0, 30], [12, 38], [25, 42]].forEach(([dentro, fuera], n) => pinta(44 + n, (x, y) => {
  x = Math.floor(x / 2) * 2 + 1 + 22; y = Math.floor(y / 2) * 2 + 1;
  const d = Math.hypot(x, y), a = Math.atan2(y, x), lengua = Math.cos(a * 14 + 1);
  if (Math.abs(a) > .6 || d > 7 && lengua < .45 || d < dentro || d > fuera * (.78 + .22 * lengua)) return null;
  if (n > 1 && lengua < (n === 2 ? .6 : .75)) return null;
  return d > fuera * .7 ? SANGRE[0] : d > fuera * .4 ? SANGRE[1] : SANGRE[2];
}));

// ---- Los demas temas ----
// Cada archivo exporta una funcion que recibe estas herramientas: pon(casilla, x, y, color), pinta(casilla, (x, y) => color) con el
// centro en 0,0, filas(casilla, texto, letras, lado) para dibujar con letras y pixeles de ese lado, y los colores de la paleta.
const porLetras = (casilla, renglones, colores, lado = 1) => { const x0 = Math.floor((LADO - renglones[0].length * lado) / 2), y0 = Math.floor((LADO - renglones.length * lado) / 2);
  renglones.forEach((r, j) => [...r].forEach((l, i) => { if (colores[l]) for (let k = 0; k < lado * lado; k++) pon(casilla, x0 + i * lado + k % lado, y0 + j * lado + Math.floor(k / lado), colores[l]); })); };
const util = { LADO, rgb, pon, pinta, filas: porLetras, BLANCO, HUESO, HUESO_MEDIO, HUESO_SOMBRA, FUEGO, MAGIA, SANGRE, TIERRA, ROCA,
  MADERA: [rgb('a87648'), rgb('74492f'), rgb('3e2820')], CARBON: [rgb('756c6e'), rgb('4b4347'), rgb('2b2529')], OCRE: [rgb('e8b25a'), rgb('b8681f'), rgb('7a3f1c')], AZUL: [rgb('8cc8f5'), rgb('4f92dc'), rgb('2f6fc4')] };
for (const tema of ['golpes', 'poderes', 'obras', 'momentos', 'jefes']) (await import(`./trozos_${tema}.js`)).default(util);

const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
const filas = Buffer.alloc((W * 4 + 1) * H), cab = Buffer.alloc(13);
for (let y = 0; y < H; y++) d.copy(filas, y * (W * 4 + 1) + 1, y * W * 4, (y + 1) * W * 4);
cab.writeUInt32BE(W); cab.writeUInt32BE(H, 4); cab.set([8, 6, 0, 0, 0], 8);
fs.writeFileSync(new URL('efectos.png', import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(filas, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
