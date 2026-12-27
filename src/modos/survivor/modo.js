// MODO SURVIVOR: te mueves, disparas solo y sobrevives a las oleadas.
// Con el color del enemigo haces el doble de dano; las balas de tu color se absorben.
import { ANCHO, ALTO, COLORES, GRIS } from '../../config.js';
import { crearBala, moverBalas } from '../../nucleo/balas.js';
import { cambiarColor, crearJugador, golpear } from '../../nucleo/jugador.js';
import * as pintar from '../../nucleo/pintar.js';
import { explotar, moverParticulas, pintarParticulas } from '../../nucleo/particulas.js';
import { efectos } from '../../nucleo/sonido.js';
import { anguloHacia, azar, azarEntero, barajar, chocan, conservar, distancia, VUELTA } from '../../nucleo/utiles.js';
import * as enemigos from './enemigos/index.js';
import * as armas from './armas/index.js';
import * as mejoras from './mejoras/index.js';

const MAX_ENEMIGOS = 120;
const MAX_BALAS = 300;
const DISTANCIA_APARICION = 430; // fuera de la pantalla
const DISTANCIA_OLVIDO = 800;
const CUADRICULA = 60;

export class Survivor {
  // opciones de prueba: { enemigo: 'tanque', arma: 'abanico', invencible: 1 }
  constructor(juego, { enemigo, arma, invencible } = {}) {
    this.juego = juego;
    this.jugador = { ...crearJugador({ x: 0, y: 0, vida: 5 }), velocidad: 130, cadencia: 1, dano: 1, iman: 60 };
    this.jugador.invencible = Boolean(invencible);
    this.enemigos = [];
    this.balas = []; // del jugador
    this.balasEnemigas = [];
    this.gemas = [];
    this.particulas = [];
    this.armas = [{ tipo: armas[arma] || armas.pistola, nivel: 1, espera: 0 }];
    this.enemigoFijo = enemigos[enemigo];
    this.tiempo = 0;
    this.hastaEnemigo = 0;
    this.muertes = 0;
    this.nivel = 1;
    this.xp = 0;
    this.opciones = null; // cartas de mejora visibles, o null si se esta jugando

    // Lo que enemigos y armas pueden usar (el parametro "api").
    this.api = {
      jugador: this.jugador,
      disparar: (datos) => {
        if (this.balas.length >= MAX_BALAS) return;
        const { x, y, color } = this.jugador;
        this.balas.push(crearBala({ x, y, color, velocidad: 320, r: 4, vida: 1.5, ...datos }));
      },
      dispararEnemigo: (datos) => {
        if (this.balasEnemigas.length < MAX_BALAS) this.balasEnemigas.push(crearBala({ vida: 6, ...datos }));
      },
      /** Enemigo mas cercano al jugador, o null si no hay ninguno a la vista. */
      objetivo: () => {
        let mejor = null;
        let menor = 380;
        for (const e of this.enemigos) {
          const d = distancia(e, this.jugador);
          if (d < menor) [mejor, menor] = [e, d];
        }
        return mejor;
      },
    };
  }

  get xpNecesaria() {
    return 4 + this.nivel * 3;
  }

  actualizar(dt, entrada) {
    if (this.opciones) return this.elegirMejora(entrada);
    const j = this.jugador;
    this.tiempo += dt;
    if (entrada.cambiarColor) cambiarColor(j);
    j.x += entrada.mover.x * j.velocidad * dt;
    j.y += entrada.mover.y * j.velocidad * dt;
    j.invulnerable = Math.max(0, j.invulnerable - dt);

    this.aparecerEnemigos(dt);
    this.dispararArmas(dt);
    this.moverEnemigos(dt);
    moverBalas(this.balas, dt);
    moverBalas(this.balasEnemigas, dt);
    this.resolverChoques();
    this.recogerGemas(dt);
    moverParticulas(this.particulas, dt);

    if (j.vida <= 0) {
      this.juego.ir('resultado', {
        modo: 'survivor',
        puntos: Math.floor(this.tiempo) + this.muertes * 5,
        detalle: `${Math.floor(this.tiempo)} s · ${this.muertes} enemigos · nivel ${this.nivel}`,
      });
    }
  }

