// Musica del laboratorio de Juanjose: electronica fabricada por codigo, sin archivos de audio.
// Cada nivel tiene su estilo, cada vez mas rapido e intenso, y el minijefe tiene su propio tema.
// Usa su propia salida de audio porque el sonido del nucleo solo sabe tocar notas sueltas.

// --- Diseno: empieza jugando con estos valores ---
const VOLUMEN = 0.5;

// Cada dibujo son los 16 pasos de un compas: un punto es silencio y del 1 al 9, la fuerza del golpe.
// En "arpegio" el numero es la nota del acorde (0, 1, 2 y 3 = la primera mas aguda).
// acordes: uno por compas, [nota grave, 'm' menor o 'M' mayor]. brillo: a mas alto, mas agresivo suena.
const ESTILOS = [
  {
    nombre: 'Ambient', bpm: 88, volumen: 1.5, acordes: [[38, 'm'], [34, 'M'], [41, 'M'], [36, 'M']],
    colchon: 0.09, arpegio: '0...2...1...2...', brillo: 1200,
  },
  {
    nombre: 'Chill', bpm: 98, volumen: 1.1, acordes: [[33, 'm'], [41, 'M'], [36, 'M'], [43, 'M']],
    colchon: 0.07, arpegio: '0..2..1...2.1...', brillo: 1500,
    bombo: '7.........6.....', caja: '....3.......3...', platillo: '..2...2...2...2.', bajo: '7.....5...6.....', brilloBajo: 300,
  },
  {
    nombre: 'Synthwave', bpm: 108, volumen: 1, acordes: [[40, 'm'], [36, 'M'], [43, 'M'], [38, 'M']],
    colchon: 0.05, arpegio: '0.1.2.1.3.2.1.2.', brillo: 2000,
    bombo: '8.......8.......', caja: '....6.......6...', platillo: '2.2.2.2.2.2.2.2.', bajo: '7.6.7.6.7.6.7.6.', brilloBajo: 500,
  },
  {
    nombre: 'House', bpm: 120, volumen: 1, acordes: [[36, 'm'], [44, 'M'], [41, 'm'], [43, 'm']],
    golpes: '..6..6....6..6..', brillo: 2400, arpegio: '......2.......3.',
    bombo: '8...8...8...8...', caja: '....6.......6...', platillo: '..6...6...6...6.', bajo: '..8..6....8..6..', brilloBajo: 600,
  },
  {
    nombre: 'Electro', bpm: 126, volumen: 1, acordes: [[41, 'm'], [41, 'm'], [37, 'M'], [39, 'M']],
    golpes: '6.....6...6.....', brillo: 2800, arpegio: '0.03..0.2.03..1.',
    bombo: '9...9...9...9...', caja: '....7.......7..3', platillo: '2.6.2.6.2.6.2.6.', bajo: '8.88..8.8.88.8..', brilloBajo: 900,
  },
  {
    nombre: 'Trance', bpm: 134, volumen: 1, acordes: [[45, 'm'], [41, 'M'], [36, 'M'], [43, 'M']],
    golpes: '6..6..6...6..6..', brillo: 3600, arpegio: '0123212301232123', colchon: 0.03,
    bombo: '9...9...9...9...', caja: '....6.......6...', platillo: '..7...7...7...7.', bajo: '.788.788.788.788', brilloBajo: 700,
  },
  {
    nombre: 'Techno', bpm: 142, volumen: 1, acordes: [[36, 'm'], [36, 'm'], [37, 'M'], [36, 'm']],
    golpes: '...7......7.....', brillo: 3200, arpegio: '0.00.30.0.00.31.',
    bombo: '9...9...9...9...', bomboDuro: true, caja: '....7..3....7...', platillo: '3.7.3.7.3.7.3.73', bajo: '.8.8.8.8.8.8.8.8', brilloBajo: 1100,
  },
  {
    nombre: 'Hardstyle', bpm: 152, volumen: 1, acordes: [[40, 'm'], [36, 'M'], [38, 'M'], [35, 'm']],
    golpes: '7..7..7.7..7..7.', brillo: 4200, arpegio: '0.2.3.2.1.2.3.2.',
    bombo: '9...9...9...9...', bomboDuro: true, caja: '....8.......8...', platillo: '..8...8...8...8.', bajo: '..8...8...8...8.', brilloBajo: 1400,
  },
  {
    nombre: 'Drum and bass', bpm: 172, volumen: 1, acordes: [[38, 'm'], [38, 'm'], [34, 'M'], [33, 'm']],
    golpes: '6.....6.........', brillo: 4500, arpegio: '0.23.1.20.23.1.3',
    bombo: '9.........9.....', caja: '....9..3.3..9..3', platillo: '7.5.7.5.7.5.7.57', bajo: '8..88.8.8..88.88', brilloBajo: 1500, bajoAncho: true,
  },
  {
    nombre: 'Hardcore', bpm: 182, volumen: 1, acordes: [[36, 'm'], [44, 'M'], [43, 'm'], [35, 'M']],
    golpes: '8..8..8.8..8..8.', brillo: 5500, arpegio: '0132013201320132',
    bombo: '9...9...9...9.9.', bomboDuro: true, caja: '....9.......9.99', platillo: '..9...9...9...9.', bajo: '.9.9.9.9.9.9.9.9', brilloBajo: 2000, bajoAncho: true,
  },
];
const BPM_MAXIMO = 200;

