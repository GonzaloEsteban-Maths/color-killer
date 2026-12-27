// Git simplificado: todos trabajan en "main" y comparten cambios pequenos a menudo.
import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { resolve } from 'node:path';

const RAIZ = resolve(import.meta.dirname, '..');

function ejecutar(programa, ...argumentos) {
  const r = spawnSync(programa, argumentos, { cwd: RAIZ, encoding: 'utf8' });
  if (r.error) throw new Error(`No se pudo ejecutar ${programa}: ${r.error.message}`);
  return { bien: r.status === 0, salida: `${r.stdout}${r.stderr}`.trim() };
}

function git(...argumentos) {
  const r = ejecutar('git', ...argumentos);
  if (!r.bien) throw new Error(`Falló "git ${argumentos[0]}":\n${r.salida}`);
  return r.salida;
}

function preparar() {
  for (const carpeta of ['rebase-merge', 'rebase-apply']) {
    if (existsSync(resolve(RAIZ, git('rev-parse', '--git-path', carpeta)))) {
      throw new Error('Hay una mezcla de git a medias. Avisa al arquitecto antes de seguir.');
    }
  }
  const rama = git('branch', '--show-current');
  if (rama !== 'main') throw new Error(`Estás en la rama "${rama}", no en main. Avisa al arquitecto.`);
}

// En un proceso aparte, para que lea los archivos tal como estan ahora en el disco.
function comprobar(consejo) {
  const r = ejecutar(process.execPath, 'tareas.js', 'comprobar');
  if (!r.bien) throw new Error(`El juego tiene un error. ${consejo}\n\n${r.salida}`);
}

function confirmar(mensaje) {
  git('add', '-A');
  if (ejecutar('git', 'diff', '--cached', '--quiet').bien) return false;
  git('commit', '-m', mensaje);
  return true;
}

function traer() {
  git('fetch', 'origin', 'main');
  const r = ejecutar('git', 'rebase', 'origin/main');
  if (r.bien) return;
  const conflictos = git('diff', '--name-only', '--diff-filter=U');
  ejecutar('git', 'rebase', '--abort');
  throw new Error(`Otra persona y tú habéis cambiado lo mismo:\n${conflictos || r.salida}\n`
    + 'No se ha perdido nada: tu trabajo está guardado en tu PC. Avisa al arquitecto.');
}

export function guardar(mensaje) {
  if (!mensaje.trim()) throw new Error('Di qué has hecho:  node tareas guardar "enemigo nuevo que explota"');
  preparar();
  comprobar('Arréglalo antes de compartirlo (pásale esto a tu IA):');
  confirmar(mensaje);
  for (let intento = 1; ; intento++) {
    traer();
    comprobar('Tu parte funcionaba, pero falla al juntarla con la de los demás. No se ha subido nada:');
    const r = ejecutar('git', 'push', 'origin', 'main');
    if (r.bien) break;
    // Si alguien ha subido algo justo ahora, volvemos a juntar y reintentamos.
    if (intento === 3 || !/rejected|fetch first/i.test(r.salida)) throw new Error(`No se pudo subir:\n${r.salida}`);
  }
  console.log('✅ Compartido con todos. En un par de minutos estará en la web.');
}

export function actualizar() {
  preparar();
  if (git('status', '--porcelain')) {
    throw new Error('Tienes cambios sin compartir. Usa primero:  node tareas guardar "qué he hecho"');
  }
  traer();
  console.log('✅ Ya tienes la última versión de todos.');
}
