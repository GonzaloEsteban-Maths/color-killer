// Las piezas de la interfaz: piedra, cuero, hueso y piel. Uso: node disenos/interfaz/generar_piezas.js
// Cada pixel ocupa 2 puntos de la pantalla de 1280x720 y ya se guarda agrandado, para que Godot no lo suavice.
// piezas/<material>.png: cinco cuadros seguidos (normal, senalado, pulsado, apagado y elegido). Las esquinas no se estiran y el
// centro se repite: los margenes estan en juego/piezas.gd. friso.png y zocalo.png son las franjas de arriba y de abajo;
// recursos.png, el hueso y la carne de los precios, y bola.png, el boton redondo de las bendiciones.
import { fileURLToPath } from 'node:url';
import { png, hx, cl, az, ns, by, roca, grano, ROCA } from '../pinturas/lapiz.js';
const D = fileURLToPath(new URL('./piezas/', import.meta.url));
const mezcla = (a, b, t) => a.map((v, k) => Math.round(v * (1 - t) + b[k] * t));
/** Ruido que se repite cada `n` pasos, para que el centro encaje consigo mismo. */
const rep = (t, n, k) => { const i = Math.floor(t), u = t - i, s = u * u * (3 - 2 * u); return az((i % n + n) % n, k) * (1 - s) + az(((i + 1) % n + n) % n, k) * s; };
const rep2 = (x, y, n, k) => { const j = Math.floor(y), v = y - j, s = v * v * (3 - 2 * v), m = q => ((q % n) + n) % n; return rep(x, n, k + m(j) * 3.7) * (1 - s) + rep(x, n, k + m(j + 1) * 3.7) * s; };
const TONOS = {
  piedra: ['241e1c', '332b28', '403733', '50443c', '80674e', 'b49770'], cuero: ['2a1a16', '452b1f', '5a3826', '704830', '8a5d3b', 'aa7c50'],
  ocre: ['3a1610', '5e2116', '852b17', 'a63d1d', 'd4672b', 'f7a94c'], piel: ['2a1d17', '35231d', '422e23', '503729', '785039', 'aa754a'], hueco: ['120d0d', '1a1413', '221a18', '2b211d', '3a2d26', '4d3c31'] };