// "explota": cuatro compases de tension y cuatro a toda potencia.
const JEFE = {
  nombre: 'Minijefe', bpm: 140, volumen: 1, explota: true, acordes: [[38, 'm'], [34, 'M'], [36, 'M'], [33, 'M']],
  golpes: '9..9..9...9.9...', brillo: 4500, arpegio: '0212321202132132',
  bombo: '9...9...9...9...', caja: '....9.......9...', platillo: '..9...9...9...9.', bajo: '.999.999.999.999', brilloBajo: 900,
};

/** Estilo de un nivel. Pasado el ultimo, repite los cinco mas intensos mas rapido y mas agudos. */
export function estiloDeNivel(nivel) {
  const n = nivel - 1;
  if (n < ESTILOS.length) return ESTILOS[n];
  const extra = n - ESTILOS.length;
  const estilo = ESTILOS[ESTILOS.length - 5 + (extra % 5)];
  const tono = Math.min(5, 1 + Math.floor(extra / 5));
  return {
    ...estilo,
    bpm: Math.min(BPM_MAXIMO, ESTILOS.at(-1).bpm + 2 * (extra + 1)),
    acordes: estilo.acordes.map(([nota, tipo]) => [nota + tono, tipo]),
  };
}

/** El tema del minijefe siempre va mas rapido que el del nivel en el que aparece. */
export const estiloDeJefe = (nivel) => ({ ...JEFE, bpm: Math.max(JEFE.bpm, estiloDeNivel(nivel).bpm + 6) });

const fuerzaDe = (dibujo, paso) => (dibujo && dibujo[paso] !== '.' ? Number(dibujo[paso]) / 9 : 0);

/** Las tres notas del acorde, colocadas en la zona media. */
const notasDe = ([raiz, tipo]) => [0, tipo === 'm' ? 3 : 4, 7]
  .map((n) => raiz + 12 + n)
  .map((n) => (n < 48 ? n + 12 : n))
  .sort((a, b) => a - b);

const ANTELACION = 0.15; // segundos que se programan por adelantado, para no perder el ritmo
const ARRANQUE = 0.05; // margen antes de la primera nota
const hz = (nota) => 440 * 2 ** ((nota - 69) / 12); // notas MIDI: 60 es do central

export class Musica {
  constructor(audio, estilo) {
    this.audio = audio;
    this.salida = audio.createGain();
    this.salida.gain.value = VOLUMEN;
    const compresor = audio.createDynamicsCompressor(); // evita que sature al sonar todo junto
    this.salida.connect(compresor);
    compresor.connect(audio.destination);
    // Bajo, arpegio y acordes pasan por aqui: cada bombo los hunde un instante y todo "bombea".
    this.bombeo = audio.createGain();
    this.bombeo.connect(this.salida);
    this.ruido = audio.createBuffer(1, audio.sampleRate, audio.sampleRate);
    const datos = this.ruido.getChannelData(0);
    for (let i = 0; i < datos.length; i++) datos[i] = Math.random() * 2 - 1;
    this.duro = audio.createWaveShaper(); // aplasta la onda: bombos con distorsion
    this.duro.curve = Float32Array.from({ length: 257 }, (_, i) => Math.tanh(((i - 128) / 128) * 5));
    this.salidaDura = audio.createGain();
    this.salidaDura.gain.value = 0.42;
    this.duro.connect(this.salidaDura);
    this.salidaDura.connect(this.salida);
    this.estilo = estilo;
    this.pedido = estilo; // el que sonara a partir del proximo compas
    this.paso = 0;
    this.siguiente = audio.currentTime + ARRANQUE;
  }

