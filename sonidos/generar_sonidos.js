// Crea los avisos de la oleada, los ascensos, las bendiciones y los sonidos de los heroes:  node sonidos/generar_sonidos.js
// Son sonidos propios, hechos desde cero. Para cambiarlos, toca las notas de abajo.
import { writeFileSync } from 'node:fs';

const R = 44100, TAU = Math.PI * 2;
// Azar siempre igual, para que al repetirlo salgan los mismos archivos.
let semilla = 7;
const azar = () => (semilla = semilla * 16807 % 2147483647) / 2147483647;
const lienzo = segundos => new Float64Array(segundos * R);

// Flauta de hueso: entra y sale poco a poco, casi sin armonicos.
const flauta = (o, cuando, dura, nota, fuerza) => {
  let fase = 0, aire = 0;
  for (let i = 0; i < dura * R; i++) {
    const t = i / R, vibrato = 1 + .004 * Math.sin(TAU * 4.5 * t) * Math.min(1, t / .5);
    const forma = Math.sin(Math.PI / 2 * Math.min(1, t / .14)) ** 2 * Math.sin(Math.PI / 2 * Math.min(1, (dura - t) / .4)) ** 2;
    fase += TAU * nota * vibrato / R;
    aire += .08 * ((azar() * 2 - 1) - aire);
    o[(cuando * R | 0) + i] += fuerza * forma * (Math.sin(fase) + .14 * Math.sin(2 * fase) + .05 * Math.sin(3 * fase) + .1 * aire);
  }
};

// Tambor de piel tocado con la mano: un golpe grave y redondo.
const tambor = (o, cuando, fuerza) => {
  let fase = 0;
  for (let i = 0; i < .6 * R; i++) {
    const t = i / R;
    fase += TAU * (88 + 45 * Math.exp(-t / .03)) / R;
    o[(cuando * R | 0) + i] += fuerza * Math.min(1, t / .006) * Math.exp(-t / .13) * Math.min(1, (.6 - t) / .1) * Math.sin(fase);
  }
};

// Lamina de madera, como una marimba pequena.
const madera = (o, cuando, nota, fuerza) => {
  for (let i = 0; i < 1.2 * R; i++) {
    const t = i / R, s = Math.sin(TAU * nota * t) * Math.exp(-t / .32) + .12 * Math.sin(TAU * nota * 3.9 * t) * Math.exp(-t / .05);
    o[(cuando * R | 0) + i] += fuerza * Math.min(1, t / .005) * Math.min(1, (1.2 - t) / .2) * s;
  }
};

// Golpe pesado que hace temblar el suelo.
const golpe = (o, cuando, fuerza, cola = .22) => {
  let fase = 0;
  for (let i = 0; i < cola * 5 * R; i++) {
    const t = i / R;
    fase += TAU * (62 + 130 * Math.exp(-t / .045)) / R;
    o[(cuando * R | 0) + i] += fuerza * Math.min(1, t / .004) * (Math.exp(-t / cola) * Math.tanh(1.8 * Math.sin(fase)) + .35 * Math.exp(-t / .05) * Math.sin(fase * 4.3)); // lo segundo se oye tambien en un portatil
  }
};

// Ruido entre dos tonos: aire, fuego o tierra. "forma" dice su fuerza y "tono" lo agudo que es, de 0 a 1 del recorrido.
const soplo = (o, cuando, dura, fuerza, tono, forma) => {
  let bajo = 0, bajo2 = 0, grave = 0;
  for (let i = 0; i < dura * R; i++) {
    const p = i / (dura * R), hz = tono(p), a = 1 - Math.exp(-TAU * hz / R), g = 1 - Math.exp(-TAU * hz * .25 / R);
    bajo += a * (azar() * 2 - 1 - bajo); bajo2 += a * (bajo - bajo2); grave += g * (bajo2 - grave);
    o[(cuando * R | 0) + i] += fuerza * forma(p) * (bajo2 - grave) * Math.sqrt(8000 / hz);
  }
};

// Piedrecitas que saltan o ramas que crepitan.
const chasquidos = (o, cuando, dura, cuantos, fuerza, hz) => {
  for (let n = 0; n < cuantos; n++) {
    const p = azar() ** 1.5, inicio = (cuando + p * dura) * R | 0, nota = hz * (.6 + azar()), f = fuerza * (1 - p * .7) * (.3 + azar());
    for (let i = 0; i < .03 * R; i++) o[inicio + i] += f * Math.exp(-i / R / .005) * Math.sin(TAU * nota * i / R);
  }
};

