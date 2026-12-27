// LABORATORIO DE GONZALO: ritmo en orbita.
// La bola gira alrededor del centro y es el mundo el que rota, asi que siempre se ve abajo.
// La cancion no cambia: a ratos un instrumento suena mas fuerte y ese decide el color de la BOLA.
// El color de las balas lo decide cada patron y no depende de la musica.
// Cada ciertos niveles llega el modo negativo: dubstep y todas las balas blancas y peligrosas.
import { ANCHO, ALTO } from '../../config.js';
import { boton, circulo, dentro, texto, vidas } from '../../nucleo/pintar.js';
import { explotar, moverParticulas, pintarParticulas } from '../../nucleo/particulas.js';
import { crearJugador, golpear } from '../../nucleo/jugador.js';
import * as sonido from '../../nucleo/sonido.js';
import { azarEntero, chocan, conservar, elegir, VUELTA } from '../../nucleo/utiles.js';

// --- Diseno: empieza jugando con estos valores ---
const FONDO = '#0b0b14';
const COLORES = ['#22d3ee', '#facc15', '#f43f9e']; // 0 bombo, 1 platillo, 2 caja
const CENTRO = { x: ANCHO / 2, y: 250 };
const RADIO_ORBITA = 330; // distancia de la bola al centro
const TAMANO_BOLA = 5;
const TAMANO_BALA = 6;
const VELOCIDAD_GIRO = 1.35; // radianes por segundo
const SUAVIDAD_GIRO = 14; // mas alto = arranca y frena mas en seco
const VELOCIDAD_BALAS = 150;
// Cada patron elige una velocidad base y una forma de variarla (t va de 0 a 1 durante el patron).
const RITMOS = [0.65, 1, 1.45];
const VARIACIONES = [
  () => 1,
  (t) => 0.75 + t * 0.55, // acelera
  (t) => 1.3 - t * 0.55, // frena
];
const DURACION_ESTELA = 0.7; // segundos
const GIRO_MINIMO_ESTELA = 0.2; // por debajo de este giro no deja estela
const ALCANCE = 500; // distancia al centro a la que desaparecen las balas
const ALCANCE_VUELTA = 400; // hasta donde llegan las balas que regresan

// --- Niveles: cada patron superado es un nivel ---
const NEGATIVO_CADA = 5; // llega en los niveles 5, 10, 15...
const NEGATIVO_DURA = 2; // niveles que dura
const FONDO_NEGATIVO = '#d1004b';
const BPM_NEGATIVO = 140;
const PUNTOS_POR_AGUANTAR = 5; // en negativo no se absorbe: se puntua en cada pulso
const esNegativo = (nivel) => nivel >= NEGATIVO_CADA && nivel % NEGATIVO_CADA < NEGATIVO_DURA;

// --- Musica: siempre la misma ---
const BPM = 112;
const ACELERACION = 0.015; // cuanto se acelera con cada patron
const ACELERACION_MAX = 1.5;
const VOLUMEN_FONDO = 0.12; // volumen de los dos instrumentos que no mandan (el que manda suena a 1)
// golpes: su ritmo de siempre. mandando: el que hace, mas lleno, mientras destaca.
const INSTRUMENTOS = [
  { nombre: 'BOMBO', golpes: 'x..x.x..', mandando: 'x.xx.xx.', sonar: (v) => sonido.bombo(v * 1.2) },
  { nombre: 'PLATILLO', golpes: '.x.x.x.x', mandando: 'xxxxxxxx', sonar: (v) => sonido.platillo(v * 0.8, 0.16) },
  { nombre: 'CAJA', golpes: '..x...x.', mandando: '..x.x.xx', sonar: (v) => sonido.caja(v * 1.7) },
];
const BAJO = [55, 55, 65, 49]; // una nota por compas de 8 pulsos
const MELODIA = [220, 0, 262, 0, 330, 0, 262, 0];
// Dubstep: una nota de bajo cada dos pulsos, con sus vibraciones.
const WOBBLE = [[55, 2], [55, 4], [55, 1], [65, 6], [49, 3], [49, 3], [55, 8], [73, 4]];

