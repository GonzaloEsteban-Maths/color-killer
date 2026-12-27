// LABORATORIO DE JUANJOSE: aqui se puede cambiar TODO sin romper nada a los demas.
import { ANCHO, ALTO } from '../../config.js';
import { boton, circulo, dentro, texto } from '../../nucleo/pintar.js';
import { nota } from '../../nucleo/sonido.js';
import { azar, chocan, elegir, limitar, VUELTA } from '../../nucleo/utiles.js';

// --- Diseno: empieza jugando con estos valores ---
const FONDO = '#0b0b14';
const COLORES = ['#22d3ee', '#f43f9e', '#facc15'];
const VELOCIDAD_JUGADOR = 220;
const TAMANO_JUGADOR = 10;
const CUANTAS_BALAS = 12;
const VELOCIDAD_BALAS = 110;

const SALIR = { x: 12, y: 12, ancho: 74, alto: 38, titulo: 'Menú' };

export default class Laboratorio {
  static titulo = 'JUANJOSE'; // nombre en el menu

  constructor(juego) {
    this.juego = juego;
    this.puntos = 0;
    this.jugador = { x: ANCHO / 2, y: ALTO * 0.75, r: TAMANO_JUGADOR, color: 0 };
    this.balas = Array.from({ length: CUANTAS_BALAS }, () => this.nuevaBala());
  }

  nuevaBala() {
    const angulo = azar(0.4, VUELTA / 2 - 0.4); // siempre hacia abajo
    return {
      x: azar(20, ANCHO - 20), y: azar(-300, -10), r: 7, color: elegir([0, 1, 2]),
      vx: Math.cos(angulo) * VELOCIDAD_BALAS, vy: Math.sin(angulo) * VELOCIDAD_BALAS,
    };
  }

  // Se ejecuta 60 veces por segundo: mover cosas y comprobar choques.
  actualizar(dt, entrada) {
    if (entrada.toques.some((toque) => dentro(SALIR, toque))) return this.juego.ir('menu');
    const j = this.jugador;
    if (entrada.cambiarColor) j.color = (j.color + 1) % COLORES.length;
    j.x = limitar(j.x + entrada.mover.x * VELOCIDAD_JUGADOR * dt, j.r, ANCHO - j.r);
    j.y = limitar(j.y + entrada.mover.y * VELOCIDAD_JUGADOR * dt, j.r, ALTO - j.r);

    this.balas = this.balas.map((b) => {
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      if (b.x < b.r || b.x > ANCHO - b.r) b.vx = Math.abs(b.vx) * (b.x < b.r ? 1 : -1);
      if (chocan(b, j)) {
        const mismoColor = b.color === j.color;
        this.puntos = mismoColor ? this.puntos + 1 : 0;
        nota(mismoColor ? 880 : 110, 0.15, 'triangle', 0.2);
        return this.nuevaBala();
      }
      return b.y > ALTO + 20 ? this.nuevaBala() : b;
    });
  }

  // Dibujar: lo ultimo que se pinta queda encima.
  pintar(ctx) {
    ctx.fillStyle = FONDO;
    ctx.fillRect(0, 0, ANCHO, ALTO);
    for (const b of this.balas) circulo(ctx, b.x, b.y, b.r, COLORES[b.color]);
    this.pintarJugador(ctx);
    texto(ctx, String(this.puntos), ANCHO - 20, 32, { tamano: 28, alinear: 'right', negrita: true });
    boton(ctx, SALIR);
  }

  pintarJugador(ctx) {
    const j = this.jugador;
    circulo(ctx, j.x, j.y, j.r + 5, COLORES[j.color]);
    circulo(ctx, j.x, j.y, j.r, '#ffffff');
  }
}
