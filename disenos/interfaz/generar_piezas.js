// Las piezas de la interfaz: piedra, ocre, losa y fila. Uso: node disenos/interfaz/generar_piezas.js
// Cada pixel ocupa 2 puntos de la pantalla de 1280x720 y ya se guarda agrandado, para que Godot no lo suavice.
// piezas/<material>.png: cinco cuadros seguidos (normal, senalado, pulsado, apagado y elegido). Las esquinas no se estiran y el
// centro se repite: los margenes estan en juego/piezas.gd. friso.png y zocalo.png son las franjas de arriba y de abajo;
// bola.png es el boton redondo de las bendiciones y trazo.png, el brochazo de ocre que separa los titulos.
// losa es la de las ventanas y fila, la de cada linea de un menu: lisas a proposito, para que se lea bien lo que va encima.
import { fileURLToPath } from 'node:url';
import { png, hx, cl, az, ns, by, roca, grano, ROCA } from '../pinturas/lapiz.js';
const D = fileURLToPath(new URL('./piezas/', import.meta.url));
const mezcla = (a, b, t) => a.map((v, k) => Math.round(v * (1 - t) + b[k] * t));
/** Ruido que se repite cada `n` pasos, para que el centro encaje consigo mismo. */
const rep = (t, n, k) => { const i = Math.floor(t), u = t - i, s = u * u * (3 - 2 * u); return az((i % n + n) % n, k) * (1 - s) + az(((i + 1) % n + n) % n, k) * s; };
const rep2 = (x, y, n, k) => { const j = Math.floor(y), v = y - j, s = v * v * (3 - 2 * v), m = q => ((q % n) + n) % n; return rep(x, n, k + m(j) * 3.7) * (1 - s) + rep(x, n, k + m(j + 1) * 3.7) * s; };
const TONOS = {
  piedra: ['241e1c', '332b28', '403733', '50443c', '80674e', 'b49770'],
  ocre: ['3a1610', '5e2116', '852b17', 'a63d1d', 'd4672b', 'f7a94c'], hueco: ['120d0d', '1a1413', '221a18', '2b211d', '3a2d26', '4d3c31'] };
const CONTORNO = hx('17100f'), ORO = hx('f0b04a'), HUESO = hx('d8c9a2');
/** El borde mellado de un cuadro: da lo que falta hasta el, en total, por donde le da la luz y por donde le da la sombra. */
function mellado(lado, margen, rasga) {
  const n = lado - margen * 2, paso = 4, borde = (v, k) => .6 + rep((v - margen) / paso, n / paso, k) * rasga + rep((v - margen) / 2, n / 2, k + 9) * rasga * .3;
  return (x, y) => { const a = x - borde(y, 1), b = lado - 1 - x - borde(y, 2), c = y - borde(x, 3), d = lado - 3 - y - borde(x, 4), e = rasga * 1.4 + 1.5;
    return [Math.min(a, b, c, d, ...[[x, y, 5], [lado - 1 - x, y, 6], [x, lado - 3 - y, 7], [lado - 1 - x, lado - 3 - y, 8]].map(([u, v, k]) => (u + v - e - az(k, 3) * rasga * 1.6) * .72)), Math.min(a, c), Math.min(b, d)]; };
}
/** Losa lisa: solo el canto tiene relieve. El centro es de un color, sin tramas ni costuras, para que la letra respire.
 *  estados: [centro, canto con luz, canto con sombra] de normal, senalado, pulsado, apagado y elegido. */
