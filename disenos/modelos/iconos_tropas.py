"""Dibuja las caras y los iconos de las tropas a partir de sus modelos.

    blender --background --factory-startup --python iconos_tropas.py

Crea en disenos/interfaz/ iconos_tropas.png (7 iconos de 32x32: el arma, o la cabeza de la montura) y retratos_tropas.png
(64x64: una fila por tropa y 8 fotogramas: 4 respirando, 1 parpadeo y 3 hablando). Los modelos no tienen ojos ni boca,
porque en el mapa no se verian: se anaden aqui.
"""
import math, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
import bpy, numpy as np
from mathutils import Matrix, Vector as V
import renderizar as R
from iconos_campamentos import fondo, actualizar

cielo = lambda t: [R.rgb(c) for c in t.split()]
# modelo: (pixeles por metro, donde cae el punto de los pies, giro, cielo)
CARAS = {
    'guerrero_maza_1': (62, (33, 120), 18, cielo('2b2024 3a2a2a 4c3630 5f4437')),
    'lancero_1': (62, (33, 120), 18, cielo('2b2024 422629 583031 6d3d38')),
    'arquero_1': (62, (33, 120), 18, cielo('1c2430 26343f 334a56 44606b')),
    'hechicero_1': (52, (33, 118), 18, cielo('1f1a2c 2b233e 3a3052 4c4068')),
    'jinete_mamut_1': (20, (32, 85), 12, cielo('26303a 354650 4a6068 667d80')),
    'guardian_hueso_1': (59, (28, 118), 4, cielo('352022 50322b 62422e 896241')),
    'jinete_raptor_1': (48, (42, 110), 24, cielo('352022 50322b 62422e 896241')),
}
PERSONA = V((0, 0, 0)); MONTADOS = {'jinete_raptor_1': V((0, -.10, .58)), 'jinete_mamut_1': V((0, -.22, 2.0))}      # lo que se mueve la cabeza del jinete respecto a la de los demas
MONTURA = ('cabeza', 'trompa0', 'trompa1')


def material(nombre, paleta, brillo):
    m = bpy.data.materials.new(nombre); m['paleta'], m['brillo'] = paleta, brillo; return m


def pegar(arm, hueso, c, radios, mat):
    if hueso == 'jcabeza' and 'proporcion_jinete' in arm:
        asiento = V(arm['asiento'])
        c = asiento + (V(c) - asiento) * arm['proporcion_jinete']
        radios = V(radios) * arm['proporcion_jinete']
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1); o = bpy.context.object
    for v in o.data.vertices: v.co = V(c) + V([a * b for a, b in zip(v.co, radios)])
    o.data.materials.append(mat); o.vertex_groups.new(name=hueso).add(range(len(o.data.vertices)), 1, 'REPLACE')
    o.modifiers.new('esqueleto', 'ARMATURE').object = arm; o.parent = arm; return o


def preparar(nombre, lado, escala, apoyo, angulo):
    R.PIXELES_POR_METRO = escala
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = R.preparar_escena((lado, lado), apoyo, angulo)
    objetos = R.cargar(os.path.join(AQUI, nombre + '.blend'))
    return e, next(o for o in objetos if o.type == 'MESH'), next(o for o in objetos if o.type == 'ARMATURE')


def ojos_mamut(arm, blanco, negro):
    ojos = []
    for s in (-1, 1):
        c = V((0, -1.10, 1.98)) + V((.33 * s, -.71, .12))
        ojos += [pegar(arm, 'cabeza', c, (.085, .05, .075), blanco), pegar(arm, 'cabeza', c + V((0, -.05, 0)), (.045, .03, .06), negro)]
    return ojos


ARCO = ('maza', 'flecha', 'pala_d', 'pala_i', 'cuerda_d', 'cuerda_i')


def mostrar_arco(arm):
    # Acercar el arco al rostro para que entre en el recorte de 64 pixeles. Las palas y la cuerda van con el.
    giro = Matrix.Rotation(math.radians(-55), 4, 'Z') @ Matrix.Rotation(math.radians(90), 4, 'X')
    huesos = arm.pose.bones; lleva = Matrix.Translation((-.39, -.36, 1.27)) @ giro @ huesos['maza'].matrix.inverted()
    for h, donde in {h: lleva @ huesos[h].matrix for h in ARCO}.items():
        huesos[h].matrix = donde
    bpy.context.view_layer.update()


RETOQUES = {'arquero_1': mostrar_arco}
EXTRAS = {}                                        # piezas que solo salen en el retrato


def foto(mats):
    R.capa(mats, 'id'); ident = R.renderizar()
    R.capa(mats, 'luz'); return R.acabados(ident, R.renderizar(), True, True)[0]