const guardar = (nombre, o) => {
  // Un poco de eco, como en un valle, y todo al mismo tope de volumen.
  for (let i = R * .19 | 0; i < o.length; i++) o[i] += .16 * o[i - (R * .19 | 0)];
  const tope = o.reduce((m, v) => Math.max(m, Math.abs(v)), 0), b = Buffer.alloc(44 + o.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + o.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(R, 24); b.writeUInt32LE(R * 2, 28);
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(o.length * 2, 40);
  o.forEach((v, i) => b.writeInt16LE(Math.round(v / tope * .7 * Math.min(1, (o.length - i) / (.1 * R)) * 32767), 44 + i * 2));
  writeFileSync(new URL(nombre, import.meta.url), b);
};

// Empieza la oleada: dos toques de tambor y dos notas de flauta que suben.
const inicio = lienzo(2.4);
tambor(inicio, 0, .5); tambor(inicio, .4, .4);
flauta(inicio, .1, .75, 293.66, .45); flauta(inicio, .7, 1.4, 440, .45);
guardar('inicio_oleada.wav', inicio);

// Oleada superada: cuatro notas de madera que suben.
const superada = lienzo(2);
[293.66, 369.99, 440, 587.33].forEach((nota, i) => madera(superada, i * .17, nota, .5));
guardar('oleada_superada.wav', superada);

// Gorak: golpe sismico. El mazazo, la tierra que retumba y las piedras que caen.
const gorak = lienzo(1.5);
golpe(gorak, 0, .8, .2); golpe(gorak, .13, .3, .16);
soplo(gorak, 0, 1.2, 1.1, p => 1500 - 1000 * p, p => Math.min(1, p / .01) * (1 - p) ** 2.5);
chasquidos(gorak, .08, .8, 26, .22, 1100);
guardar('heroe_gorak.wav', gorak);

// Zara: circulo de fuego. Una llamarada que se abre y luego crepita.
const zara = lienzo(1.4);
soplo(zara, 0, 1.1, .7, p => 500 + 2600 * Math.sin(Math.PI * Math.min(1, p * 1.3)) ** 2, p => Math.min(1, p / .14) * (1 - p) ** 1.6);
soplo(zara, 0, .9, .6, () => 420, p => Math.min(1, p / .1) * (1 - p) ** 2);
chasquidos(zara, .2, .95, 34, .16, 2400);
guardar('heroe_zara.wav', zara);

// Uma: rescate de un caido. Flauta calida y notas de madera que suben.
const uma = lienzo(2);
flauta(uma, 0, 1.1, 369.99, .3); flauta(uma, .3, 1.3, 440, .28);
[440, 587.33, 739.99].forEach((nota, i) => madera(uma, .1 + i * .16, nota, .32));
guardar('heroe_uma.wav', uma);

// Bruk: embestida. Tres pisadas al galope y el choque. El bramido del triceratops lo pone el juego.
const bruk = lienzo(1.3);
[0, .09, .18].forEach((t, i) => golpe(bruk, t, .3 + i * .08, .07));
golpe(bruk, .29, .8, .15);
soplo(bruk, 0, .4, .3, p => 400 + 900 * p, p => p);
soplo(bruk, .29, .6, 1, p => 1800 - 1200 * p, p => Math.min(1, p / .01) * (1 - p) ** 3);
guardar('heroe_bruk.wav', bruk);

// Ascenso de un escuadron: redoble corto y tres notas de madera que acaban arriba.
const ascenso = lienzo(1.6);
tambor(ascenso, 0, .35); tambor(ascenso, .1, .45);
[440, 587.33, 880].forEach((nota, i) => madera(ascenso, .1 + i * .1, nota, .4));
madera(ascenso, .3, 587.33, .25);
guardar('ascenso.wav', ascenso);

// Bendicion elegida: un soplo de los espiritus, flautas que se van sumando y un brillo de madera al final.
const bendicion = lienzo(2.8);
soplo(bendicion, 0, 1.6, .25, p => 600 + 2200 * p, p => Math.sin(Math.PI * p) ** 2);
flauta(bendicion, 0, 2.2, 293.66, .26); flauta(bendicion, .3, 2, 440, .24); flauta(bendicion, .6, 1.8, 587.33, .2);
[587.33, 739.99, 880, 1174.66].forEach((nota, i) => madera(bendicion, .7 + i * .13, nota, .2));
guardar('bendicion.wav', bendicion);

// Muere un heroe: tres notas de flauta que bajan, con tambores de despedida.
const muere = lienzo(2.8);
tambor(muere, 0, .6); tambor(muere, .6, .5); golpe(muere, 1.2, .4, .2);
flauta(muere, 0, .8, 440, .4); flauta(muere, .55, .85, 349.23, .4); flauta(muere, 1.15, 1.5, 293.66, .42);
guardar('heroe_muere.wav', muere);
