// LABORATORIO DE JUANJOSE: el modo survivor con triangulos, obstaculos fijos que hacen dano de cerca,
// y un minijefe con forma de estrella cada 3 niveles.
// Todo lo que no se cambia aqui funciona igual que en survivor.
import { ANCHO, ALTO, COLORES } from '../../config.js';
import { boton, circulo, dentro, texto } from '../../nucleo/pintar.js';
import { nota } from '../../nucleo/sonido.js';
import { anguloHacia, azar, azarEntero, chocan, conservar, distancia, elegir, VUELTA } from '../../nucleo/utiles.js';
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

const NIVELES_POR_JEFE = 3;
const VIDA_JEFE = 30;
const VIDA_EXTRA_JEFE = 20; // lo que gana cada jefe respecto al anterior
const SEGUNDOS_POR_MOVIMIENTO = 5;
const SEGUNDOS_AVISO = 2;

const SALIR = { x: 12, y: ALTO - 50, ancho: 74, alto: 38, titulo: 'Menú' };

function avanzar(e, angulo, velocidad, dt) {
  e.x += Math.cos(angulo) * velocidad * dt;
  e.y += Math.sin(angulo) * velocidad * dt;
}

function dispararAbanico(e, api, cantidad, separacion, velocidad) {
  const centro = anguloHacia(e, api.jugador);
  for (let i = 0; i < cantidad; i++) {
    const angulo = centro + (i - (cantidad - 1) / 2) * separacion;
    api.dispararEnemigo({ x: e.x, y: e.y, angulo, velocidad, color: e.color });
  }
}

const dispararAnillo = (e, api, cantidad, velocidad) => dispararAbanico(e, api, cantidad, VUELTA / cantidad, velocidad);

// Los 4 movimientos del minijefe. Cada uno trae su forma de disparar.
// e.reloj: segundos que lleva con el movimiento actual. espera: segundos entre disparos.
const EMBESTIDA = { apuntar: 0.8, correr: 0.8 };
const MOVIMIENTOS = {
  // Camina hacia ti y suelta anillos de balas.
  perseguir: {
    espera: 1.6,
    mover: (e, dt, api) => avanzar(e, anguloHacia(e, api.jugador), 60, dt),
    disparar: (e, api) => dispararAnillo(e, api, 10, 100),
  },
  // Da vueltas a tu alrededor disparandote de una en una.
  orbitar: {
    espera: 0.6,
    mover(e, dt, api) {
      const j = api.jugador;
      const angulo = anguloHacia(j, e) + 0.6;
      const destino = { x: j.x + Math.cos(angulo) * 160, y: j.y + Math.sin(angulo) * 160 };
      avanzar(e, anguloHacia(e, destino), 170, dt);
    },
    disparar: (e, api) => dispararAbanico(e, api, 1, 0, 150),
  },
  // Se para temblando para avisar y embiste en linea recta.
  embestir: {
    espera: EMBESTIDA.apuntar + EMBESTIDA.correr,
    mover(e, dt, api) {
      e.apuntando = e.reloj % (EMBESTIDA.apuntar + EMBESTIDA.correr) < EMBESTIDA.apuntar;
      if (e.apuntando) e.rumbo = anguloHacia(e, api.jugador);
      else avanzar(e, e.rumbo, 330, dt);
    },
    disparar: (e, api) => dispararAnillo(e, api, 6, 110),
  },
  // Se acerca haciendo eses y dispara de tres en tres.
  zigzag: {
    espera: 1.2,
    mover(e, dt, api) {
      const angulo = anguloHacia(e, api.jugador);
      avanzar(e, angulo, 45, dt);
      avanzar(e, angulo + VUELTA / 4, Math.cos(e.reloj * 4) * 230, dt);
    },
    disparar: (e, api) => dispararAbanico(e, api, 3, 0.3, 140),
  },
};

function cambiarMovimiento(e) {
  e.movimiento = elegir(Object.keys(MOVIMIENTOS).filter((m) => m !== e.movimiento));
  e.color = (e.color + 1) % COLORES.length; // obliga a cambiar de color para absorber sus balas
  e.reloj = 0;
  e.recarga = MOVIMIENTOS[e.movimiento].espera;
  e.apuntando = false;
}

const JEFE = {
  nombre: 'Estrella',
  radio: 26,
  xp: 12,
  mover(e, dt, api) {
    // Si te alejas mucho, te alcanza: no se le puede dejar atras.
    if (distancia(e, api.jugador) > 380) {
      return avanzar(e, anguloHacia(e, api.jugador), Math.max(220, api.jugador.velocidad * 1.5), dt);
    }
    const movimiento = MOVIMIENTOS[e.movimiento];
    movimiento.mover(e, dt, api);
    e.reloj += dt;
    e.recarga -= dt;
    if (e.recarga <= 0) {
      e.recarga += movimiento.espera;
      movimiento.disparar(e, api);
    }
    if (e.reloj >= SEGUNDOS_POR_MOVIMIENTO) cambiarMovimiento(e);
  },
};
const esJefe = (e) => e.tipo === JEFE;

