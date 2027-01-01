"""Fase 2 de la migracion a 3D: esqueleto con jerarquia, comun a las tropas humanas.

    blender --background --factory-startup --python esqueleto_humano.py -- guerrero_maza_1

Lee <unidad>/<unidad>_3d.blend (fase 1), que no cambia, y crea <unidad>/<unidad>_esq.blend con las mismas mallas,
el esqueleto nuevo y las animaciones antiguas pasadas a el, pose a pose.

Antes cada hueso iba suelto y se colocaba por su cuenta. Ahora cuelgan unos de otros y solo giran; lo unico que se
desplaza es la cadera. codo_* y rodilla_* giran la mitad que su articulacion, para que no se encoja al doblar.
El arma cuelga de la mano derecha: su sitio no cambia, y son la mano y el brazo los que se adaptan al mango.
"""
import bpy, math, os, sys
import numpy as np
from mathutils import Matrix, Quaternion, Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
from huesos import giro, en, medio, torsion, doblar, bisagra
unidad = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.open_mainfile(filepath=os.path.join(AQUI, unidad, unidad + '_3d.blend'))
bpy.context.preferences.filepaths.save_version = 0
e = bpy.context.scene
viejo = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
mallas = [o for o in bpy.data.objects if o.type == 'MESH']
LADOS = {'d': -1, 'i': 1}
AGARRE = V((0, .09, 0))                  # por donde pasa el mango, desde la muneca
HOLGURA = math.radians(38)               # cuanto se puede ladear el mango dentro del puno antes de doblar la muneca
CODO_IZQUIERDO = V((.55, -.55, -.60))     # hacia donde va ese codo: antes se metia en la espalda
SEGUNDA_MANO = -.17                      # a que altura del mango agarra la izquierda

# ---- Huesos: los antiguos conservan su sitio; los nuevos se anaden entre medias ----
R0 = {b.name: b.matrix_local.copy() for b in viejo.data.bones}
CABEZA = {b.name: b.head_local.copy() for b in viejo.data.bones}; COLA = {b.name: b.tail_local.copy() for b in viejo.data.bones}
CUELLO, PECHO = CABEZA['cabeza'], V((0, -.012, 1.10))
H = {'raiz': (None, V((0, 0, 0)), V((0, -.25, 0)), None), 'cadera': ('raiz', CABEZA['cadera'], COLA['cadera'], 'cadera'),
     'columna': ('cadera', CABEZA['torso'], PECHO, None), 'pecho': ('columna', PECHO, V((0, -.03, 1.36)), None),
     'cuello': ('pecho', V((0, -.03, 1.36)), CUELLO, None), 'cabeza': ('cuello', CUELLO, COLA['cabeza'], 'cabeza')}
for l, s in LADOS.items():
    n = lambda q: q + '_' + l
    H[n('hombro')] = ('pecho', V((.07 * s, .01, 1.42)), CABEZA[n('brazo')], None)
    H[n('brazo')] = (n('hombro'), CABEZA[n('brazo')], CABEZA[n('antebrazo')], n('brazo'))
    H[n('codo')] = (n('brazo'), CABEZA[n('antebrazo')], CABEZA[n('antebrazo')] + V((0, .09, 0)), None)
    H[n('antebrazo')] = (n('brazo'), CABEZA[n('antebrazo')], CABEZA[n('mano')], n('antebrazo'))
    H[n('mano')] = (n('antebrazo'), CABEZA[n('mano')], COLA[n('mano')], n('mano'))
    H[n('muslo')] = ('cadera', CABEZA[n('muslo')], CABEZA[n('pierna')], n('muslo'))
    H[n('rodilla')] = (n('muslo'), CABEZA[n('pierna')], CABEZA[n('pierna')] + V((0, -.09, 0)), None)
    H[n('pierna')] = (n('muslo'), CABEZA[n('pierna')], CABEZA[n('pie')], n('pierna'))
    H[n('pie')] = (n('pierna'), CABEZA[n('pie')], COLA[n('pie')], n('pie'))
H['arma'] = ('mano_d', CABEZA['maza'], COLA['maza'], 'maza')

sobran = set(R0) - {q[3] for q in H.values()} - {'torso'}
assert not sobran, f'Huesos sin sitio en el esqueleto comun (arco, cristal, escudo...): {sobran}. Hay que anadirlos antes de seguir'

