// Comprueba que estan las herramientas del proyecto. Solo consulta: no instala ni cambia nada.
import { exec } from 'node:child_process';

const DE_TODOS = [
  ['Unity CLI 1.4.0 o posterior', 'unity --version', (s) => alMenos(s, 1, 4)],
  ['Unity 6000.7.1f1', 'unity editors --installed --non-interactive', /6000\.7\.1f1/],
  ['Sesión de Unity', 'unity auth status', /sesión iniciada|logged in|signed in/i],
  ['Licencia de Unity', 'unity license status --non-interactive', /Unity (Personal|Pro|Enterprise|Industry|Student)/i],
  ['Git', 'git --version', /\d+\.\d+/],
  ['Node.js 20 o posterior', 'node --version', (s) => alMenos(s, 20, 0)],
];
const DE_CADA_IA = {
  claude: [
    ['Plugins unity y csharp-lsp de Claude Code', 'claude plugin list --json', (s) => {
      const plugins = JSON.parse(s);
      const lista = Array.isArray(plugins) ? plugins : plugins.installed;
      return ['unity@unity-agent-plugin', 'csharp-lsp@claude-plugins-official']
        .every((id) => lista.some((p) => p.id === id && p.enabled));
    }],
    ['.NET SDK 11 o posterior', 'dotnet --list-sdks', (s) => s.split('\n').some((l) => alMenos(l, 11, 0))],
    ['csharp-ls', 'csharp-ls --version', /\d+\.\d+/],
  ],
  codex: [['Skills de Unity para Codex', 'unity skill install --list', (s) => {
    // La lista trae todos los clientes: solo cuenta el recuento que sale debajo de codex.
    const suyo = s.slice(s.search(/^\s*codex\s/m));
    return +(suyo.match(/:\s*(\d+)\s+(?:instalad|installed)/i)?.[1] ?? 0) > 0;
  }]],
};

function alMenos(texto, mayor, menor) {
  const v = texto.match(/(\d+)\.(\d+)/);
  return !!v && (+v[1] > mayor || (+v[1] === mayor && +v[2] >= menor));
}

function probar([nombre, orden, esperado]) {
  return new Promise((listo) => {
    exec(orden, { timeout: 45000, windowsHide: true }, (error, stdout, stderr) => {
      let bien = false;
      try {
        bien = !error && (esperado instanceof RegExp ? esperado.test(stdout) : esperado(stdout));
      } catch { /* una respuesta que no se entiende cuenta como fallo */ }
      listo({ nombre, orden, bien, salida: `${stdout}${stderr}`.trim() });
    });
  });
}

export async function comprobar(ia) {
  if (!Object.hasOwn(DE_CADA_IA, ia ?? '')) throw new Error('Di qué IA eres:  node tareas comprobar claude   (o codex)');
  const fallos = (await Promise.all([...DE_TODOS, ...DE_CADA_IA[ia]].map(probar))).filter((r) => !r.bien);
  if (!fallos.length) {
    console.log('✅ Herramientas listas.');
    return;
  }
  for (const f of fallos) console.log(`❌ ${f.nombre}\n   ${f.orden}\n   ${f.salida.slice(0, 300) || '(sin respuesta)'}`);
  console.log('Qué hacer: docs/herramientas.md');
  process.exitCode = 1;
}