def cara(nombre):
    escala, apoyo, giro, fondo_de = CARAS[nombre]
    e, cuerpo, arm = preparar(nombre, 64, escala, apoyo, 2 if nombre in MONTADOS else 10)
    arm.rotation_euler.z = -math.radians(giro)
    ad, accion = arm.animation_data, bpy.data.actions['reposo']
    montado = nombre in MONTADOS; m, hueso = (MONTADOS[nombre], 'jcabeza') if montado else (PERSONA, 'cabeza')
    blanco, negro = material('blanco', 'hueso', 1.0), material('negro', 'pelo', 0.0)
    ojos = []
    for s in (-1, 1):
        ojos.append(pegar(arm, hueso, m + V((.062 * s, -.258, 1.632)), (.034, .022, .021), blanco))
        ojos.append(pegar(arm, hueso, m + V((.058 * s, -.279, 1.632)), (.015, .012, .019), negro))
    if 'mamut' in nombre: ojos += ojos_mamut(arm, blanco, negro)
    pegar(arm, hueso, m + V((0, -.280, 1.530)), (.066, .025, .030), material('labios', 'piel', .5))
    bocas = [pegar(arm, hueso, m + V((0, -.296, 1.528)), (.046, .025, alto), negro) for alto in (.009, .022, .034)]
    if nombre in EXTRAS: EXTRAS[nombre](arm)
    mats = R.preparar_materiales([o for o in bpy.context.scene.collection.objects if o.type == 'MESH'])
    base, fotos = fondo(64, 99, fondo_de), []
    for k, (ojo, boca) in enumerate([(1, 0)] * 4 + [(0, 0), (1, 1), (1, 2), (1, 1)]):
        ad.action = accion; ad.action_slot = accion.slots[0]; e.frame_set(k if k < 4 else 0)
        ad.action = None      # la postura ya esta puesta: asi se puede retocar
        for o in ojos: o.hide_render = not ojo
        if nombre in RETOQUES: RETOQUES[nombre](arm)
        for i, o in enumerate(bocas): o.hide_render = i != boca
        f = foto(mats); fotos.append(np.where(f[..., 3:] > 0, f, base))
    return np.concatenate(fotos, 1)


def icono(nombre):
    """Solo el arma, en diagonal; del jinete, la cabeza del mamut de frente."""
    mamut = 'mamut' in nombre
    grupos = ('cabeza','boca') if 'raptor' in nombre else ('escudo',) if nombre == 'guardian_hueso_1' else MONTURA if mamut else ARCO + ('cristal',)
    e, o, arm = preparar(nombre, 32, 20, (16, 16), 0)
    nums = {g.index for g in o.vertex_groups if g.name in grupos}
    fuera = [v.index for v in o.data.vertices if not any(g.group in nums for g in v.groups)]
    import bmesh
    b = bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); bmesh.ops.delete(b, geom=[b.verts[i] for i in fuera], context='VERTS'); b.to_mesh(o.data); b.free()
    piezas = [o] + (ojos_mamut(arm, material('blanco', 'hueso', 1.0), material('negro', 'pelo', 0.0)) if mamut else [])
    bpy.ops.object.select_all(action='DESELECT')
    for q in piezas: q.modifiers.clear(); q.select_set(True)
    bpy.context.view_layer.objects.active = o
    if mamut: bpy.ops.object.join()
    o.parent = None; o.matrix_world = Matrix()
    ps = np.array([v.co for v in o.data.vertices]); c = V((ps.min(0) + ps.max(0)) / 2)
    if mamut: M, util = Matrix.Rotation(math.radians(-30), 4, 'X'), 29
    elif 'raptor' in nombre: M, util = Matrix.Rotation(math.radians(-60),4,'Z'), 29
    elif nombre == 'guardian_hueso_1': M, util = Matrix(), 29
    elif nombre == 'arquero_1':
        M, util = Matrix.Rotation(math.radians(-40), 4, 'Y') @ Matrix.Rotation(math.radians(90), 4, 'Z') @ Matrix.Rotation(math.radians(-90), 4, 'X'), 29
    else:      # apunta hacia arriba a la derecha; los palos largos se engordan para que se vean
        largo = ps[:, 1].ptp() if hasattr(ps, 'ptp') else np.ptp(ps[:, 1]); g = max(1, min(2.1, largo / .95))
        M, util = Matrix.Rotation(math.radians(45), 4, 'Y') @ Matrix.Rotation(math.radians(-90), 4, 'X') @ Matrix.Diagonal((g, 1, g, 1)), 29
    for v in o.data.vertices: v.co = M @ (v.co - c)
    ps = np.array([v.co for v in o.data.vertices]); c = V((ps.min(0) + ps.max(0)) / 2); esc = util / max(np.ptp(ps[:, 0]), np.ptp(ps[:, 2])) / 20
    for v in o.data.vertices: v.co = (v.co - c) * esc
    o.data.update()
    return foto(R.preparar_materiales([o]))


if __name__ == '__main__':
    salida = os.path.join(AQUI, '..', 'interfaz')
    for archivo, dibujar, eje in [('iconos_tropas.png', icono, 1), ('retratos_tropas.png', cara, 0)]:
        ruta = os.path.join(salida, archivo)
        if '--raptores' in sys.argv:
            actualizar(ruta, dibujar('jinete_raptor_1'), eje, 6)
            continue
        if '--guardianes' in sys.argv:
            actualizar(ruta, dibujar('guardian_hueso_1'), eje, 5)
            continue
        if '--solo-arquero' in sys.argv:
            # Conservar los dibujos de las otras tropas incluso si cambia el motor de render.
            im = bpy.data.images.load(ruta)
            im.colorspace_settings.name = 'Non-Color'
            w, h = im.size
            hoja = np.rint(np.array(im.pixels[:]).reshape(h, w, 4)[::-1] * 255).astype(np.uint8)
            np.split(hoja, len(CARAS), eje)[list(CARAS).index('arquero_1')][:] = dibujar('arquero_1')
        else:
            hoja = np.concatenate([dibujar(n) for n in CARAS], eje)
        R.guardar_png(ruta, hoja)
    print('HECHO')
