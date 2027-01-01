// Comandos del proyecto:  node tareas <guardar | actualizar | comprobar>
const [tarea, ...resto] = process.argv.slice(2);
const tareas = {
  guardar: async () => (await import('./herramientas/git.js')).guardar(resto.join(' ')),
  actualizar: async () => (await import('./herramientas/git.js')).actualizar(),
  comprobar: async () => (await import('./herramientas/comprobar.js')).comprobar(resto[0]),
};

if (!Object.hasOwn(tareas, tarea ?? '')) {
  console.log(`Uso:
  node tareas guardar "qué he hecho"   comparte tus cambios con todos
  node tareas actualizar               trae los cambios de los demás
  node tareas comprobar claude         mira si faltan herramientas (o codex)`);
  process.exitCode = 1;
} else {
  try {
    await tareas[tarea]();
  } catch (error) {
    console.error(`\n❌ ${error.message}`);
    process.exitCode = 1;
  }
}
