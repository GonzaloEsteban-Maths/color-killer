// Dibuja los mapas de los niveles. Uso: node disenos/mapas/generar_mapa.js
// Crea mapa_01.png, mapa_02.png... (tamano real, 960x540), mapa_01_grande.png (x2, el que se ve en el juego)
// y juego/claros.gd, con los caminos y la zona de construccion de cada uno.
import fs from 'node:fs';
import zlib from 'node:zlib';
import { pintarRocoso } from './terreno_rocoso.js';
const W = 960, H = 540, CLARO = 99;
const rgb = h => [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
const pal = l => l.split(' ').map(rgb);

// Cada nivel. "rio" da por donde pasa el rio; "tumbado" es que cruza de lado a lado y no de arriba abajo.
// En las rutas, un numero suelto es el vado por el que cruzan. "viene" es 1 si cruzan hacia la izquierda y -1 si es
// hacia la derecha o hacia abajo.
const NIVELES = [
  { // La selva
    semilla: 7, centro: [155, 406], vados: [92, 264, 428], viene: 1,
    rio: y => 530 + Math.sin(y / 78 + .6) * 48 + Math.sin(y / 27) * 7,
    rutas: [
      [[844,-26], [826,38], [746,84], [672,52], 0, [424,65], [334,118], [235,96], [138,158], [176,239], [143,305]],
      [[977,-17], [905,55], [858,137], [745,144], [685,224], [613,214], 1, [377,222], [300,246], [278,309], [212,337]],
      [[989,108], [918,161], [902,255], [805,278], [766,387], [672,451], 2, [416,464], [351,410], [267,436]],
    ],
    HIERBA: '66803f 748c45 83994c 95a656', TIERRA: 'a07a4b b08a57 bf9a65', HOYO: '8a673f', ARENA: 'b99b68 cdb27c',
    AGUA: '2f6478 3a788a 4b8f9c 78b3b3', ROCA: '4b4a4c 6b6966 8b8880 aeaa9d', FLORES: 'e6d9a8 c9735a',
    HOJA: '263f2c 345432 446a38 5c8242', PINO: '1f3a35 2b4d42 3b6350 527c5e', PUNTA: '6d9670',
    // Con "rocoso" lo pinta terreno_rocoso.js, con relieve. Los colores van de oscuro a claro.
    rocoso: {
      BAJO: '2a2117 3a2e1f 4a3b28 57462f', ALTO: '4a3f2e 5d503b 6f6048 7f7056', SENDA: '6b5236 806443 937551 a5865f',
      MUSGO: '2c3315 434a1d 5c6127 757736', ROCA: '1d1814 4b4036 7d6e5e a89783 cdbda6', AGUA: '14211f 22362f 3b5145 7d9180',
      HOJA: '11170a 252f14 414d22 66703a', CORTEZA: '15100c 3d3228 6b5c4b 94836d', HUESO: '6d6350 b9ad92 ebe3cd',
    },
  },
  { // El valle nevado
    semilla: 21, centro: [800, 402], vados: [110, 270, 440], viene: -1,
    rio: y => 430 + Math.sin(y / 70 + 2) * 45 + Math.sin(y / 25) * 7,
    rutas: [
      [[116,-26], [130,45], [215,90], [300,60], 0, [560,90], [650,130], [740,100], [835,165], [790,240], [825,300]],
      [[-20,150], [60,190], [150,160], [230,250], [310,285], 1, [560,300], [620,235], [690,280], [725,340]],
      [[-28,470], [50,440], [120,350], [210,370], [280,465], 2, [560,475], [620,415], [690,435]],
    ],
    HIERBA: 'a3b8c9 bccdd9 d5e1e8 ebf2f4', TIERRA: '85786f 998b80 ada093', HOYO: '6b6059', ARENA: '86a9bf c2dae6',
    AGUA: '4a82a6 6ca3c1 98c9dc d6eff5', ROCA: '454a56 666d7a 8c95a1 dfe8ec', FLORES: 'fbfdfd 8fa9bd',
    HOJA: '35504f 5b7a78 a9c0c5 e9f1f3', PINO: '1d3638 325356 7f9fa6 e4eef1', PUNTA: 'ffffff',
  },
  { // La tierra del volcan
    semilla: 33, centro: [480, 405], vados: [170, 480, 800], viene: -1, tumbado: true, grietas: true,
    rio: x => 196 + Math.sin(x / 95 + 1) * 34 + Math.sin(x / 31) * 6,
    rutas: [
      [[60,-26], [80,40], [150,80], 0, [115,320], [185,425], [290,385], [370,430]],
      [[720,-26], [660,50], [560,40], [420,70], 1, [550,285], [530,340]],
      [[985,60], [900,95], [830,60], 2, [865,330], [790,430], [690,385], [600,430]],
    ],
    HIERBA: '332d33 40383c 4e4546 5f5350', TIERRA: '775443 89634e 9b745b', HOYO: '5c3f33', ARENA: '241619 5e2a20',
    AGUA: 'ffb43c ef7826 c23f1d ffe27a', VADO: '6b5148 4d3a37', ROCA: '1f1b20 39333a 57505a 7a7276', FLORES: 'ef7826 8a2f1e',
    HOJA: '241b1e 3d2b29 583c33 75503f', PINO: '17141a 28232a 3a333b 51484f', PUNTA: '675c62',
  },
];

function dibujar(nivel, numero) {
const { semilla, rio, viene, tumbado = false } = nivel, [CX, CY] = nivel.centro;
const [HIERBA, TIERRA, ARENA, AGUA, ROCA, HOJA, PINO, FLORES] = ['HIERBA', 'TIERRA', 'ARENA', 'AGUA', 'ROCA', 'HOJA', 'PINO', 'FLORES'].map(n => pal(nivel[n]));
const VADO = nivel.VADO ? pal(nivel.VADO) : [AGUA[2], AGUA[3]];
let s = semilla * 7919;
const azar = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const hash = (x, y, k) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(k + semilla, 974711); h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
const suave = t => t * t * (3 - 2 * t);
function ruido(x, y, esc, k) {
  x /= esc; y /= esc; const i = Math.floor(x), j = Math.floor(y), u = suave(x - i), v = suave(y - j);
  return (hash(i, j, k) * (1 - u) + hash(i + 1, j, k) * u) * (1 - v) + (hash(i, j + 1, k) * (1 - u) + hash(i + 1, j + 1, k) * u) * v;
}
const nube = (x, y, esc, k) => ruido(x, y, esc, k) * .6 + ruido(x, y, esc / 2, k + 1) * .27 + ruido(x, y, esc / 4, k + 2) * .13;
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const img = Buffer.alloc(W * H * 3);
const pon = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; img.set(c, (y * W + x) * 3); };
const sombra = (x, y) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; const p = (y * W + x) * 3; img[p] *= .66; img[p + 1] *= .7; img[p + 2] *= .78; };
const tono = (lista, v, x, y) => { const f = Math.max(0, Math.min(.999, v)) * (lista.length - 1), i = Math.floor(f); return lista[Math.min(lista.length - 1, i + ((f - i) > .3 + BAYER[(y & 3) * 4 + (x & 3)] / 40 ? 1 : 0))]; };

