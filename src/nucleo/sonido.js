// Sonidos fabricados por codigo: no hacen falta archivos de audio.
// Los navegadores solo dejan sonar tras el primer toque en la pantalla.
let audio = null;
let salida = null;

export function activarSonido() {
  if (!audio) {
    audio = new AudioContext();
    salida = audio.createGain();
    salida.gain.value = 0.5;
    salida.connect(audio.destination);
  }
  if (audio.state !== 'running') audio.resume();
}

function volumenQueCae(volumen, duracion) {
  const g = audio.createGain();
  g.gain.setValueAtTime(volumen, audio.currentTime);
  g.gain.exponentialRampToValueAtTime(0.001, audio.currentTime + duracion);
  g.connect(salida);
  return g;
}

const listo = () => audio?.state === 'running';

/** Nota musical. tipo: 'sine' | 'square' | 'sawtooth' | 'triangle' */
export function nota(frecuencia, duracion = 0.2, tipo = 'square', volumen = 0.12) {
  if (!listo()) return;
  const o = audio.createOscillator();
  o.type = tipo;
  o.frequency.value = frecuencia;
  o.connect(volumenQueCae(volumen, duracion));
  o.start();
  o.stop(audio.currentTime + duracion);
}

export function bombo(volumen = 0.8) {
  if (!listo()) return;
  const o = audio.createOscillator();
  o.frequency.setValueAtTime(150, audio.currentTime);
  o.frequency.exponentialRampToValueAtTime(40, audio.currentTime + 0.12);
  o.connect(volumenQueCae(volumen, 0.2));
  o.start();
  o.stop(audio.currentTime + 0.2);
}

export function platillo(volumen = 0.12) {
  if (!listo()) return;
  const muestras = Math.floor(audio.sampleRate * 0.05);
  const ruido = audio.createBuffer(1, muestras, audio.sampleRate);
  const datos = ruido.getChannelData(0);
  for (let i = 0; i < muestras; i++) datos[i] = Math.random() * 2 - 1;
  const fuente = audio.createBufferSource();
  fuente.buffer = ruido;
  const filtro = audio.createBiquadFilter();
  filtro.type = 'highpass';
  filtro.frequency.value = 7000;
  fuente.connect(filtro);
  filtro.connect(volumenQueCae(volumen, 0.05));
  fuente.start();
}

// Efectos compartidos por los dos modos.
export const efectos = {
  absorber: () => nota(880, 0.08, 'triangle', 0.12),
  golpe: () => nota(90, 0.35, 'sawtooth', 0.35),
  disparo: () => nota(520, 0.05, 'square', 0.03),
  muerte: () => nota(180, 0.1, 'square', 0.07),
  subirNivel: () => [523, 659, 784].forEach((f) => nota(f, 0.4, 'triangle', 0.15)),
};
