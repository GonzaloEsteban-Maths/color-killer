// Dibujos de los efectos: golpes, casillas 48 a 63. Los llama generar_efectos.js, que explica las herramientas.
//   48 a 50 golpe seco de maza · 51 a 54 polvo que se abre y se deshace · 55 pluma · 56 astilla de madera · 57 raya fina de aire
//   58 y 63 manchas de sangre medianas, 59 grande · 60 y 61 huesos que quedan en el suelo, de animal pequeno y grande · 62 piedra
//   y dos que estaban libres: 14 y 15 zarpazo pequeno
// La pluma, la astilla, la raya y el zarpazo miran a la derecha. Cada pixel de aqui es un pixel del juego: van con "tamano" 24.
export default ({ rgb, pinta, filas, BLANCO, HUESO, HUESO_MEDIO, HUESO_SOMBRA, SANGRE, TIERRA, ROCA, MADERA, CARBON, OCRE, AZUL }) => {
  // 118 a 121: gotas y filamentos que se parten en vuelo.
  const baba = { v: rgb('71328f'), V: rgb('b465dd'), Y: rgb('ebbbff'), b: BLANCO };
  filas(118, ['.vv.', 'vYVv', 'vVVv', '.vv.'], baba);
  filas(119, ['..............YYV.', '....VYYYYVVVVVbYVV', 'VVVVVVvvvv..vVVVVv', '.............vvvv.'], baba);
  filas(120, ['...........YYV.', 'VVV..VVVVVYbYVV', '..v.......VVVVv', '...........vvv.'], baba);
  filas(121, ['......YV.', 'V....YbVV', '.....vVVv', '......vv.'], baba);
  // 122 a 126: corona irregular de saliva que se abre en el impacto.
  for (let f = 0; f < 5; f++) {
    pinta(122 + f, (x, y) => {
      const radio = Math.hypot(x, y);
      const a = Math.atan2(y, x);
      const pico = Math.max(0, Math.cos(7 * a + Math.sin(3 * a) * 1.7)) ** 3;
      const borde = 5 + f * 2 + Math.sin(4 * a) * 1.6 + pico * (3 + f * 1.5);
      if (radio > borde || radio < f * 4 - 2 + Math.sin(5 * a)) return null;
      if (radio > borde - 1.3) return baba.v;
      return radio > borde - 3 && y < 1 ? baba.Y : baba.V;
    });
  }
  // Un azar siempre igual para cada pixel.
  const az = (x, y, k = 0) => { const s = Math.sin(x * 12.9898 + y * 78.233 + k * 37.719) * 43758.5453; return s - Math.floor(s); };

  // ---- Golpe seco: un bloque de hueso que revienta en trozos gordos y cortos. Nada de rayos finos ----
  const LADOS = [[10, 1], [68, .78], [115, 1.05], [172, .85], [232, 1], [290, .8], [335, .95]];
  [[0, 6, 4.6], [5, 10.5, 2.5], [9, 12.5, 1.3]].forEach(([desde, hasta, ancho], n) => pinta(48 + n, (x, y) => {
    const d = Math.hypot(x, y);
    if (n === 0 && d < 5) return d < 3.4 ? BLANCO : HUESO;
    for (const [grados, largo] of LADOS) {
      const a = grados * Math.PI / 180, l = x * Math.cos(a) + y * Math.sin(a), t = Math.abs(y * Math.cos(a) - x * Math.sin(a));
      if (l > desde * largo && l < hasta * largo && t < ancho * (n === 0 ? 1 - l / 9 : 1)) return n === 0 ? HUESO : n === 1 ? (l < 8 * largo ? BLANCO : OCRE[0]) : HUESO_MEDIO;
    }
    return null;
  }));

  // ---- Polvo: una bola de tierra que se abre, se agujerea y se queda en jirones ----
  [[4.2, 0], [6.8, 0], [8.8, .28], [9.8, .6]].forEach(([radio, falta], n) => pinta(51 + n, (x, y) => {
    const v = y * 1.25, a = Math.atan2(v, x), d = Math.hypot(x, v), borde = radio * (.84 + .16 * Math.sin(a * 4 + n * 2.1) + .09 * Math.sin(a * 7 + n));
    if (d > borde) return null;
    const bulto = Math.sin(x * .75 + n * 1.9) + Math.sin(y * .95 + x * .35 + n * 2.6);
    if (falta && bulto < -1.9 + falta * 2.9 && d < borde * .9) return null;
    const luz = -(x * .55 + v) / radio + bulto * .18;
    return luz > .42 ? TIERRA[0] : luz > -.28 ? TIERRA[1] : TIERRA[2];
  }));

  filas(55, [
    '....hhhhh....',
    '.shhwwwwwhh..',
    'sssssssssssa.',
    '..hhwwwwhaaa.',
    '....hhhaa....'], { w: BLANCO, h: HUESO, s: HUESO_SOMBRA, a: AZUL[1] });
  filas(56, [
    '......lll..',
    '..lllllmmmm',
    'mmmmdddd...'], { l: MADERA[0], m: MADERA[1], d: MADERA[2] });
  filas(57, ['m..mm.hhhhhhwwww'], { w: BLANCO, h: HUESO, m: HUESO_MEDIO });

  // ---- Manchas de sangre: un charco aplastado con el borde roto y salpicones sueltos ----
  [[58, 12, 2, [[-17, -2, 1.6], [16, 4, 2.2], [13, -7, 1.3]]], [59, 18, 5, [[-22, 3, 1.8], [21, -5, 2.4], [18, 9, 1.6], [-15, -10, 1.5]]], [63, 13, 8.3, [[-15, 4, 2.1], [17, -3, 1.4], [6, 9, 1.5]]]].forEach(([casilla, radio, k, sueltas]) => pinta(casilla, (x, y) => {
    const v = y * 1.9, a = Math.atan2(v, x), d = Math.hypot(x, v), borde = radio * (.8 + .13 * Math.sin(a * 3 + k) + .1 * Math.sin(a * 5 + k * 2) + .06 * Math.sin(a * 11 + k));
    if (sueltas.some(([gx, gy, r]) => Math.hypot(x - gx, (y - gy) * 1.4) < r)) return SANGRE[2];
    if (d > borde) return null;
    return d > borde - 1.8 ? SANGRE[2] : az(Math.floor(x / 3), Math.floor(y), k) > .93 && y < 0 ? SANGRE[0] : SANGRE[1];
  }));

  // ---- Huesos en el suelo ----
  const huesos = { h: HUESO, m: HUESO_MEDIO, s: HUESO_SOMBRA, k: CARBON[1] };
  filas(60, [
    '..................hhhh........',
    '......h..h..h....hhhhhhhh.....',
    '.....h..h..h..h..hkkhhhhhhh...',
    'mm.mmhmmhmmhmmhmm.mhhhhhhmmmh.',
    '..s..h..h..h..h...smmmkhkhkh..',
    '......m..m..m.......shhhhm....',
    '.......s..s..s.......sss......',
    '...hmm........................',
    '......mmh.....................'], huesos);
  filas(61, [
    '...........hh....hh...hh..................',
    '..........hh....hh...hh...hh...hhhhhh.....',
    '.........hh....hh...hh...hh..hhhhhhhhhh...',
    '.........h.....h....h....h..hhhhkkkhhhhhh.',
    '........hh....hh...hh...hh..hhhkkkkhhhhhhh',
    '.mm.mmmmhmmmmmhmmmmhmmmmhmm.mhhhkkhhhhhkhh',
    'mmm.mmmmhmmmmmhmmmmhmmmmhmm.smhhhhhhhhhhmm',
    '..s.s...hs....hs...hs...hs...smmhhhmkhkhk.',
    '........mm....mm...mm...mm....ssmmms......',
    '.........m.....m....m....m....hhhhhhhkhkh.',
    '.........mm....mm...mm...mm....smhhhhhhm..',
    '..........ss....ss...ss...ss.....sssss....',
    '..hh.........................hh...........',
    '..hmmmmmmmmhh...........mmmmmmh...........',
    '...sssssssmmh...........ssssssm...........'], huesos);

  filas(62, [
    '...lll...',
    '.lllllmm.',
    'lllmmmmmd',
    'lmmmmmmdd',
    '.mmmdddd.',
    '..dddd...'], { l: ROCA[0], m: ROCA[1], d: ROCA[2] });

  // ---- Zarpazo pequeno: tres cortes de arriba abajo, y lo que queda de ellos ----
  [0, 1].forEach(n => pinta(14 + n, (x, y) => {
    const t = (y + 10) / 20, curva = 5 * Math.sin(Math.min(1, Math.max(0, t)) * Math.PI) - 2;
    if (t < (n ? .5 : 0) || t > 1) return null;
    for (const [cx, sube] of [[-7, 2], [0, 0], [7, 2]]) {
      const u = (y - sube + 10) / 20, ancho = (n ? 1 : 2.2) * Math.sin(Math.min(1, Math.max(0, u)) * Math.PI), l = x - cx - curva;
      if (Math.abs(l) <= ancho && u > 0) return n ? OCRE[1] : l > ancho - 1.1 ? OCRE[1] : l < 0 ? HUESO : BLANCO;
    }
    return null;
  }));
};