// Rio: atraviesa el valle. Tres vados por donde se puede cruzar.
const VADOS = nivel.vados;
const vado = (x, y) => Math.min(...VADOS.map(v => Math.abs((tumbado ? x : y) - v)));
const distRio = (x, y) => (tumbado ? Math.abs(y - rio(x)) : Math.abs(x - rio(y))) + (ruido(x, y, 9, 40) - .5) * 5;
const claro = (x, y) => Math.hypot((x - CX) / 1.25, y - CY) + (nube(x, y, 40, 50) - .5) * 50;
// Los mismos puntos guian a las tropas y dibujan las sendas en el suelo.
const cruce = v => [52, 0, -52].map(d => tumbado ? [v, rio(v) + d * viene] : [rio(v) + d * viene, v]);
const rutas = nivel.rutas.map(r => [...r.flatMap(p => typeof p === 'number' ? cruce(VADOS[p]) : [p]), [CX, CY]]);
// Redondea las curvas manteniendo los extremos y los cruces del rio.
function suavizar(puntos) {
  const salida = [puntos[0]];
  for (let i = 1; i < puntos.length; i++) {
    const a = puntos[i-1], b = puntos[i];
    for (const t of [.25, .75]) salida.push(a.map((v, j) => v + (b[j] - v) * t));
  }
  salida.push(puntos.at(-1));
  return salida;
}
const caminos = rutas.map(r => suavizar(suavizar(r)));
const SENDAS = caminos.flatMap(r => suavizar(suavizar(r)));
// Para ir rapido, cada cuadro de 16 x 16 solo mira los puntos que pueden ser el mas cercano.
const cuadros = new Map();
function cercanos(x, y) {
  const i = Math.floor(x / 16), j = Math.floor(y / 16), clave = i * 1000 + j;
  if (!cuadros.has(clave)) {
    const d = SENDAS.map(([a, b]) => Math.hypot(a - i * 16 - 8, b - j * 16 - 8)), tope = Math.min(...d) + 23;
    cuadros.set(clave, SENDAS.filter((_, k) => d[k] <= tope));
  }
  return cuadros.get(clave);
}
const distSenda = (x, y) => { let m = 1e9; for (const [a, b] of cercanos(x, y)) { const d = (a - x) ** 2 + (b - y) ** 2; if (d < m) m = d; } return Math.sqrt(m); };