function lisa(nombre, lado, margen, rasga, estados) {
  const hondo = mellado(lado, margen, rasga);
  png(D + nombre + '.png', lado * 5, lado, (X, y) => { const s = X / lado | 0, x = X % lado, baja = s === 2 ? 1 : 0, [h, luz, som] = hondo(x, y - baja), [centro, claro, oscuro] = estados[s].map(hx);
    if (h < 0) return !baja && hondo(x, y - 2)[0] >= 0 ? [10, 6, 6, 150] : [0, 0, 0, 0];
    if (h < 1) return [...(s === 1 || s === 4 ? mezcla(CONTORNO, ORO, .35) : CONTORNO), 255];
    if (s === 4 && h < 3) return [...(grano(x + 7, y + 3) > .26 ? ORO : hx('c97530')), 255];
    if (h < 2 || lado > 60 && h < 3 && az(x >> 1, y >> 1) > .45) return [...(luz <= som ? claro : oscuro), 255];
    return [...centro, 255]; }, 2);
}
/** lado y margen, en pixeles de dibujo. rasga: lo irregular que es el borde. */
function pieza(nombre, lado, margen, rasga, detalle) {
  const n = lado - margen * 2, t = TONOS[nombre].map(hx), ES = 5, hondo = mellado(lado, margen, rasga);
  png(D + nombre + '.png', lado * ES, lado, (X, y) => { const s = X / lado | 0, x = X % lado, baja = s === 2 ? 1 : 0, [h, luz, som] = hondo(x, y - baja);
    if (h < 0) return !baja && hondo(x, y - 2)[0] >= 0 ? [10, 6, 6, 150] : [0, 0, 0, 0];      // sombra que deja en lo de detras
    if (h < 1) return [...(s === 1 || s === 4 ? mezcla(CONTORNO, ORO, nombre === 'hueco' && s === 1 ? .5 : .28) : CONTORNO), 255];
    const f = rep2((x - margen) / 8, (y - margen) / 8, n / 8, 11) * .6 + rep2((x - margen) / 4, (y - margen) / 4, n / 4, 21) * .4;
    let l = 1.75 + f * 1.45; if (nombre === 'hueco') { if (luz < 3.4) l -= 1.4; if (som < 2.4) l += 1.1; } else { if (luz < 2.4) l += 1.5; if (som < 2.6) l -= 1.4; }
    l += [0, .9, -.8, -.9, .35][s] + (detalle ? detalle(x, y, h, f, lado) : 0); let c = t[cl(Math.floor(l + by(x, y) * .7 - .2), 0, 5)];
    if ((nombre === 'piedra' || nombre === 'ocre') && h < 2 && luz < som) c = mezcla(c, t[5], .66);
    if (s === 4 && h > 1 && h < 3.6) c = grano(x + 7, y + 3) > .26 ? ORO : hx('c97530');      // elegido: repasado a mano con ocre
    if (s === 1 && h > 1 && h < 2.2) c = mezcla(c, ORO, .55);
    if (s === 3) c = mezcla(c, hx('2f2926'), .45); return [...c, 255]; }, 2);
}
const vetas = (x, y, h, f) => Math.abs(f - .5) < .018 ? -1.5 : 0;
pieza('piedra', 48, 8, 1.7, vetas); pieza('ocre', 48, 8, 1.7, vetas); pieza('hueco', 48, 8, 1.5);
lisa('losa', 96, 16, 3, Array(5).fill(['2b2320', '6b5546', '15100e']));
lisa('fila', 48, 8, 1.2, [['3a2f2a', '56463c', '241c19'], ['524034', 'c98f45', '2c211b'], ['2a211e', '1a1412', '4a3b32'], ['2f2724', '3b312c', '221b18'], ['4b3a2e', 'f0b04a', '2c211b']]);

// ---- El brochazo de ocre que va debajo de los titulos: mas gordo por donde empieza y gastado por donde acaba ----
png(D + 'trazo.png', 240, 4, (x, y) => { const q = x / 240, alto = 1.5 * (1 - q * .55) + (ns(x / 9, 3) - .5) * 1.1, h = alto - Math.abs(y - 1.5 - (ns(x / 40, 9) - .5) * .8);
  return h > 0 && grano(x, y + 5) > .16 + q * .42 ? [...hx(grano(x + 3, y) > .5 ? 'c9782c' : 'a85a1e'), 255] : [0, 0, 0, 0]; }, 2);

// ---- La bolita de las bendiciones: un canto rodado. No se estira. Su estrella es un icono rupestre: ver generar_iconos.js ----
png(D + 'bola.png', 28 * 5, 28, (X, y) => { const s = X / 28 | 0, x = X % 28, t = TONOS.piedra.map(hx);
  const hondo = v => { const dx = x - 13.5, dy = v - 13, a = Math.atan2(dy, dx); return 12.6 + Math.sin(a * 3 + 1) * .35 + Math.sin(a * 5) * .25 - Math.hypot(dx, dy); };
  const v = y - (s === 2 ? 1 : 0), h = hondo(v);
  if (h < 0) return hondo(v - 2) >= 0 ? [10, 6, 6, 150] : [0, 0, 0, 0];
  if (h < 1) return [...(s === 1 || s === 4 ? mezcla(CONTORNO, ORO, .5) : CONTORNO), 255];
  if (s === 4 && h < 2.6) return [...ORO, 255];
  const luz = (26 - x - v) / 20; let c = t[cl(Math.floor(2.1 + luz * 1.5 + (grano(x, v) - .5) * .9 + by(x, v) * .6 - .2), 0, 5)];
  if (s === 1 && h < 2.2) c = mezcla(c, ORO, .55); if (s === 3) c = mezcla(c, hx('2f2926'), .55);
  return [...c, 255]; }, 2);

