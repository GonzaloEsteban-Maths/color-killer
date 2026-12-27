// LABORATORIO DE JUANJOSE: el modo survivor con triangulos, obstaculos fijos que hacen dano de cerca,
// un minijefe con forma de estrella cada 3 niveles y tarjetas de poder repartidas por el mapa.
// Todo lo que no se cambia aqui funciona igual que en survivor.
import { ANCHO, ALTO, COLORES } from '../../config.js';
import { boton, circulo, dentro, texto } from '../../nucleo/pintar.js';
import { nota } from '../../nucleo/sonido.js';
import { anguloHacia, azar, azarEntero, chocan, conservar, distancia, elegir, VUELTA } from '../../nucleo/utiles.js';
import { Survivor } from '../survivor/modo.js';
import * as musica from './juanjose/musica.js';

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

// Tarjetas: se recogen del suelo y dan un poder durante un rato.
// No son las mejoras de subir de nivel: esas son las de survivor y duran toda la partida.
const SEGUNDOS_PODER = 10; // repetir una tarjeta vuelve a poner el tiempo al maximo
const TARJETAS_AL_EMPEZAR = 3;
const MAX_TARJETAS = 6;
const ENTRE_TARJETAS = 5; // segundos hasta que aparece otra
const TURBO = 1.5; // velocidad
const FURIA = { dano: 1.25, cadencia: 1.15 };
const ONDA = { espera: 1, alcance: 170, velocidad: 240, dano: 2 };
const BALAS_GRANDES = { tamano: 1.6, dano: 1.3 };
const ATRAVIESAN = 2; // enemigos de mas que atraviesa una bala perforante

// Aura de energia mientras hay algun poder activo.
const AURA = { dorado: '#ffc928', centro: '#fff6c2', llamas: 11, chispas: 7 };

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
      return avanzar(e, anguloHacia(e, api.jugador), Math.max(220, api.jugador.velocidad * TURBO * 1.2), dt);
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

// --- Tarjetas ---
const PODERES = {
  turbo: { titulo: 'Turbo', detalle: 'Te mueves más rápido', hex: '#38bdf8' },
  furia: { titulo: 'Furia', detalle: 'Disparas más fuerte y más rápido', hex: '#f87171' },
  ondas: { titulo: 'Ondas', detalle: 'Dañas a todo lo que tengas cerca', hex: '#c084fc' },
  grandes: { titulo: 'Balas grandes', detalle: 'Más gordas y con más daño', hex: '#fb923c' },
  perforantes: { titulo: 'Balas perforantes', detalle: 'Atraviesan a los enemigos', hex: '#a3e635' },
};

function trazo(ctx, puntos) {
  ctx.beginPath();
  for (const [x, y] of puntos) ctx.lineTo(x, y);
  ctx.stroke();
}

// Dibujos de las tarjetas, centrados en (0, 0) y de unos 30 de lado.
const ICONOS = {
  turbo(ctx) {
    for (const x of [-11, -1, 9]) trazo(ctx, [[x - 4, -10], [x + 5, 0], [x - 4, 10]]);
  },
  furia(ctx) {
    trazo(ctx, [[5, -15], [-7, 2], [6, -1], [-5, 15]]);
  },
  ondas(ctx) {
    for (const r of [3, 9, 15]) {
      ctx.beginPath();
      ctx.arc(0, 0, r, 0, VUELTA);
      ctx.stroke();
    }
  },
  grandes(ctx, hex) {
    circulo(ctx, 4, 0, 11, hex);
    circulo(ctx, -13, 0, 4, hex);
  },
  perforantes(ctx) {
    trazo(ctx, [[-16, 0], [15, 0]]);
    trazo(ctx, [[8, -7], [15, 0], [8, 7]]);
    trazo(ctx, [[-3, -13], [-3, 13]]);
  },
};

function pintarIcono(ctx, nombre, x, y, escala, hex) {
  ctx.save();
  ctx.translate(x, y);
  ctx.scale(escala, escala);
  ctx.strokeStyle = hex;
  ctx.lineWidth = 3.5;
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ICONOS[nombre](ctx, hex);
  ctx.restore();
}

const limitarNivel = (n) => Math.max(1, Math.min(99, Math.floor(Number(n)) || 1));

export default class Laboratorio extends Survivor {
  static titulo = 'JUANJOSE'; // nombre en el menu

