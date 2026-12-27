import { texto, circulo, dentro } from '../../nucleo/pintar.js';
import { VUELTA } from '../../nucleo/utiles.js';

const PULSO = 60 / 120;
const DURACION = 30 * 4 * PULSO;
const CIAN = '#52faff', ROSA = '#ff389e';
const MENU = { x: 8, y: 16, ancho: 68, alto: 42 };
const INICIO = { x: 48, y: 518, ancho: 264, alto: 56 };

// Compases inclusivos. Cada grupo de la secuencia es un impacto simultaneo.
const MAPA = [
  { desde: 1, hasta: 4, cada: 0, secuencia: [] },
  { desde: 5, hasta: 12, cada: 2, secuencia: [[2], [3], [2], [1]] },
  { desde: 13, hasta: 20, cada: 2, secuencia: [[2,3], [1,3], [1,2], [1,3]] },
  { desde: 21, hasta: 28, cada: 1, secuencia: [[2], [3], [2], [1]] },
  { desde: 29, hasta: 30, cada: 0, secuencia: [] },
];

const impactos = [];
for (const {desde, hasta, cada, secuencia} of MAPA) {
  if (!cada) continue;
  let i = 0;
  for (let p = (desde - 1) * 4; p < hasta * 4; p += cada) {
    impactos.push({ tiempo: p * PULSO, orbitas: secuencia[i++ % secuencia.length] });
  }
}

const radio = orbita => 24 + 40 * orbita;
const angulo = t => VUELTA * (t / (8 * PULSO) - 0.25);
const limitar = n => Math.max(0, Math.min(1, n));

// Programar la partitura completa antes de la cuenta atras.
function musica(audio, inicio) {
  const salida = audio.createGain();
  salida.gain.value = 0.65;
  salida.connect(audio.destination);
  const ruido = audio.createBuffer(1, Math.ceil(audio.sampleRate * 0.16), audio.sampleRate);
  const datos = ruido.getChannelData(0);
  for (let i = 0; i < datos.length; i++) datos[i] = Math.random() * 2 - 1;

  function sonido(t, tipo, hz, duracion, volumen, final) {
    const envolvente = audio.createGain();
    envolvente.gain.setValueAtTime(0, t);
    envolvente.gain.linearRampToValueAtTime(volumen, t + 0.003);
    envolvente.gain.exponentialRampToValueAtTime(0.0001, t + duracion);
    envolvente.connect(salida);
    let fuente;
    if (tipo === 'ruido') {
      fuente = audio.createBufferSource();
      fuente.buffer = ruido;
      const filtro = audio.createBiquadFilter();
      filtro.type = 'highpass';
      filtro.frequency.value = hz;
      fuente.connect(filtro).connect(envolvente);
    } else {
      fuente = audio.createOscillator();
      fuente.type = tipo;
      fuente.frequency.setValueAtTime(hz, t);
      if (final) fuente.frequency.exponentialRampToValueAtTime(final, t + 0.12);
      fuente.connect(envolvente);
    }
    fuente.start(t);
    fuente.stop(t + duracion);
  }

  for (let p = -4; p < DURACION / PULSO; p++) {
    const t = inicio + p * PULSO;
    if (p < 0) {
      sonido(t, 'sine', p === -1 ? 1320 : 880, 0.08, 0.24);
      continue;
    }
    sonido(t, 'sine', 155, 0.32, 0.65, 46);
    if (p % 2) sonido(t, 'ruido', 950, 0.15, 0.36);
    if (p >= 16) {
      const bajo = [55, 55, 82.41, 98][Math.floor(p / 4) % 4];
      sonido(t, 'triangle', bajo * (p % 4 === 3 ? 2 : 1), 0.45, 0.29);
    }
    for (let i = 0; i < 2; i++) {
      const instante = t + i * PULSO / 2;
      sonido(instante, 'ruido', 6500, 0.055, i ? 0.14 : 0.09);
      if (p >= 48) {
        const hz = [220, 261.63, 329.63, 440, 523.25, 440, 329.63, 261.63][p % 4 * 2 + i];
        sonido(instante, 'triangle', hz, 0.23, 0.14);
      }
    }
  }
}

export default class Laboratorio {
  static titulo = 'NONO';

  constructor(juego, opciones = {}) {
    this.juego = juego;
    this.auto = opciones.auto === '1';
    this.latencia = 0;
    this.estado = 'inicio';
    this.reiniciar();
    if (typeof document !== 'undefined') this.controles();
  }

  reiniciar() {
    this.vidas = 3;
    this.combo = this.mejor = this.indice = 0;
    this.orbita = 2;
    this.origen = radio(2);
    this.salto = this.acierto = this.golpe = -10;
    this.t = -2;
  }

