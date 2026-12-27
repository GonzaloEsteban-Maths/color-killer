// Controles tactiles y de teclado, traducidos a algo sencillo para las escenas:
//   mover        {x, y} entre -1 y 1  (joystick: apoya el dedo y desplaza)
//   arrastre     {x, y} lo que se ha movido el dedo desde la ultima lectura
//   cambiarColor true si se ha dado un toque corto, un segundo dedo o ESPACIO
//   lado         -1 izquierda, 1 derecha, 0 nada (mantener pulsada media pantalla o flechas)
//   toques       [{x, y}] toques cortos, para pulsar botones
import { ANCHO, ALTO } from '../config.js';

const RADIO_JOYSTICK = 45;
const MOVIMIENTO_TOQUE = 10;
const DURACION_TOQUE = 250; // milisegundos

export function crearEntrada(lienzo) {
  const teclas = new Set();
  const lados = new Map(); // mitad de la pantalla que pisa cada dedo, por orden de llegada
  let dedo = null; // el dedo que mueve al personaje
  let arrastre = { x: 0, y: 0 };
  let toques = [];
  let cambiarColor = false;

  const posicion = (e) => {
    const caja = lienzo.getBoundingClientRect();
    return {
      x: ((e.clientX - caja.left) / caja.width) * ANCHO,
      y: ((e.clientY - caja.top) / caja.height) * ALTO,
    };
  };

  // Se escucha en toda la ventana para que sirvan tambien los margenes negros.
  const apuntarLado = (e, p) => lados.set(e.pointerId, p.x < ANCHO / 2 ? -1 : 1);
  addEventListener('pointerdown', (e) => {
    const p = posicion(e);
    apuntarLado(e, p);
    if (dedo) {
      cambiarColor = true;
      return;
    }
    dedo = { id: e.pointerId, inicio: p, actual: p, momento: performance.now(), movido: false };
  });
  addEventListener('pointermove', (e) => {
    if (lados.has(e.pointerId)) apuntarLado(e, posicion(e));
    if (dedo?.id !== e.pointerId) return;
    const p = posicion(e);
    arrastre.x += p.x - dedo.actual.x;
    arrastre.y += p.y - dedo.actual.y;
    dedo.actual = p;
    if (Math.hypot(p.x - dedo.inicio.x, p.y - dedo.inicio.y) > MOVIMIENTO_TOQUE) dedo.movido = true;
  });
  addEventListener('pointerup', (e) => {
    lados.delete(e.pointerId);
    if (dedo?.id !== e.pointerId) return;
    if (!dedo.movido && performance.now() - dedo.momento < DURACION_TOQUE) {
      toques.push(posicion(e));
      cambiarColor = true;
    }
    dedo = null;
  });
  addEventListener('pointercancel', (e) => {
    lados.delete(e.pointerId);
    if (dedo?.id === e.pointerId) dedo = null;
  });
  addEventListener('blur', () => {
    dedo = null;
    lados.clear();
    teclas.clear();
  });
  addEventListener('keydown', (e) => {
    if (e.code === 'Space' && !e.repeat) cambiarColor = true;
    teclas.add(e.code);
  });
  addEventListener('keyup', (e) => teclas.delete(e.code));
  addEventListener('contextmenu', (e) => e.preventDefault());

  const pulsada = (...codigos) => (codigos.some((c) => teclas.has(c)) ? 1 : 0);

  return {
    leer() {
      let x = pulsada('ArrowRight', 'KeyD') - pulsada('ArrowLeft', 'KeyA');
      let y = pulsada('ArrowDown', 'KeyS') - pulsada('ArrowUp', 'KeyW');
      const lado = [...lados.values()].at(-1) ?? x; // manda el ultimo dedo apoyado
      if (dedo?.movido) {
        x = (dedo.actual.x - dedo.inicio.x) / RADIO_JOYSTICK;
        y = (dedo.actual.y - dedo.inicio.y) / RADIO_JOYSTICK;
      }
      const largo = Math.max(1, Math.hypot(x, y));
      const lectura = { mover: { x: x / largo, y: y / largo }, arrastre, lado, toques, cambiarColor };
      arrastre = { x: 0, y: 0 };
      toques = [];
      cambiarColor = false;
      return lectura;
    },
  };
}
