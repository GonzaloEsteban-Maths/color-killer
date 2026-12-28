// Pinta un mapa con relieve: tierra oscura abajo, mesetas con paredes de roca, musgo, arboles retorcidos y huesos.
// Lo usa generar_mapa.js. Trabaja al doble de tamano (1920x1080) y mira el terreno un poco inclinado, desde el sur.
const E = 2;                 // pixeles por unidad del juego
const ALTO = 15;             // altura de las mesetas, en unidades
const rgb = h => [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16));
const pal = l => l.split(' ').map(rgb);
const limite = (v, a = 0, b = 1) => v < a ? a : v > b ? b : v;
const paso = (a, b, v) => { const t = limite((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const mezcla = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
// Color de una lista de oscuro a claro, con v de 0 a 1.
const tono = (lista, v) => { const f = limite(v, 0, .9999) * (lista.length - 1), i = Math.floor(f); return mezcla(lista[i], lista[i + 1], f - i); };

// "campo" trae las medidas del nivel en unidades del juego: claro, distRio, distSenda, vado, ruido, nube, hash.
export function pintarRocoso({ W, H, colores, semilla, radioClaro, cerco, campo }) {
  const { ruido, nube, hash } = campo;
  const C = Object.fromEntries(Object.entries(colores).map(([n, l]) => [n, pal(l)]));
  const AW = W * E, AH = H * E, SUR = 60, FH = AH + SUR; // un poco mas de terreno por abajo, para que las paredes no se corten
  let s = semilla * 104729;
  const azar = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  const entre = (a, b) => a + azar() * (b - a);

  // La distancia a las sendas es lenta de medir: se calcula cada dos unidades y se rellena lo de en medio.
  const GW = W / 2 + 2, GH = Math.ceil((H + SUR) / 2) + 2, malla = new Float32Array(GW * GH);
  for (let j = 0; j < GH; j++) for (let i = 0; i < GW; i++) malla[j * GW + i] = campo.distSenda(i * 2, j * 2);
  const senda = (x, y) => {
    x = limite(x / 2, 0, GW - 1.01); y = limite(y / 2, 0, GH - 1.01); const i = x | 0, j = y | 0, u = x - i, v = y - j, p = j * GW + i;
    return (malla[p] * (1 - u) + malla[p + 1] * u) * (1 - v) + (malla[p + GW] * (1 - u) + malla[p + GW + 1] * u) * v;
  };
  // Piedras encajadas: para cada punto, la mas cercana, su inclinacion y lo lejos que queda la grieta.
  function piedras(x, y, t, k) {
    x /= t; y /= t; const i = Math.floor(x), j = Math.floor(y); let a = 9, b = 9, ci = 0, cj = 0, dx = 0, dy = 0;
    for (let v = j - 1; v <= j + 1; v++) for (let u = i - 1; u <= i + 1; u++) {
      const ex = x - u - hash(u, v, k), ey = y - v - hash(u, v, k + 1), d = Math.sqrt(ex * ex + ey * ey);
      if (d < a) { b = a; a = d; ci = u; cj = v; dx = ex; dy = ey; } else if (d < b) b = d;
    }
    return { grieta: b - a, alto: hash(ci, cj, k + 2), cuesta: dx * (hash(ci, cj, k + 3) - .5) + dy * (hash(ci, cj, k + 4) - .5) };
  }
  // Mayor que cero dentro de una meseta. Nunca pisa sendas, rio ni poblado.
  const meseta = (x, y) => {
    const se = senda(x, y), cl = campo.claro(x, y) - radioClaro, ri = campo.distRio(x, y);
    const forma = Math.min(se - 38, cl - 30, ri - 44, (nube(x, y, 150, 300) - .43) * 260) + (nube(x, y, 34, 310) - .5) * 34;
    return Math.min(forma, se - 27, cl - 16, ri - 32);
  };

  // ---- Alturas ----
  const alt = new Float32Array(AW * FH), roca = new Float32Array(AW * FH), arriba = new Float32Array(AW * FH), grieta = new Float32Array(AW * FH);
  for (let y = 0; y < FH; y++) for (let x = 0; x < AW; x++) {
    const p = y * AW + x, ux = x / E, uy = y / E, m = meseta(ux, uy), ri = campo.distRio(ux, uy);
    let h = (nube(ux, uy, 40, 320) - .5) * 3 + (ruido(ux, uy, 3.2, 330) - .5) * .7 + (ruido(ux, uy, 1.3, 331) - .5) * .5, r = 0;
    if (m > -6) {
      const g = piedras(ux + ruido(ux, uy, 5, 341) * 4, uy * 1.25, 9, 340), q = piedras(ux, uy * 1.2, 3.4, 350);
      const orilla = m + (g.alto - .5) * 7;
      const pared = paso(-1, 5.5, orilla);
      r = paso(-3.5, 0, orilla) * (1 - paso(9, 15, orilla + (q.alto - .5) * 5));
      h += ALTO * pared + r * (g.alto * 5.5 - 1 + g.cuesta * 7 + q.alto * 1.8 + q.cuesta * 3 - .9 * (1 - paso(0, .16, g.grieta)) * 2);
      arriba[p] = paso(3, 7, orilla); grieta[p] = r * Math.max(1 - paso(0, .13, g.grieta), .6 * (1 - paso(0, .12, q.grieta)));
    }
    if (ri < 32) { // orilla del rio, con cantos
      const q = piedras(ux, uy * 1.2, 4.2, 360), b = paso(31, 25, ri) * paso(16, 20, ri);
      const va = paso(12, 20, campo.vado(ux, uy));
      h += b * va * (q.alto * 3.4 + q.cuesta * 4) - 5 * paso(24, 17, ri) * (.35 + .65 * va);
      r = Math.max(r, b * va * (q.alto > .3 ? 1 : .2)); grieta[p] = Math.max(grieta[p], b * va * (1 - paso(0, .16, q.grieta)));
    }
    alt[p] = h; roca[p] = r;
  }
  const en = (a, x, y) => a[limite(y | 0, 0, FH - 1) * AW + limite(x | 0, 0, AW - 1)];

  // Las paredes se suavizan de lado a lado: si no, cada columna acaba a una altura y salen rayas.
  const previo = alt.slice();
  for (let y = 0; y < FH; y++) for (let x = 3; x < AW - 3; x++) {
    const p = y * AW + x; if (roca[p] < .05) continue;
    const m = (previo[p - 3] + previo[p - 2] * 2 + previo[p - 1] * 3 + previo[p] * 4 + previo[p + 1] * 3 + previo[p + 2] * 2 + previo[p + 3]) / 16;
    alt[p] += (m - alt[p]) * limite(roca[p] * 1.5) * .8;
  }

  // Sombra que dejan las paredes hacia abajo a la derecha.
  const sombra = new Float32Array(AW * FH);
  for (let y = 0; y < FH; y++) for (let x = 0; x < AW; x++) {
    const h = alt[y * AW + x]; let t = 0;
    for (let d = 3; d < 34; d += 3) { const dif = en(alt, x - d, y - d * .55) - h - d * .55; if (dif > t) t = dif; }
    sombra[y * AW + x] = paso(0, 3.5, t);
  }

  // ---- Color de cada punto del terreno ----
  const LUZ = [-.56, .2, .8];
  function color(x, y) {
    const p = y * AW + x, ux = x / E, uy = y / E, h = alt[p], r = roca[p];
    const gx = (en(alt, x + 1, y) - en(alt, x - 1, y)) * .5 * E, gy = (en(alt, x, y + 1) - en(alt, x, y - 1)) * .5 * E;
    const fuerza = r > .3 ? .8 : 1, largo = Math.hypot(gx * fuerza, gy * fuerza, 1);
    const luz = limite((-gx * fuerza * LUZ[0] - gy * fuerza * LUZ[1] + LUZ[2]) / largo, 0, 1.3);
    const grano = hash(x, y, 370) - .5, mancha = nube(ux, uy, 26, 380), fino = ruido(ux, uy, 2.4, 390);
    const se = senda(ux, uy) + (ruido(ux, uy, 6, 60) - .5) * 9 + (ruido(ux, uy, 2, 61) - .5) * 4, cl = campo.claro(ux, uy) - radioClaro + (ruido(ux, uy, 4, 62) - .5) * 5;
    // Suelo: oscuro abajo y mas claro arriba, con musgo a manchas.
    let c = mezcla(tono(C.BAJO, mancha * .8 + fino * .35 - .05), tono(C.ALTO, mancha * .8 + fino * .35 - .05), arriba[p]);
    const musgo = paso(.47, .56, nube(ux, uy, 62, 400) + (fino - .5) * .16 + arriba[p] * .05) * paso(9, 22, se) * paso(0, 12, cl);
    const brizna = ruido(ux, uy * .55, 1.5, 410);
    c = mezcla(c, tono(C.MUSGO, brizna * .75 + mancha * .45 - .1), musgo * (.62 + brizna * .38));
    // Sendas y poblado: tierra pisada, mas clara para que se vea por donde vienen.
    const pisado = Math.max(paso(13, 7, se), paso(3, -3, cl));
    c = mezcla(c, tono(C.SENDA, mancha * .7 + fino * .4 - .02), pisado * .92);
    if (r > 0) {
      let k = tono(C.ROCA, .16 + luz * .62 + (fino - .5) * .3 + (nube(ux, uy, 9, 420) - .5) * .5);
      const verde = paso(.56, .68, nube(ux, uy, 17, 430)) * .55;
      k = mezcla(k, tono(C.MUSGO, luz * .8), verde);
      c = mezcla(c, k, limite(r * 1.6));
    }
    let f = .32 + luz * .85;
    f *= 1 - .55 * grieta[p];
    // Rincones mas oscuros y cantos mas claros.
    const vecinos = (en(alt, x - 7, y) + en(alt, x + 7, y) + en(alt, x, y - 7) + en(alt, x, y + 7)) / 4;
    f *= limite(1 + (h - vecinos) * .06, .55, 1.25);
    f *= 1 - .5 * sombra[p];
    f *= 1 + grano * .16;
    // Agua
    const ri = campo.distRio(ux, uy);
    if (ri < 20) {
      const va = campo.vado(ux, uy) + (ruido(ux, uy, 6, 70) - .5) * 7, hondo = paso(20, 7, ri), onda = ruido(ux * .8, uy * .35, 2.6, 440) * .6 + ruido(ux, uy * .4, 7, 441) * .4;
      let a = tono(C.AGUA, .62 - hondo * .55 + (onda - .5) * .5);
      if (onda > .73) a = mezcla(a, C.AGUA.at(-1), (onda - .73) * 3.2);
      a = mezcla(a, mezcla(tono(C.SENDA, fino), a, .45), paso(14, 8, va));
      const q = paso(20, 17.5, ri);
      return mezcla(c.map(v => v * f), a.map(v => v * (1 - .3 * sombra[p]) * (1 + grano * .08)), q);
    }
    return c.map(v => v * f);
  }

  // ---- Del terreno a la imagen: lo de delante tapa lo de detras ----
  const img = new Float32Array(AW * AH * 3), visto = new Float32Array(AW * AH);
  for (let x = 0; x < AW; x++) {
    let tope = AH;
    for (let y = FH - 1; y >= 0 && tope > 0; y--) {
      const sube = Math.max(0, Math.round(y - alt[y * AW + x] * E * .9));
      if (sube >= tope) continue;
      const c = color(x, y);
      const r = limite(roca[y * AW + x] * 1.5);
      for (let v = sube; v < tope; v++) {
        const p = v * AW + x; let k = 1;
        if (r > 0) { // la cara de la pared: bloques encajados, para que no salga a rayas
          const q = piedras(x + ruido(x, v, 14, 451) * 9, v * .8, 15, 452), z = piedras(x, v, 6, 456);
          k += r * ((q.alto - .5) * .3 - q.cuesta * .7 + (z.alto - .5) * .16 - .42 * (1 - paso(0, .1, q.grieta)) - .16 * (1 - paso(0, .14, z.grieta)) + (hash(x, v, 450) - .5) * .1);
        }
        img[p * 3] = c[0] * k; img[p * 3 + 1] = c[1] * k; img[p * 3 + 2] = c[2] * k; visto[p] = y;
      }
      tope = sube;
    }
    for (let v = 0; v < tope; v++) img.copyWithin((v * AW + x) * 3, (tope * AW + x) * 3, (tope * AW + x) * 3 + 3);
  }

  // ---- Cosas encima ----
  const pinta = (x, y, c, a = 1) => {
    x = Math.round(x); y = Math.round(y); if (x < 0 || y < 0 || x >= AW || y >= AH || a <= 0) return;
    const p = (y * AW + x) * 3; for (let i = 0; i < 3; i++) img[p + i] += (c[i] - img[p + i]) * Math.min(1, a);
  };
  const oscuro = new Float32Array(AW * AH);
  const oscurece = (x, y, a) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < AW && y < AH) { const p = y * AW + x; if (oscuro[p] < a) oscuro[p] = a; } };
  const redondo = (x, y, r, f) => { for (let j = Math.floor(-r - 1); j <= r + 1; j++) for (let i = Math.floor(-r - 1); i <= r + 1; i++) { const d = Math.hypot(i, j); if (d < r + .5) f(x + i, y + j, limite(r + .5 - d), i / (r || 1), j / (r || 1)); } };
  const trazo = (a, b, r1, r2, f) => { const n = Math.max(1, Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]))); for (let i = 0; i <= n; i++) { const t = i / n; redondo(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, r1 + (r2 - r1) * t, f); } };
  // Un punto del aire: desplazado (x, z) por el suelo y a una altura. Devuelve donde se ve y donde cae su sombra.
  const lugar = (o, [x, z, a]) => [o.px + x, o.py + z * .5 - a], caida = (o, [x, z, a]) => [o.px + x + a * .75, o.py + z * .5 + a * .3];

  function arbol(o, vivo) {
    const ramas = [], hojas = [];
    const crece = (p, ang, sube, largo, grueso, queda) => {
      let q = p;
      for (let i = 0; i < 3; i++) { // cada rama va torciendose
        ang += entre(-.55, .55); sube = limite(sube + entre(-.3, .25), .05, 1.4);
        const n = [q[0] + Math.cos(ang) * Math.cos(sube) * largo / 3, q[1] + Math.sin(ang) * Math.cos(sube) * largo / 3, q[2] + Math.sin(sube) * largo / 3];
        ramas.push([q, n, grueso * (1 - i * .15), grueso * (.85 - i * .15)]); q = n;
        if (queda <= 1 && vivo && azar() < .8) hojas.push([q, entre(4.5, 7.5) * o.t]);
      }
      if (queda) { const n = azar() < .45 ? 3 : 2; for (let i = 0; i < n; i++) crece(q, ang + (i - (n - 1) / 2) * entre(.9, 1.6), sube * entre(.4, .9), largo * entre(.62, .82), grueso * .58, queda - 1); }
      else if (vivo) hojas.push([q, entre(5, 8) * o.t]);
    };
    const giro = azar() * 6.28;
    ramas.push([[0, 0, 0], [entre(-2, 2), 0, 7 * o.t], 3.4 * o.t, 2.7 * o.t]);
    const cruz = ramas[0][1], n = 3 + (azar() * 2 | 0);
    for (let i = 0; i < n; i++) crece(cruz, giro + i * 6.28 / n, entre(.5, 1.1), 17 * o.t, 2 * o.t, 2);
    for (let i = 0; i < 4; i++) { const a = giro + i * 1.6; ramas.push([[0, 0, 1], [Math.cos(a) * 7 * o.t, Math.sin(a) * 7 * o.t, 0], 1.8 * o.t, .4]); } // raices
    o.sombra = () => {
      for (const [a, b, r1, r2] of ramas) trazo(caida(o, a), caida(o, b), r1 * .8, r2 * .8, (x, y, f) => oscurece(x, y, .55 * f));
      for (const [p, r] of hojas) { const [x, y] = caida(o, p); redondo(x, y, r, (i, j, f) => { if (hash(i | 0, j | 0, 460) > .22) oscurece(i, j, .6 * f); }); }
    };
    o.dibuja = () => {
      ramas.sort((a, b) => a[1][1] - b[1][1]);
      for (const [a, b, r1, r2] of ramas) trazo(lugar(o, a), lugar(o, b), r1 + .7, r2 + .6, (x, y, f) => pinta(x, y, C.CORTEZA[0], f * .8));
      for (const [a, b, r1, r2] of ramas) trazo(lugar(o, a), lugar(o, b), r1 * .8, r2 * .8, (x, y, f, i, j) => pinta(x, y, tono(C.CORTEZA, .5 - i * .4 - j * .3 + (hash(x | 0, y | 0, 470) - .5) * .5), f));
      hojas.sort((a, b) => a[0][1] + a[0][2] * .3 - b[0][1] - b[0][2] * .3);
      for (const [p, r] of hojas) {
        const [x, y] = lugar(o, p), total = r * r * 1.5;
        for (let i = 0; i < total; i++) { // hojitas sueltas: dejan ver las ramas
          const a = azar() * 6.28, d = Math.sqrt(azar()) * r, dx = Math.cos(a) * d * 1.2, dy = Math.sin(a) * d * .75;
          const v = .42 - (dx * .5 + dy) / r * .42 + entre(-.22, .22), c = tono(C.HOJA, v);
          pinta(x + dx, y + dy, c, .95); pinta(x + dx + 1, y + dy, c, .8); if (azar() < .5) pinta(x + dx, y + dy + 1, C.HOJA[0], .6);
        }
      }
    };
  }
  // Una roca suelta, con caras planas.
  function penasco(o, rx, ry, base = 0) {
    const k = azar() * 9999 | 0, giro = azar() * 6;
    const borde = a => .86 + .1 * Math.sin(a * 3 + giro) + .07 * Math.sin(a * 5 + giro * 2);
    const cada = f => { for (let j = Math.floor(-ry - 1); j <= ry + 1; j++) for (let i = Math.floor(-rx - 1); i <= rx + 1; i++) { const d = Math.hypot(i / rx, j / ry) / borde(Math.atan2(j / ry, i / rx)); if (d < 1) f(i, j, d); } };
    return {
      sombra: () => cada((i, j) => { for (let t = 0; t <= 1; t += .25) oscurece(o.px + i + (base + ry) * .8 * t, o.py + j * .6 + ry * .45 * t + base * .35, .55); }),
      dibuja: () => cada((i, j, d) => {
        const q = piedras(i + 500, j + 500, Math.max(3, rx * .62), k), z = Math.sqrt(1 - d * d);
        const luz = .12 + z * .42 - i / rx * .28 - j / ry * .3 + (q.alto - .5) * .34 + (hash(i, j, k) - .5) * .16;
        pinta(o.px + i, o.py + j - base - ry * .5, tono(C.ROCA, d > .9 ? luz * .4 : q.grieta < .1 ? luz * .55 : luz));
      }),
    };
  }
  const mata = o => { // hojas largas que salen del mismo sitio
    const n = 7 + azar() * 6 | 0, hojas = Array.from({ length: n }, (_, i) => [entre(-1, 1), entre(.35, 1), entre(5, 9) * o.t]);
    o.sombra = () => redondo(o.px + 3, o.py + 1, 5 * o.t, (x, y, f, i, j) => { if (Math.abs(j) < .55) oscurece(x, y, .45 * f); });
    o.dibuja = () => { for (const [dx, sube, l] of hojas) { let a = [o.px, o.py]; for (let t = .25; t <= 1; t += .25) { const b = [o.px + dx * l * t, o.py - sube * l * t * (1.35 - t * .7)]; trazo(a, b, .75, .5, (x, y, f) => pinta(x, y, tono(C.HOJA, .25 + t * .6 - dx * .15), f)); a = b; } } };
  };
  const huesos = o => { // un costillar tumbado: espinazo curvo, costillas hacia un lado y la calavera
    const t = o.t, lado = azar() < .5 ? -1 : 1, partes = [], eje = u => [o.px + lado * (u - .5) * 24 * t, o.py - Math.sin(u * 2.6) * 5 * t + u * 3];
    for (let i = 0; i < 8; i++) partes.push([eje(i / 8), eje((i + 1) / 8), 1.2, 1.1]);
    for (let i = 1; i < 7; i++) if (azar() < .88) { // cada costilla es un arco, y alguna falta
      const [x, y] = eje(i / 8), l = (5 + 5 * Math.sin(i / 7 * 3)) * t; let p = [x, y];
      for (let k = 1; k <= 4; k++) { const q = [x + lado * Math.sin(k * .75) * l * .45, y + l * k / 4]; partes.push([p, q, .9 - k * .1, .8 - k * .1]); p = q; }
    }
    const [cx, cy] = eje(1.14);
    o.sombra = () => { partes.forEach(([a, b]) => trazo([a[0] + 2, a[1] + 2], [b[0] + 2, b[1] + 2], .9, .8, (x, y, f) => oscurece(x, y, .55 * f))); redondo(cx + 2, cy + 2, 3.6 * t, (x, y, f) => oscurece(x, y, .55 * f)); };
    o.dibuja = () => {
      for (const [a, b, r1, r2] of partes) trazo(a, b, r1, r2, (x, y, f, i, j) => pinta(x, y, tono(C.HUESO, .62 - j * .3 + (hash(x | 0, y | 0, 490) - .5) * .3), f));
      redondo(cx, cy, 3.4 * t, (x, y, f, u, v) => pinta(x, y, tono(C.HUESO, .62 - u * .25 - v * .4), f));
      redondo(cx + lado * 3.6 * t, cy + 1.5 * t, 2 * t, (x, y, f, u, v) => pinta(x, y, tono(C.HUESO, .55 - v * .4), f));
      redondo(cx + lado * t, cy, 1.1 * t, (x, y, f) => pinta(x, y, C.CORTEZA[0], f));
    };
  };

  // ---- Reparto ----
  const cosas = [];
  // Busca un sitio libre donde el suelo se vea y nada tape las sendas ni el poblado. "tapa" es lo que sobresale hacia arriba.
  function pon(x, y, radio, tapa, sep, hacer, pegado = 0) {
    const p = Math.round(y * E) * AW + Math.round(x * E); if (y >= H - 1 || x >= W - 1) return false;
    if (roca[p] > .12 || senda(x, y) < 14 + radio - pegado || campo.claro(x, y) < radioClaro + 9 + radio || campo.distRio(x, y) < 27 + radio) return false;
    for (let t = 6; t <= tapa; t += 6) if (senda(x, y - t) < 11 + radio * .7 || campo.claro(x, y - t) < radioClaro + 5) return false;
    if (cosas.some(o => Math.hypot(o.x - x, (o.y - y) * 1.3) < (o.r + radio) * sep)) return false;
    const py = y * E - alt[p] * E * .9, v = Math.round(py) * AW + Math.round(x * E);
    if (py > 1 && py < AH && Math.abs(visto[v] - y * E) > 5) return false;
    const o = { x, y, r: radio, px: x * E, py }; hacer(o); cosas.push(o); return true;
  }
  const siembra = (cuantos, intentos, f) => { for (let i = 0, n = 0; i < intentos && n < cuantos; i++) if (f(azar() * W, azar() * H)) n++; };
  siembra(9, 4000, (x, y) => pon(x, y, 8, 14, 3, o => { // columnas de piedras
    const partes = []; let base = 0, r = entre(9, 12); while (r > 4) { const alto = r * entre(.55, .75); partes.push(penasco(o, r * entre(.85, 1.15), alto, base)); base += alto * 1.15; r -= entre(1.5, 3); } if (azar() < .6) partes.push(penasco(o, 9, 5, base));
    o.sombra = () => partes.forEach(q => q.sombra()); o.dibuja = () => partes.forEach(q => q.dibuja());
  }));
  siembra(38, 6000, (x, y) => pon(x, y, 6, 6, 1.6, o => Object.assign(o, penasco(o, entre(7, 15), entre(6, 10)))));
  siembra(9, 6000, (x, y) => pon(x, y, 10, 0, 3, o => { o.t = entre(.8, 1.35); huesos(o); }));
  // Los arboles van en grupos, con algunos secos.
  siembra(230, 60000, (x, y) => {
    const borde = Math.min(x, y, W - x, H - y);
    if (nube(x, y, 75, 20) + Math.max(0, 80 - borde) / 420 < .55 && azar() > .012) return false;
    return pon(x, y, 8, 22, .92, o => { o.t = entre(.85, 1.25); arbol(o, azar() > .13); });
  });
  siembra(420, 12000, (x, y) => nube(x, y, 50, 480) > .46 && pon(x, y, 2, 0, 1, o => { o.t = entre(.6, 1.15); mata(o); }, 3));
  siembra(26, 3000, (x, y) => arriba[Math.round(y * E) * AW + Math.round(x * E)] < .1 && pon(x, y, 5, 0, .8, o => { // pedregales
    const partes = Array.from({ length: 16 }, () => { const q = { px: o.px + entre(-26, 26), py: o.py + entre(-14, 14) }; return penasco(q, entre(1.6, 4), entre(1.4, 2.8)); });
    o.sombra = () => partes.forEach(q => q.sombra()); o.dibuja = () => partes.forEach(q => q.dibuja());
  }));
  // Chinas y ramitas por la tierra pisada, para que no quede lisa.
  for (let i = 0; i < 2600; i++) {
    const x = azar() * W, y = azar() * H; if (campo.distRio(x, y) < 24 || roca[Math.round(y * E) * AW + Math.round(x * E)] > .1 || senda(x, y) > 40 && campo.claro(x, y) > radioClaro) continue;
    const px = x * E, py = y * E - (alt[Math.round(y * E) * AW + Math.round(x * E)] || 0) * E * .9, r = entre(.5, 1.7);
    redondo(px + 1, py + 1, r, (a, b, f) => pinta(a, b, C.BAJO[0], f * .6)); redondo(px, py, r, (a, b, f, u, v) => pinta(a, b, tono(C.ROCA, .5 - v * .2 - u * .15), f * .75));
  }
  // Piedras de los vados y las que rodean el poblado.
  for (const [x, y] of campo.piedrasVado) { const o = { x, y: y - 3, r: 1, px: x * E, py: y * E }; Object.assign(o, penasco(o, entre(3, 6), entre(2.5, 4))); cosas.push(o); }
  for (const [x, y] of cerco) { const o = { x, y, r: 1, px: x * E, py: y * E }; Object.assign(o, penasco(o, entre(5, 8), entre(4.5, 6.5))); cosas.push(o); }

  cosas.sort((a, b) => a.y - b.y);
  for (const o of cosas) o.sombra();
  for (let p = 0; p < oscuro.length; p++) if (oscuro[p]) for (let i = 0; i < 3; i++) img[p * 3 + i] *= 1 - oscuro[p] * (i === 2 ? .9 : 1);
  for (const o of cosas) o.dibuja();
  return Buffer.from(img.map(v => limite(Math.round(v), 0, 255)));
}