# ---- Poses antiguas: cuanto se mueve cada hueso desde el reposo del modelo ----
acciones = {a.name: [int(q) for q in a.frame_range] for a in bpy.data.actions}
def poner(accion, k):
    ad = viejo.animation_data_create(); ad.action = bpy.data.actions[accion]; ad.action_slot = ad.action.slots[0]
    e.frame_set(int(k), subframe=k - int(k))
    return {b.name: b.matrix @ R0[b.name].inverted() for b in viejo.pose.bones}
poses = {a: [poner(a, k) for k in range(i, j + 1)] for a, (i, j) in acciones.items()}
juntas = lambda T: [(T['antebrazo_' + l] @ CABEZA['mano_' + l] - T['mano_' + l] @ CABEZA['mano_' + l]).length for l in LADOS] + \
                   [(T['pierna_' + l] @ CABEZA['pie_' + l] - T['pie_' + l] @ CABEZA['pie_' + l]).length for l in LADOS] + \
                   [(T['brazo_' + l] @ CABEZA['antebrazo_' + l] - T['antebrazo_' + l] @ CABEZA['antebrazo_' + l]).length for l in LADOS]
sueltas = max(max(juntas(T)) for q in poses.values() for T in q)
entre = max(max(juntas(poner(a, k + .5))) for a, (i, j) in acciones.items() for k in range(i, j))
print(f'ANTIGUO separacion maxima de articulaciones: {sueltas * 100:.2f} cm en las poses, {entre * 100:.2f} cm entre poses')


# ---- De cada pose antigua a la nueva ----
fallos = []

def pasar(T, donde):
    N = {'raiz': Matrix.Identity(4), 'cadera': T['cadera'], 'cabeza': T['cabeza'], 'arma': T['maza']}
    # La columna sigue la inclinacion del torso y reparte la torsion con el pecho; el cuello, con la cabeza
    Rc, Rt = giro(T['cadera']), giro(T['torso']); eje = (PECHO - CABEZA['torso']).normalized()
    media = Quaternion().slerp(torsion(Rc.inverted() @ Rt, eje), .5)
    N['columna'] = en(Rt @ media.to_matrix().inverted(), CABEZA['torso'], T['torso'] @ CABEZA['torso']); N['pecho'] = T['torso']
    eje = (CUELLO - H['cuello'][1]).normalized()
    N['cuello'] = en(Rt @ Quaternion().slerp(torsion(Rt.inverted() @ giro(T['cabeza']), eje), .5).to_matrix(), H['cuello'][1], T['torso'] @ H['cuello'][1])
    mango = (giro(T['maza']) @ (COLA['maza'] - CABEZA['maza'])).normalized(); puno = T['maza'] @ CABEZA['maza']
    for l in LADOS:
        B, A, M = 'brazo_' + l, 'antebrazo_' + l, 'mano_' + l
        N['hombro_' + l] = T['torso']; h, c, m = T['torso'] @ CABEZA[B], T[B] @ CABEZA[A], T[A] @ CABEZA[M]
        l1, l2 = (CABEZA[A] - CABEZA[B]).length, (CABEZA[M] - CABEZA[A]).length
        a_mano = (m - puno - mango * (m - puno).dot(mango)).length                 # la izquierda solo agarra si ya iba al mango
        agarra = l == 'd' or (a_mano < .16 and (m - puno).length < .36); Rm = giro(T[M])
        giro_h = Matrix.Identity(3)
        if agarra:
            G = puno + mango * (0 if l == 'd' else SEGUNDA_MANO); c0 = c if l == 'd' else h + giro(T['torso']) @ CODO_IZQUIERDO; pulgar = (giro(T[M]) @ R0[M].to_3x3()).col[2]
            for _ in range(25):
                f = (m - c).normalized(); cruz = mango - f * f.dot(mango); cruz = cruz.normalized() if cruz.length > .05 else pulgar
                falta = cruz.angle(mango); g = mango.slerp(cruz, min(1, HOLGURA / falta)) if falta > 1e-4 else mango
                y = (f - g * g.dot(f)).normalized(); x = y.cross(g)
                Rm = Matrix((x, y, g)).transposed() @ R0[M].to_3x3().inverted()
                meta = G - (Rm @ R0[M].to_3x3()) @ AGARRE; lejos = (meta - h).length - (l1 + l2) * .985
                if lejos > 0:                                  # no llega: adelanta el hombro girando la clavicula
                    k0 = T['torso'] @ H['hombro_' + l][1]; clav = h - k0; nuevo = k0 + (clav + (meta - h).normalized() * lejos * 1.1).normalized() * clav.length
                    giro_h = (h - k0).rotation_difference(nuevo - k0).to_matrix() @ giro_h; h = nuevo
                c, m = doblar(h, meta, l1, l2, c0)
            N['hombro_' + l] = en(giro_h @ giro(T['torso']), H['hombro_' + l][1], T['torso'] @ H['hombro_' + l][1])
            fallos.append(((m + (Rm @ R0[M].to_3x3()) @ AGARRE - G).length, math.degrees(y.angle(f)), l, donde))
        Rb, Ra = bisagra(CABEZA[B], CABEZA[A], CABEZA[M], h, c, m)
        u = (CABEZA[M] - CABEZA[A]).normalized(); Ra2 = Ra @ Quaternion().slerp(torsion(Ra.inverted() @ Rm, u), .5).to_matrix()
        N[B], N[A], N[M] = en(Rb, CABEZA[B], h), en(Ra2, CABEZA[A], c), en(Rm, CABEZA[M], m); N['codo_' + l] = en(medio(Rb, Ra), CABEZA[A], c)
        for q in ('muslo_', 'pierna_', 'pie_'): N[q + l] = T[q + l]
        N['rodilla_' + l] = en(medio(giro(T['muslo_' + l]), giro(T['pierna_' + l])), CABEZA['pierna_' + l], T['pierna_' + l] @ CABEZA['pierna_' + l])
    return N