// --- Patrones ---
// Cada pulso se divide en "pasos" iguales y en cada uno se llama a alPaso(n, lab), con n = 0, 1, 2...
//   lab.bala(angulo, color, factor)           sale recta; factor 1 es la velocidad del momento
//   lab.vuelve(angulo, color, factor, curva)  va, frena y regresa al centro; curva = radianes por segundo
//   lab.inicio, lab.sentido                   angulo de la bola y giro (1 o -1) al empezar el patron
// "fija: true" impide que la velocidad cambie a mitad de patron.
const PULSOS_PATRON = 32; // unos 8 segundos
const PULSOS_ACTIVOS = 28; // los ultimos no disparan, para que no se mezcle con el siguiente
const PATRONES = {
  // Tres brazos que barren la orbita a la velocidad exacta de la bola: deja pulsado un lado y
  // viajas en el hueco. A mitad de patron cambia el sentido.
  espiral: {
    pasos: 4,
    fija: true,
    alPaso(n, lab) {
      const mitad = (PULSOS_ACTIVOS * this.pasos) / 2;
      const avance = n < mitad ? n : 2 * mitad - n;
      const porPaso = (VELOCIDAD_GIRO * lab.duracionPulso) / this.pasos;
      const angulo = lab.inicio + VUELTA / 6 + lab.sentido * avance * porPaso;
      for (let brazo = 0; brazo < 3; brazo++) lab.bala(angulo + (brazo * VUELTA) / 3, brazo);
    },
  },
  // Treboles: tres ondas iguales, cada una de un color, que giran un poco en cada anillo.
  ondas: {
    pasos: 1,
    alPaso(n, lab) {
      if (n % 4 !== 0) return;
      const balas = lab.negativo ? 15 : 24; // sin balas seguras hacen falta huecos mayores
      for (let i = 0; i < balas; i++) {
        const vuelta = i / balas;
        const angulo = lab.inicio + vuelta * VUELTA + lab.sentido * n * 0.06;
        lab.bala(angulo, Math.floor(vuelta * 3), 1 + 0.15 * Math.sin(vuelta * VUELTA * 3));
      }
    },
  },
  // Rafagas en fila: tres lineas repartidas por igual que saltan a otra posicion.
  rafagas: {
    pasos: 2,
    alPaso(n, lab) {
      if (n % 8 > 4) return; // cinco balas y pausa
      const rafaga = Math.floor(n / 8);
      const angulo = lab.inicio + (lab.sentido * rafaga * VUELTA) / 12;
      for (let i = 0; i < 6; i++) lab.bala(angulo + (i * VUELTA) / 6, i + rafaga);
    },
  },
  // Dos espirales simetricas que giran en sentidos contrarios y se cruzan.
  cruce: {
    pasos: 1,
    fija: true,
    alPaso(n, lab) {
      for (let brazo = 0; brazo < 3; brazo++) {
        const base = lab.inicio + VUELTA / 6 + (brazo * VUELTA) / 3;
        lab.bala(base + n * 0.2, brazo);
        lab.bala(base - n * 0.2, brazo);
      }
    },
  },
  // Anillos con una puerta que van y vuelven: la puerta es la misma a la ida y a la vuelta.
  bumeran: {
    pasos: 1,
    fija: true,
    alPaso(n, lab) {
      if (n % 7 !== 0) return;
      const anillo = n / 7;
      const puerta = lab.inicio + lab.sentido * anillo * 0.6;
      for (let i = 2; i <= 18; i++) lab.vuelve(puerta + (i * VUELTA) / 20, anillo, 2);
    },
  },
  // Seis petalos: las balas salen por un lado del petalo y regresan por el otro.
  flor: {
    pasos: 1,
    fija: true,
    alPaso(n, lab) {
      for (let i = 0; i < 6; i++) {
        lab.vuelve(lab.inicio + (i * VUELTA) / 6 + lab.sentido * n * 0.03, i, 2, lab.sentido * 0.15);
      }
    },
  },
};

const SALIR = { x: 12, y: 44, ancho: 74, alto: 38, titulo: 'Menú' };

export default class Laboratorio {
  static titulo = 'GONZALO'; // nombre en el menu

