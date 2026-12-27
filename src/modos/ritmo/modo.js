// MODO RITMO: esquiva balas que salen al compas. Las de tu color se absorben.
// Un "pulso" es media negra. En cada pulso suena la cancion y dispara el patron,
// por eso musica y balas van siempre sincronizadas.
import { ANCHO, ALTO, COLORES } from '../../config.js';
import { crearBala, moverBalas } from '../../nucleo/balas.js';
import { cambiarColor, crearJugador, golpear } from '../../nucleo/jugador.js';
import * as pintar from '../../nucleo/pintar.js';
import { explotar, moverParticulas, pintarParticulas } from '../../nucleo/particulas.js';
import * as sonido from '../../nucleo/sonido.js';
import { chocan, conservar, elegir, limitar, VUELTA } from '../../nucleo/utiles.js';
import * as patrones from './patrones/index.js';
import * as canciones from './canciones/index.js';

const VELOCIDAD_TECLADO = 260;
const SUBIDA_POR_PATRON = 0.03; // cada patron superado acelera la musica un 3 %
const ACELERACION_MAX = 1.6;
const MAX_BALAS = 400;
const MARGEN = 40; // cuanto puede salirse una bala antes de borrarse

export class Ritmo {
  // opciones de prueba: { patron: 'espiral', cancion: 'base', invencible: 1 }
  constructor(juego, { patron, cancion, invencible } = {}) {
    this.juego = juego;
    this.jugador = crearJugador({ x: ANCHO / 2, y: ALTO * 0.75, vida: 3 });
    this.jugador.invencible = Boolean(invencible);
    this.balas = [];
    this.particulas = [];
    this.puntos = 0;
    this.combo = 0;
    this.superados = 0;
    this.patronFijo = patrones[patron];
    this.cancion = canciones[cancion] || elegir(Object.values(canciones));
    this.pulsoTotal = 0;
    this.hastaPulso = 1; // un segundo de respiro al empezar
    this.destello = 0;

    // Lo que los patrones pueden usar (el parametro "api").
    this.api = {
      ancho: ANCHO,
      alto: ALTO,
      jugador: this.jugador,
      disparar: (datos) => {
        if (this.balas.length < MAX_BALAS) this.balas.push(crearBala(datos));
      },
      anillo: ({ cantidad = 12, giro = 0, ...datos }) => {
        for (let i = 0; i < cantidad; i++) this.api.disparar({ ...datos, angulo: giro + (i * VUELTA) / cantidad });
      },
    };
    this.siguientePatron();
  }

  siguientePatron() {
    const otros = Object.values(patrones).filter((p) => p !== this.patron);
    this.patron = this.patronFijo || elegir(otros.length ? otros : Object.values(patrones));
    this.pulso = 0;
  }

  get aceleracion() {
    return Math.min(1 + this.superados * SUBIDA_POR_PATRON, ACELERACION_MAX);
  }

  darPulso() {
    this.cancion.alPulso(this.pulsoTotal, sonido);
    this.patron.alPulso(this.pulso, this.api);
    this.destello = 1;
    this.pulsoTotal++;
    this.pulso++;
    if (this.pulso >= this.patron.pulsos) {
      this.superados++;
      this.siguientePatron();
    }
  }

  actualizar(dt, entrada) {
    const j = this.jugador;
    if (entrada.cambiarColor) cambiarColor(j);
    // Con el dedo la bola copia el arrastre; con teclado se mueve a velocidad fija.
    const conDedo = entrada.arrastre.x || entrada.arrastre.y;
    const paso = VELOCIDAD_TECLADO * dt;
    const teclado = this.usaDedo ? { x: 0, y: 0 } : entrada.mover;
    if (conDedo) this.usaDedo = true;
    else if (!entrada.mover.x && !entrada.mover.y) this.usaDedo = false;
    j.x = limitar(j.x + (conDedo ? entrada.arrastre.x : teclado.x * paso), j.r, ANCHO - j.r);
    j.y = limitar(j.y + (conDedo ? entrada.arrastre.y : teclado.y * paso), j.r, ALTO - j.r);
    j.invulnerable = Math.max(0, j.invulnerable - dt);

    this.hastaPulso -= dt;
    if (this.hastaPulso <= 0) {
      this.hastaPulso += 30 / (this.cancion.bpm * this.aceleracion);
      this.darPulso();
    }

    moverBalas(this.balas, dt);
    conservar(this.balas, (b) => this.sigueViva(b));
    moverParticulas(this.particulas, dt);
    this.destello = Math.max(0, this.destello - dt * 5);

    if (j.vida <= 0) {
      this.juego.ir('resultado', { modo: 'ritmo', puntos: this.puntos, detalle: `${this.superados} patrones superados` });
    }
  }

  sigueViva(b) {
    if (chocan(b, this.jugador)) {
      if (b.color === this.jugador.color) {
        this.combo++;
        this.puntos += 10 + Math.min(this.combo, 40);
        explotar(this.particulas, b.x, b.y, COLORES[b.color], 4);
        sonido.efectos.absorber();
        return false;
      }
      if (golpear(this.jugador)) {
        this.combo = 0;
        explotar(this.particulas, this.jugador.x, this.jugador.y, '#ffffff', 20);
        sonido.efectos.golpe();
        return false;
      }
    }
    return b.vida > 0 && b.x > -MARGEN && b.x < ANCHO + MARGEN && b.y > -MARGEN && b.y < ALTO + MARGEN;
  }

  pintar(ctx) {
    pintar.circulo(ctx, ANCHO / 2, ALTO * 0.3, 90 + this.destello * 20, COLORES[this.jugador.color], 0.05 + this.destello * 0.06);
    this.balas.forEach((b) => pintar.bala(ctx, b));
    pintarParticulas(ctx, this.particulas);
    pintar.jugador(ctx, this.jugador);
    pintar.vidas(ctx, this.jugador);
    pintar.texto(ctx, String(this.puntos), ANCHO - 16, 26, { tamano: 24, alinear: 'right', negrita: true });
    if (this.combo > 1) pintar.texto(ctx, `x${this.combo}`, ANCHO - 16, 50, { alinear: 'right', hex: COLORES[2] });
    pintar.texto(ctx, this.patron.nombre, ANCHO / 2, ALTO - 20, { tamano: 12, hex: '#8a8aa3' });
  }
}