// ---- Franjas de arriba y de abajo: la pared de la cueva, con el canto roto ----
const ANCHO = 1280, canto = (x, k, alto) => ns(x / 38, k) * alto * .5 + ns(x / 11, k + 4) * alto * .32 + ns(x / 4, k + 8) * alto * .18;
const franja = (nombre, alto, abajo) => {
  png(D + nombre + '.png', ANCHO, alto, (x, y) => { const h = abajo ? y - canto(x, 3, 7) : alto - 4 - y - canto(x, 40, 6);
    if (h < 0) { const s = abajo ? 0 : alto - y; return !abajo && h > -4 ? [8, 5, 5, Math.round(120 + h * 24)] : [0, 0, 0, 0]; }
    if (h < 1) return [...CONTORNO, 255];
    let l = roca(x / 1.2 + 90, (y + (abajo ? 200 : 40)) / 1.2, 1.5); if (abajo ? h < 3 : h < 2.4) l = abajo ? Math.min(5, l + 2) : Math.max(0, l - 1); if (abajo && h > 3 && h < 5) l = Math.max(0, l - 1);
    if (h > 1 && h < 2 && !abajo) return [...mezcla(ROCA[l], ORO, .48), 255];
    return [...mezcla(ROCA[l], CONTORNO, .28), 255]; }, 2); };
franja('friso', 28, false); franja('zocalo', 84, true);

// ---- Los tres recursos: huesos, carne y madera, de 11 x 11 ----
const TINTAS = { K: CONTORNO, H: hx('fff2ce'), h: hx('c9b68c'), R: hx('d34829'), P: hx('ffb674'), r: hx('7c2a1f'), M: hx('bf8349'), m: hx('74492f'), C: hx('ffd28d') };
const RECURSOS = [[
  '.......KK..', '......KHHK.', '......KHHHK', '.....KHHHhK', '....KHhKKK.', '...KHhK....', '.KKKhK.....', 'KHHHhK.....', 'KhHHK......', '.KhhK......', '..KK.......'], [
  '.....KKKK..', '...KKRRRRK.', '..KRPPRRRRK', '..KRPRRRRRK', '.KRRRRRRRrK', '.KRRRRRRrrK', '.KRRRRRrrK.', '.KKRRrrrK..', 'KHHKKKKK...', 'KHHHK......', '.KhhK......'], [
  '...........', '...KKKKKK..', '..KCCKMMMK.', '.KCmCCKmmmK', '.KCCmCKmmmK', '..KCCKKKKKK', '.KKKKCCKMMK', 'KMMMKCmCCKK', 'KmmmKCCmCK.', 'KmmmmKCCK..', '.KKKKKKK...']];
png(D + 'recursos.png', 33, 11, (x, y) => { const c = TINTAS[RECURSOS[x / 11 | 0][y][x % 11]]; return c ? [...c, 255] : [0, 0, 0, 0]; }, 2);

// El volumen se marca con una punta de hueso sobre una ranura de carbon.
for (const activo of [false, true]) {
  png(D + (activo ? 'punta_ocre' : 'punta') + '.png', 11, 12, (x, y) => {
    const d = Math.abs(x - 5) + Math.abs(y - 5.5) * .8;
    if (d > 5) return [0, 0, 0, 0];
    const cara = activo ? ORO : HUESO;
    return [...(d > 4 ? CONTORNO : d < 1.6 ? hx('8e3219') :
      x < 5 ? mezcla(cara, hx('fff4cd'), .55) : mezcla(cara, CONTORNO, .18)), 255];
  }, 2);
}
for (const lleno of [false, true]) {
  png(D + (lleno ? 'volumen' : 'ranura') + '.png', 8, 5, (x, y) => {
    const tonos = lleno ? ['ffce75', 'da792f', 'ad4420'] : ['261914', '35221b', '765338'];
    return [...(y === 0 || y === 4 ? CONTORNO : hx(tonos[y - 1])), 255];
  }, 2);
}
