"""Dibuja los retratos de la gran hoguera, el velocirraptor, el triceratops y la Matriarca a partir de sus modelos.

    blender --background --factory-startup --python iconos_fieras.py

Crea en disenos/interfaz/ retratos_fieras.png (64x64, una fila por retrato). La hoguera tiene 6 fotogramas, y al final
hay seis filas mas: la hoguera con poco fuego, apagada (un solo fotograma), el pterodactilo, el gallimimus, el anquilosaurio y el paquicefalosaurio. Los demas, 8:
4 respirando, 1 parpadeo y 3 rugiendo. La Matriarca aun no tiene modelo: es el velocirraptor con corona de plumas,
cicatriz y collar de colmillos.
"""
import math, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
import bpy, numpy as np
from mathutils import Matrix, Vector as V
import renderizar as R
import taller as T
from iconos_campamentos import fondo
from iconos_tropas import cielo, foto, material, pegar, preparar

SELVA = cielo('1c2a22 27392b 354d35 48643f')
RAPTOR, TRICE = V((0, -.80, 1.58)), V((0, -1.18, 1.38))      # donde tienen la cabeza en modelar_raptor.py y modelar_triceratops.py
PTERO, GALLI, ANQUI, PAQUI = V((0, -.80, 1.32)), V((0, -.92, 2.78)), V((0, -1.22, 1.02)), V((0, -.88, 1.60))      # y en modelar_ de cada uno


def encuadrar(arm, punto, giro):
    """Gira el modelo y lleva ese punto al centro del retrato."""
    G = Matrix.Rotation(math.radians(giro), 3, 'Z'); arm.rotation_euler.z = math.radians(giro); arm.location = -(G @ V(punto))


def mallas(): return [o for o in bpy.context.scene.collection.objects if o.type == 'MESH']


def hoguera(como='fuerte', cuantos=6, noche='1a1522 2a1c26 40242a 5a3029'):
    e, _, arm = preparar('hoguera', 64, 14.5, (32, 34), 16)
    encuadrar(arm, (0, 0, 1.45), 0)
    accion = bpy.data.actions[como]; arm.animation_data.action = accion; arm.animation_data.action_slot = accion.slots[0]
    mats, base, fotos = R.preparar_materiales(mallas()), fondo(64, 46, cielo(noche)), []
    for k in range(cuantos):
        e.frame_set(k); f = foto(mats); fotos.append(np.where(f[..., 3:] > 0, f, base))
    return np.concatenate(fotos + [base * 0] * (8 - cuantos), 1)


def fiera(modelo, escala, punto, giro, ojo, radio, fondo_de, adornos=None, angulo=8, abre_mas=1, respira='reposo', pasos=(0, 1, 2, 3)):
    """ojo: sitio del ojo izquierdo. Se le anaden pupila y parpado. respira y pasos: la accion y los 4 fotogramas del principio."""
    e, _, arm = preparar(modelo, 64, escala, (32, 32), angulo)
    encuadrar(arm, punto, giro)
    ad, accion = arm.animation_data, bpy.data.actions[respira]
    negro, parpados = material('negro', 'pelo', 0.0), []
    for s in (-1, 1):
        c = V((ojo.x * s, ojo.y, ojo.z))
        pegar(arm, 'cabeza', c + V((radio * .75 * s, -radio * .35, 0)), (radio * .45, radio * .42, radio * .95), negro)
        parpados.append(pegar(arm, 'cabeza', c, (radio * 1.45,) * 3, bpy.data.materials['piel']))
    if adornos: adornos(arm)
    mats, base, fotos = R.preparar_materiales(mallas()), fondo(64, 99, fondo_de), []
    for k, (cerrado, abre) in enumerate([(0, 0)] * 4 + [(1, 0), (0, .35), (0, .65), (0, .45)]):
        ad.action = accion; ad.action_slot = accion.slots[0]; e.frame_set(pasos[k] if k < 4 else pasos[0]); ad.action = None
        b = arm.pose.bones['boca']; b.matrix = b.matrix @ Matrix.Rotation(-abre * abre_mas, 4, 'X'); bpy.context.view_layer.update()
        for o in parpados: o.hide_render = not cerrado
        f = foto(mats); fotos.append(np.where(f[..., 3:] > 0, f, base))
    return np.concatenate(fotos, 1)


