// Servidor local sin dependencias. Recarga el juego solo al guardar un archivo.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { watch } from 'node:fs';
import { networkInterfaces } from 'node:os';
import { extname, join, resolve, sep } from 'node:path';

const RAIZ = resolve(import.meta.dirname, '..');
const PUERTO = Number(process.env.PUERTO) || 8080;
// Solo se sirve el juego, nunca el resto de la carpeta (.git, .env...).
const PERMITIDO = /^\/(index\.html|manifest\.webmanifest|sw\.js|(src|iconos|recursos)\/.+)$/;
const TIPOS = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.png': 'image/png',
  '.webmanifest': 'application/manifest+json', '.json': 'application/json', '.svg': 'image/svg+xml',
  '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wav': 'audio/wav', '.jpg': 'image/jpeg', '.webp': 'image/webp',
};
const RECARGA = "<script>new EventSource('/_recarga').onmessage = () => location.reload();</script>";
const navegadores = new Set();

const servidor = createServer(async (peticion, respuesta) => {
  try {
    let ruta = decodeURIComponent(new URL(peticion.url, 'http://local').pathname);
    if (ruta === '/_recarga') {
      respuesta.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' });
      respuesta.write(': hola\n\n');
      navegadores.add(respuesta);
      peticion.on('close', () => navegadores.delete(respuesta));
      return;
    }
    if (ruta === '/') ruta = '/index.html';
    const archivo = resolve(join(RAIZ, ruta));
    if (!PERMITIDO.test(ruta) || ruta.includes('\\') || !archivo.startsWith(RAIZ + sep) || /[\\/]\./.test(archivo.slice(RAIZ.length))) {
      throw new Error('no permitido');
    }
    let contenido = await readFile(archivo);
    if (ruta === '/index.html') contenido = contenido.toString().replace('</body>', `${RECARGA}</body>`);
    respuesta.writeHead(200, { 'Content-Type': TIPOS[extname(archivo)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    respuesta.end(contenido);
  } catch {
    respuesta.writeHead(404).end('No encontrado');
  }
});

let aviso;
watch(RAIZ, { recursive: true }, (_, archivo) => {
  if (!archivo || !/^(src|recursos|index\.html)/.test(archivo)) return;
  clearTimeout(aviso);
  aviso = setTimeout(() => navegadores.forEach((n) => n.write('data: recargar\n\n')), 150);
});

servidor.on('error', (error) => {
  console.error(error.code === 'EADDRINUSE'
    ? `❌ El puerto ${PUERTO} está ocupado: seguramente el juego ya está abierto en otra terminal.`
    : `❌ ${error.message}`);
  process.exit(1);
});
servidor.listen(PUERTO, () => {
  console.log(`\n🎮 En este PC:   http://localhost:${PUERTO}`);
  for (const red of Object.values(networkInterfaces()).flat()) {
    if (red.family === 'IPv4' && !red.internal) console.log(`📱 En el móvil:  http://${red.address}:${PUERTO}   (misma wifi)`);
  }
  console.log('\nSe recarga solo al guardar. Para cerrarlo: Ctrl + C\n');
});
