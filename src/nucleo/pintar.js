// Dibujos comunes. Evitamos shadowBlur porque es muy lento en moviles.
import { BLANCO, COLORES, GRIS } from '../config.js';
import { VUELTA } from './utiles.js';

export function circulo(ctx, x, y, r, hex, alfa = 1) {
  ctx.globalAlpha = alfa;
  ctx.fillStyle = hex;
  ctx.beginPath();
  ctx.arc(x, y, r, 0, VUELTA);
  ctx.fill();
  ctx.globalAlpha = 1;
}

export function bala(ctx, b) {
  circulo(ctx, b.x, b.y, b.r * 1.8, COLORES[b.color], 0.25);
  circulo(ctx, b.x, b.y, b.r, COLORES[b.color]);
}

function cuadrado(ctx, x, y, mitad, color, alfa) {
  ctx.globalAlpha = alfa;
  ctx.fillStyle = color;
  ctx.fillRect(x - mitad, y - mitad, mitad * 2, mitad * 2);
  ctx.globalAlpha = 1;
}

export function jugador(ctx, j) {
  const parpadeo = j.invulnerable > 0 && Math.floor(j.invulnerable * 12) % 2 ? 0.3 : 1;
  cuadrado(ctx, j.x, j.y, j.r + 9, COLORES[j.color], 0.3 * parpadeo);
  cuadrado(ctx, j.x, j.y, j.r + 4, COLORES[j.color], parpadeo);
  cuadrado(ctx, j.x, j.y, j.r, BLANCO, parpadeo);
}

export function texto(ctx, contenido, x, y, { tamano = 16, hex = BLANCO, alinear = 'center', negrita = false } = {}) {
  ctx.fillStyle = hex;
  ctx.font = `${negrita ? '800' : '500'} ${tamano}px system-ui, sans-serif`;
  ctx.textAlign = alinear;
  ctx.textBaseline = 'middle';
  ctx.fillText(contenido, x, y);
}

export function vidas(ctx, j) {
  for (let i = 0; i < j.vidaMax; i++) circulo(ctx, 20 + i * 16, 24, 5, i < j.vida ? BLANCO : GRIS, i < j.vida ? 1 : 0.35);
}

/** Boton rectangular: { x, y, ancho, alto, titulo, detalle, hex, tamano } (x, y = esquina superior izquierda) */
export function boton(ctx, b) {
  ctx.fillStyle = '#1b1b2e';
  ctx.fillRect(b.x, b.y, b.ancho, b.alto);
  ctx.fillStyle = b.hex || BLANCO;
  ctx.fillRect(b.x, b.y, 5, b.alto);
  const centro = b.x + b.ancho / 2;
  texto(ctx, b.titulo, centro, b.y + b.alto / 2 - (b.detalle ? 11 : 0), { tamano: b.tamano || (b.alto < 50 ? 15 : 20), negrita: true });
  if (b.detalle) texto(ctx, b.detalle, centro, b.y + b.alto / 2 + 15, { tamano: 13, hex: GRIS });
}

export const dentro = (b, punto) =>
  punto.x >= b.x && punto.x <= b.x + b.ancho && punto.y >= b.y && punto.y <= b.y + b.alto;
