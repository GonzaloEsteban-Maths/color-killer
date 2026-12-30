// Dibujos de los efectos: momentos, casillas 96 a 111. Los llama generar_efectos.js, que explica las herramientas.
//   96 a 98 ascua que se apaga · 99 a 101 ascua dorada · 102 a 105 polvo de una pisada · 106 a 110 polvareda · 111 terron
// Todo pixel a pixel: en su ficha, "tamano": [24, 24].
const TRAMA = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

export default ({ pinta, filas, BLANCO, FUEGO, OCRE, TIERRA }) => {
  const c = { b: BLANCO, a: FUEGO[0], n: FUEGO[1], r: FUEGO[2], o: OCRE[0], p: OCRE[1], q: OCRE[2], t: TIERRA[1], u: TIERRA[2], v: TIERRA[3] };
  // ---- Ascuas: se enfrian de amarillo a rojo mientras suben ----
  filas(96, ['..a..', '.aba.', 'abban', 'nabnr', '.nnr.', '..r..'], c);
  filas(97, ['..a.', '.abn', 'anr.', '.r..'], c);
  filas(98, ['.n', 'nr', 'r.'], c);
  // La dorada, solo para la victoria: un brillo en cruz que se queda en una mota
  filas(99, ['...o...', '...a...', '..aba..', 'oabbbao', '..aba..', '...a...', '...o...'], c);
  filas(100, ['..a..', '.aba.', 'abboo', '.aoo.', '..p..'], c);
  filas(101, ['.o.', 'oop', '.p.'], c);

  // ---- Polvo: bolas aplastadas, con la luz de arriba a la izquierda. queda: cuanto aguanta la trama ----
  const polvo = (casilla, bolas, queda) => pinta(casilla, (x, y) => {
    let cual = null, dentro = 9;
    for (const [bx, by, r] of bolas) { const d = Math.hypot((x - bx) / r, (y - by) / (r * .72)); if (d < 1 && d < dentro) { dentro = d; cual = [(x - bx) / r, (y - by) / r]; } }
    if (!cual || (TRAMA[(Math.floor(y) & 3) * 4 + (Math.floor(x) & 3)] + .5) / 16 > queda * (1.5 - dentro * .7)) return null;
    const luz = cual[0] * .5 + cual[1];
    return luz < -.22 ? TIERRA[0] : luz < .38 ? TIERRA[1] : TIERRA[2];
  });
  polvo(102, [[-1, 1, 3], [2, 1, 2.4]], 1);
  polvo(103, [[-4, 1, 3.4], [1, -.5, 4], [5, 1.5, 2.6]], 1);
  polvo(104, [[-6, 0, 3.4], [0, -2.5, 4], [6.5, .5, 3]], .75);
  polvo(105, [[-8, -1, 2.8], [0, -4, 3.4], [8, -1, 2.6]], .4);

  polvo(106, [[-3, 2, 5], [4, 2, 4.4], [0, -1, 4]], 1);
  polvo(107, [[-8, 2, 5.6], [0, -3, 7], [8, 1.5, 5.4], [1, 4, 5]], 1);
  polvo(108, [[-12, 1, 5.8], [-4, -5, 7], [6, -4, 6.6], [13, 1, 5.2], [0, 4, 5]], .95);
  polvo(109, [[-15, -1, 5], [-6, -8, 6.4], [6, -7, 6.2], [15, -1, 4.6]], .62);
  polvo(110, [[-17, -3, 3.8], [-7, -11, 5], [7, -10, 4.8], [17, -3, 3.4]], .34);
  filas(111, ['.uu.', 'utuu', 'vuuv', '.vv.'], c);
};