def corona(arm):
    marfil = bpy.data.materials.new('marfil'); marfil['paleta'] = 'hueso'
    T.MATS.clear(); T.piezas.clear(); T.MATS.update({'lomo': bpy.data.materials['lomo'], 'hueso': marfil})
    for k in range(6):
        for s in (-1, 1):
            a = RAPTOR + V((.05 * s, -.06 + k * .045, .15 - k * .02)); T.cuerno([a, a + V((.05 * s, .10 + k * .03, .24 - k * .02)), a + V((.10 * s, .24 + k * .05, .40 - k * .06))], .06, 'lomo' if k % 2 else 'hueso', 'cabeza', 6)
    for s in (-1, 1): T.manguera([(RAPTOR + V((.085 * s, -.19, .15)), .012), (RAPTOR + V((.150 * s, -.15, .06)), .016), (RAPTOR + V((.125 * s, -.19, -.03)), .012)], 'hueso', 'cabeza', 5)
    for k in range(9):
        a = math.radians(-110 + k * 27.5); p = V((0, -.69, 1.36)) + V((math.sin(a) * .15, -math.cos(a) * .13, -.05 * math.cos(a))); T.cuerno([p, p + V((math.sin(a) * .06, -math.cos(a) * .06, -.13))], .04, 'hueso', 'cuello', 5)
    for o in T.piezas: o.modifiers.new('esqueleto', 'ARMATURE').object = arm; o.parent = arm


if __name__ == '__main__':
    if 'dilofosaurio' in sys.argv:
        cabeza = V((0, -.77, 1.94))
        retrato = fiera('dilofosaurio', 46, cabeza + V((0, -.10, -.10)), 35,
                        cabeza + V((.145, -.12, .07)), .04, SELVA)
        R.guardar_png(os.path.join(AQUI, '..', 'interfaz', 'retrato_dilofosaurio.png'), retrato)
        sys.exit(0)
    ojo = RAPTOR + V((.115, -.13, .075))
    filas = [hoguera(),
             fiera('velocirraptor', 64, RAPTOR + V((0, -.12, -.10)), 58, ojo, .036, SELVA),
             fiera('triceratops', 24, TRICE + V((0, -.42, .16)), 48, TRICE + V((.33, -.42, .06)), .062, SELVA, angulo=-6),
             fiera('velocirraptor', 60, RAPTOR + V((0, -.08, -.04)), 58, ojo, .036, cielo('2c1220 44182a 621f30 802c36'), corona),
             hoguera('debil', noche='171420 211a26 33222a 442a2c'), hoguera('apagada', 1, '14131a 1b1a22 23222b 2c2b34'),
             fiera('pterodactilo', 33, PTERO + V((0, -.12, .10)), 66, PTERO + V((.105, -.09, .06)), .05, SELVA, respira='caminar', pasos=(3, 4, 5, 4)),
             fiera('gallimimus', 50, GALLI + V((0, -.02, -.12)), 60, GALLI + V((.095, -.06, .05)), .044, SELVA),
             fiera('anquilosaurio', 25, ANQUI + V((0, -.42, .10)), 52, ANQUI + V((.394, -.525, .075)), .062, SELVA, angulo=4),
             fiera('paquicefalosaurio', 38, PAQUI + V((0, -.08, .06)), 58, PAQUI + V((.185, -.27, .015)), .055, SELVA)]
    R.guardar_png(os.path.join(AQUI, '..', 'interfaz', 'retratos_fieras.png'), np.concatenate(filas, 0))
    print('HECHO')
