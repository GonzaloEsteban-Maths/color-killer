// Chispas decorativas: no afectan al juego.
import { azar, conservar, VUELTA } from './utiles.js';
import { circulo } from './pintar.js';

const MAXIMO = 200;

export function explotar(particulas, x, y, hex, cantidad = 8) {
  for (let i = 0; i < cantidad && particulas.length < MAXIMO; i++) {
    const angulo = azar(0, VUELTA);
    const velocidad = azar(40, 160);
    particulas.push({ x, y, vx: Math.cos(angulo) * velocidad, vy: Math.sin(angulo) * velocidad, vida: 0.4, hex });
  }
}

export function moverParticulas(particulas, dt) {
  for (const p of particulas) {
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    p.vida -= dt;
  }
  conservar(particulas, (p) => p.vida > 0);
}

export function pintarParticulas(ctx, particulas) {
  for (const p of particulas) circulo(ctx, p.x, p.y, 2.5, p.hex, p.vida / 0.4);
}
