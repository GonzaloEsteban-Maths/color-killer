import { ANCHO, COLORES, GRIS } from '../config.js';
import { boton, dentro, texto } from '../nucleo/pintar.js';
import { guardarRecord, leerRecord } from '../nucleo/record.js';

// datos: { modo: 'ritmo', puntos: 123, detalle: 'texto opcional' }
export class Resultado {
  constructor(juego, { modo = 'ritmo', puntos = 0, detalle = '' }) {
    Object.assign(this, { juego, modo, puntos, detalle, tiempo: 0 });
    this.esRecord = guardarRecord(modo, puntos);
    this.repetir = { x: 40, y: 420, ancho: ANCHO - 80, alto: 70, titulo: 'OTRA VEZ', hex: COLORES[0] };
    this.salir = { x: 40, y: 510, ancho: ANCHO - 80, alto: 70, titulo: 'MENÚ', hex: COLORES[1] };
  }

  actualizar(dt, entrada) {
    this.tiempo += dt;
    if (this.tiempo < 0.5) return; // evita pulsar sin querer justo al morir
    for (const toque of entrada.toques) {
      if (dentro(this.repetir, toque)) return this.juego.ir(this.modo);
      if (dentro(this.salir, toque)) return this.juego.ir('menu');
    }
  }

  pintar(ctx) {
    texto(ctx, 'FIN', ANCHO / 2, 140, { tamano: 40, negrita: true });
    texto(ctx, String(this.puntos), ANCHO / 2, 230, { tamano: 64, negrita: true, hex: COLORES[2] });
    texto(ctx, this.esRecord ? '¡Nuevo récord!' : `Récord: ${leerRecord(this.modo)}`, ANCHO / 2, 290);
    texto(ctx, this.detalle, ANCHO / 2, 325, { tamano: 14, hex: GRIS });
    boton(ctx, this.repetir);
    boton(ctx, this.salir);
  }
}