  aparecerEnemigos(dt) {
    this.hastaEnemigo -= dt;
    if (this.hastaEnemigo > 0 || this.enemigos.length >= MAX_ENEMIGOS) return;
    this.hastaEnemigo = Math.max(0.15, 1.1 - this.tiempo / 120);
    const disponibles = Object.values(enemigos).filter((t) => this.tiempo >= t.desdeSegundo);
    const tipo = this.enemigoFijo || this.sortearPorPeso(disponibles);
    if (!tipo) return;
    const angulo = azar(0, VUELTA);
    const vida = tipo.vida * (1 + this.tiempo / 90);
    this.enemigos.push({
      tipo, vida,
      x: this.jugador.x + Math.cos(angulo) * DISTANCIA_APARICION,
      y: this.jugador.y + Math.sin(angulo) * DISTANCIA_APARICION,
      r: tipo.radio,
      color: azarEntero(COLORES.length),
      edad: 0,
    });
  }

  sortearPorPeso(tipos) {
    let tirada = azar(0, tipos.reduce((suma, t) => suma + t.peso, 0));
    return tipos.find((t) => (tirada -= t.peso) <= 0);
  }

  dispararArmas(dt) {
    for (const arma of this.armas) {
      arma.espera -= dt * this.jugador.cadencia;
      if (arma.espera > 0) continue;
      arma.espera = arma.tipo.espera;
      arma.tipo.disparar(this.api, arma.nivel);
    }
  }

  moverEnemigos(dt) {
    for (const e of this.enemigos) {
      e.edad += dt;
      if (e.tipo.mover) {
        e.tipo.mover(e, dt, this.api);
      } else {
        const angulo = anguloHacia(e, this.jugador);
        e.x += Math.cos(angulo) * e.tipo.velocidad * dt;
        e.y += Math.sin(angulo) * e.tipo.velocidad * dt;
      }
    }
  }

  resolverChoques() {
    const j = this.jugador;
    conservar(this.balas, (b) => {
      const e = this.enemigos.find((enemigo) => enemigo.vida > 0 && chocan(b, enemigo));
      if (e) {
        e.vida -= b.dano * j.dano * (b.color === e.color ? 2 : 1);
        if (e.vida <= 0) this.matar(e);
        return false;
      }
      return b.vida > 0;
    });
    for (const e of this.enemigos) if (e.vida > 0 && chocan(e, j)) this.recibirGolpe();
    conservar(this.enemigos, (e) => e.vida > 0 && distancia(e, j) < DISTANCIA_OLVIDO);
    conservar(this.balasEnemigas, (b) => {
      if (!chocan(b, j)) return b.vida > 0;
      if (b.color === j.color) efectos.absorber();
      else this.recibirGolpe();
      return false;
    });
  }

  recibirGolpe() {
    if (!golpear(this.jugador)) return;
    explotar(this.particulas, this.jugador.x, this.jugador.y, '#ffffff', 20);
    efectos.golpe();
  }

  matar(e) {
    this.muertes++;
    this.gemas.push({ x: e.x, y: e.y, r: 4, xp: e.tipo.xp });
    explotar(this.particulas, e.x, e.y, COLORES[e.color]);
    efectos.muerte();
  }

  recogerGemas(dt) {
    const j = this.jugador;
    conservar(this.gemas, (g) => {
      const d = distancia(g, j);
      if (d < j.r + g.r) {
        this.xp += g.xp;
        return false;
      }
      if (d < j.iman) {
        const angulo = anguloHacia(g, j);
        g.x += Math.cos(angulo) * 260 * dt;
        g.y += Math.sin(angulo) * 260 * dt;
      }
      return d < DISTANCIA_OLVIDO;
    });
    if (this.xp >= this.xpNecesaria) {
      this.xp -= this.xpNecesaria;
      this.nivel++;
      this.ofrecerMejoras();
    }
  }