const CONTORNO = hx('17100f'), ORO = hx('f0b04a'), HUESO = hx('d8c9a2');
/** lado y margen, en pixeles de dibujo. rasga: lo irregular que es el borde. */
function pieza(nombre, lado, margen, rasga, detalle) {
  const n = lado - margen * 2, t = TONOS[nombre].map(hx), ES = 5, paso = 4, vueltas = n / paso;
  const borde = (v, k) => { const e = .6 + rep((v - margen) / paso, vueltas, k) * rasga + rep((v - margen) / 2, n / 2, k + 9) * rasga * .3; return e; };
  const hondo = (x, y) => { const a = x - borde(y, 1), b = lado - 1 - x - borde(y, 2), c = y - borde(x, 3), d = lado - 3 - y - borde(x, 4), e = rasga * 1.4 + 1.5;
    return [Math.min(a, b, c, d, ...[[x, y, 5], [lado - 1 - x, y, 6], [x, lado - 3 - y, 7], [lado - 1 - x, lado - 3 - y, 8]].map(([u, v, k]) => (u + v - e - az(k, 3) * rasga * 1.6) * .72)), Math.min(a, c), Math.min(b, d)]; };
  png(D + nombre + '.png', lado * ES, lado, (X, y) => { const s = X / lado | 0, x = X % lado, baja = s === 2 ? 1 : 0, [h, luz, som] = hondo(x, y - baja);
    if (h < 0) return !baja && hondo(x, y - 2)[0] >= 0 ? [10, 6, 6, 150] : [0, 0, 0, 0];      // sombra que deja en lo de detras
    if (h < 1) return [...(s === 1 || s === 4 ? mezcla(CONTORNO, ORO, nombre === 'hueco' && s === 1 ? .5 : .28) : CONTORNO), 255];
    const f = rep2((x - margen) / 8, (y - margen) / 8, n / 8, 11) * .6 + rep2((x - margen) / 4, (y - margen) / 4, n / 4, 21) * .4;
    let l = 1.75 + f * 1.45; if (nombre === 'hueco') { if (luz < 3.4) l -= 1.4; if (som < 2.4) l += 1.1; } else { if (luz < 2.4) l += 1.5; if (som < 2.6) l -= 1.4; }
    l += [0, .9, -.8, -.9, .35][s] + (detalle ? detalle(x, y, h, f, lado) : 0); let c = t[cl(Math.floor(l + by(x, y) * .7 - .2), 0, 5)];
    if (nombre === 'cuero' || nombre === 'piel') { const d = nombre === 'cuero' ? 2 : 4, larga = (luz < som ? (x - borde(y, 1) < y - borde(x, 3) ? y : x) : (lado - x - borde(y, 2) < lado - 2 - y - borde(x, 4) ? y : x)); if (h >= d && h < d + 1.2) c = (larga % 6) < 3 ? (s === 3 ? t[4] : HUESO) : t[0]; }
    // Canto tallado y costura hundida. El centro queda libre para la letra.
    if (nombre === 'piel' && h >= 6 && h < 7) c = mezcla(c, t[0], .7);
    if ((nombre === 'piedra' || nombre === 'ocre') && h < 2 && luz < som) c = mezcla(c, t[5], .66);
    if (s === 4 && h > 1 && h < 3.6) c = grano(x + 7, y + 3) > .26 ? ORO : hx('c97530');      // elegido: repasado a mano con ocre
    if (s === 1 && h > 1 && h < 2.2) c = mezcla(c, ORO, .55);
    if (s === 3) c = mezcla(c, hx('2f2926'), .45); return [...c, 255]; }, 2);
}
const vetas = (x, y, h, f) => Math.abs(f - .5) < .018 ? -1.5 : 0;
pieza('piedra', 48, 8, 1.7, vetas); pieza('ocre', 48, 8, 1.7, vetas); pieza('cuero', 48, 8, 1.7); pieza('hueco', 48, 8, 1.5);
pieza('piel', 96, 16, 3.4, (x, y, h) => h < 4 ? -1 : 0);

// ---- La bolita de las bendiciones: un canto rodado con una estrella pintada. No se estira ----
const PUNTAS = Array.from({ length: 10 }, (_, k) => { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? 3.4 : 8; return [13.5 + Math.cos(a) * r, 13.3 + Math.sin(a) * r]; });
const enEstrella = (x, y) => PUNTAS.reduce((si, [ax, ay], k) => { const [bx, by_] = PUNTAS[(k + 9) % 10]; return (ay > y) !== (by_ > y) && x < (bx - ax) * (y - ay) / (by_ - ay) + ax ? !si : si; }, false);
png(D + 'bola.png', 28 * 5, 28, (X, y) => { const s = X / 28 | 0, x = X % 28, t = TONOS.piedra.map(hx);
  const hondo = v => { const dx = x - 13.5, dy = v - 13, a = Math.atan2(dy, dx); return 12.6 + Math.sin(a * 3 + 1) * .35 + Math.sin(a * 5) * .25 - Math.hypot(dx, dy); };
  const v = y - (s === 2 ? 1 : 0), h = hondo(v);
  if (h < 0) return hondo(v - 2) >= 0 ? [10, 6, 6, 150] : [0, 0, 0, 0];
  if (h < 1) return [...(s === 1 || s === 4 ? mezcla(CONTORNO, ORO, .5) : CONTORNO), 255];
  if (s === 4 && h < 2.6) return [...ORO, 255];
  const luz = (26 - x - v) / 20; let c = t[cl(Math.floor(2.1 + luz * 1.5 + (grano(x, v) - .5) * .9 + by(x, v) * .6 - .2), 0, 5)];
  if (enEstrella(x + .01, v + .01)) c = grano(x + 5, v + 9) > .12 ? (s === 1 || s === 4 ? hx('ffd98a') : ORO) : hx('d2873a');
  else if (enEstrella(x - 1, v - 1) || enEstrella(x + 1, v) || enEstrella(x, v + 1)) c = t[0];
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