export default class Laboratorio extends Survivor {
  static titulo = 'JUANJOSE'; // nombre en el menu

  // opcion de prueba: { jefe: 1 } empieza con el minijefe
  constructor(juego, opciones = {}) {
    // Al perder, "otra vez" vuelve a este laboratorio y el record es aparte del de survivor.
    super({
      ir: (nombre, datos) => juego.ir(nombre, nombre === 'resultado' ? { ...datos, modo: 'juanjose' } : datos),
    }, opciones);
    // No son enemigos: van en su propia lista, asi que ni se les apunta ni se les puede destruir.
    this.triangulos = [];
    this.hastaTriangulo = ENTRE_TRIANGULOS;
    this.direccion = null; // hacia donde va el jugador
    this.jefesPendientes = opciones.jefe ? 1 : 0;
    this.jefesVistos = 0;
    this.aviso = 0; // segundos que queda en pantalla el cartel del minijefe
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

  // Survivor llama aqui cada vez que se sube de nivel.
  ofrecerMejoras() {
    super.ofrecerMejoras();
    if (this.nivel % NIVELES_POR_JEFE === 0) this.jefesPendientes++;
  }

  // De uno en uno: si aun queda un minijefe vivo, el siguiente espera.
  aparecerJefe() {
    if (!this.jefesPendientes || this.enemigos.some(esJefe)) return;
    this.jefesPendientes--;
    const vida = VIDA_JEFE + VIDA_EXTRA_JEFE * this.jefesVistos++;
    const jefe = {
      tipo: JEFE, x: this.jugador.x, y: this.jugador.y - 430, r: JEFE.radio,
      vida, vidaMax: vida, color: azarEntero(COLORES.length), edad: 0,
    };
    cambiarMovimiento(jefe);
    this.enemigos.push(jefe);
    this.aviso = SEGUNDOS_AVISO;
    nota(110, 0.8, 'sawtooth', 0.25);
  }

  aparecerEnemigos(dt) {
    super.aparecerEnemigos(dt);
    this.aviso = Math.max(0, this.aviso - dt);
    this.aparecerJefe();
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
    // Survivor dibuja redondos a todos los enemigos: le escondemos el minijefe, que se pinta con el suelo.
    const todos = this.enemigos;
    this.jefe = todos.find(esJefe);
    this.enemigos = todos.filter((e) => !esJefe(e));
    super.pintar(ctx);
    this.enemigos = todos;
    if (!this.opciones) this.pintarAvisos(ctx);
    boton(ctx, SALIR);
  }

  pintarAvisos(ctx) {
    if (this.jefe) {
      const { vida, vidaMax, color } = this.jefe;
      ctx.fillStyle = '#23233a';
      ctx.fillRect(60, 76, ANCHO - 120, 8);
      ctx.fillStyle = COLORES[color];
      ctx.fillRect(60, 76, (ANCHO - 120) * Math.max(0, vida / vidaMax), 8);
    }
    if (this.aviso > 0) texto(ctx, '¡MINIJEFE!', ANCHO / 2, 180, { tamano: 36, negrita: true });
  }

  // Los triangulos se pintan con el suelo, por debajo de todo lo demas.
  pintarSuelo(ctx) {
    super.pintarSuelo(ctx);
    ctx.save();
    ctx.translate(ANCHO / 2 - this.jugador.x, ALTO / 2 - this.jugador.y);
    for (const t of this.triangulos) this.pintarTriangulo(ctx, t);
    if (this.jefe) this.pintarJefe(ctx, this.jefe);
    ctx.restore();
  }

  pintarJefe(ctx, e) {
    const temblor = e.apuntando ? Math.sin(e.edad * 70) * 3 : 0;
    const estrella = (radio, color) => {
      ctx.fillStyle = color;
      ctx.beginPath();
      for (let i = 0; i < 10; i++) {
        const lejos = i % 2 ? radio * 0.5 : radio;
        const angulo = e.edad * 1.5 + (i / 10) * VUELTA;
        ctx.lineTo(e.x + temblor + Math.cos(angulo) * lejos, e.y + Math.sin(angulo) * lejos);
      }
      ctx.closePath();
      ctx.fill();
    };
    estrella(e.r * 1.35, COLORES[e.color]);
    estrella(e.r * 0.75, '#0b0b14');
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
