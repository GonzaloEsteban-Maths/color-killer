// node disenos/modelos/generar_sarka.js [ruta a blender]
import { spawnSync } from 'node:child_process'
import { join } from 'node:path'

const aqui = import.meta.dirname
const proceso = spawnSync(process.argv[2] || 'blender', [
  '--background', join(aqui, 'sarka.blend'), '--python-exit-code', '1',
  '--python', join(aqui, 'sarka_sprites.py')
], { stdio: 'inherit' })
if (proceso.error) throw proceso.error
process.exitCode = proceso.status ?? 1