  // opciones de prueba: { patron: 'ondas', nivel: 5, invencible: 1 }
  constructor(juego, { patron, nivel, invencible } = {}) {
    this.juego = juego;
    this.angulo = VUELTA / 4;
    this.giro = 0;
    // Las posiciones son relativas al centro de la orbita.
    this.jugador = {
      ...crearJugador({ x: 0, y: RADIO_ORBITA, vida: 3 }), r: TAMANO_BOLA, invencible: Boolean(invencible),
    };
    this.balas = [];
    this.estela = [];
    this.particulas = [];
    this.pulsoTotal = 0;
    this.nivel = Number(nivel) || 1;
    this.negativo = false;
    this.destello = 0;
    this.cartel = 0; // segundos que queda en pantalla el nombre grande
    this.hastaPulso = 1;
    this.paso = Infinity; // hasta el primer pulso no se dispara
    this.retraso = 0;
    this.latido = 0;
    this.puntos = 0;
    this.patronFijo = PATRONES[patron];
    this.manda = 0; // instrumento que suena mas fuerte, y por tanto tu color
    this.siguiente = this.otroInstrumento();
    this.empezarPatron();
  }

  otroInstrumento() {
    return (this.manda + 1 + azarEntero(2)) % 3;
  }

  cambiarInstrumento() {
    this.manda = this.siguiente;
    this.siguiente = this.otroInstrumento();
  }

  empezarPatron() {
    this.patron = this.patronFijo || elegir(Object.values(PATRONES).filter((p) => p !== this.patron));
    this.pulso = 0;
    this.base = elegir(RITMOS.filter((r) => r !== this.base));
    this.variacion = this.patron.fija ? VARIACIONES[0] : elegir(VARIACIONES);
    this.inicio = this.angulo;
    this.sentido = elegir([1, -1]);
    this.cartel = 1;
    if (this.negativo !== esNegativo(this.nivel)) this.alternarNegativo();
    // A veces el instrumento que manda cambia tambien a mitad de patron.
    this.cambioEn = Math.random() < 0.5 ? PULSOS_PATRON / 2 : PULSOS_PATRON;
  }

  // Se limpia la pantalla para que nadie muera por balas que un instante antes eran seguras.
  alternarNegativo() {
    this.negativo = !this.negativo;
    this.destello = 1;
    for (const b of this.balas) explotar(this.particulas, b.x, b.y, '#ffffff', 2);
    this.balas = [];
  }

  get velocidad() {
    // En negativo nunca va a la velocidad mas alta: ya no hay balas seguras.
    const base = this.negativo ? Math.min(this.base, 1) : this.base;
    return VELOCIDAD_BALAS * base * this.variacion(this.pulso / PULSOS_PATRON);
  }

  bala(angulo, color, factor = 1) {
    this.lanzar({ angulo, color, velocidad: this.velocidad * factor });
  }

  vuelve(angulo, color, factor = 1, curva = 0) {
    const duracion = (Math.PI * ALCANCE_VUELTA) / (this.velocidad * factor);
    this.lanzar({ angulo, color, curva, duracion });
  }

  lanzar(datos) {
    const b = { r: TAMANO_BALA, curva: 0, edad: 0, ...datos, color: datos.color % 3 };
    this.moverBala(b, this.retraso);
    this.balas.push(b);
  }

  // La posicion se calcula a partir de la edad, asi las figuras salen exactas.
  moverBala(b, dt) {
    b.edad += dt;
    b.distancia = b.duracion ? ALCANCE_VUELTA * Math.sin((Math.PI * b.edad) / b.duracion) : b.velocidad * b.edad;
    const angulo = b.angulo + b.curva * b.edad;
    b.x = Math.cos(angulo) * b.distancia;
    b.y = Math.sin(angulo) * b.distancia;
  }

  // Dispara los pasos que tocan. "retraso" compensa que un paso caiga entre dos fotogramas.
  darPasos() {
    const { pasos } = this.patron;
    const transcurrido = this.duracionPulso - this.hastaPulso;
    const pulso = this.pulso - 1; // darPulso ya ha avanzado la cuenta
    while (this.paso < pasos && transcurrido >= (this.paso * this.duracionPulso) / pasos) {
      this.retraso = transcurrido - (this.paso * this.duracionPulso) / pasos;
      if (pulso < PULSOS_ACTIVOS) this.patron.alPaso(pulso * pasos + this.paso, this);
      this.paso++;
    }
  }