// Suelo
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  let c = tono(HIERBA, (nube(x, y, 60, 1) - .22) * 1.7, x, y);
  const cl = claro(x, y), se = distSenda(x, y) + (ruido(x, y, 7, 60) - .5) * 9;
  if (cl < CLARO || se < 9) c = tono(TIERRA, (nube(x, y, 22, 9) - .2) * 1.6, x, y);
  else if (cl < CLARO + 4 || se < 11) c = (x + y) & 1 ? TIERRA[0] : HIERBA[0];
  else if (nivel.grietas && Math.abs(nube(x, y, 80, 90) - .5) < .0045) c = AGUA[hash(x >> 2, y >> 2, 91) > .5 ? 1 : 2];
  const r = distRio(x, y), va = vado(x, y), ancho = 19;
  if (r < ancho + 5) c = r < ancho + 1.2 ? ARENA[0] : ARENA[1];
  if (r < ancho) {
    c = r > ancho - 2 ? AGUA[2] : r > 10 ? AGUA[1] : AGUA[0];
    if (va < 11 + ruido(x, y, 6, 70) * 5) c = r > ancho - 3 ? VADO[1] : VADO[0];
    if (!(nivel.VADO && va < 16) && hash(x >> 2, y, 5) > .955 && ruido(x, y, 12, 6) > .4) c = AGUA[3];
  }
  pon(x, y, c);
}
// Matitas de hierba y flores
for (let i = 0; i < 6000; i++) {
  const x = azar() * W | 0, y = azar() * H | 0, q = azar();
  if (claro(x, y) < CLARO + 7 || distRio(x, y) < 26 || distSenda(x, y) < 13) continue;
  if (q < .9) { const c = q < .5 ? HIERBA[0] : HIERBA[3]; pon(x, y, c); pon(x + 1, y - 1, c); pon(x - 1, y - 1, c); }
  else { pon(x, y, FLORES[q < .95 ? 0 : 1]); pon(x + 1, y, HIERBA[0]); }
}
// Piedrecitas del claro
for (let i = 0; i < 230; i++) { const x = CX + (azar() - .5) * 220 | 0, y = CY + (azar() - .5) * 170 | 0; if (claro(x, y) < CLARO - 3) { pon(x, y, TIERRA[2]); pon(x + 1, y + 1, rgb(nivel.HOYO)); } }

