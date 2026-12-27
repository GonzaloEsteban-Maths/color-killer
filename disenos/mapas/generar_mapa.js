// Dibuja el boceto del mapa. Uso: node disenos/mapas/generar_mapa.js [semilla]
// Crea mapa_01.png (tamano real, 960x540) y mapa_01_grande.png (x2, para verlo).
import fs from 'node:fs';
import zlib from 'node:zlib';
const W = 960, H = 540, CX = 155, CY = 406, CLARO = 99;
const semilla = Number(process.argv[2] || 7);
let s = semilla * 7919;
const azar = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const hash = (x, y, k) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(k + semilla, 974711); h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
const suave = t => t * t * (3 - 2 * t);
function ruido(x, y, esc, k) {
  x /= esc; y /= esc; const i = Math.floor(x), j = Math.floor(y), u = suave(x - i), v = suave(y - j);
  return (hash(i, j, k) * (1 - u) + hash(i + 1, j, k) * u) * (1 - v) + (hash(i, j + 1, k) * (1 - u) + hash(i + 1, j + 1, k) * u) * v;
}
const nube = (x, y, esc, k) => ruido(x, y, esc, k) * .6 + ruido(x, y, esc / 2, k + 1) * .27 + ruido(x, y, esc / 4, k + 2) * .13;
const rgb = h => [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
const pal = l => l.split(' ').map(rgb);
const HIERBA = pal('66803f 748c45 83994c 95a656'), TIERRA = pal('a07a4b b08a57 bf9a65'), ARENA = pal('b99b68 cdb27c');
const AGUA = pal('2f6478 3a788a 4b8f9c 78b3b3'), ROCA = pal('4b4a4c 6b6966 8b8880 aeaa9d');
const HOJA = pal('263f2c 345432 446a38 5c8242'), PINO = pal('1f3a35 2b4d42 3b6350 527c5e');
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
const img = Buffer.alloc(W * H * 3);
const pon = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; img.set(c, (y * W + x) * 3); };
const sombra = (x, y) => { x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= W || y >= H) return; const p = (y * W + x) * 3; img[p] *= .66; img[p + 1] *= .7; img[p + 2] *= .78; };
const tono = (lista, v, x, y) => { const f = Math.max(0, Math.min(.999, v)) * (lista.length - 1), i = Math.floor(f); return lista[Math.min(lista.length - 1, i + ((f - i) > .3 + BAYER[(y & 3) * 4 + (x & 3)] / 40 ? 1 : 0))]; };

// Rio: atraviesa el valle. Tres vados por donde se puede cruzar.
const rioX = y => 530 + Math.sin(y / 78 + .6) * 48 + Math.sin(y / 27) * 7;
const VADOS = [92, 264, 428];
const vado = y => Math.min(...VADOS.map(v => Math.abs(y - v)));
const distRio = (x, y) => Math.abs(x - rioX(y)) + (ruido(x, y, 9, 40) - .5) * 5;
const claro = (x, y) => Math.hypot((x - CX) / 1.25, y - CY) + (nube(x, y, 40, 50) - .5) * 50;
// Los mismos puntos guian a las tropas y dibujan las sendas en el suelo.
const cruce = y => [[rioX(y) + 52, y], [rioX(y), y], [rioX(y) - 52, y]];
const rutas = [
  [[844,-26], [826,38], [746,84], [672,52], ...cruce(VADOS[0]),
    [424,65], [334,118], [235,96], [138,158], [176,239], [143,305], [CX,CY]],
  [[977,-17], [905,55], [858,137], [745,144], [685,224], [613,214],
    ...cruce(VADOS[1]), [377,222], [300,246], [278,309], [212,337], [CX,CY]],
  [[989,108], [918,161], [902,255], [805,278], [766,387], [672,451],
    ...cruce(VADOS[2]), [416,464], [351,410], [267,436], [CX,CY]],
];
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
const distSenda = (x, y) => { let m = 1e9; for (const [a, b] of SENDAS) { const d = (a - x) ** 2 + (b - y) ** 2; if (d < m) m = d; } return Math.sqrt(m); };

