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
          'gorak': (57, (35, 135), 16, I.cielo('2a1a16 42281e 5c3a28 7a5036')),
          'zara': (61, (36, 142), 18, I.cielo('2a1218 45191c 6b2a20 944024')),
          'uma': (61, (36, 142), 18, I.cielo('14241c 1f3a2c 2f5540 4a7858'))}
FILAS = ['bruk', 'ruk', 'lobo', 'gorak', 'zara', 'uma']      # el orden que espera nivel_oblicuo.gd: los nuevos, al final
I.CARAS.update(HEROES)
I.MONTADOS.update(bruk=V((0, .16, 1.48)), ruk=V((0, .06, .62)), gorak=V((0, -.08, .36)), zara=V((0, .034, 0)), uma=V((0, .034, 0)))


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
def acercar_baston(arm):
    """Junto a la cara, para que la llama salga en el retrato."""
    b = arm.pose.bones; sitio = V((-.37, .02, .64))
    b['baston'].matrix = Matrix.Translation(sitio) @ b['baston'].bone.matrix_local.to_3x3().to_4x4()
    llama = b['llama'].matrix.copy(); llama.translation = sitio + V((0, 0, .92)); b['llama'].matrix = llama @ Matrix.Scale(.72, 4); I.bpy.context.view_layer.update()


def cara_al_fuego(arm):
    """Sin la sombra del flequillo y con mas luz de frente; a cambio, el cuello va oscuro para que se vea la barbilla."""
    I.bpy.data.lights['sol'].use_shadow = False; I.bpy.data.lights['relleno'].energy = 2.1
    I.pegar(arm, 'torso', (0, -.045, 1.45), (.088, .088, .070), I.material('cuello', 'piel', 0.0))


I.RETOQUES['zara'] = acercar_baston; I.EXTRAS['zara'] = cara_al_fuego
def alzar_luz(arm):
    """El baston, junto a la cara: asi salen la luz y las hojas en el retrato."""
    b = arm.pose.bones; sitio = V((-.36, .04, .80)); recto = Matrix.Scale(.80, 4)
    b['baston'].matrix = Matrix.Translation(sitio) @ b['baston'].bone.matrix_local.to_3x3().to_4x4() @ recto
    luz = b['luz'].matrix.copy(); luz.translation = sitio + V((0, 0, .86 * .80)); b['luz'].matrix = luz @ recto; I.bpy.context.view_layer.update()


def cara_de_abuela(arm):
    """La misma luz que Zara, mas unas arrugas junto a la boca y los ojos."""
    cara_al_fuego(arm); oscuro = I.material('arruga', 'piel', 0.0)
    for s in (-1, 1):
        I.pegar(arm, 'jcabeza', (.082 * s, -.222, 1.548), (.007, .020, .026), oscuro); I.pegar(arm, 'jcabeza', (.080 * s, -.222, 1.603), (.026, .014, .006), oscuro)


I.RETOQUES['uma'] = alzar_luz; I.EXTRAS['uma'] = cara_de_abuela
NUCA = V((0, -.62, 1.02))      # donde tiene la cabeza en modelar_lobo.py
lobo = lambda: F.fiera('lobo', 122, NUCA + V((0, -.10, .025)), 32, NUCA + V((.070, -.150, .036)), .021, I.cielo('1c2438 263652 34506f 466a8a'), angulo=6, abre_mas=.5)

I.R.guardar_png(os.path.join(I.AQUI, '..', 'interfaz', 'retratos_heroes.png'), np.concatenate([lobo() if n == 'lobo' else I.cara(n) for n in FILAS], 0))
print('HECHO')
