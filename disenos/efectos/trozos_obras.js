// Dibujos de los efectos: obras, casillas 80 a 95. Los llama generar_efectos.js, que explica las herramientas.
//   80 a 84 nube de polvo que crece y se rompe · 85 a 88 humo negro que sube · 89 tablon · 90 estaca · 91 astilla
//   92 trozo de cuero · 93 escombros de madera · 94 escombros de piedra · 95 mota, que se tine
// En las nubes y los escombros un pixel es un pixel del juego (tamano 24). El tablon, la estaca y el cuero van a 2 (tamano 12)
// y la astilla y la mota, a 3 (tamano 8).
export default ({ pinta, filas, TIERRA, ROCA, MADERA, CARBON, HUESO, HUESO_MEDIO, HUESO_SOMBRA }) => {
  const BORDE = [0x2a, 0x1a, 0x18];
  // Una nube de borde duro, hecha de bolas. Casi lisa: clara por arriba, en sombra por abajo y una muesca donde se juntan dos bolas.
  // agujeros: bolas que se quitan, para que se rompa.
  // plano: por cuanto se aplastan las bolas. Lo que queda al final son jirones, no bolas.
  const nube = (casilla, bolas, tonos, agujeros = [], plano = 1) => pinta(casilla, (x, y) => {
    const dentro = ([bx, by, r]) => Math.hypot(x - bx, (y - by) * plano) < r;
    if (agujeros.some(dentro)) return null;
    const suya = bolas.findLast(dentro);
    if (!suya) return null;
    const hay = (dx, dy) => bolas.some(([bx, by, r]) => Math.hypot(x + dx - bx, (y + dy - by) * plano) < r);
    if (!hay(-1.5, -3)) return tonos[0];
    if (!hay(1, 2)) return tonos[3];
    if (!hay(1.5, 5)) return tonos[2];
    const lejos = Math.hypot(x - suya[0], (y - suya[1]) * plano) / suya[2];
    return lejos > .8 && (suya[0] - x) + (suya[1] - y) * 2 > suya[2] * .9 ? tonos[0] : tonos[1];
  });
  const POLVO = [[0xc8, 0xb4, 0x8c], [0xa9, 0x8c, 0x66], [0x8a, 0x6d, 0x4c], TIERRA[3]], HUMO = [CARBON[0], [0x54, 0x4c, 0x50], [0x40, 0x39, 0x3d], CARBON[2]];
  nube(80, [[-4, 1, 4], [4, 1, 4], [0, -1, 5]], POLVO);
  nube(81, [[-9, 3, 5], [9, 3, 5], [-4, -3, 7], [5, -2, 6.5], [0, 3, 6]], POLVO);
  nube(82, [[-14, 4, 6], [14, 4, 6], [-9, -4, 8], [8, -5, 8.5], [0, -8, 7], [-4, 4, 7], [6, 4, 7]], POLVO);
  nube(83, [[-17, 3, 5.5], [17, 2, 6], [-11, -7, 7], [10, -9, 7.5], [0, -13, 6], [-5, 5, 6], [7, 5, 6]], POLVO,
    [[0, -4, 5.5], [-14, -1, 3], [13, -2, 3.5], [3, -10, 2.5]]);
  nube(84, [[-17, 1, 5], [18, -1, 5], [-11, -11, 5.5], [11, -13, 6], [-1, -17, 3.5], [7, 4, 4], [-6, 5, 3.5]], [POLVO[0], POLVO[1], POLVO[1], POLVO[2]],
    [[-15, 3, 3], [8, -11, 4], [16, 1, 3], [-9, -9, 3]], 2.2);

  nube(85, [[-5, 3, 4.5], [5, 3, 4.5], [0, 4, 5], [0, -2, 6]], HUMO);
  nube(86, [[7, 8, 5.5], [-6, 7, 6], [0, 3, 6], [7, 0, 7], [-6, -3, 7.5], [3, -10, 6]], HUMO);
  nube(87, [[11, 9, 5], [-8, 9, 7], [1, 5, 8], [0, -4, 8], [11, -2, 7.5], [-10, -3, 7.5], [-4, -13, 6], [5, -13, 7.5]], HUMO);
  nube(88, [[11, 8, 5.5], [-11, 5, 6], [12, -6, 6.5], [-11, -9, 7], [3, -17, 6.5], [-1, 0, 6]], [HUMO[1], HUMO[1], HUMO[2], HUMO[2]],
    [[8, 9, 3.5], [-8, 7, 4], [9, -4, 4], [-7, -7, 4], [6, -15, 3.5], [1, 2, 3]], 1.7);

  const letras = { o: BORDE, W: MADERA[0], w: MADERA[1], v: MADERA[2], H: HUESO, h: HUESO_MEDIO, j: HUESO_SOMBRA,
    R: ROCA[0], r: ROCA[1], q: ROCA[2] };
  filas(89, [
    '..oooooooooooooooo..',
    '.oWWWWWWWWWWWWWWWoo.',
    'oWwwwwwvvwwwwwwWWwWo',
    '.owwvwwwwwwwwvwwwoo.',
    '..ooooooooooooooo...'], letras, 2);
  filas(90, [
    '...ooooooooooooooo...',
    '.ooWWWWWWWWWWWWWWooo.',
    'oHhwWWWwwwwwwWWwHHHHo',
    'ohjwwwwvvwwwwwwwhhho.',
    '.oovvvvvvvvvvvvvooo..',
    '...ooooooooooooo.....'], letras, 2);
  filas(91, [
    '..........oo',
    '......oooHHo',
    '...oooWWWho.',
    '.ooWWwwwoo..',
    'owwwvooo....',
    'oooo........'], letras, 3);
  filas(92, [
    'ooooo..............',
    'oWWHWoooo..........',
    '.oWWWWHWWoooo......',
    '.owWWWWWWWHWWooooo.',
    '..owWwWWWWWWWWWHWWo',
    '..owwWWWWwWWWWWwoo.',
    '...owwWWWWWWWwoo...',
    '...ovwwwWWwwoo.....',
    '....oovvwwoo.......',
    '......oooo.........'], letras, 2);

  // Escombros: se quedan en el suelo, asi que van aplastados y con la luz igual que todo lo demas.
  filas(93, [
    '................ooo.....................',
    '..............ooWWWoo...................',
    '....oo......ooWWwwwoo........ooo........',
    '...oWWoo..ooWWwwwoo........ooWWWo.......',
    '...owwWWooWWwwvoo....oo..ooWWwwwo.......',
    '....oowwWWwwvoo....ooWWooWWwwvoo........',
    '......oowwWWoo...ooWWwwWWwwvoo..........',
    '..oo....oowwWWoooWWwwwWwwvoo.....ooo....',
    '.oHHoo...ooowwWWWwwwvWwvoo.....ooWWWo...',
    '.ohhHHoooWWooowwWWwvoooo.....ooWWwwo....',
    '..oojhhWWwwwo.oowwWWoo.....ooWWwwoo.....',
    '....oooWwwvo....oowwWWoo..oWWwwoo.......',
    '...oWWwwvoo.......oowwWWo..ooooo........',
    '..oWwwvoo...........ooooo...............',
    '..ooooo.................................'], letras);
  filas(94, [
    '..........oooo....................',
    '.........oRRRRo.........ooo.......',
    '....oo..oRRRrrro.......oRRRo......',
    '...oRRo.oRrrrqqo..oo..oRRrrqo.....',
    '...oRrqooorrqqo..oRRo.orrrqqo.....',
    '....ooo..oooooo..orqo..ooooo......',
    '..ooo......oooooo.oo..............',
    '.oRRRoo...oRRRRRRoo.....ooo.......',
    'oRRrrrro.oRRRrrrrrro...oRRRoo.....',
    'orrrrqqo.oRrrrrrqqqo..oRRrrrro....',
    '.orqqqo..orrrqqqqqo...orrrrqqo....',
    '..oooo....ooqqqqoo.....oqqqqo.....',
    '............oooo........oooo......'], letras);
  filas(95, ['.H..', 'HHh.', '.hhj', '..j.'], letras, 3);
};