  // opciones de prueba: { jefe: 1 } empieza con el minijefe, { poder: 'ondas' } con ese poder puesto
  // y { nivel: 5 } en ese nivel, para oir su musica.
  constructor(juego, opciones = {}) {
    // Al perder, "otra vez" vuelve a este laboratorio y el record es aparte del de survivor.
    super({
      ir: (nombre, datos) => juego.ir(nombre, nombre === 'resultado' ? { ...datos, modo: 'juanjose' } : datos),
    }, opciones);
    if (opciones.nivel) this.nivel = limitarNivel(opciones.nivel);
    // No son enemigos: van en su propia lista, asi que ni se les apunta ni se les puede destruir.
    this.triangulos = [];
    this.hastaTriangulo = ENTRE_TRIANGULOS;
    this.direccion = null; // hacia donde va el jugador
    this.jefesPendientes = opciones.jefe ? 1 : 0;
    this.jefesVistos = 0;
    this.aviso = 0; // segundos que queda en pantalla el cartel del minijefe
    this.poderes = {}; // segundos que le quedan a cada poder activo
    this.ondas = [];
    this.hastaOnda = 0;
    this.tarjetas = []; // las que hay en el suelo
    this.hastaTarjeta = ENTRE_TARJETAS;
    this.cartel = null; // nombre del poder recien cogido
    this.prepararDisparo();
    if (Object.hasOwn(PODERES, opciones.poder ?? '')) this.activarPoder(opciones.poder);
    for (let i = 0; i < TRIANGULOS_AL_EMPEZAR; i++) {
      this.ponerTriangulo((i / TRIANGULOS_AL_EMPEZAR) * VUELTA + 0.5, 170);
    }
    for (let i = 0; i < TARJETAS_AL_EMPEZAR; i++) {
      this.ponerTarjeta((i / TARJETAS_AL_EMPEZAR) * VUELTA + 1.55, 150);
    }
  }

  // Todas las armas disparan por aqui, asi que los poderes sirven para cualquiera.
  prepararDisparo() {
    const disparar = this.api.disparar;
    this.api.disparar = (datos) => {
      const antes = this.balas.length;
      const { grandes, perforantes } = this.poderes;
      disparar({
        ...datos,
        r: (datos.r ?? 4) * (grandes ? BALAS_GRANDES.tamano : 1),
        dano: (datos.dano ?? 1) * (grandes ? BALAS_GRANDES.dano : 1) * this.danoDeFuria,
      });
      if (perforantes && this.balas.length > antes) {
        Object.assign(this.balas.at(-1), { golpesRestantes: ATRAVIESAN + 1, tocados: new Set() });
      }
    };
  }

  get danoDeFuria() {
    return this.poderes.furia ? FURIA.dano : 1;
  }

  activarPoder(id) {
    this.poderes[id] = SEGUNDOS_PODER;
    this.cartel = { id, quedan: 1.8 };
  }

  ponerTarjeta(angulo, lejos) {
    const x = this.jugador.x + Math.cos(angulo) * lejos;
    const y = this.jugador.y + Math.sin(angulo) * lejos;
    // Nunca dentro de la zona de un triangulo ni pegada a otra tarjeta.
    if (this.triangulos.some((t) => distancia(t, { x, y }) < ZONA_PELIGRO + 35)) return;
    if (this.tarjetas.some((t) => distancia(t, { x, y }) < 90)) return;
    this.tarjetas.push({ x, y, r: 20, id: elegir(Object.keys(PODERES)), edad: 0 });
  }

  moverTarjetas(dt) {
    for (const t of this.tarjetas) t.edad += dt;
    conservar(this.tarjetas, (t) => {
      if (!chocan(t, this.jugador)) return distancia(t, this.jugador) < DISTANCIA_OLVIDO;
      this.activarPoder(t.id);
      nota(660, 0.25, 'triangle', 0.2);
      return false;
    });
    this.hastaTarjeta -= dt;
    if (this.hastaTarjeta > 0) return;
    this.hastaTarjeta = ENTRE_TARJETAS;
    if (this.tarjetas.length < MAX_TARJETAS) this.ponerTarjeta(azar(0, VUELTA), azar(180, 430));
  }

  ponerTriangulo(angulo, lejos) {
    const x = this.jugador.x + Math.cos(angulo) * lejos;
    const y = this.jugador.y + Math.sin(angulo) * lejos;
    if (this.triangulos.some((t) => distancia(t, { x, y }) < SEPARACION)) return;
    if (this.tarjetas.some((t) => distancia(t, { x, y }) < ZONA_PELIGRO + 35)) return;
    this.triangulos.push({ x, y, r: ZONA_PELIGRO });
  }

  actualizar(dt, entrada) {
    if (entrada.toques.some((toque) => dentro(SALIR, toque))) {
      musica.parar();
      return this.juego.ir('menu');
    }
    const { x, y } = entrada.mover;
    this.direccion = x || y ? Math.atan2(y, x) : null;
    const rapidez = this.poderes.turbo ? TURBO : 1;
    super.actualizar(dt, { ...entrada, mover: { x: x * rapidez, y: y * rapidez } });
    if (this.jugador.vida > 0) musica.sonar(this.nivel, this.enemigos.some(esJefe));
    else musica.parar();
  }