  darPulso() {
    if (this.pulso === this.cambioEn) {
      this.cambiarInstrumento();
      this.cartel = 1;
      this.cambioEn = PULSOS_PATRON;
    }
    if (this.pulso === PULSOS_PATRON) {
      this.nivel++;
      this.empezarPatron();
    }
    if (this.negativo) this.sonarDubstep();
    else this.sonarCancion();
    this.paso = 0;
    this.pulso++;
    this.pulsoTotal++;
  }

  get duracionPulso() {
    const aceleracion = Math.min(1 + (this.nivel - 1) * ACELERACION, ACELERACION_MAX);
    return 30 / ((this.negativo ? BPM_NEGATIVO : BPM) * aceleracion);
  }

  sonarDubstep() {
    const golpe = this.pulso % 8;
    if (golpe === 0 || golpe === 3) sonido.bombo(1);
    if (golpe === 4) sonido.caja(1.7);
    if (golpe % 2) sonido.platillo(0.15);
    if (golpe === 0 || golpe === 4) this.latido = 1;
    if (golpe % 2 === 0) {
      const [frecuencia, vibraciones] = WOBBLE[(this.pulso / 2) % WOBBLE.length];
      sonido.wobble(frecuencia, this.duracionPulso * 2, vibraciones, 0.35);
    }
    this.puntos += PUNTOS_POR_AGUANTAR;
  }

  // Los ultimos pulsos antes del negativo: subida de tension.
  get llegaNegativo() {
    return !this.negativo && esNegativo(this.nivel + 1) && this.pulso >= PULSOS_PATRON - 8;
  }

  sonarCancion() {
    const golpe = this.pulsoTotal % 8;
    if (this.llegaNegativo) sonido.nota(220 * 2 ** ((this.pulso - PULSOS_PATRON + 8) / 4), 0.25, 'sawtooth', 0.15);
    INSTRUMENTOS.forEach(({ golpes, mandando, sonar }, i) => {
      if ((i === this.manda ? mandando : golpes)[golpe] !== 'x') return;
      sonar(i === this.manda ? 1 : VOLUMEN_FONDO);
      if (i === this.manda) this.latido = 1; // el circulo late con el instrumento que manda
    });
    if (golpe % 4 === 0) sonido.nota(BAJO[Math.floor(this.pulsoTotal / 8) % BAJO.length], 0.4, 'sawtooth', 0.1);
    if (MELODIA[golpe]) sonido.nota(MELODIA[golpe], 0.2, 'triangle', 0.04);
  }

  actualizar(dt, entrada) {
    if (entrada.toques.some((toque) => dentro(SALIR, toque))) return this.juego.ir('menu');
    const j = this.jugador;

    // Abajo, ir a la derecha de la pantalla es reducir el angulo.
    this.giro += (-entrada.lado * VELOCIDAD_GIRO - this.giro) * Math.min(1, SUAVIDAD_GIRO * dt);
    this.angulo += this.giro * dt;
    j.x = Math.cos(this.angulo) * RADIO_ORBITA;
    j.y = Math.sin(this.angulo) * RADIO_ORBITA;
    j.invulnerable = Math.max(0, j.invulnerable - dt);

    this.hastaPulso -= dt;
    if (this.hastaPulso <= 0) {
      this.darPulso();
      this.hastaPulso += this.duracionPulso;
    }
    this.cartel = Math.max(0, this.cartel - dt);
    this.destello = Math.max(0, this.destello - dt * 2);
    this.latido = Math.max(0, this.latido - dt * 4);

    if (Math.abs(this.giro) > GIRO_MINIMO_ESTELA) {
      this.estela.push({ angulo: this.angulo, edad: 0, hex: this.negativo ? '#000000' : COLORES[this.manda] });
    }
    for (const e of this.estela) e.edad += dt;
    conservar(this.estela, (e) => e.edad < DURACION_ESTELA);

    for (const b of this.balas) this.moverBala(b, dt);
    this.darPasos();
    conservar(this.balas, (b) => this.sigueViva(b));
    moverParticulas(this.particulas, dt);

    if (j.vida <= 0) {
      this.juego.ir('resultado', { modo: 'gonzalo', puntos: this.puntos, detalle: `Has llegado al nivel ${this.nivel}` });
    }
  }

