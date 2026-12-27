// LABORATORIO DE JUANJOSE: el modo survivor con triangulos, obstaculos fijos que hacen dano de cerca.
// Todo lo que no se cambia aqui funciona igual que en survivor.
import { ANCHO, ALTO } from '../../config.js';
import { boton, circulo, dentro } from '../../nucleo/pintar.js';
import { azar, chocan, conservar, distancia, VUELTA } from '../../nucleo/utiles.js';
import { Survivor } from '../survivor/modo.js';

// --- Diseno: empieza jugando con estos valores ---
const COLOR_TRIANGULO = '#ff5a36'; // distinto de los colores del juego: aqui el color no importa
const TAMANO_TRIANGULO = 18;
const ZONA_PELIGRO = 55; // a que distancia hacen dano
const TRIANGULOS_AL_EMPEZAR = 3;
const MAX_TRIANGULOS = 8;
const ENTRE_TRIANGULOS = 4; // segundos hasta que aparece otro
const SEPARACION = 150; // para que no salgan pegados
const DISTANCIA_OLVIDO = 800; // los que quedan muy lejos desaparecen

const SALIR = { x: 12, y: ALTO - 50, ancho: 74, alto: 38, titulo: 'Menú' };

export default class Laboratorio extends Survivor {
  static titulo = 'JUANJOSE'; // nombre en el menu

  constructor(juego, opciones) {
    // Al perder, "otra vez" vuelve a este laboratorio y el record es aparte del de survivor.
    super({
      ir: (nombre, datos) => juego.ir(nombre, nombre === 'resultado' ? { ...datos, modo: 'juanjose' } : datos),
    }, opciones);
    // No son enemigos: van en su propia lista, asi que ni se les apunta ni se les puede destruir.
    this.triangulos = [];
    this.hastaTriangulo = ENTRE_TRIANGULOS;
    this.direccion = null; // hacia donde va el jugador
    for (let i = 0; i < TRIANGULOS_AL_EMPEZAR; i++) {
      this.ponerTriangulo((i / TRIANGULOS_AL_EMPEZAR) * VUELTA + 0.5, 170);
    }
  }

  ponerTriangulo(angulo, lejos) {
    const x = this.jugador.x + Math.cos(angulo) * lejos;
    const y = this.jugador.y + Math.sin(angulo) * lejos;
    if (this.triangulos.some((t) => distancia(t, { x, y }) < SEPARACION)) return;
    this.triangulos.push({ x, y, r: ZONA_PELIGRO });
  }

  actualizar(dt, entrada) {
    if (entrada.toques.some((toque) => dentro(SALIR, toque))) return this.juego.ir('menu');
    const { x, y } = entrada.mover;
    this.direccion = x || y ? Math.atan2(y, x) : null;
    super.actualizar(dt, entrada);
  }

  aparecerEnemigos(dt) {
    super.aparecerEnemigos(dt);
    conservar(this.triangulos, (t) => distancia(t, this.jugador) < DISTANCIA_OLVIDO);
    this.hastaTriangulo -= dt;
    if (this.hastaTriangulo > 0) return;
    this.hastaTriangulo = ENTRE_TRIANGULOS;
    if (this.triangulos.length >= MAX_TRIANGULOS) return;
    // Fuera de la pantalla y, si el jugador se mueve, por delante de el.
    this.ponerTriangulo(this.direccion === null ? azar(0, VUELTA) : this.direccion + azar(-0.8, 0.8), 430);
  }

  resolverChoques() {
    super.resolverChoques();
    if (this.triangulos.some((t) => chocan(t, this.jugador))) this.recibirGolpe();
  }

  pintar(ctx) {
    super.pintar(ctx);
    boton(ctx, SALIR);
  }

  // Los triangulos se pintan con el suelo, por debajo de todo lo demas.
  pintarSuelo(ctx) {
    super.pintarSuelo(ctx);
    ctx.save();
    ctx.translate(ANCHO / 2 - this.jugador.x, ALTO / 2 - this.jugador.y);
    for (const t of this.triangulos) this.pintarTriangulo(ctx, t);
    ctx.restore();
  }

  pintarTriangulo(ctx, { x, y, r }) {
    circulo(ctx, x, y, r, COLOR_TRIANGULO, 0.15); // la zona de peligro
    const t = TAMANO_TRIANGULO;
    ctx.fillStyle = COLOR_TRIANGULO;
    ctx.beginPath();
    ctx.moveTo(x, y - t);
    ctx.lineTo(x + t * 0.87, y + t / 2);
    ctx.lineTo(x - t * 0.87, y + t / 2);
    ctx.closePath();
    ctx.fill();
  }
}