  ofrecerMejoras() {
    const cartas = [
      ...Object.values(mejoras).map((m) => ({
        titulo: m.nombre, detalle: m.descripcion, aplicar: () => m.aplicar(this.jugador),
      })),
      ...Object.values(armas).map((tipo) => {
        const mia = this.armas.find((a) => a.tipo === tipo);
        return {
          titulo: mia ? `${tipo.nombre} nv. ${mia.nivel + 1}` : tipo.nombre,
          detalle: mia ? 'Mejora esta arma' : `Arma nueva: ${tipo.descripcion}`,
          aplicar: () => (mia ? mia.nivel++ : this.armas.push({ tipo, nivel: 1, espera: 0 })),
        };
      }),
    ];
    this.opciones = barajar(cartas).slice(0, 3).map((carta, i) => ({
      ...carta, x: 30, y: 250 + i * 100, ancho: ANCHO - 60, alto: 84, hex: COLORES[i % COLORES.length],
    }));
    efectos.subirNivel();
  }

  elegirMejora(entrada) {
    for (const toque of entrada.toques) {
      const carta = this.opciones.find((o) => pintar.dentro(o, toque));
      if (!carta) continue;
      carta.aplicar();
      this.opciones = null;
      return;
    }
  }

  pintar(ctx) {
    const j = this.jugador;
    this.pintarSuelo(ctx);
    ctx.save();
    ctx.translate(ANCHO / 2 - j.x, ALTO / 2 - j.y);
    for (const g of this.gemas) pintar.circulo(ctx, g.x, g.y, g.r, '#a3e635');
    for (const e of this.enemigos) {
      pintar.circulo(ctx, e.x, e.y, e.r, COLORES[e.color]);
      pintar.circulo(ctx, e.x, e.y, e.r * 0.55, '#0b0b14');
    }
    this.balas.forEach((b) => pintar.bala(ctx, b));
    this.balasEnemigas.forEach((b) => pintar.bala(ctx, b));
    pintarParticulas(ctx, this.particulas);
    pintar.jugador(ctx, j);
    ctx.restore();

    ctx.fillStyle = '#a3e635';
    ctx.fillRect(0, 0, ANCHO * Math.min(1, this.xp / this.xpNecesaria), 5);
    pintar.vidas(ctx, j);
    const segundos = Math.floor(this.tiempo);
    const reloj = `${Math.floor(segundos / 60)}:${String(segundos % 60).padStart(2, '0')}`;
    pintar.texto(ctx, reloj, ANCHO - 16, 26, { tamano: 22, alinear: 'right', negrita: true });
    pintar.texto(ctx, `Nivel ${this.nivel}`, ANCHO - 16, 50, { tamano: 13, alinear: 'right', hex: GRIS });
    if (this.opciones) this.pintarOpciones(ctx);
  }

  pintarSuelo(ctx) {
    ctx.fillStyle = '#23233a';
    const resto = (v) => ((v % CUADRICULA) + CUADRICULA) % CUADRICULA;
    for (let x = resto(ANCHO / 2 - this.jugador.x); x < ANCHO; x += CUADRICULA) {
      for (let y = resto(ALTO / 2 - this.jugador.y); y < ALTO; y += CUADRICULA) ctx.fillRect(x - 1, y - 1, 3, 3);
    }
  }

  pintarOpciones(ctx) {
    ctx.fillStyle = 'rgba(0, 0, 0, 0.7)';
    ctx.fillRect(0, 0, ANCHO, ALTO);
    pintar.texto(ctx, '¡Subes de nivel!', ANCHO / 2, 200, { tamano: 28, negrita: true });
    this.opciones.forEach((o) => pintar.boton(ctx, o));
  }
}
