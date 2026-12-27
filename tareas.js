// Comandos del proyecto:  node tareas <jugar | comprobar | guardar | actualizar>
const [tarea, ...resto] = process.argv.slice(2);
const tareas = {
  jugar: () => import('./herramientas/servidor.js'),
  comprobar: async () => (await import('./herramientas/comprobar.js')).comprobar(),
  guardar: async () => (await import('./herramientas/git.js')).guardar(resto.join(' ')),
  actualizar: async () => (await import('./herramientas/git.js')).actualizar(),
};

if (!Object.hasOwn(tareas, tarea ?? '')) {
  console.log(`Uso:
  node tareas jugar                    abre el juego en el PC y en el móvil (misma wifi)
  node tareas comprobar                comprueba que nada está roto
  node tareas guardar "qué he hecho"   comparte tus cambios con todos
  node tareas actualizar               trae los cambios de los demás`);
  process.exitCode = 1;
} else {
  try {
    await tareas[tarea]();
  } catch (error) {
    console.error(`\n❌ ${error.message}`);
    process.exitCode = 1;
  }
}