  // Survivor llama aqui cada vez que se sube de nivel.
  ofrecerMejoras() {
    super.ofrecerMejoras();
    if (this.nivel % NIVELES_POR_JEFE === 0) this.jefesPendientes++;
  }

  // Survivor llama aqui en cada paso mientras se juega (no al elegir mejora).
  dispararArmas(dt) {
    super.dispararArmas(dt * (this.poderes.furia ? FURIA.cadencia : 1));
    this.moverOndas(dt);
    for (const id of Object.keys(this.poderes)) {
      this.poderes[id] -= dt;
      if (this.poderes[id] <= 0) delete this.poderes[id];
    }
    if (this.cartel && (this.cartel.quedan -= dt) <= 0) this.cartel = null;
    this.moverTarjetas(dt);
  }

  moverOndas(dt) {
    this.hastaOnda = Math.max(0, this.hastaOnda - dt);
    if (this.poderes.ondas && this.hastaOnda === 0) {
      this.hastaOnda = ONDA.espera;
      const { x, y, color } = this.jugador;
      this.ondas.push({ x, y, color, r: 10, tocados: new Set() });
      nota(220, 0.25, 'sine', 0.15);
    }
    for (const o of this.ondas) o.r += ONDA.velocidad * dt;
    conservar(this.ondas, (o) => o.r < ONDA.alcance);
  }

  // Misma regla que en survivor: con el color del enemigo, el doble de dano.
  herir(e, dano, color) {
    e.vida -= dano * this.jugador.dano * (color === e.color ? 2 : 1);
    if (e.vida <= 0) this.matar(e);
  }

  golpearConOndas() {
    for (const o of this.ondas) {
      for (const e of this.enemigos) {
        if (e.vida <= 0 || o.tocados.has(e) || !chocan(o, e)) continue;
        o.tocados.add(e);
        this.herir(e, ONDA.dano * this.danoDeFuria, o.color);
      }
    }
  }

  // Cada bala perforante golpea una sola vez a cada enemigo que atraviesa.
  golpearConPerforantes(balas) {
    conservar(balas, (b) => {
      for (const e of this.enemigos) {
        if (e.vida <= 0 || b.tocados.has(e) || !chocan(b, e)) continue;
        b.tocados.add(e);
        this.herir(e, b.dano, b.color);
        if (--b.golpesRestantes <= 0) return false;
      }
      return b.vida > 0;
    });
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
    this.golpearConOndas();
    // Survivor borra las balas al primer golpe: las perforantes se resuelven aparte.
    const perforantes = this.balas.filter((b) => b.tocados);
    this.golpearConPerforantes(perforantes);
    this.balas = this.balas.filter((b) => !b.tocados);
    super.resolverChoques();
    this.balas.push(...perforantes);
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
    const { nombre } = this.jefe ? musica.estiloDeJefe(this.nivel) : musica.estiloDeNivel(this.nivel);
    texto(ctx, `♪ ${nombre}`, ANCHO - 16, 67, { tamano: 12, alinear: 'right', hex: '#8a8aa3' });
    if (this.jefe) {
      const { vida, vidaMax, color } = this.jefe;
      ctx.fillStyle = '#23233a';
      ctx.fillRect(60, 76, ANCHO - 120, 8);
      ctx.fillStyle = COLORES[color];
      ctx.fillRect(60, 76, (ANCHO - 120) * Math.max(0, vida / vidaMax), 8);
    }
    Object.entries(this.poderes).forEach(([id, quedan], i) => {
      const { hex } = PODERES[id];
      const y = 108 + i * 28;
      ctx.fillStyle = '#1b1b2e';
      ctx.fillRect(12, y - 12, 82, 24);
      pintarIcono(ctx, id, 26, y, 0.5, hex);
      ctx.fillStyle = hex;
      ctx.fillRect(42, y - 2, 46 * (quedan / SEGUNDOS_PODER), 4);
    });
    if (this.cartel) {
      const { titulo, detalle, hex } = PODERES[this.cartel.id];
      texto(ctx, `¡${titulo}!`, ANCHO / 2, 560, { tamano: 26, hex, negrita: true });
      texto(ctx, detalle, ANCHO / 2, 588, { tamano: 14 });
      texto(ctx, `Durante ${SEGUNDOS_PODER} segundos`, ANCHO / 2, 610, { tamano: 13, hex });
    }
    if (this.aviso > 0) texto(ctx, '¡MINIJEFE!', ANCHO / 2, 180, { tamano: 36, negrita: true });
  }