  controles() {
    const lienzo = document.getElementById('lienzo');
    this.eventos = new AbortController();
    const opciones = { signal: this.eventos.signal };
    const estilo = document.body.style;
    const anterior = estilo.touchAction;
    estilo.touchAction = 'none';
    opciones.signal.onabort = () => { estilo.touchAction = anterior; };
    addEventListener('pointerdown', e => {
      if (e.button !== 0) return;
      e.preventDefault();
      const caja = lienzo.getBoundingClientRect();
      const x = (e.clientX - caja.left) * 360 / caja.width;
      const y = (e.clientY - caja.top) * 720 / caja.height;
      if (dentro(MENU, {x,y})) {
        this.audio?.close();
        this.eventos.abort();
        this.juego.ir('menu');
      } else if (this.estado === 'juego') {
        this.tocar(x < 180 ? -1 : 1);
      } else if (dentro(INICIO, {x,y})) {
        this.empezar();
      } else if (this.estado !== 'pausa' && y >= 592 && y <= 650 && x >= 44 && x <= 316) {
        this.latencia = Math.max(-200, Math.min(200, this.latencia + (x < 180 ? -10 : 10)));
      }
    }, opciones);
    addEventListener('keydown', e => {
      if (!['ArrowLeft','ArrowRight','Enter'].includes(e.code)) return;
      e.preventDefault();
      if (e.repeat) return;
      if (e.code === 'Enter') {
        if (this.estado !== 'juego') this.empezar();
      } else this.tocar(e.code === 'ArrowLeft' ? -1 : 1);
    }, opciones);
    document.addEventListener('visibilitychange', () => {
      if (document.hidden && this.estado === 'juego') {
        this.estado = 'pausa';
        this.audio.suspend();
      }
    }, opciones);
  }

  empezar() {
    if (this.estado === 'pausa') {
      this.audio.resume();
    } else {
      this.reiniciar();
      this.audio = new AudioContext();
      this.audio.resume();
      this.inicio = this.audio.currentTime + 4 * PULSO + 0.1;
      musica(this.audio, this.inicio);
    }
    this.estado = 'juego';
  }

  tocar(direccion) {
    if (this.auto || this.estado !== 'juego') return;
    this.actualizar();
    if (this.estado === 'juego' && this.t >= 0) this.saltar(direccion, this.t);
  }

  distancia(t) {
    const f = limitar((t - this.salto) / 0.09);
    return this.origen + (radio(this.orbita) - this.origen) * f * (2 - f);
  }

  saltar(direccion, t) {
    const destino = this.orbita + direccion;
    if (destino < 1 || destino > 3) return;
    this.origen = this.distancia(t);
    this.salto = t;
    this.orbita = destino;
    if (Math.abs(t - Math.round(t / PULSO) * PULSO) <= 0.100001) {
      this.acierto = t;
      this.mejor = Math.max(this.mejor, ++this.combo);
    } else this.combo = 0;
  }

  actualizar() {
    if (this.estado !== 'juego') return;
    const transcurrido = this.audio.currentTime - this.inicio;
    this.t = transcurrido - this.latencia / 1000;
    // Procesar en orden incluso si el navegador se salta un cuadro.
    while (this.indice < impactos.length) {
      const {tiempo, orbitas} = impactos[this.indice];
      if (this.auto && this.t >= tiempo - PULSO && orbitas.includes(this.orbita)) {
        const libre = [2,1,3].find(n => !orbitas.includes(n));
        this.saltar(Math.sign(libre - this.orbita), tiempo - PULSO);
      }
      if (this.t < tiempo) break;
      this.indice++;
      if (orbitas.includes(this.orbita) && tiempo - this.golpe >= 1) {
        this.golpe = tiempo;
        if (--this.vidas === 0) return this.terminar('derrota');
      }
    }
    // Con latencia negativa, dejar sonar tambien la ultima corchea completa.
    if (this.t >= DURACION && transcurrido >= DURACION) this.terminar('victoria');
  }

  terminar(estado) {
    this.estado = estado;
    this.audio.close();
    this.audio = null;
  }

