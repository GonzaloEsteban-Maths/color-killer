// Revisa que los archivos de codigo esten bien escritos antes de compartir cambios.
// Cuando haya juego, aqui se anadiran partidas simuladas.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { readdir } from 'node:fs/promises';
import { join, resolve } from 'node:path';

const RAIZ = resolve(import.meta.dirname, '..');

export async function comprobar() {
  if (!existsSync(join(RAIZ, 'index.html'))) throw new Error('Falta index.html');
  const src = join(RAIZ, 'src');
  const archivos = existsSync(src) ? (await readdir(src, { recursive: true })).filter((a) => a.endsWith('.js')) : [];
  for (const archivo of archivos) {
    const r = spawnSync(process.execPath, ['--check', join(src, archivo)], { encoding: 'utf8' });
    if (r.status !== 0) throw new Error(`Error en src/${archivo}:\n${r.stderr || r.error?.message}`);
  }
  console.log(`✅ Todo bien: ${archivos.length} archivos de código revisados.`);
}