  /** Deja programado todo lo que suena antes de ese momento. */
  programarHasta(momento) {
    while (this.siguiente < momento) {
      if (this.paso % 16 === 0 && this.pedido !== this.estilo) this.cambiarEstilo();
      this.tocarPaso(this.siguiente, this.paso);
      this.siguiente += this.duracionPaso;
      this.paso++;
    }
  }

  get duracionPaso() {
    return 60 / this.estilo.bpm / 4; // semicorchea
  }

  // Siempre al empezar un compas, para que el cambio caiga a ritmo.
  cambiarEstilo() {
    this.estilo = this.pedido;
    this.paso = 0;
    this.soplo(this.siguiente, 0.9, 'highpass', 4500, 0.16);
  }

  avanzar() {
    const ahora = this.audio.currentTime;
    if (this.siguiente < ahora) this.siguiente = ahora + ARRANQUE; // tras una pausa, no recuperar lo perdido
    this.programarHasta(ahora + ANTELACION);
  }

  parar() {
    const ahora = this.audio.currentTime;
    this.salida.gain.setValueAtTime(VOLUMEN, ahora);
    this.salida.gain.linearRampToValueAtTime(0, ahora + 0.6);
  }

  tocarPaso(t, n) {
    const e = this.estilo;
    const paso = n % 16;
    const compas = Math.floor(n / 16) % 8;
    const acorde = notasDe(e.acordes[compas % 4]);
    const calma = e.explota && compas < 4;
    const redoble = e.explota && compas === 3;
    const avance = (n % 128) / 64; // de 0 a 1 durante la calma

    const bombo = redoble ? 0 : fuerzaDe(e.bombo, paso);
    if (bombo) this.bombo(t, bombo * 0.6 * e.volumen, e.bomboDuro);
    const bajo = fuerzaDe(e.bajo, paso) * (calma ? 0.7 : 1);
    if (bajo) this.bajo(t, e.acordes[compas % 4][0], bajo * 0.22 * e.volumen, calma ? 350 : e.brilloBajo, e.bajoAncho);
    if (e.arpegio && e.arpegio[paso] !== '.') {
      const nota = [...acorde, acorde[0] + 12][e.arpegio[paso]] + 24;
      this.arpegio(t, nota, 0.07 * e.volumen, calma ? 500 + 3000 * avance ** 2 : e.brillo);
    }
    if (e.colchon && paso === 0) this.colchon(t, acorde, e.colchon * e.volumen);
    const platillo = redoble ? 0 : fuerzaDe(e.platillo, paso);
    if (platillo) this.platillo(t, platillo * (calma ? 0.07 : 0.16));

    if (calma) {
      if (redoble && paso === 0) this.subida(t, this.duracionPaso * 16);
      if (redoble && (paso % 2 === 0 || paso >= 8)) this.caja(t, 0.1 + paso * 0.015);
      return;
    }
    const caja = fuerzaDe(e.caja, paso);
    if (caja) this.caja(t, caja * 0.4 * e.volumen);
    else if (e.caja && compas % 4 === 3 && paso >= 13) this.caja(t, 0.12 + (paso - 13) * 0.05); // remate cada 4 compases
    const golpe = fuerzaDe(e.golpes, paso);
    if (golpe) this.golpe(t, acorde, golpe * 0.045 * e.volumen, e.brillo * 0.85);
  }

  /** Volumen que sube, se mantiene y baja. */
  envolvente(t, volumen, subida, duracion, bajada, destino = this.salida) {
    const g = this.audio.createGain();
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(volumen, t + subida);
    g.gain.setValueAtTime(volumen, t + Math.max(subida, duracion - bajada));
    g.gain.linearRampToValueAtTime(0, t + duracion);
    g.connect(destino);
    return g;
  }

  oscilador(t, duracion, frecuencia, tipo, destino, desafinado = 0) {
    const o = this.audio.createOscillator();
    o.type = tipo;
    o.frequency.value = frecuencia;
    o.detune.value = desafinado;
    o.connect(destino);
    o.start(t);
    o.stop(t + duracion);
    return o;
  }

  filtro(tipo, frecuencia, q, destino) {
    const f = this.audio.createBiquadFilter();
    f.type = tipo;
    f.frequency.value = frecuencia;
    f.Q.value = q;
    f.connect(destino);
    return f;
  }

  soplo(t, duracion, tipo, frecuencia, volumen) {
    const fuente = this.audio.createBufferSource();
    fuente.buffer = this.ruido;
    const f = this.filtro(tipo, frecuencia, 1, this.envolvente(t, volumen, 0.003, duracion, duracion * 0.9));
    fuente.connect(f);
    fuente.start(t, 0, duracion);
    return f;
  }

