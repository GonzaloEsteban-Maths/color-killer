"""Herramientas comunes para modelar figuras con esqueleto. Las usan modelar_raptor.py, modelar_triceratops.py y modelar_edificios.py.

Todo mide en metros, pisa en z = 0 y mira hacia -Y. Cada pieza va pegada a un solo hueso y los huesos no tienen padre:
en cada fotograma se dice donde esta cada uno.
"""
import bpy, math, os, random
from mathutils import Matrix, Vector as V

FRENTE, ARRIBA = V((0, -1, 0)), V((0, 0, 1))
MATS, piezas, HUESOS, REPOSO = {}, [], {}, {}
arm = None

def empezar(materiales, semilla=4):
    """materiales: nombre -> (familia de paleta.json, relieve, grano[, brillo])."""
    random.seed(semilla)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    for nombre, (paleta, relieve, grano, *brillo) in materiales.items():
        m = bpy.data.materials.new(nombre); m['paleta'], m['relieve'], m['grano'] = paleta, float(relieve), float(grano)
        if brillo: m['brillo'] = float(brillo[0])
        MATS[nombre] = m

def marco(cabeza, direccion, ref):
    """Matriz de un hueso: el eje Y sigue la direccion y el Z mira hacia ref."""
    y = V(direccion).normalized(); ref = V(ref); z = ref - y * ref.dot(y)
    if z.length < 1e-4: z = V((1, 0, 0)) - y * y.x
    z.normalize(); x = y.cross(z); c = V(cabeza)
    return Matrix(((x.x, y.x, z.x, c.x), (x.y, y.y, z.y, c.y), (x.z, y.z, z.z, c.z), (0, 0, 0, 1)))

def esqueleto(huesos):
    """huesos: nombre -> (cabeza, direccion, referencia)."""
    global arm
    arm = bpy.data.objects.new('esqueleto', bpy.data.armatures.new('esqueleto'))
    bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for n, (c, d, r) in huesos.items():
        b = arm.data.edit_bones.new(n); b.head = V(c); b.tail = V(c) + V(d).normalized() * .3; b.align_roll(V(r)); REPOSO[n] = marco(c, d, r)
    bpy.ops.object.mode_set(mode='OBJECT')

# ---- Piezas ----
def acabar(o, mat, hueso, suave=True):
    o.data.materials.append(MATS[mat])
    for p in o.data.polygons: p.use_smooth = suave
    o.vertex_groups.new(name=hueso).add(range(len(o.data.vertices)), 1, 'REPLACE'); piezas.append(o); return o
def bola(c, radios, mat, hueso, giro=(0, 0, 0), detalle=3, rugoso=0, suave=True):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detalle, radius=1); o = bpy.context.object
    m = Matrix.Translation(V(c)) @ Matrix.Rotation(giro[2], 4, 'Z') @ Matrix.Rotation(giro[1], 4, 'Y') @ Matrix.Rotation(giro[0], 4, 'X') @ Matrix.Diagonal((*radios, 1))
    for v in o.data.vertices: v.co = m @ (v.co * (1 + random.uniform(-rugoso, rugoso)))
    return acabar(o, mat, hueso, suave)
def malla(pts, caras, mat, hueso, suave=True):
    d = bpy.data.meshes.new('malla'); d.from_pydata([tuple(p) for p in pts], [], caras); d.validate()
    o = bpy.data.objects.new('malla', d); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    return acabar(o, mat, hueso, suave)
def manguera(puntos, mat, hueso, lados=12, aplasta=1.0):
    """Tubo que pasa por varios puntos (posicion, radio). aplasta estrecha el ancho frente al alto."""
    pts, caras = [], []; ps = [(V(p), r) for p, r in puntos]
    for i, (p, r) in enumerate(ps):
        d = (ps[min(i + 1, len(ps) - 1)][0] - ps[max(i - 1, 0)][0]).normalized()
        x = d.cross(V((.02, .03, 1)) if abs(d.z) < .95 else V((0, 1, .05))).normalized(); z = x.cross(d)
        pts += [p + (x * math.cos(k * math.tau / lados) * aplasta + z * math.sin(k * math.tau / lados)) * r for k in range(lados)]
    for q in range(len(ps) - 1):
        caras += [(q * lados + k, q * lados + (k + 1) % lados, (q + 1) * lados + (k + 1) % lados, (q + 1) * lados + k) for k in range(lados)]
    caras += [tuple(range(lados)), tuple(range(len(pts) - lados, len(pts)))]
    return malla(pts, caras, mat, hueso)
def tubo(a, b, r1, r2, mat, hueso, lados=10): return manguera([(a, r1), (b, r2)], mat, hueso, lados)
def cuerno(puntos, r, mat, hueso, lados=8):
    """Colmillo, cuerno o garra: se afina por una curva de puntos."""
    n = len(puntos) - 1; return manguera([(p, r * (1 - i / n) ** .7 + .006) for i, p in enumerate(puntos)], mat, hueso, lados)

def unir(nombre):
    bpy.ops.object.select_all(action='DESELECT')
    for o in piezas: o.select_set(True)
    bpy.context.view_layer.objects.active = piezas[0]; bpy.ops.object.join()
    c = bpy.context.object; c.name = nombre
    c.modifiers.new('esqueleto', 'ARMATURE').object = arm; c.parent = arm; return c

# ---- Animacion ----
def doblar(a, b, l1, l2, polo):
    """Donde quedan la articulacion y el extremo de una pata que va de a hacia b."""
    a, b, polo = V(a), V(b), V(polo); d = b - a; largo = max(.05, min(d.length, (l1 + l2) * .999)); u = d.normalized()
    x = (l1 * l1 - l2 * l2 + largo * largo) / (2 * largo); alto = math.sqrt(max(0, l1 * l1 - x * x))
    lado = (polo - u * polo.dot(u)).normalized(); return a + u * x + lado * alto, a + u * largo
def accion(nombre):
    ad = arm.animation_data_create(); ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; ad.action = ac
def poner(k, P, todo=Matrix(), escalas={}):
    """P: matriz de cada hueso. todo: movimiento de la figura entera, para caer al morir."""
    for n in REPOSO:
        pb = arm.pose.bones[n]; pb.rotation_mode = 'QUATERNION'
        base = arm.data.bones[n].matrix_local.inverted() @ todo @ P.get(n, REPOSO[n])
        pb.location, pb.rotation_quaternion = base.to_translation(), base.to_quaternion(); pb.scale = escalas.get(n, (1, 1, 1))
        for c in ('location', 'rotation_quaternion', 'scale'): pb.keyframe_insert(c, frame=k)
def guardar(nombre, primera):
    ac = bpy.data.actions[primera]; arm.animation_data.action = ac; arm.animation_data.action_slot = ac.slots[0]
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), nombre + '.blend'), compress=True)
    print('HECHO', nombre, sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'), 'caras', [a.name for a in bpy.data.actions])
def paso_de(f, zancada, alto, apoyo=.5):
    """Avance (y) y altura de un pie en el momento f del ciclo: apoyado retrocede a ritmo fijo y luego vuelve por el aire."""
    f %= 1
    if f < apoyo: return -zancada + 2 * zancada * f / apoyo, 0
    t = (f - apoyo) / (1 - apoyo); return zancada - 2 * zancada * (t * t * (3 - 2 * t)), alto * math.sin(math.pi * t)
