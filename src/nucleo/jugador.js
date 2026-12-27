// La bola blanca protagonista, igual en los dos modos.
import { COLORES } from '../config.js';

const SEGUNDOS_INVULNERABLE = 1.2;

export function crearJugador({ x, y, vida }) {
  return { x, y, r: 8, color: 0, vida, vidaMax: vida, invulnerable: 0, invencible: false };
}

export function cambiarColor(jugador) {
  jugador.color = (jugador.color + 1) % COLORES.length;
}

/** Devuelve true si el golpe ha hecho dano. */
export function golpear(jugador) {
  if (jugador.invulnerable > 0) return false;
  jugador.invulnerable = SEGUNDOS_INVULNERABLE;
  if (!jugador.invencible) jugador.vida -= 1;
  return true;
}
