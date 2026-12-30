// Dibujos de los efectos: lo que queda de los jefes, casillas 112 a 117. Los llama generar_efectos.js, que explica las herramientas.
//   112 a 114 un esqueleto tumbado que ocupa tres casillas: cola, cadera con su pata y costillas
//   115 craneo de Sarka · 116 craneo de Cuerno Rojo, con sus cuernos rojos · 117 hueso largo suelto
// Cada pixel de aqui es un pixel del juego: van con "tamano" 24. Las casillas de un esqueleto se juntan con "sitio", en su ficha:
// 24 puntos de una a la siguiente. Todo mira a la derecha.
export default ({ LADO, pon, filas, BLANCO, HUESO, HUESO_MEDIO, HUESO_SOMBRA, FUEGO, OCRE, CARBON }) => {
  const LARGO = LADO * 3;
  const punto = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && x < LARGO) pon(112 + Math.floor(x / LADO), x % LADO, y, c); };
  const bola = (x, y, r, c) => { for (let j = -Math.ceil(r); j <= r; j++) for (let i = -Math.ceil(r); i <= r; i++) if (i * i + j * j <= r * r) punto(x + i, y + j, c); };
  // Un hueso que sigue un camino: primero su sombra, un pixel mas abajo, y encima el hueso.
  const hueso = (camino, grueso, claro) => {
    for (const [baja, c] of [[1, HUESO_SOMBRA], [0, claro]]) for (let k = 0; k <= 60; k++) { const [x, y] = camino(k / 60); bola(x, y + baja, grueso(k / 60), c); }
  };
  const lomo = x => 22 + 3 * Math.sin(x / LARGO * Math.PI * 1.6 + 2.4);
  // Costillas: las de arriba, mas cortas y en sombra; las de abajo, enteras.
  for (let n = 0; n < 9; n++) {
    const x = 70 + n * 8, largo = 9 + 9 * Math.sin((n + 1.2) / 10 * Math.PI);
    hueso(t => [x - 7 * t + 3 * Math.sin(t * Math.PI), lomo(x) - largo * .8 * t], () => .8, HUESO_MEDIO);
    hueso(t => [x - 8 * t + 5 * Math.sin(t * Math.PI), lomo(x) + largo * t], t => 1.3 - t * .5, HUESO);
  }
  // La pata: muslo, cana y pie.
  hueso(t => [58 - 10 * t, lomo(58) + 1 + 11 * t], t => t < .12 || t > .88 ? 2.4 : 1.5, HUESO);
  hueso(t => [48 + 9 * t, lomo(58) + 13 + 7 * t], t => t > .88 ? 1.8 : 1.1, HUESO);
  hueso(t => [57 + 7 * t, lomo(58) + 20 + t], () => .8, HUESO_MEDIO);
  // El espinazo: vertebras sueltas, que engordan de la cola a la cadera, con su punta hacia arriba.
  for (let x = 3; x < LARGO - 1; x += 4) {
    const r = Math.min(2.4, .8 + x / 40);
    bola(x, lomo(x) + 1, r, HUESO_SOMBRA);
    bola(x, lomo(x), r, HUESO);
    if (r > 1.4) { punto(x - 1, lomo(x) - r - 1, HUESO_MEDIO); punto(x - 1, lomo(x) - r - 2, HUESO_MEDIO); punto(x, lomo(x) - 1, BLANCO); }
  }
  bola(59, lomo(59) + 1, 4.4, HUESO_SOMBRA); bola(59, lomo(59), 4.4, HUESO); bola(59, lomo(59), 1.5, CARBON[1]);

  const c = { w: BLANCO, h: HUESO, m: HUESO_MEDIO, s: HUESO_SOMBRA, k: CARBON[1], r: FUEGO[2], q: OCRE[2] };
  filas(115, [
    '..h...h....h......................',
    '..hh..hh...hh.....................',
    '...hh..hhh..hhhhhhhh..............',
    'h...hh.hhhhhhhhhhhhhhhhh..........',
    'hhh..hhhhhhkkkkhhhhhhhhhhhhh......',
    '.hhhhhhhhhkkkkkkhhhkkkhhhhhhhhh...',
    '...hhhhhhhkkkkkkhhkkkkkhhhhhkkhh..',
    'mmmmhhhhhhhkkkkhhhhkkkhhhhhhhkhhh.',
    '..mmmhhhhhhhhhhhhhhhhhhhhhhhhhhhhh',
    '...smmhhhhhmmmmmmmhhhhhhhhhhhhhhhm',
    '....smmhhmmsssssswmmwmmwmmwmmwmmw.',
    '....shhhm........w..w..w..w..w..w.',
    '.....hhhh.........................',
    '.....shhhhh....w..w..w..w..w......',
    '......shhhhhhhhwhhwhhwhhwhhwhhh...',
    '.......smmhhhhhhhhhhhhhhhhhhhhm...',
    '.........ssmmmmmmmmmmmmmmmmmms....',
    '............sssssssssssssss.......'], c);
  filas(116, [
    '...hh..hh..hh.................rr.',
    '..hhhhhhhhhhhhh.............rrr..',
    '.hhhhhhhhhhhhhhh..........rrrr...',
    'hhhhhhhhhhhhhhhhh.......rrrrq....',
    '.hhhhhkkkhhhhhhhhh....rrrrqq.....',
    'hhhhhkkkkkhhhhhhhhh.rrrrrqq......',
    'hhhhhkkkkkhhhhhhhhhhrrrrq........',
    '.hhhhhkkkhhhhhkkkhhhhhqq......r..',
    'hhhhhhhhhhhhhkkkkkhhhhhh.....rr..',
    '.mhhhhhhhhhhhkkkkkhhhhhhhhh.rrr..',
    'mmmmhhhhhhhhhhkkkhhhhkkhhhhhrrq..',
    '.mmmmmhhhhhhhhhhhhhhkkkkhhhhhqq..',
    '..s.smmmmhhhhhhhhhhhhkkhhhhhhhh..',
    '.....ssmmmhhhhhhhhhhhhhhhhhhhhhh.',
    '.........smmhhhhhhhmmmmmhhhhhhhh.',
    '..........ssmmmmmmmsssssmmhhhhhm.',
    '............hhhhhhhhhhhh..shhhm..',
    '............smmmmmmmmmmmm...mm...',
    '..............ssssssssss.........'], c);
  filas(117, [
    '.hh...................hh.',
    'hhhhh...............hhhhh',
    'hhhhhhhhhhhhhhhhhhhhhhhhm',
    '.mhhhmmmmmmmmmmmmmmmhhhm.',
    'hhhhmsssssssssssssssmhhhm',
    'mhhms...............smhms',
    '.mms.................sms.'], c);
};
