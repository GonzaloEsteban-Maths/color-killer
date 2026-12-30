// Dibujos de los efectos: poderes, casillas 64 a 79. Los llama generar_efectos.js, que explica las herramientas.
// Todos van pixel a pixel, o sea, con "tamano" 24.
//   64 a 67 explosion · 68 meteorito · 69 pedrusco · 70 a 72 polvareda · 73 trazo de pintura, de lado a lo que apunta
//   74 grieta, hacia la derecha · 75 mancha clara para tenir (quemadura o escarcha) · 76 mano pintada · 77 cruz de curar
//   78 copo · 79 huella de mamut
export default ({ pinta, filas, BLANCO, HUESO, HUESO_MEDIO, HUESO_SOMBRA, FUEGO, MAGIA, TIERRA, ROCA, CARBON }) => {
  // Un ruido fijo, para que los bordes salgan rotos y siempre iguales.
  const azar = (x, y) => { const n = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return n - Math.floor(n); };
  const suave = (x, y) => { const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j;
    return (azar(i, j) * (1 - u) + azar(i + 1, j) * u) * (1 - v) + (azar(i, j + 1) * (1 - u) + azar(i + 1, j + 1) * u) * v; };
  // Lo dentro que esta un punto de un monton de bolas [x, y, radio]: 1 en el centro de alguna y 0 en el borde.
  const bolas = (x, y, cuales) => Math.max(...cuales.map(([a, b, r]) => 1 - Math.hypot(x - a, y - b) / r));

  // ---- Explosion: nace blanca, se hincha, se rompe por dentro y acaba en humo negro con brasas ----
  const LLAMAS = [
    [[0, 0, 12], [7, -4, 7], [-7, -3, 7], [2, 6, 7]],
    [[1, 1, 17], [12, -9, 9], [-10, -10, 12], [-13, 6, 8], [6, 11, 10], [15, 4, 7]],
    [[-13, -4, 10], [9, -11, 12], [-4, -14, 8], [-8, 8, 10], [14, 5, 9], [2, 3, 14]],
    [[-15, -7, 8], [9, -15, 9], [-5, -17, 5], [-10, 9, 6], [17, 2, 6], [6, 8, 5], [-1, -4, 6]],
  ];
  LLAMAS.forEach((trozos, n) => pinta(64 + n, (x, y) => {
    const q = bolas(x, y, trozos) + (suave(x / 4 + n * 9, y / 4) - .5) * .35;
    if (q < 0) return null;
    // La luz viene de abajo y del centro: el humo queda arriba.
    const calor = q * (n > 1 ? .5 : n ? .75 : 1.1) - Math.hypot(x - n * 2, y - 5) / 30 + .35 - n * .2 + (suave(x / 4, y / 3 + n * 5) - .5) * (n > 1 ? .8 : .5);
    if (n === 3 && suave(x / 3 + 4, y / 3) < .42) return null;
    if (n === 2 && suave(x / 4 + 9, y / 4 + 2) < .2) return null;
    if (calor > .85) return BLANCO;
    if (calor > .55) return FUEGO[0];
    if (calor > .25) return FUEGO[1];
    if (calor > .02) return FUEGO[2];
    return q > .3 ? CARBON[1] : y > 4 || q < .12 ? CARBON[2] : CARBON[0];
  }));

  // ---- Meteorito: una roca picada con la cara de abajo al rojo ----
  pinta(68, (x, y) => {
    const a = Math.atan2(y, x), borde = 17 + Math.sin(a * 3 + 1) * 1.6 + Math.sin(a * 5) * 1.2, r = Math.hypot(x, y);
    if (r > borde + 4) return null;
    if (r > borde) return y < 3 && suave(x / 3, y / 3) < .55 ? null : r > borde + 2 ? FUEGO[2] : FUEGO[1];
    // Crateres, con el borde claro por abajo.
    for (const [cx, cy, cr] of [[-7, -7, 5.5], [9, 1, 2.6]]) {
      const c = Math.hypot(x - cx, y - cy);
      if (c < cr) return y - cy > cr * .35 ? FUEGO[1] : CARBON[2];
      if (c < cr + 1.2 && y > cy) return FUEGO[0];
    }
    const luz = (y + x * .3) / borde + (suave(x / 3, y / 3) - .5) * .5;
    return r > borde - 1.6 && y < 4 ? CARBON[2] : luz > .75 ? BLANCO : luz > .52 ? FUEGO[0] : luz > .3 ? FUEGO[1] : luz > .08 ? FUEGO[2] : luz > -.45 ? ROCA[2] : ROCA[1];
  });
  // ---- Pedrusco: un canto con aristas ----
  filas(69, [
    '....ooooo.....', '..ooaaabboo...', '.oaaaabbbcco..', '.oaaabbbbccco.', 'oaaabbbbccccko', 'oabbbbccccckko', 'obbbcccccckkko', '.obcccckkkkko.', '..ookkkkkkoo..', '....oooooo....',
  ], { o: CARBON[2], a: TIERRA[0], b: ROCA[0], c: ROCA[1], k: ROCA[2] });

  // ---- Polvareda: bultos de tierra que se hinchan y se abren ----
  [
    [[0, 0, 8], [6, 2, 6], [-6, 2, 6]],
    [[0, -2, 11], [9, 2, 8], [-9, 2, 8], [2, 6, 7]],
    [[-9, -4, 9], [8, -6, 9], [13, 4, 6], [-13, 5, 6], [0, 4, 8]],
  ].forEach((trozos, n) => pinta(70 + n, (x, y) => {
    const q = bolas(x, y, trozos) + (suave(x / 3 + n * 7, y / 3) - .5) * .3;
    if (q < 0 || n === 2 && suave(x / 3 + 2, y / 3 + 8) < .4) return null;
    const luz = -y / 14 - x / 40 + (suave(x / 4, y / 4 + n * 3) - .5) * .9;
    return luz > .4 ? TIERRA[0] : luz > -.1 ? TIERRA[1] : luz > -.45 || q > .4 ? TIERRA[2] : TIERRA[3];
  }));

  // ---- Trazo: una pincelada curva y seca, para componer circulos en el suelo ----
  pinta(73, (x, y) => {
    const t = y / 17, eje = -(y * y) / 200, w = 2.9 * (1 - t * t * .55) + (azar(Math.floor(y / 2), 3) - .5) * 1.2;
    if (Math.abs(t) > 1 || Math.abs(x - eje) > w) return null;
    if (t > .35 && azar(Math.floor(x), Math.floor(y / 3)) < t * .75) return null;
    return Math.abs(x - eje) > w - 1.1 ? HUESO_MEDIO : HUESO;
  });
  // ---- Grieta: se abre desde la izquierda y se afila ----
  const quiebro = x => { const s = (x + 24) / 6, i = Math.floor(s), a = (azar(i, 5) - .5) * 11, b = (azar(i + 1, 5) - .5) * 11; return a + (b - a) * (s - i); };
  pinta(74, (x, y) => {
    const t = (x + 24) / 48, w = 3.6 * (1 - t) + .5, d = y - quiebro(x);
    const rama = x > -8 && x < 9 ? Math.abs(y - quiebro(-8) - (x + 8) * .75) : 9;
    if (Math.abs(d) < w || rama < 1.1) return CARBON[2];
    return d > 0 && d < w + 1.3 ? TIERRA[0] : d < 0 && d > -w - 1 ? TIERRA[3] : null;
  });
  // ---- Mancha: borde deshilachado en trama. En blanco, para tenirla ----
  pinta(75, (x, y) => {
    const a = Math.atan2(y * 1.5, x), d = Math.hypot(x, y * 1.5) + Math.sin(a * 3 + 1) * 2.5 + Math.sin(a * 7) * 1.5;
    if (d > 21) return null;
    if (d > 14 && ((Math.floor(x) + Math.floor(y)) & 1 || d > 18 && Math.floor(x) & 1)) return null;
    return suave(x / 3, y / 3) > .5 ? BLANCO : HUESO_MEDIO;
  });
  // ---- Mano: como las de las cuevas, con el borde soplado ----
  const DEDOS = [[-15, 1, -7, 8, 3], [-9, -17, -5, 0, 2.7], [-2, -21, -1, 0, 2.8], [5, -19, 3, 0, 2.7], [11, -13, 6, 2, 2.4]];
  pinta(76, (x, y) => {
    let d = Math.hypot(x / 1.05, (y - 9) / 1.1) - 9;
    for (const [ax, ay, bx, by, r] of DEDOS) {
      const vx = bx - ax, vy = by - ay, t = Math.max(0, Math.min(1, ((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy)));
      d = Math.min(d, Math.hypot(x - ax - vx * t, y - ay - vy * t) - r);
    }
    if (d < 0) return suave(x / 2, y / 2) < .22 ? null : d > -1.2 ? MAGIA[3] : suave(x / 3, y / 3) > .5 ? MAGIA[2] : MAGIA[1];
    return d < 3.5 && azar(x, y) < .4 - d * .09 ? MAGIA[3] : null;
  });
  filas(77, ['....oooo....', '....oaao....', '....obbo....', '....obbo....', 'ooooobbooooo', 'oabbbbbbbbco', 'oabbbbbbbbco', 'ooooobbooooo', '....obbo....', '....obbo....', '....occo....', '....oooo....'],
    { o: CARBON[2], a: BLANCO, b: MAGIA[1], c: MAGIA[2] });
  filas(78, ['.....a.....', '...a.a.a...', '.a..aaa..a.', '..a..a..a..', '.aaa.b.aaa.', '....bab....', '.aaa.b.aaa.', '..a..a..a..', '.a..aaa..a.', '...a.a.a...', '.....a.....'], { a: BLANCO, b: MAGIA[1] });
  // ---- Huella: la planta redonda y grande, con tres unas anchas pegadas ----
  pinta(79, (x, y) => {
    const planta = Math.hypot(x / 9.5, (y - 1) / 10.5), a = Math.atan2(y - 1, x) * 180 / Math.PI, una = planta > .72 && planta < 1.08 && [-140, -90, -40].some(g => Math.abs(a - g) < 17);
    if (una) return HUESO;
    return planta > 1 ? null : planta > .86 || y < 0 && planta > .6 ? HUESO_SOMBRA : suave(x / 2, y / 2) < .3 ? HUESO_MEDIO : HUESO;
  });
};
