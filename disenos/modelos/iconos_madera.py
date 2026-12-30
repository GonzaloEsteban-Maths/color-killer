"""Dibuja los iconos y los retratos de la choza de madera, la muralla, la torreta y la puerta a partir de sus modelos.

    blender --background --factory-startup --python iconos_madera.py

Crea en disenos/interfaz/ iconos_madera.png (6 iconos de 32x32) y retratos_madera.png (64x64: una fila por construccion y 4 fotogramas).
"""
import os, sys
import bpy, numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
import renderizar as R
import iconos_campamentos as C

# nombre: pixeles por metro y apoyo del icono, los del retrato, y fotogramas (la muralla, suelta)
COSAS = {'choza_madera': ((6.6, (15, 26)), (13.2, (30, 53)), (0, 1, 2, 3)), 'muralla': ((11, (16, 27)), (20, (32, 54)), (0, 0, 0, 0)), 'torreta': ((6.0, (15, 29)), (11.6, (31, 58)), (0, 1, 2, 3)), 'puerta': ((6.4, (16, 26)), (13.4, (32, 52)), (0, 0, 0, 0)),
         'torreta_2': ((5.7, (15, 29)), (11.2, (31, 58)), (0, 1, 2, 3)), 'torreta_3': ((5.1, (15, 29)), (10.2, (31, 58)), (0, 1, 2, 3))}


def dibujar(nombre, lado, escala, apoyo, fotogramas):
    R.PIXELES_POR_METRO = escala
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = R.preparar_escena((lado, lado), apoyo, C.ANGULO)
    objetos = R.cargar(os.path.join(AQUI, nombre + '.blend'))
    mats = R.preparar_materiales([o for o in objetos if o.type == 'MESH'])
    arm = next(o for o in objetos if o.type == 'ARMATURE')
    ad = arm.animation_data_create(); ad.action = next(a for a in bpy.data.actions if a.name.startswith('reposo')); ad.action_slot = ad.action.slots[0]
    fotos = []
    for k in fotogramas:
        e.frame_set(k)
        R.capa(mats, 'id'); ident = R.renderizar()
        R.capa(mats, 'luz'); fotos.append(R.acabados(ident, R.renderizar(), True, True)[0])
    return np.concatenate(fotos, 1)


iconos, retratos = [], []
for n, (icono, retrato, fotogramas) in COSAS.items():
    iconos.append(dibujar(n, 32, *icono, fotogramas[:1]))
    hoja, base = dibujar(n, 64, *retrato, fotogramas), np.tile(C.fondo(64, 42), (1, 4, 1))
    retratos.append(np.where(hoja[..., 3:] > 0, hoja, base))
salida = os.path.join(AQUI, '..', 'interfaz')
R.guardar_png(os.path.join(salida, 'iconos_madera.png'), np.concatenate(iconos, 1))
R.guardar_png(os.path.join(salida, 'retratos_madera.png'), np.concatenate(retratos, 0))
print('HECHO')