  pintar(ctx) {
    ctx.fillStyle = '#060712';
    ctx.fillRect(0, 0, 360, 720);
    const jugando = this.estado === 'juego';
    const t = jugando ? this.t : 0;
    const fuerte = t >= 40 && t < 56;
    const pulso = Math.exp(-9 * (Math.max(0,t) % PULSO));
    const golpe = t - this.golpe;
    ctx.save();
    ctx.translate(180, jugando ? 346 : 316);
    if (jugando && golpe < 0.18) {
      const fuerza = 5 * (1 - golpe / 0.18);
      ctx.translate(fuerza * Math.sin(golpe * 140), fuerza * Math.cos(golpe * 180));
    }
    const arco = (r, color, grosor, alfa, centro = 0, mitad = Math.PI) => {
      ctx.beginPath();
      ctx.arc(0, 0, r, centro - mitad, centro + mitad);
      ctx.strokeStyle = color;
      ctx.lineWidth = grosor;
      ctx.globalAlpha = alfa;
      ctx.stroke();
      ctx.globalAlpha = 1;
    };
    ctx.lineCap = 'round';
    for (let i = 1; i <= 3; i++) {
      arco(radio(i), '#8499d0', 1, 0.38);
      for (let k = 0; k < 8; k++) arco(radio(i), '#acc2eb', 3, 0.6, angulo(k * PULSO), 0.008);
    }
    const onda = (r, a, brillo) => {
      arco(r, ROSA, fuerte ? 19 : 12, brillo * 0.1, a, VUELTA / 18);
      arco(r, ROSA, 7, brillo * 0.28, a, VUELTA / 18);
      arco(r, ROSA, 3, brillo, a, VUELTA / 18);
    };
    if (jugando) {
      for (let i = Math.max(0, this.indice - 1); i < impactos.length; i++) {
        const {tiempo, orbitas} = impactos[i];
        const falta = tiempo - t;
        if (falta > 2 * PULSO) break;
        if (falta < -0.12) continue;
        for (const n of orbitas) {
          if (falta > 0) arco(radio(n), ROSA, 2, fuerte ? 0.55 : 0.36);
          onda(radio(n) * limitar(1 - falta / (2 * PULSO)), angulo(tiempo), limitar(1 + falta / 0.12));
        }
      }
    } else {
      onda(124, -0.65, 1);
      onda(78, 2.45, 0.8);
    }

    const nucleo = 16 + pulso * 5;
    circulo(ctx, 0, 0, nucleo + 22, ROSA, fuerte ? 0.16 : 0.07);
    circulo(ctx, 0, 0, nucleo + 9, ROSA, 0.18);
    circulo(ctx, 0, 0, nucleo, ROSA);
    circulo(ctx, 0, 0, nucleo * 0.65, '#ffd5f4');
    const a = jugando ? angulo(Math.max(0,t)) : -2.35;
    for (let i = 16; i >= 0; i--) {
      const r = jugando ? this.distancia(t - i * 0.014) : radio(2);
      const b = a - i * 0.022;
      const x = r * Math.cos(b), y = r * Math.sin(b);
      if (i) {
        circulo(ctx, x, y, 5 - i * 0.26, CIAN, (17 - i) / 32);
        continue;
      }
      const f = limitar((t - this.acierto) / 0.32);
      circulo(ctx, x, y, 15 + 14 * (1 - f), CIAN, (fuerte ? 0.26 : 0.15) + 0.32 * (1 - f));
      circulo(ctx, x, y, 8, CIAN);
      circulo(ctx, x, y, 4, '#ffffff');
      if (jugando && golpe < 1) {
        ctx.save();
        ctx.translate(x,y);
        arco(12, '#fff', 2, 1 - golpe);
        ctx.restore();
      }
      if (jugando && f < 1) {
        for (let k = 0; k < 10; k++) {
          const d = 10 + f * (k % 2 ? 26 : 18);
          circulo(ctx, x + d * Math.cos(k * VUELTA / 10), y + d * Math.sin(k * VUELTA / 10), 2, CIAN, 1 - f);
        }
      }
    }
    ctx.restore();
    const rotulo = (s, y, tamano, hex = '#f6f7ff', x = 180) =>
      texto(ctx, s, x, y, { tamano, hex, negrita: true });
    rotulo('‹ Menú', 37, 14, '#bac4de', 42);
    if (jugando) {
      for (let i = 0; i < 3; i++) rotulo('♥', 37, 19, i < this.vidas ? ROSA : '#343451', 160 + i * 20);
      rotulo('× ' + this.combo, 37, 19, CIAN, 305);
      ctx.fillStyle = '#262940';
      ctx.fillRect(20, 72, 320, 4);
      ctx.fillStyle = CIAN;
      ctx.fillRect(20, 72, 320 * limitar(t / DURACION), 4);
      if (t < 0) rotulo(String(Math.min(4, Math.ceil(-t / PULSO))), 560, 44);
      else if (t < 8) {
        rotulo('Toca a la derecha para salir,', 555, 16);
        rotulo('a la izquierda para entrar', 580, 16);
      }
      if (this.auto) rotulo('AUTOMÁTICO', 650, 12, CIAN);
      return;
    }
    const titulos = { inicio: 'Órbitas', derrota: 'Sin vidas', victoria: 'Nivel superado', pausa: 'En pausa' };
    rotulo(this.auto ? 'NONO   /   AUTOMÁTICO' : 'NONO   /   NIVEL 01', 67, 12, CIAN);
    rotulo(titulos[this.estado], 112, 33);
    rotulo(this.estado === 'inicio' ? '120 BPM   ·   60 segundos' :
      'Mejor combo × ' + this.mejor + '   ·   Vidas ' + this.vidas, 483, 15, '#bac4de');
    ctx.fillStyle = CIAN;
    ctx.beginPath();
    ctx.roundRect(INICIO.x, INICIO.y, INICIO.ancho, INICIO.alto, 18);
    ctx.fill();
    rotulo(this.estado === 'inicio' ? 'Tocar para empezar' :
      this.estado === 'pausa' ? 'Continuar' : 'Reintentar', 546, 18, '#091322');
    if (this.estado !== 'pausa') {
      rotulo('−', 621, 25, CIAN, 69);
      rotulo('Latencia  ' + (this.latencia > 0 ? '+' : '') + this.latencia + ' ms', 621, 14);
      rotulo('+', 621, 25, CIAN, 291);
    }
  }
}