nuevas = {a: [pasar(T, f'{a}:{k}') for k, T in enumerate(q)] for a, q in poses.items()}

# ---- Esqueleto nuevo ----
arm = bpy.data.objects.new('esqueleto_humano', bpy.data.armatures.new('esqueleto_humano')); e.collection.objects.link(arm)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for n, (padre, cab, cola, igual) in H.items():
    b = arm.data.edit_bones.new(n); b.head, b.tail = cab, cola
    b.align_roll(R0[igual].to_3x3().col[2] if igual else V((0, -1, 0)) if abs((cola - cab).normalized().y) < .9 else V((0, 0, 1)))
    if padre: b.parent = arm.data.edit_bones[padre]
bpy.ops.object.mode_set(mode='OBJECT')
REP = {b.name: b.matrix_local.copy() for b in arm.data.bones}

# ---- Pesos ----
paso = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
def pesar(o):
    me = o.data; nv = len(me.vertices); P = np.array([v.co for v in me.vertices]); x, y, z = P.T
    w = {n: np.zeros(nv) for n in H}; antes = {g.index: g.name for g in o.vertex_groups}; viejos = {n: np.zeros(nv) for n in R0}
    for v in me.vertices:
        for g in v.groups: viejos[antes[g.group]][v.index] = g.weight
    mat = np.zeros(nv, int)
    for f in me.polygons: mat[list(f.vertices)] = f.material_index
    es = lambda *q: np.isin(mat, [i for i, m in enumerate(me.materials) if m.name in q]); piel, manto, tela = es('piel'), es('manto'), es('cuero')
    for n in viejos:
        if n in w: w[n] += viejos[n]
    w['arma'] = viejos['maza']; t = viejos['torso'].copy()
    cuello = t * piel * paso(1.40, 1.50, z) * (1 - paso(.12, .19, np.abs(x))); w['cuello'] = cuello; t -= cuello
    arriba = paso(1.02, 1.18, z); arriba[~piel] = 1; w['columna'] = t * (1 - arriba); t = t * arriba          # los adornos van enteros con el pecho
    for l, s in LADOS.items():
        q = t * (piel | manto) * paso(.10, .30, x * s) * paso(1.28, 1.42, z) * .8; w['hombro_' + l] += q; w['pecho'] -= q
    w['pecho'] += t
    for l, s in LADOS.items():
        for junta, arr, aba, fin, a, b in (('codo', 'brazo', 'antebrazo', 'mano', .015, .095), ('rodilla', 'muslo', 'pierna', 'pie', .02, .12)):
            c = CABEZA[f'{aba}_{l}']; u1, u2 = (CABEZA[f'{arr}_{l}'] - c).normalized(), (CABEZA[f'{fin}_{l}'] - c).normalized(); D = P - np.array(c)
            k = (1 - paso(a, b, np.maximum(D @ np.array(u1), D @ np.array(u2)))) * piel
            for n in (arr, aba): q = w[f'{n}_{l}'] * k; w[f'{junta}_{l}'] += q; w[f'{n}_{l}'] -= q
        # El manto acompana un poco al brazo, y el bajo del taparrabos a los muslos
        q = manto * w['hombro_' + l] * .45 * paso(.24, .40, x * s); w['brazo_' + l] += q; w['hombro_' + l] -= q
        q = tela * w['cadera'] * .5 * paso(.80, .56, z) * paso(-.05, .09, x * s); w['muslo_' + l] += q; w['cadera'] -= q
    W = np.stack([np.maximum(w[n], 0) for n in H], 1); np.put_along_axis(W, np.argsort(W, 1, kind='stable')[:, :-4], 0, 1); W[W < .01] = 0
    assert ((W > 0).sum(1) <= 4).all(), o.name
    assert (W.sum(1) > 0).all(), o.name; W /= W.sum(1, keepdims=True)
    o.vertex_groups.clear()
    for j, n in enumerate(H):
        usados = np.nonzero(W[:, j])[0]
        if len(usados):
            g = o.vertex_groups.new(name=n)
            for i in usados: g.add([int(i)], float(W[i, j]), 'REPLACE')
    o.parent = arm; next(m for m in o.modifiers if m.type == 'ARMATURE').object = arm
