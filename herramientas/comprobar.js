// Juega partidas sin pantalla para detectar errores antes de compartir cambios.
import { readdir } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const RAIZ = resolve(import.meta.dirname, '..');
const PASO = 1 / 60;

// Campos obligatorios de cada tipo de contenido.
const CONTRATOS = {
  'ritmo/patrones': { nombre: 'string', pulsos: 'number', alPulso: 'function' },
  'ritmo/canciones': { nombre: 'string', bpm: 'number', alPulso: 'function' },
  'survivor/enemigos': {
    nombre: 'string', desdeSegundo: 'number', peso: 'number', vida: 'number', velocidad: 'number', radio: 'number', xp: 'number',
  },
  'survivor/armas': { nombre: 'string', descripcion: 'string', espera: 'number', disparar: 'function' },
  'survivor/mejoras': { nombre: 'string', descripcion: 'string', aplicar: 'function' },
  pruebas: { titulo: 'string' },
};

const importar = (ruta) => import(pathToFileURL(join(RAIZ, 'src', ruta)).href);
const ctxFalso = new Proxy({}, { get: () => () => {}, set: () => true });

function comprobarNumeros(objeto, donde) {
  for (const [campo, valor] of Object.entries(objeto)) {
    if (typeof valor === 'number' && !Number.isFinite(valor)) throw new Error(`${donde}: "${campo}" vale ${valor}`);
  }
}

function jugar(Escena, opciones, segundos) {
  let destino = null;
  const juego = { ir: (nombre) => { destino = nombre; } };
  const partida = new Escena(juego, opciones);
  for (let i = 0; i < segundos / PASO && !destino; i++) {
    const angulo = i / 90;
    partida.actualizar(PASO, {
      mover: { x: Math.cos(angulo), y: Math.sin(angulo) },
      arrastre: { x: Math.cos(angulo) * 2, y: Math.sin(angulo) * 2 },
      lado: Math.sign(Math.round(Math.sin(angulo))),
      cambiarColor: i % 50 === 0,
      toques: i % 30 === 0 ? [{ x: 180, y: 290 + ((i / 30) % 3) * 100 }] : [],
    });
    if (i % 10) continue;
    partida.pintar(ctxFalso);
    comprobarNumeros(partida.jugador || {}, 'jugador');
    for (const lista of ['balas', 'enemigos', 'balasEnemigas']) {
      if (!Array.isArray(partida[lista])) continue; // los laboratorios se organizan como quieran
      for (const elemento of partida[lista]) comprobarNumeros(elemento, lista);
    }
  }
  return destino;
}

async function comprobarContenido(carpeta, contrato) {
  const lista = await importar(`modos/${carpeta}/index.js`);
  const archivos = (await readdir(join(RAIZ, 'src/modos', carpeta))).filter((a) => a.endsWith('.js') && a !== 'index.js');
  for (const archivo of archivos) {
    const { default: elemento } = await importar(`modos/${carpeta}/${archivo}`);
    if (!Object.values(lista).includes(elemento)) throw new Error(`${carpeta}/${archivo} no está en ${carpeta}/index.js`);
  }
  for (const [clave, elemento] of Object.entries(lista)) {
    for (const [campo, tipo] of Object.entries(contrato)) {
      if (typeof elemento[campo] !== tipo) throw new Error(`${carpeta}/${clave}: falta "${campo}" o no es ${tipo}`);
    }
    comprobarNumeros(elemento, `${carpeta}/${clave}`);
    for (const campo of ['pulsos', 'bpm', 'espera', 'vida', 'radio']) {
      if (campo in contrato && contrato[campo] === 'number' && elemento[campo] <= 0) {
        throw new Error(`${carpeta}/${clave}: "${campo}" debe ser mayor que 0`);
      }
    }
  }
  return lista;
}

export async function comprobar() {
  const contenido = {};
  for (const [carpeta, contrato] of Object.entries(CONTRATOS)) contenido[carpeta] = await comprobarContenido(carpeta, contrato);

  const { escenas } = await importar('escenas/index.js');
  let partidas = 0;
  const probar = (nombre, opciones, segundos) => {
    try {
      const destino = jugar(escenas[nombre], opciones, segundos);
      if (destino && !escenas[destino]) throw new Error(`no existe la escena "${destino}"`);
      partidas++;
    } catch (error) {
      throw new Error(`Falla ${nombre} ${JSON.stringify(opciones)}: ${error.stack}`);
    }
  };

  for (const patron in contenido['ritmo/patrones']) probar('ritmo', { patron, invencible: 1 }, 30);
  for (const cancion in contenido['ritmo/canciones']) probar('ritmo', { cancion, invencible: 1 }, 30);
  for (const enemigo in contenido['survivor/enemigos']) probar('survivor', { enemigo, invencible: 1 }, 40);
  for (const arma in contenido['survivor/armas']) probar('survivor', { arma, invencible: 1 }, 40);
  for (const mejora of Object.values(contenido['survivor/mejoras'])) {
    const { jugador } = new escenas.survivor({ ir() {} });
    mejora.aplicar(jugador);
    comprobarNumeros(jugador, `mejora ${mejora.nombre}`);
  }
  for (const laboratorio in contenido.pruebas) probar(laboratorio, {}, 30);
  probar('ritmo', { invencible: 1 }, 120);
  probar('survivor', { invencible: 1 }, 240);
  probar('ritmo', {}, 120);
  probar('survivor', {}, 120);
  for (const nombre of ['menu', 'resultado']) {
    const escena = new escenas[nombre]({ ir() {} }, {});
    escena.actualizar(PASO, { mover: { x: 0, y: 0 }, arrastre: { x: 0, y: 0 }, toques: [], cambiarColor: false });
    escena.pintar(ctxFalso);
  }
  console.log(`✅ Todo bien: ${partidas} partidas simuladas sin errores.`);
}
