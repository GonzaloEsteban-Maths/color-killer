import { ANCHO, COLORES, GRIS } from '../config.js';
import { boton, circulo, dentro, texto } from '../nucleo/pintar.js';
import { leerRecord } from '../nucleo/record.js';
import { VUELTA } from '../nucleo/utiles.js';

export class Menu {
  constructor(juego) {
    this.juego = juego;
    this.tiempo = 0;
    this.botones = [
      { modo: 'ritmo', titulo: 'RITMO', hex: COLORES[1] },
      { modo: 'survivor', titulo: 'SURVIVOR', hex: COLORES[0] },
    ].map((b, i) => ({
      ...b, x: 40, y: 360 + i * 100, ancho: ANCHO - 80, alto: 80, detalle: `Récord: ${leerRecord(b.modo)}`,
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
    texto(ctx, 'Arrastra para moverte', ANCHO / 2, 600, { tamano: 14, hex: GRIS });
    texto(ctx, 'Toca (o usa otro dedo) para cambiar de color', ANCHO / 2, 624, { tamano: 14, hex: GRIS });
  }
}
