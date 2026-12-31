// Desde la raiz del proyecto. Solo lee los archivos.
import { readFileSync } from 'node:fs';
import { isDeepStrictEqual } from 'node:util';

const nombre = process.argv[2];
if (!nombre || !/^[a-z0-9_]+$/.test(nombre)) {
  console.error('Indica el identificador de la unidad, por ejemplo dilofosaurio.');
  process.exit(2);
}
const carpeta = 'disenos/unidades/' + nombre + '/';
const leer = ruta => JSON.parse(readFileSync(ruta, 'utf8'));
const errores = [];
try {
  const ficha = leer('disenos/modelos/' + nombre + '.json');
  const datos = leer(carpeta + 'datos.json');
  for (const campo of ['celda', 'apoyo', 'animaciones']) {
    if (!isDeepStrictEqual(ficha[campo], datos[campo])) errores.push('No coincide ' + campo);
  }
  const [ancho, alto] = ficha.celda;
  const filas = ficha.direcciones ?? 8;
  if (!Object.keys(ficha.animaciones).length) errores.push('Ficha sin animaciones');
  for (const [accion, animacion] of Object.entries(ficha.animaciones)) {
    const w = ancho * animacion.fotogramas;
    const h = alto * filas;
    for (const prefijo of ['', 'sombra_']) {
      const ruta = carpeta + prefijo + accion + '.png';
      try {
        const png = readFileSync(ruta);
        if (png.subarray(0, 8).toString('hex') !== '89504e470d0a1a0a' ||
            png.toString('ascii', 12, 16) !== 'IHDR') throw Error('Cabecera PNG incorrecta');
        const x = png.readUInt32BE(16), y = png.readUInt32BE(20);
        if (x !== w || y !== h) errores.push(ruta + ' mide ' + x + 'x' + y + ', se esperaba ' + w + 'x' + h);
      } catch (error) {
        errores.push(ruta + ' — ' + error.message);
      }
    }
  }
} catch (error) {
  errores.push(error.message);
}
if (errores.length) {
  console.error(errores.join('\n'));
  process.exitCode = 1;
} else {
  console.log(nombre + ' — ficha, dimensiones y sombras correctas');
}
