// Balas para cualquier modo. El angulo va en radianes: 0 = derecha, PI/2 = abajo.
import { COLORES } from '../config.js';

export function crearBala({ x, y, angulo = Math.PI / 2, velocidad = 120, color = 0, r = 6, dano = 1, vida = 12 }) {
  const n = COLORES.length;
  return {
    x, y, r, dano, vida, // vida: segundos hasta desaparecer
    color: ((Math.floor(color) % n) + n) % n,
    vx: Math.cos(angulo) * velocidad,
    vy: Math.sin(angulo) * velocidad,
  };
}

export function moverBalas(balas, dt) {
  for (const b of balas) {
    b.x += b.vx * dt;
    b.y += b.vy * dt;
    b.vida -= dt;
  }
}