for o in mallas: pesar(o)

# ---- Animaciones ----
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
bpy.data.objects.remove(viejo)
desvio, peor, giros = 0, '', []
for nombre, lista in nuevas.items():
    ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; arm.animation_data_create().action = ac; ultimo = {}
    for k, N in enumerate(lista):
        for n, (padre, *_) in H.items():
            pb = arm.pose.bones[n]; pb.rotation_mode = 'QUATERNION'; M = N[n] @ REP[n]
            base = (REP[padre].inverted() @ REP[n]).inverted() @ (N[padre] @ REP[padre]).inverted() @ M if padre else REP[n].inverted() @ M
            q = base.to_quaternion(); q = -q if n in ultimo and q.dot(ultimo[n]) < 0 else q
            if n in ultimo: giros.append((round(math.degrees(2 * math.acos(min(1, q.dot(ultimo[n]))))), n, nombre, k))
            ultimo[n] = q; pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=k)
            if n == 'cadera': pb.location = base.to_translation(); pb.keyframe_insert('location', frame=k)
            elif base.to_translation().length > desvio: desvio, peor = base.to_translation().length, f'{n} en {nombre} {k}'
e.frame_set(0)
print(f'NUEVO {len(H)} huesos; lo que se pierde por no desplazar huesos: {desvio * 100:.2f} cm ({peor})')
print('GIROS mayores entre dos poses seguidas (grados):', sorted(giros, reverse=True)[:8])
error = 0
for nombre, lista in nuevas.items():
    ad = arm.animation_data; ad.action = bpy.data.actions[nombre]; ad.action_slot = ad.action.slots[0]
    for k, N in enumerate(lista):
        e.frame_set(k); error = max(error, *((arm.pose.bones[n].matrix.translation - (N[n] @ REP[n]).translation).length for n in H))
print(f'POSES error maximo de un hueso: {error * 100:.3f} cm')
abre = 0                                 # lo mismo que se midio en el antiguo, tambien entre poses
for nombre, lista in nuevas.items():
    ad = arm.animation_data; ad.action = bpy.data.actions[nombre]; ad.action_slot = ad.action.slots[0]
    for k in range(2 * len(lista) - 1):
        e.frame_set(k // 2, subframe=k % 2 / 2); J = {b.name: b.matrix @ REP[b.name].inverted() for b in arm.pose.bones}
        abre = max(abre, *((J[padre] @ cab - J[n] @ cab).length for n, (padre, cab, *_) in H.items() if padre not in (None, 'raiz')))
print(f'NUEVO separacion maxima de articulaciones, tambien entre poses: {abre * 100:.3f} cm')
assert max(desvio, error, abre) < .001, 'el esqueleto nuevo no reproduce las poses'
assert max(f[0] for f in fallos) < .01, 'una mano no llega al mango'
for l in LADOS:
    q = [f for f in fallos if f[2] == l]
    if q: print(f'AGARRE mano_{l}: {len(q)} poses, hueco maximo {max(f[0] for f in q) * 100:.2f} cm, muneca doblada hasta {max(f[1] for f in q):.0f} grados', [f[3] for f in q] if l == 'i' else '')
ad = arm.animation_data; ad.action = bpy.data.actions['reposo']; ad.action_slot = ad.action.slots[0]
destino = os.path.join(AQUI, unidad, unidad + '_esq.blend'); bpy.ops.wm.save_as_mainfile(filepath=destino, compress=True); print('HECHO', destino)