  bombo(t, volumen, duro) {
    const dura = duro ? 0.26 : 0.3;
    const o = this.oscilador(t, dura, 160, 'sine', this.envolvente(t, volumen, 0.002, dura, dura * 0.85, duro ? this.duro : this.salida));
    o.frequency.setValueAtTime(duro ? 220 : 160, t);
    o.frequency.exponentialRampToValueAtTime(45, t + 0.09);
    this.bombeo.gain.setValueAtTime(0.25, t);
    this.bombeo.gain.linearRampToValueAtTime(1, t + this.duracionPaso * 3);
  }

  bajo(t, nota, volumen, brillo, ancho) {
    const duracion = this.duracionPaso * 0.9;
    const f = this.filtro('lowpass', brillo, 6, this.envolvente(t, volumen, 0.004, duracion, 0.05, this.bombeo));
    f.frequency.setValueAtTime(brillo, t);
    f.frequency.exponentialRampToValueAtTime(brillo * 0.35, t + duracion);
    // Dos sierras desafinadas hacen que el bajo "ruja".
    for (const desafinado of ancho ? [-18, 18] : [0]) this.oscilador(t, duracion, hz(nota), 'sawtooth', f, desafinado);
  }

  arpegio(t, nota, volumen, brillo) {
    const duracion = this.duracionPaso;
    const f = this.filtro('lowpass', brillo, 4, this.envolvente(t, volumen, 0.003, duracion, duracion * 0.8, this.bombeo));
    this.oscilador(t, duracion, hz(nota), 'square', f);
  }

  /** Acorde suave que dura todo el compas. */
  colchon(t, acorde, volumen) {
    const duracion = this.duracionPaso * 16;
    const f = this.filtro('lowpass', 900, 0.7, this.envolvente(t, volumen, duracion * 0.25, duracion, duracion * 0.3, this.bombeo));
    for (const nota of acorde) {
      for (const desafinado of [-8, 8]) this.oscilador(t, duracion, hz(nota), 'sawtooth', f, desafinado);
    }
  }

  // Varias sierras desafinadas por nota: el sonido ancho tipico de la electronica.
  golpe(t, acorde, volumen, brillo) {
    const duracion = this.duracionPaso * 2;
    const f = this.filtro('lowpass', brillo, 1, this.envolvente(t, volumen, 0.005, duracion, duracion * 0.6, this.bombeo));
    for (const nota of acorde) {
      for (const desafinado of [-14, 0, 14]) this.oscilador(t, duracion, hz(nota + 12), 'sawtooth', f, desafinado);
    }
  }

  caja(t, volumen) {
    this.soplo(t, 0.16, 'bandpass', 1900, volumen);
  }

  platillo(t, volumen) {
    this.soplo(t, 0.05, 'highpass', 8000, volumen);
  }

  /** Ruido que va subiendo de tono y anuncia el estallido. */
  subida(t, duracion) {
    const fuente = this.audio.createBufferSource();
    fuente.buffer = this.ruido;
    fuente.loop = true;
    const f = this.filtro('bandpass', 400, 2, this.envolvente(t, 0.3, duracion * 0.95, duracion, 0.03));
    f.frequency.setValueAtTime(400, t);
    f.frequency.exponentialRampToValueAtTime(7000, t + duracion);
    fuente.connect(f);
    fuente.start(t);
    fuente.stop(t + duracion);
  }
}

let audio = null;
let musica = null;
let sonando = ''; // que tema se ha pedido, para no volver a pedirlo en cada paso

/** Llamar en cada paso de la partida. Sin pantalla (al comprobar) no hace nada. */
export function sonar(nivel, hayJefe) {
  if (!globalThis.AudioContext) return;
  // Los navegadores no dejan sonar hasta el primer toque o tecla.
  if (globalThis.navigator?.userActivation?.hasBeenActive === false) return;
  audio ??= new AudioContext();
  if (audio.state !== 'running') return void audio.resume();
  const tema = hayJefe ? 'jefe' : `nivel ${nivel}`;
  if (!musica || tema !== sonando) {
    const estilo = hayJefe ? estiloDeJefe(nivel) : estiloDeNivel(nivel);
    if (musica) musica.pedido = estilo;
    else musica = new Musica(audio, estilo);
    sonando = tema;
  }
  musica.avanzar();
}

export function parar() {
  if (!musica) return;
  musica.parar();
  musica = null;
}
