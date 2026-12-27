// Arranque: lienzo, bucle principal y cambio de escena.
import { ANCHO, ALTO, PASO, FONDO } from './config.js';
import { crearEntrada } from './nucleo/entrada.js';
import { activarSonido } from './nucleo/sonido.js';
import { escenas } from './escenas/index.js';

const lienzo = document.getElementById('lienzo');
const ctx = lienzo.getContext('2d');
const entrada = crearEntrada(lienzo);

function ajustarPantalla() {
  const escala = Math.min(innerWidth / ANCHO, innerHeight / ALTO);
  const nitidez = Math.min(devicePixelRatio || 1, 2);
  lienzo.style.width = `${ANCHO * escala}px`;
  lienzo.style.height = `${ALTO * escala}px`;
  lienzo.width = Math.round(ANCHO * escala * nitidez);
  lienzo.height = Math.round(ALTO * escala * nitidez);
}
addEventListener('resize', ajustarPantalla);
ajustarPantalla();

addEventListener('pointerup', activarSonido);
addEventListener('keydown', activarSonido);

const juego = {
  escena: null,
  ir(nombre, datos = {}) {
    if (!escenas[nombre]) throw new Error(`No existe la escena "${nombre}"`);
    juego.escena = new escenas[nombre](juego, datos);
  },
};

// Atajo para probar: ?modo=ritmo&patron=espiral&invencible=1
const { modo, ...opciones } = Object.fromEntries(new URLSearchParams(location.search));
let anterior = performance.now();
let pendiente = 0;

function cuadro(ahora) {
  // Tras una pausa larga (pestana oculta) no intentamos recuperar el tiempo perdido.
  pendiente += Math.min((ahora - anterior) / 1000, 0.1);
  anterior = ahora;
  while (pendiente >= PASO) {
    juego.escena.actualizar(PASO, entrada.leer());
    pendiente -= PASO;
  }
  ctx.setTransform(lienzo.width / ANCHO, 0, 0, lienzo.height / ALTO, 0, 0);
  ctx.globalAlpha = 1;
  ctx.fillStyle = FONDO;
  ctx.fillRect(0, 0, ANCHO, ALTO);
  juego.escena.pintar(ctx);
  requestAnimationFrame(cuadro);
}

// Los errores se ven en pantalla para poder copiarselos a la IA desde el movil.
function mostrarError(error) {
  const caja = document.getElementById('error');
  caja.textContent = `ERROR (copialo y dáselo a tu IA)\n${error?.stack || error}`;
  caja.hidden = false;
}
addEventListener('error', (e) => mostrarError(e.error || e.message));
addEventListener('unhandledrejection', (e) => mostrarError(e.reason));

juego.ir(modo || 'menu', opciones);
requestAnimationFrame(cuadro);

const enLocal = ['localhost', '127.0.0.1'].includes(location.hostname);
if ('serviceWorker' in navigator && !enLocal) navigator.serviceWorker.register('sw.js');