  sigueViva(b) {
    if (chocan(b, this.jugador)) {
      if (!this.negativo && b.color === this.manda) {
        this.puntos += 10;
        explotar(this.particulas, b.x, b.y, COLORES[b.color], 5);
        sonido.efectos.absorber();
        return false;
      }
      if (golpear(this.jugador)) {
        explotar(this.particulas, b.x, b.y, '#ffffff', 20);
        sonido.efectos.golpe();
        return false;
      }
    }
    return b.duracion ? b.edad < b.duracion : b.distancia < ALCANCE;
  }

  pintar(ctx) {
    const hex = this.negativo ? '#000000' : COLORES[this.manda];
    ctx.fillStyle = this.negativo ? FONDO_NEGATIVO : FONDO;
    ctx.fillRect(0, 0, ANCHO, ALTO);
    // Toda la pantalla late con el instrumento que manda.
    ctx.globalAlpha = this.latido * 0.14;
    ctx.fillStyle = hex;
    ctx.fillRect(0, 0, ANCHO, ALTO);
    ctx.globalAlpha = 1;

    ctx.save();
    ctx.translate(CENTRO.x, CENTRO.y);
    ctx.rotate(VUELTA / 4 - this.angulo); // deja la bola siempre abajo
    // Justo antes de un cambio, el halo del centro avisa de tu proximo color.
    const avisar = !this.negativo && this.cambioEn - this.pulso < 4;
    const halo = this.llegaNegativo ? FONDO_NEGATIVO : COLORES[this.siguiente];
    circulo(ctx, 0, 0, 62 + this.latido * 34, avisar || this.llegaNegativo ? halo : hex, avisar || this.llegaNegativo ? 0.5 : 0.15);
    circulo(ctx, 0, 0, 42 + this.latido * 18, hex, 0.55);
    for (const e of this.estela) {
      const resto = 1 - e.edad / DURACION_ESTELA;
      circulo(ctx, Math.cos(e.angulo) * RADIO_ORBITA, Math.sin(e.angulo) * RADIO_ORBITA, 1 + TAMANO_BOLA * resto, e.hex, 0.4 * resto);
    }
    for (const b of this.balas) {
      const color = this.negativo ? '#ffffff' : COLORES[b.color];
      circulo(ctx, b.x, b.y, b.r * 1.7, color, 0.25);
      circulo(ctx, b.x, b.y, b.r, color);
    }
    pintarParticulas(ctx, this.particulas);
    this.pintarJugador(ctx, hex);
    ctx.restore();

    vidas(ctx, this.jugador);
    texto(ctx, String(this.puntos), ANCHO - 16, 26, { tamano: 24, alinear: 'right', negrita: true });
    texto(ctx, `Nivel ${this.nivel}`, ANCHO - 16, 52, { tamano: 13, alinear: 'right' });
    const nombre = this.negativo ? '¡ESQUIVA TODO!' : INSTRUMENTOS[this.manda].nombre;
    texto(ctx, nombre, ANCHO / 2, 26, { tamano: 14, hex, negrita: true });
    if (this.cartel > 0) {
      ctx.globalAlpha = this.cartel;
      texto(ctx, nombre, ANCHO / 2, 420, { tamano: 40, hex, negrita: true });
      ctx.globalAlpha = 1;
    }
    texto(ctx, '◀', 40, ALTO - 40, { tamano: 30, hex: '#55556e' });
    texto(ctx, '▶', ANCHO - 40, ALTO - 40, { tamano: 30, hex: '#55556e' });
    boton(ctx, SALIR);
    if (this.destello > 0) {
      ctx.globalAlpha = this.destello;
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, ANCHO, ALTO);
      ctx.globalAlpha = 1;
    }
  }

  pintarJugador(ctx, hex) {
    const j = this.jugador;
    const alfa = j.invulnerable > 0 && Math.floor(j.invulnerable * 12) % 2 ? 0.3 : 1;
    circulo(ctx, j.x, j.y, j.r + 7, hex, 0.3 * alfa);
    circulo(ctx, j.x, j.y, j.r + 3, hex, alfa);
    circulo(ctx, j.x, j.y, j.r, this.negativo ? '#000000' : '#ffffff', alfa);
  }
}
