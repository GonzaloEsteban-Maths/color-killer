import { ANCHO, COLORES, GRIS } from '../config.js';
import { boton, circulo, dentro, texto } from '../nucleo/pintar.js';
import { leerRecord } from '../nucleo/record.js';
import { VUELTA } from '../nucleo/utiles.js';
import * as pruebas from '../modos/pruebas/index.js';

const COLUMNAS = 3; // laboratorios por fila

export class Menu {
  constructor(juego) {
    this.juego = juego;
    this.tiempo = 0;
    this.botones = [
      { modo: 'ritmo', titulo: 'RITMO', hex: COLORES[1] },
      { modo: 'survivor', titulo: 'SURVIVOR', hex: COLORES[0] },
    ].map((b, i) => ({
      ...b, x: 40, y: 310 + i * 86, ancho: ANCHO - 80, alto: 74, detalle: `Récord: ${leerRecord(b.modo)}`,
    }));
    const ancho = (ANCHO - 40) / COLUMNAS;
    Object.entries(pruebas).forEach(([modo, { titulo }], i) => this.botones.push({
      modo, titulo, tamano: 14, hex: COLORES[i % COLORES.length], ancho: ancho - 8, alto: 54,
      x: 24 + (i % COLUMNAS) * ancho, y: 526 + Math.floor(i / COLUMNAS) * 62,
    }));
  }

  actualizar(dt, entrada) {
    this.tiempo += dt;
    for (const toque of entrada.toques) {
      const elegido = this.botones.find((b) => dentro(b, toque));
      if (elegido) return this.juego.ir(elegido.modo);
    }
  }

  pintar(ctx) {
    texto(ctx, 'COLOR KILLER', ANCHO / 2, 110, { tamano: 40, negrita: true });
    COLORES.forEach((hex, i) => {
      const angulo = this.tiempo * 2 + (i * VUELTA) / COLORES.length;
      circulo(ctx, ANCHO / 2 + Math.cos(angulo) * 50, 235 + Math.sin(angulo) * 50, 8, hex);
    });
    circulo(ctx, ANCHO / 2, 235, 18, '#ffffff');
    this.botones.forEach((b) => boton(ctx, b));
    texto(ctx, 'LABORATORIOS', ANCHO / 2, 504, { tamano: 13, hex: GRIS, negrita: true });
    texto(ctx, 'Arrastra para moverte', ANCHO / 2, 676, { tamano: 14, hex: GRIS });
    texto(ctx, 'Toca (o usa otro dedo) para cambiar de color', ANCHO / 2, 698, { tamano: 14, hex: GRIS });
  }
}