// Un bulto con luz arriba a la izquierda; f(angulo) da el borde
function bulto(cx, cy, r, colores, borde, aplanado = 1) {
  const R = Math.ceil(r * 1.4), dentro = (dx, dy) => Math.hypot(dx, dy / aplanado) < r * borde(Math.atan2(dy, dx));
  for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) if (dentro(dx, dy)) sombra(cx + dx + r * .35, cy + dy + r * .4);
  for (let dy = -R; dy <= R; dy++) for (let dx = -R; dx <= R; dx++) if (dentro(dx, dy)) {
    const orilla = !dentro(dx + 1, dy) || !dentro(dx, dy + 1);
    const luz = .52 - (dx + dy) / (r * 2.9) + (hash(cx + dx >> 1, cy + dy >> 1, 80) - .5) * .38;
    pon(cx + dx, cy + dy, orilla ? colores[0] : colores[Math.max(0, Math.min(3, Math.floor(luz * 4)))]);
  }
}
const cosas = [];
const cabe = (x, y, r, sep) => cosas.every(o => Math.hypot(o.x - x, o.y - y) > (o.r + r) * sep) && claro(x, y) > CLARO + 16 + r && distRio(x, y) > 25 + r && distSenda(x, y) > 13 + r;
// Rocas grandes
for (let i = 0, n = 0; i < 9000 && n < 45; i++) { const x = azar() * W | 0, y = azar() * H | 0, r = 4 + azar() * 6; if (cabe(x, y, r, 1.6)) { cosas.push({ x, y, r, t: 'roca' }); n++; } }
// Bosques: densos en los bordes, sueltos en el campo
for (let i = 0; i < 36000; i++) {
  const x = azar() * W | 0, y = azar() * H | 0, r = 6 + azar() * 4.5, borde = Math.min(x, y, W - x, H - y);
  if (nube(x, y, 70, 20) + Math.max(0, 70 - borde) / 220 < .6 && azar() > .004) continue;
  if (cabe(x, y, r, .74)) cosas.push({ x, y, r, t: ruido(x, y, 60, 30) > .5 ? 'pino' : 'arbol' });
}
// Arbustos
for (let i = 0, n = 0; i < 9000 && n < 170; i++) { const x = azar() * W | 0, y = azar() * H | 0, r = 2.5 + azar() * 1.5; if (cabe(x, y, r, 1.05)) { cosas.push({ x, y, r, t: 'arbusto' }); n++; } }
cosas.sort((a, b) => a.y - b.y);
for (const o of cosas) {
  const g = azar() * 6.28;
  if (o.t === 'roca') bulto(o.x, o.y, o.r, ROCA, a => .88 + .12 * Math.sin(a * 3 + g) + .06 * Math.sin(a * 5 + g), .8);
  else if (o.t === 'pino') { bulto(o.x, o.y, o.r, PINO, a => .84 + .2 * Math.cos(a * 8 + g)); bulto(o.x, o.y, o.r * .45, PINO.slice(1).concat([rgb(nivel.PUNTA)]), a => .85 + .2 * Math.cos(a * 6 + g)); }
  else bulto(o.x, o.y, o.r, HOJA, a => .9 + .1 * Math.sin(a * 6 + g) + .05 * Math.sin(a * 3));
}
// Piedras de los vados
const piedrasVado = [], cerco = [];
for (const v of VADOS) for (let i = 0; i < 14; i++) { const y = v + (azar() - .5) * 17, x = rio(y) + (azar() - .5) * 34; piedrasVado.push(tumbado ? [y, x] : [x, y]); bulto((tumbado ? y : x) | 0, (tumbado ? x : y) | 0, 1.6 + azar(), ROCA, () => 1); }
// Limite de construccion y piedras alrededor de la hoguera.
const puntos = [];
{
  let ux = 1e9, uy = 1e9;
  for (let a = 0; a < 6.28; a += .01) {
    let d = 0, x = CX, y = CY;
    while (claro(x, y) < CLARO - 1) { d++; x = CX + Math.cos(a) * d; y = CY + Math.sin(a) * d; }
    if (!puntos.length || Math.hypot(x - puntos.at(-1)[0], y - puntos.at(-1)[1]) >= 5) puntos.push([Math.round(x), Math.round(y)]);
    if (Math.hypot(x - ux, y - uy) < 11 || distSenda(x, y) < 15) continue;
    ux = x; uy = y; cerco.push([x, y]);
    bulto(Math.round(x), Math.round(y), 2.6 + azar() * 1.2, ROCA, () => 1, .85);
  }
}

// Version con relieve: se pinta al doble y la pequena sale de juntar cada cuatro pixeles.
let grande;
if (nivel.rocoso) {
  grande = pintarRocoso({ W, H, colores: nivel.rocoso, semilla, radioClaro: CLARO, cerco, campo: { claro, distRio, distSenda, vado, ruido, nube, hash, piedrasVado } });
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) for (let i = 0; i < 3; i++) {
    const p = (y * 2 * W * 2 + x * 2) * 3 + i, f = W * 2 * 3;
    img[(y * W + x) * 3 + i] = (grande[p] + grande[p + 3] + grande[p + f] + grande[p + f + 3]) / 4;
  }
}

function png(archivo, e) {
  const w = W * e, h = H * e, fila = w * 3 + 1, d = Buffer.alloc(fila * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    if (e === 2 && grande) { if (!x) grande.copy(d, y * fila + 1, y * w * 3, (y + 1) * w * 3); continue; }
    const p = ((y / e | 0) * W + (x / e | 0)) * 3; img.copy(d, y * fila + 1 + x * 3, p, p + 3);
  }
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(w); cab.writeUInt32BE(h, 4); cab[8] = 8; cab[9] = 2;
  fs.writeFileSync(new URL(archivo, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
png(`mapa_0${numero}.png`, 1);
if (numero === 1) png('mapa_01_grande.png', 2);

// Los datos de juego de este mapa.
const vectores = lista => lista.map(([x, y]) => 'Vector2(' + Math.round(x) + ', ' + Math.round(y) + ')').join(', ');
return [
  '\t{',
  '\t\t"centro": ' + vectores([[CX, CY]]) + ',',
  '\t\t"zonas": [[' + vectores(puntos) + ']],',
  '\t\t"rutas": [',
  ...caminos.map(r => '\t\t\t[' + vectores(r) + '],'),
  '\t\t],',
  '\t},',
].join('\n');
}

fs.writeFileSync(new URL('../../juego/claros.gd', import.meta.url), [
  '# Generado por disenos/mapas/generar_mapa.js',
  'extends RefCounted', '',
  '## Uno por nivel, en el mismo orden que niveles.gd.',
  'const MAPAS := [',
  ...NIVELES.map((nivel, i) => dibujar(nivel, i + 1)),
  ']', '',
].join('\n'));