// Suelo
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
  let c = tono(HIERBA, (nube(x, y, 60, 1) - .22) * 1.7, x, y);
  const cl = claro(x, y), se = distSenda(x, y) + (ruido(x, y, 7, 60) - .5) * 9;
  if (cl < CLARO || se < 9) c = tono(TIERRA, (nube(x, y, 22, 9) - .2) * 1.6, x, y);
  else if (cl < CLARO + 4 || se < 11) c = (x + y) & 1 ? TIERRA[0] : HIERBA[0];
  const r = distRio(x, y), va = vado(y), ancho = 19;
  if (r < ancho + 5) c = r < ancho + 1.2 ? ARENA[0] : ARENA[1];
  if (r < ancho) {
    c = r > ancho - 2 ? AGUA[2] : r > 10 ? AGUA[1] : AGUA[0];
    if (va < 11 + ruido(x, y, 6, 70) * 5) c = r > ancho - 3 ? AGUA[3] : AGUA[2];
    if (hash(x >> 2, y, 5) > .955 && ruido(x, y, 12, 6) > .4) c = AGUA[3];
  }
  pon(x, y, c);
}
// Matitas de hierba y flores
for (let i = 0; i < 6000; i++) {
  const x = azar() * W | 0, y = azar() * H | 0, q = azar();
  if (claro(x, y) < CLARO + 7 || distRio(x, y) < 26 || distSenda(x, y) < 13) continue;
  if (q < .9) { const c = q < .5 ? HIERBA[0] : HIERBA[3]; pon(x, y, c); pon(x + 1, y - 1, c); pon(x - 1, y - 1, c); }
  else { pon(x, y, rgb(q < .95 ? 'e6d9a8' : 'c9735a')); pon(x + 1, y, HIERBA[0]); }
}
// Piedrecitas del claro
for (let i = 0; i < 230; i++) { const x = CX + (azar() - .5) * 220 | 0, y = CY + (azar() - .5) * 170 | 0; if (claro(x, y) < CLARO - 3) { pon(x, y, TIERRA[2]); pon(x + 1, y + 1, rgb('8a673f')); } }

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
  else if (o.t === 'pino') { bulto(o.x, o.y, o.r, PINO, a => .84 + .2 * Math.cos(a * 8 + g)); bulto(o.x, o.y, o.r * .45, PINO.slice(1).concat([rgb('6d9670')]), a => .85 + .2 * Math.cos(a * 6 + g)); }
  else bulto(o.x, o.y, o.r, HOJA, a => .9 + .1 * Math.sin(a * 6 + g) + .05 * Math.sin(a * 3));
}
// Piedras de los vados
for (const v of VADOS) for (let i = 0; i < 14; i++) { const y = v + (azar() - .5) * 17, x = rioX(y) + (azar() - .5) * 34; bulto(x | 0, y | 0, 1.6 + azar(), ROCA, () => 1); }
// Limite de construccion y piedras alrededor de la hoguera.
const puntos = [];
{
  let ux = 1e9, uy = 1e9;
  for (let a = 0; a < 6.28; a += .01) {
    let d = 0, x = CX, y = CY;
    while (claro(x, y) < CLARO - 1) { d++; x = CX + Math.cos(a) * d; y = CY + Math.sin(a) * d; }
    if (!puntos.length || Math.hypot(x - puntos.at(-1)[0], y - puntos.at(-1)[1]) >= 5) puntos.push([Math.round(x), Math.round(y)]);
    if (Math.hypot(x - ux, y - uy) < 11 || distSenda(x, y) < 15) continue;
    ux = x; uy = y;
    bulto(Math.round(x), Math.round(y), 2.6 + azar() * 1.2, ROCA, () => 1, .85);
  }
}

function png(archivo, e) {
  const w = W * e, h = H * e, fila = w * 3 + 1, d = Buffer.alloc(fila * h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const p = ((y / e | 0) * W + (x / e | 0)) * 3; img.copy(d, y * fila + 1 + x * 3, p, p + 3); }
  const trozo = (t, b) => { const c = Buffer.concat([Buffer.from(t), b]), o = Buffer.alloc(8 + c.length); o.writeUInt32BE(b.length); c.copy(o, 4); o.writeUInt32BE(zlib.crc32(c) >>> 0, 4 + c.length); return o; };
  const cab = Buffer.alloc(13); cab.writeUInt32BE(w); cab.writeUInt32BE(h, 4); cab[8] = 8; cab[9] = 2;
  fs.writeFileSync(new URL(archivo, import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), trozo('IHDR', cab), trozo('IDAT', zlib.deflateSync(d, { level: 9 })), trozo('IEND', Buffer.alloc(0))]));
}
png('mapa_01.png', 1); png('mapa_01_grande.png', 2);

// Genera los datos de juego junto con las dos imagenes del mapa.
function vectores(lista) {
  return lista.map(([x, y]) => 'Vector2(' + Math.round(x) + ', ' + Math.round(y) + ')').join(', ');
}
fs.writeFileSync(new URL('../../juego/claros.gd', import.meta.url), [
  '# Generado por disenos/mapas/generar_mapa.js',
  'extends RefCounted', '',
  'const CENTRO := ' + vectores([[CX,CY]]),
  'const ZONAS := [[' + vectores(puntos) + ']]',
  'const RUTAS := [',
  ...caminos.map(r => '\t[' + vectores(r) + '],'),
  ']', '',
].join('\n'));
