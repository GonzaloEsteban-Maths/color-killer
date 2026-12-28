"""Dibuja las caras de los heroes que ya tienen modelo nuevo y la de los lobos de Ruk, con las herramientas de
iconos_tropas.py y de iconos_fieras.py.

    blender --background --factory-startup --python iconos_heroes.py

Crea en disenos/interfaz/ retratos_heroes.png: 64x64, una fila por heroe, otra para el lobo, y los mismos 8 fotogramas que las tropas.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import numpy as np
import iconos_fieras as F
import iconos_tropas as I
from mathutils import Matrix, Vector as V

HEROES = {'bruk': (56, (33, 192), 18, I.cielo('2e2a1c 453d24 625630 80723f')),
          'ruk': (56, (25, 146), 14, I.cielo('1c2438 263652 34506f 466a8a')),
          'gorak': (57, (35, 135), 16, I.cielo('2a1a16 42281e 5c3a28 7a5036'))}
FILAS = ['bruk', 'ruk', 'lobo', 'gorak']      # el orden que espera nivel_oblicuo.gd: los nuevos, al final
I.CARAS.update(HEROES)
I.MONTADOS.update(bruk=V((0, .16, 1.48)), ruk=V((0, .06, .62)), gorak=V((0, -.08, .36)))


def asomar_lobo(arm):
    """Su lobo asoma la cabeza junto al hombro, para que salgan los dos en el retrato."""
    b = arm.pose.bones; sitio = Matrix.Translation((.44, -.55, 1.80)) @ Matrix.Rotation(.10, 4, 'Z')
    for h in ('cabeza', 'boca'):      # cada hueso, desde su sitio en reposo hasta el nuevo
        b[h].matrix = sitio @ Matrix.Translation(-arm.data.bones['cabeza'].head_local) @ arm.data.bones[h].matrix_local
    I.bpy.context.view_layer.update()


def hombro_oscuro(arm):
    """Detras del lobo, la piel del hombro es oscura: si no, se confunden."""
    negro = I.material('sombra', 'carbon', .2)
    I.pegar(arm, 'jinete', (.40, .02, 1.98), (.30, .26, .20), negro); I.pegar(arm, 'jinete', (.58, .02, 1.74), (.20, .22, .30), negro)
    for s in (-1, 1): I.pegar(arm, 'cabeza', V((0, -.93, 1.53)) + V((.095 * s, -.232, .054)), (.017, .012, .026), I.material('pupila', 'pelo', 0.0))


I.RETOQUES['ruk'] = asomar_lobo; I.EXTRAS['ruk'] = hombro_oscuro
def bajar_martillo(arm):
    """Mas abajo y mas recto que en el mapa, para que la piedra salga entera."""
    m = arm.pose.bones['martillo']; m.matrix = Matrix.Translation((-.30, .16, 1.20)) @ Matrix.Rotation(-.14, 4, 'Y') @ Matrix.Rotation(.9, 4, 'Z') @ m.bone.matrix_local.to_3x3().to_4x4(); I.bpy.context.view_layer.update()


I.RETOQUES['gorak'] = bajar_martillo
NUCA = V((0, -.62, 1.02))      # donde tiene la cabeza en modelar_lobo.py
lobo = lambda: F.fiera('lobo', 122, NUCA + V((0, -.10, .025)), 32, NUCA + V((.070, -.150, .036)), .021, I.cielo('1c2438 263652 34506f 466a8a'), angulo=6, abre_mas=.5)

I.R.guardar_png(os.path.join(I.AQUI, '..', 'interfaz', 'retratos_heroes.png'), np.concatenate([lobo() if n == 'lobo' else I.cara(n) for n in FILAS], 0))
print('HECHO')