  pintarOpciones(ctx) {
    super.pintarOpciones(ctx);
    texto(ctx, 'Elige una mejora para toda la partida', ANCHO / 2, 229, { tamano: 14, hex: '#a3e635' });
  }

  pintarTarjeta(ctx, { x, y, id, edad }) {
    const { hex } = PODERES[id];
    const escala = Math.min(1, edad / 0.25); // aparece creciendo
    ctx.save();
    ctx.translate(x, y + Math.sin(edad * 3) * 4); // flota arriba y abajo
    ctx.scale(escala, escala);
    ctx.globalAlpha = 0.2;
    ctx.fillStyle = hex;
    ctx.fillRect(-21, -27, 42, 54);
    ctx.globalAlpha = 1;
    ctx.fillRect(-16, -22, 32, 44);
    ctx.fillStyle = '#14142a';
    ctx.fillRect(-13, -19, 26, 38);
    pintarIcono(ctx, id, 0, 0, 0.65, hex);
    ctx.restore();
  }

  // Los triangulos se pintan con el suelo, por debajo de todo lo demas.
  pintarSuelo(ctx) {
    super.pintarSuelo(ctx);
    ctx.save();
    ctx.translate(ANCHO / 2 - this.jugador.x, ALTO / 2 - this.jugador.y);
    for (const t of this.triangulos) this.pintarTriangulo(ctx, t);
    for (const t of this.tarjetas) this.pintarTarjeta(ctx, t);
    if (this.jefe) this.pintarJefe(ctx, this.jefe);
    ctx.lineWidth = 4;
    for (const o of this.ondas) this.pintarAro(ctx, o, o.r, COLORES[o.color], 1 - o.r / ONDA.alcance);
    this.pintarAura(ctx);
    ctx.restore();
  }

  // Llamas doradas que suben, con una capa exterior del color de cada poder.
  pintarAura(ctx) {
    const activos = Object.keys(this.poderes);
    if (!activos.length) return;
    const quedan = Math.max(...Object.values(this.poderes));
    // En los dos ultimos segundos parpadea para avisar de que se acaba.
    const fuerza = quedan < 2 && Math.floor(quedan * 8) % 2 ? 0.35 : 1;
    // Al coger una tarjeta da un estallido y luego se queda en su tamano.
    const estallido = this.cartel ? Math.max(0, this.cartel.quedan - 1.4) * 1.5 : 0;
    ctx.save();
    ctx.translate(this.jugador.x, this.jugador.y + 4);
    ctx.scale(1 + estallido, 1 + estallido);
    activos.forEach((id, i) => this.pintarLlamas(ctx, 25 + (activos.length - i) * 5, PODERES[id].hex, 0.45 * fuerza, i));
    this.pintarLlamas(ctx, 25, AURA.dorado, 0.8 * fuerza, 7);
    this.pintarLlamas(ctx, 17, AURA.centro, 0.75 * fuerza, 9);
    for (let i = 0; i < AURA.chispas; i++) {
      const vida = (this.tiempo * 1.3 + i / AURA.chispas) % 1; // de 0 (nace abajo) a 1 (se apaga arriba)
      const x = Math.sin(i * 2.4) * 27 * (1 - vida * 0.4);
      ctx.globalAlpha = (1 - vida) * fuerza;
      ctx.fillStyle = i % 2 ? AURA.dorado : AURA.centro;
      ctx.fillRect(x - 1.5, 18 - vida * 85, 3, 7);
    }
    ctx.restore();
  }

  /** Contorno de puntas que tiemblan; las de arriba son mucho mas largas. */
  pintarLlamas(ctx, radio, hex, alfa, desfase) {
    const puntos = AURA.llamas * 2;
    ctx.globalAlpha = alfa;
    ctx.fillStyle = hex;
    ctx.beginPath();
    for (let i = 0; i < puntos; i++) {
      const angulo = (i / puntos) * VUELTA - VUELTA / 4; // el primero apunta hacia arriba
      const arriba = Math.max(0, -Math.sin(angulo));
      const temblor = Math.sin(this.tiempo * 17 + i * 2.7 + desfase) * 0.5 + 0.5;
      const punta = i % 2 ? 0 : 0.15 + temblor * 0.2 + arriba ** 2 * (0.6 + temblor * 0.5);
      const largo = radio * (0.9 + punta);
      ctx.lineTo(Math.cos(angulo) * largo, Math.sin(angulo) * largo);
    }
    ctx.closePath();
    ctx.fill();
  }

  pintarAro(ctx, { x, y }, r, hex, alfa) {
    ctx.globalAlpha = alfa;
    ctx.strokeStyle = hex;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, VUELTA);
    ctx.stroke();
    ctx.globalAlpha = 1;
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
