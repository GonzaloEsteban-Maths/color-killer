// Crea el sonido de fondo de cada mapa:  node sonidos/generar_ambiente.js
// Son sonidos propios, hechos desde cero. Cada uno dura 24 segundos y enlaza el final con el principio.
import { writeFileSync } from 'node:fs';

const R = 22050, TAU = Math.PI * 2, DURA = 24, CRUCE = 3, N = DURA * R, M = N + CRUCE * R;
let semilla = 11;
const azar = () => (semilla = semilla * 16807 % 2147483647) / 2147483647;

// Ruido filtrado: hz(t) es el tono central y fuerza(t) su volumen. "estrecho" alto silba como el viento.
const viento = (o, hz, fuerza, estrecho) => {
  let a = 0, b = 0;
  for (let i = 0; i < M; i++) {
    const t = i / R, f = 2 * Math.sin(Math.PI * hz(t) / R);
    a += f * b; b += f * ((azar() * 2 - 1) - a - b / estrecho); o[i] += b * fuerza(t) / estrecho;
  }
};
// Subidas y bajadas lentas, siempre entre 0 y 1.
const ola = (t, s, d = 0) => .5 + .5 * Math.sin(TAU * t / s + d);
// Un pitido con entrada y salida suaves. hz(p) y forma(p) van de 0 a 1.
const pitido = (o, cuando, dura, hz, fuerza) => {
  let fase = 0; const n = dura * R | 0, i0 = cuando * R | 0;
  for (let i = 0; i < n && i0 + i < M; i++) { const p = i / n; fase += TAU * hz(p) / R; o[i0 + i] += fuerza * Math.sin(Math.PI * p) ** 2 * Math.sin(fase); }
};
const guardar = (nombre, crear, volumen) => {
  const x = new Float64Array(M); crear(x);
  // Lo que sobra al final se funde con el principio: asi no se nota la vuelta.
  const o = x.slice(0, N);
  for (let i = 0; i < CRUCE * R; i++) { const p = i / (CRUCE * R); o[i] = x[i] * Math.sqrt(p) + x[N + i] * Math.sqrt(1 - p); }
  const media = Math.sqrt(o.reduce((s, v) => s + v * v, 0) / N), tope = o.reduce((s, v) => Math.max(s, Math.abs(v)), 0), k = Math.min(volumen / media, .9 / tope);
  const b = Buffer.alloc(44 + N * 2);
  b.write('RIFF'); b.writeUInt32LE(36 + N * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(N * 2, 40);
  o.forEach((v, i) => b.writeInt16LE(Math.round(v * k * 32767), 44 + i * 2));
  writeFileSync(new URL(nombre, import.meta.url), b); console.log(nombre, 'media', (media * k).toFixed(3), 'pico', (tope * k).toFixed(2));
};

guardar('ambiente_selva.wav', o => {
  viento(o, t => 700 + 300 * ola(t, 11), t => .5 + .5 * ola(t, 7), 1.2);            // hojas
  viento(o, t => 260, t => .5 * ola(t, 9, 2), 1.5);
  for (let t = .3; t < DURA + CRUCE - 1; t += .9 + azar() * .8)                        // grillos lejanos
    for (let k = 0; k < 5; k++) pitido(o, t + k * .055, .035, () => 3900, .035);
  for (let t = 1.5; t < DURA + CRUCE - 2; t += 2.2 + azar() * 3.5) {                   // pajaros
    const base = 1500 + azar() * 900, notas = 2 + (azar() * 3 | 0), sube = azar() > .5 ? 1 : -1, fuerza = .05 + azar() * .06;
    for (let k = 0; k < notas; k++) pitido(o, t + k * .19, .15, p => base * (1 + .16 * sube * p + .05 * k), fuerza);
  }
}, .07);
guardar('ambiente_nieve.wav', o => {
  viento(o, t => 380 + 260 * ola(t, 13) * ola(t, 5.3, 1), t => .4 + .6 * ola(t, 8), 6);
  viento(o, t => 850 + 350 * ola(t, 9, 2), t => .45 * ola(t, 6.1, 1) ** 2, 9);
  viento(o, t => 180, t => .6, 1.2);
}, .07);
guardar('ambiente_volcan.wav', o => {
  viento(o, t => 95 + 30 * ola(t, 10), t => 1.2 + .8 * ola(t, 7), 2);                    // temblor
  viento(o, t => 420, t => .25 + .3 * ola(t, 5.5), 1.3);
  for (let t = .4; t < DURA + CRUCE - 1; t += .25 + azar() * .7) pitido(o, t, .09 + azar() * .1, p => 130 + 190 * p, .10 + azar() * .16);   // burbujas
  for (let t = .2; t < DURA + CRUCE - 1; t += azar() * .22) { const i0 = t * R | 0, f = .1 + azar() * .3; for (let i = 0; i < 90; i++) o[i0 + i] += f * (azar() * 2 - 1) * Math.exp(-i / 16); }   // chasquidos
}, .08);
