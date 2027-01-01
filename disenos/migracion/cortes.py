"""Mide si una parte del cuerpo atraviesa otra, con la malla de verdad y en todos los pasos.

    blender --background --factory-startup --python cortes.py -- guerrero_maza_1/guerrero_maza_1_anim.blend [malla] [accion,accion]

Hondo: cuantos cm entra como mucho un punto de la primera parte en la segunda. El pelo no cuenta.
Acaba en FALLOS: 0 si ninguno pasa de su TOPE.
"""
import bpy, sys
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector as V

CHOQUES = {'brazo izq-cara': ('brazo_i', 'cara'), 'brazo der-cara': ('brazo_d', 'cara'), 'maza-cara': ('maza', 'cara'),
           'maza-tronco': ('maza', 'tronco'), 'maza-manto': ('maza', 'manto'), 'maza-hombro der': ('maza', 'hombro'), 'maza-brazo izq': ('maza_sin_mango', 'brazo_i'), 'brazo izq-tronco': ('brazo_i', 'tronco'), 'brazo der-tronco': ('brazo_d', 'tronco')}
GRUPOS = {'hombro': ('hombro_d', 'brazo_d'), 'brazo_i': ('antebrazo_i', 'mano_i'), 'brazo_d': ('antebrazo_d', 'mano_d'), 'maza': ('arma',), 'cara': ('cabeza',), 'manto': ('pecho', 'hombro_d', 'hombro_i', 'columna', 'brazo_d'), 'tronco': ('pecho', 'columna', 'cadera')}
TOPE = {'maza-manto': 3, 'maza-hombro der': 4, 'brazo izq-tronco': 4, 'brazo izq-cara': 1.5}      # cm que se dejan pasar: la maza descansa en el manto y el brazo se aprieta contra la barriga; lo demas, 1

def preparar(o):
    nombres = [g.name for g in o.vertex_groups]; dueno = [nombres[max(v.groups, key=lambda g: g.weight).group] if v.groups else '' for v in o.data.vertices]
    o.data.calc_loop_triangles(); T = [(tuple(t.vertices), o.data.materials[t.material_index].name.lower()) for t in o.data.loop_triangles]
    p = {}
    for c, g in GRUPOS.items():
        solo = {'cara': 'piel', 'tronco': 'piel', 'hombro': 'piel', 'manto': 'manto'}.get(c); p[c] = [t for t, m in T if all(dueno[i] in g for i in t) and (not solo or solo == m)]
    return p
def puestos(o):
    x = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); z = np.empty(len(x.data.vertices) * 3, 'f'); x.data.vertices.foreach_get('co', z); z = z.reshape(-1, 3); return z
def arbol_de(z, caras): return BVHTree.FromPolygons([tuple(map(float, v)) for v in z], caras)
def dentro(arbol, v, tope=.12):
    """Cuanto entra un punto. Para estar dentro, un rayo tiene que chocar en casi todos los sentidos."""
    s, n, _, d = arbol.find_nearest(v, tope)
    if s is None or (v - s).dot(n) >= 0: return 0
    return d if sum(arbol.ray_cast(v, V(r))[0] is not None for r in ((1, .01, .02), (-1, .01, .02), (.01, 1, .02), (.01, -1, .02))) >= 3 else 0
def hondo(z, a, b, tope=.12):
    if not a or not b: return 0, None
    arbol = arbol_de(z, b); peor = 0, None
    caja = np.array([z[list(t)] for t in b]).reshape(-1, 3); lo, hi = caja.min(0), caja.max(0)
    ids = np.unique(np.array(a)); q = z[ids]; cerca = ids[((q > lo) & (q < hi)).all(1)]
    for i in cerca:
        peor = max(peor, (dentro(arbol, V(map(float, z[i])), tope), int(i)), key=lambda x: x[0])
    return peor

if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:]; bpy.ops.wm.open_mainfile(filepath=args[0]); nombre = args[1] if len(args) > 1 else 'guerrero_lod0'
    e = bpy.context.scene; arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); o = bpy.data.objects[nombre]; o.hide_set(False)
    print('MATERIALES', [m.name for m in o.data.materials]); P = preparar(o)
    arma = [v for v in P['maza']]; M0 = arm.data.bones['arma'].matrix_local.inverted(); P['maza_sin_mango'] = [t for t in arma if min((M0 @ o.data.vertices[i].co).y for i in t) > .25]
    print('CARAS', {k: len(v) for k, v in P.items()})
    mal = []
    for ac in sorted(bpy.data.actions, key=lambda a: a.name):
        if len(args) > 2 and ac.name not in args[2].split(','): continue
        ad = arm.animation_data; ad.action = ac; ad.action_slot = ac.slots[0]; r = {k: [] for k in CHOQUES}
        for f in range(int(ac.frame_range[1]) + 1):
            e.frame_set(f); z = puestos(o)
            for k, (a, b) in CHOQUES.items(): r[k].append(round(hondo(z, P[a], P[b])[0] * 100, 1))
        for k, x in r.items():
            if max(x) > 0: print('CORTE', ac.name, k, 'peor', max(x), 'cm en el paso', x.index(max(x)), '|', x)
            if max(x) > TOPE.get(k, 1): mal.append((ac.name, k, max(x)))
    print('FALLOS:', len(mal), mal); sys.exit(bool(mal))
