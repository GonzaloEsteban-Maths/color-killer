"""Anima dinosaurios de dos patas de Meshy: Idle, Run, Attack y Death.

Se usa con Blender 5.3, sin abrir su ventana:
  blender -b --factory-startup -P .claude/skills/animar-esqueletos/scripts/animar_dinosaurios.py -- CUAL carpeta_de_salida [modelo.glb] [fotos]

CUAL es ANIMAL_meshy, con el animal en FICHAS, o raptor_propio:
  raptor_propio      el raptor rojo con un esqueleto hecho aqui desde cero
  raptor_meshy       el raptor rojo con el esqueleto de Meshy, mas mandibula (pide su .glb)
  gallimimus_meshy   el gallimimus con el esqueleto de Meshy, mas mandibula (pide su .glb)
El .glb se descarga de Meshy, del modelo que lleva el icono de animacion.
Para anadir un dinosaurio de dos patas basta con escribir su ficha en FICHAS.

Deja CUAL.fbx y CUAL.blend. Con "fotos" dibuja ademas fotogramas de perfil, de frente y desde
arriba. El animal mira hacia -Y en Blender, que es +Z en Unity. Las animaciones son las mismas
para todos: se reparten entre los huesos que tenga cada uno y se ajustan al largo de sus patas.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
MODELOS = os.path.join(AQUI, "..", "..", "..", "..", "unity", "Assets", "Modelos")
FPS = 30
ARGS = sys.argv[sys.argv.index("--") + 1:]
CUAL = ARGS[0]
SALIDA = os.path.abspath(ARGS[1])
GLB = next((a for a in ARGS if a.endswith(".glb")), None)
FOTOS = "fotos" in ARGS
ANIMAL = CUAL.split("_")[0]
MODELO = os.path.join(MODELOS, ANIMAL)
V = Vector
LADOS = ("L", "R")   # L es la izquierda del animal: +X


# ---------------------------------------------------------------- fichas
# Todo lo propio de cada animal. Los datos se sacan con inspeccionar_modelo.py.
#   largo    metros de la nariz a la cola, los mismos que en EscenaPrueba.cs
#   huesos   numero del hueso de Meshy (Bone_005 es 5) y como se llama aqui
#   boca     labios: puntos (y, z) de la linea de la boca, del morro a la comisura, en metros y ya a escala
#            atras / delante: y donde la mandibula empieza a moverse y donde se mueve del todo
#            piso: por debajo de esta z no es cabeza (evita enganchar las garras de las manos)
#            cerrada: el modelo no tiene boca por dentro y hay que cortarla
#            abre / cierra: cuanto sigue la mandibula a la animacion, de 0 a 1
def p(px, py, x=0.0):
    """Punto medido sobre la foto de perfil de 1500x1125 (0,0007 unidades por pixel)."""
    return V((x, (px - 750) * .0007 * 4, ((562 - py) * .0007 + .3694) * 4))


def _mano(l, *n): return dict(zip(n, [f"{x}.{l}" for x in (
    "clavicula", "brazo", "antebrazo", "mano", "dedo_a1", "dedo_a2", "dedo_b1", "dedo_b2", "dedo_c1", "dedo_c2",
    "dedo_d1", "dedo_d2")]))
def _pie(l, *n): return dict(zip(n, [f"{x}.{l}" for x in (
    "muslo", "espinilla", "metatarso", "pie", "dedos", "dedo_pie_a1", "dedo_pie_a2", "dedo_pie_b1", "dedo_pie_b2",
    "espolon_1", "espolon_2", "talon_1", "talon_2")]))


def _g(v): return v * 5.5 / 2.702     # medidas tomadas sobre el .glb del gallimimus


FICHAS = {
    "raptor": dict(
        largo=4.0,
        boca=dict(labios=[p(50, 285), p(180, 240), p(285, 218)], atras=p(300, 0).y, delante=p(235, 0).y,
                  piso=p(0, 360).z, cerrada=False, abre=1, cierra=1),
        huesos={0: "cadera", 2: "columna_1", 1: "pecho", 28: "cuello_1", 27: "cuello_2", 26: "cuello_3",
               25: "cuello_4", 24: "cabeza", 23: "hocico",
               **{14 - i: f"cola_{i + 1}" for i in range(6)},
               **_mano("R", 18, 17, 16, 15, 38, 37, 40, 39, 42, 41),
               **_mano("L", 22, 21, 20, 19, 44, 43, 46, 45, 48, 47),
               **_pie("R", 5, 4, 3, 30, 29, 50, 49, 52, 51, 54, 53, 32, 31),
               **_pie("L", 8, 7, 6, 34, 33, 56, 55, 58, 57, 60, 59, 36, 35)}),
    "gallimimus": dict(
        largo=5.5,
        boca=dict(labios=[V((0, _g(y), _g(z))) for y, z in (
            (-1.35, 1.616), (-1.26, 1.630), (-1.20, 1.655), (-1.16, 1.6775), (-1.095, 1.680), (-1.045, 1.691))],
            atras=_g(-1.03), delante=_g(-1.10), piso=_g(1.5), cerrada=True, abre=.45, cierra=0),
        huesos={0: "cadera", 3: "columna_1", 2: "columna_2", 1: "pecho", 32: "cuello_1", 31: "cuello_2",
                   30: "cuello_3", 29: "cuello_4", 28: "cabeza",
                   **{9 - i: f"cola_{i + 1}" for i in range(6)},
                   **_mano("L", 23, 22, 21, 20, 34, 33, 36, 35, 38, 37, 40, 39),
                   **_mano("R", 27, 26, 25, 24, 42, 41, 44, 43, 46, 45),
                   14: "muslo.L", 13: "espinilla.L", 12: "metatarso.L", 11: "dedos.L", 10: "puntas.L",
                   19: "muslo.R", 18: "espinilla.R", 17: "metatarso.R", 16: "dedos.R", 15: "puntas.R"}),
}
if ANIMAL not in FICHAS:
    sys.exit(f"No hay ficha de «{ANIMAL}». Hay: {', '.join(FICHAS)}")
FICHA = FICHAS[ANIMAL]
LARGO, BOCA = FICHA["largo"], FICHA["boca"]


# ---------------------------------------------------------------- modelo
def cargar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(MODELO, ANIMAL + ".fbx"))
    bpy.context.scene.render.fps = FPS      # despues de importar: el FBX trae los suyos
    malla = bpy.data.objects["model"]
    malla.name = malla.data.name = "raptor"
    xs = [(malla.matrix_world @ v.co).x for v in malla.data.vertices]
    zs = [(malla.matrix_world @ v.co).z for v in malla.data.vertices]
    esc = LARGO / (max(xs) - min(xs))
    m = (Matrix.Scale(esc, 4) @ Matrix.Translation((0, 0, -min(zs)))
         @ Matrix.Rotation(math.pi / 2, 4, "Z") @ malla.matrix_world)
    malla.data.transform(m)
    malla.matrix_world = Matrix()
    bpy.context.view_layer.objects.active = malla
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
    if "sharp_edge" in malla.data.attributes:     # liso, como lo da Meshy en su .glb
        malla.data.attributes.remove(malla.data.attributes["sharp_edge"])
    for c in malla.data.polygons:
        c.use_smooth = True
    pintar(malla)
    return malla


def pintar(malla):
    mat = bpy.data.materials.new(ANIMAL)
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(MODELO, ANIMAL + ".png"))
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs[0])
    mat.node_tree.nodes.active = tex
    malla.data.materials.clear()
    malla.data.materials.append(mat)


# ---------------------------------------------------------------- esqueleto
CENTRO = [  # nombre, padre, cabeza, punta
    ("cadera", "raiz", p(745, 520), p(660, 500)),
    ("columna", "cadera", p(660, 500), p(540, 465)),
    ("pecho", "columna", p(540, 465), p(410, 425)),
    ("cuello_1", "pecho", p(410, 425), p(352, 325)),
    ("cuello_2", "cuello_1", p(352, 325), p(322, 205)),
    ("cabeza", "cuello_2", p(322, 205), p(45, 205)),
    ("mandibula", "cabeza", p(280, 228), p(80, 312)),
    ("cola_1", "cadera", p(800, 535), p(930, 560)),
    ("cola_2", "cola_1", p(930, 560), p(1060, 553)),
    ("cola_3", "cola_2", p(1060, 553), p(1190, 535)),
    ("cola_4", "cola_3", p(1190, 535), p(1320, 510)),
    ("cola_5", "cola_4", p(1320, 510), p(1460, 517)),
]
PATA = [("muslo", p(690, 530)), ("espinilla", p(603, 738)), ("metatarso", p(725, 890)),
        ("dedos", p(660, 1040)), (None, p(525, 1080))]
BRAZO = [("brazo", p(400, 515)), ("antebrazo", p(432, 642)), ("mano", p(288, 695)),
         (None, p(262, 800))]
ANCHO = {"muslo": .36, "brazo": .29}   # articulaciones metidas en el cuerpo


def crear_esqueleto(malla):
    co = np.array([v.co for v in malla.data.vertices])

    def lateral(q, lado, radio=.11):
        s = 1 if lado == "L" else -1
        c = co[(co[:, 0] * s > .1) & (np.hypot(co[:, 1] - q.y, co[:, 2] - q.z) < radio)]
        return float((c[:, 0].min() + c[:, 0].max()) / 2)

    arm = bpy.data.armatures.new("esqueleto")
    ob = bpy.data.objects.new("raptor_esqueleto", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.edit_bones

    def hueso(n, padre, a, b):
        h = eb.new(n)
        h.head, h.tail = a, b
        if padre:
            h.parent = eb[padre]
            h.use_connect = False
        # Eje X del hueso hacia la izquierda del animal: doblar siempre es girar en X.
        y = (b - a).normalized()
        h.align_roll(V((1, 0, 0)).cross(y))
        return h

    hueso("raiz", None, V((0, 0, 0)), V((0, -.5, 0))).use_deform = False
    for n, padre, a, b in CENTRO:
        hueso(n, padre, a, b)
    for lado in LADOS:
        s = 1 if lado == "L" else -1
        for cadena, padre in ((PATA, "cadera"), (BRAZO, "pecho")):
            pts = []
            for n, q in cadena:
                x = s * ANCHO[n] if n in ANCHO else lateral(q, lado)
                pts.append(V((x, q.y, q.z)))
            for i in range(len(cadena) - 1):
                n = f"{cadena[i][0]}.{lado}"
                hueso(n, padre, pts[i], pts[i + 1])
                padre = n
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def repartir_pesos(malla, esq):
    bpy.ops.object.select_all(action="DESELECT")
    malla.select_set(True)
    esq.select_set(True)
    bpy.context.view_layer.objects.active = esq
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    nombres = [b.name for b in esq.data.bones]
    idx = {n: i for i, n in enumerate(nombres)}
    me = malla.data
    n = len(me.vertices)
    w = np.zeros((n, len(nombres)))
    gr = {g.index: g.name for g in malla.vertex_groups}
    for v in me.vertices:
        for g in v.groups:
            w[v.index, idx[gr[g.group]]] = g.weight
    co = np.array([v.co for v in me.vertices])

    pieza, cuerpo = piezas_sueltas(me)
    print("PESOS sin repartir en el cuerpo:", int((w[cuerpo].sum(1) < 1e-4).sum()))

    # Un hueso de un lado no mueve nada del otro lado, ni un brazo la pata.
    for nombre, i in idx.items():
        if nombre.endswith(".L"):
            w[:, i] *= rampa(co[:, 0], -.02, .10)
        elif nombre.endswith(".R"):
            w[:, i] *= rampa(-co[:, 0], -.02, .10)

    # Cabeza y mandibula se separan por la linea de la boca.
    cab = idx["cabeza"]
    zona = (co[:, 1] < p(335, 0).y) & (co[:, 2] > p(0, 300).z)
    lejos = rampa(-co[:, 1], -p(325, 0).y, -p(265, 0).y)   # de cuello a cabeza
    w[:, cab] += w[:, idx["mandibula"]]
    w[:, idx["mandibula"]] = 0
    w[zona] *= (1 - lejos[zona])[:, None]
    w[zona, cab] += 1 - w[zona].sum(1)
    separar_mandibula(w, idx["mandibula"], co)

    # Los espolones van con el metatarso, no con los dedos.
    for lado in LADOS:
        d, m = idx["dedos." + lado], idx["metatarso." + lado]
        esp = (co[:, 2] > p(0, 1022).z) & (co[:, 1] < p(660, 0).y)
        w[esp, m] += w[esp, d]
        w[esp, d] = 0

    w[w < .02] = 0
    pegar_piezas(w, co, pieza, cuerpo)
    return (*guardar_pesos(malla, nombres, w), co)


def separar_mandibula(w, man, co):
    b = BOCA
    linea = np.interp(co[:, 1], [q.y for q in b["labios"]], [q.z for q in b["labios"]])
    baja = (co[:, 2] < linea) * (co[:, 2] > b["piso"]) * rampa(-co[:, 1], -b["atras"], -b["delante"])
    w *= (1 - baja)[:, None]
    w[:, man] += baja


def cortar_boca(malla):
    """Si la boca viene cerrada y maciza, la corta por los labios y pinta de oscuro el interior.

    Entre los dos cortes queda una tira finisima: cerrada no se ve y al abrir hace de boca.
    """
    me, labios = malla.data, BOCA["labios"]
    piso, e = BOCA["piso"], .002
    bm = bmesh.new()
    bm.from_mesh(me)

    def corta(donde, co, no):
        caras = [f for f in bm.faces if donde(f.calc_center_median())]
        geom = list({x for f in caras for x in (*f.verts, *f.edges)}) + caras
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=co, plane_no=no)

    fin = labios[-1].y + .1
    for q in labios:
        corta(lambda c: c.y < fin and c.z > piso, V((0, q.y, 0)), V((0, 1, 0)))
    for a, b in zip(labios, labios[1:]):
        no = V((1, 0, 0)).cross((b - a).normalized())
        y0 = a.y if a is not labios[0] else -99
        for d in (-e, e):
            corta(lambda c: y0 < c.y < b.y and c.z > piso, a + V((0, 0, d)), no)
    # Un punto oscuro y rojizo de la propia textura
    im = bpy.data.images[ANIMAL + ".png"]
    W, H = im.size
    px = np.empty(W * H * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(H, W, 4)[:, :, :3]
    n = 16
    q = px[:H // n * n, :W // n * n].reshape(H // n, n, W // n, n, 3)
    med, des = q.mean((1, 3)), q.std((1, 3)).sum(2)
    nota = np.abs(med - np.array([.23, .09, .07])).sum(2) + des * 2
    j, i = np.unravel_index(nota.argmin(), nota.shape)
    punto = ((i + .5) * n / W, (j + .5) * n / H)
    uv = bm.loops.layers.uv.active
    zs, ys = [q.z for q in labios], [q.y for q in labios]
    tira = 0
    for f in bm.faces:
        c = f.calc_center_median()
        if c.y < labios[-1].y and abs(c.z - np.interp(c.y, ys, zs)) < e * .9 and all(
                abs(v.co.z - np.interp(v.co.y, ys, zs)) < e * 1.3 for v in f.verts):
            tira += 1
            for l in f.loops:
                l[uv].uv = punto
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me)
    bm.free()
    print("BOCA cortada: caras del interior", tira, "color", med[j, i].round(2), "vertices", len(me.vertices))


def piezas_sueltas(me):
    """Numero de pieza de cada vertice: dientes, puas y garras suelen ir aparte del cuerpo."""
    n = len(me.vertices)
    vecinos = [[] for _ in range(n)]
    for e in me.edges:
        a, b = e.vertices
        vecinos[a].append(b)
        vecinos[b].append(a)
    pieza, k = -np.ones(n, int), 0
    for i in range(n):
        if pieza[i] >= 0:
            continue
        pila, pieza[i] = [i], k
        while pila:
            for j in vecinos[pila.pop()]:
                if pieza[j] < 0:
                    pieza[j] = k
                    pila.append(j)
        k += 1
    return pieza, np.where(pieza == np.bincount(pieza).argmax())[0]


def pegar_piezas(w, co, pieza, cuerpo, solo=None):
    """Cada pieza suelta va rigida con el punto del cuerpo que tiene mas cerca."""
    for i in set(pieza) - {pieza[cuerpo[0]]}:
        vs = np.where(pieza == i)[0]
        if solo is not None and not solo[vs].any():
            continue
        d = np.linalg.norm(co[vs][:, None] - co[cuerpo][None], axis=2)
        w[vs] = w[cuerpo[np.unravel_index(d.argmin(), d.shape)[1]]]


def guardar_pesos(malla, nombres, w):
    orden = np.argsort(-w, axis=1)[:, 4:]      # Unity usa cuatro huesos por vertice
    np.put_along_axis(w, orden, 0, axis=1)
    w /= w.sum(1, keepdims=True)
    malla.vertex_groups.clear()
    for i, nombre in enumerate(nombres):
        if nombre == "raiz":
            continue
        g = malla.vertex_groups.new(name=nombre)
        for j in np.nonzero(w[:, i])[0]:
            g.add([int(j)], float(w[j, i]), "REPLACE")
    return nombres, w


# ---------------------------------------------------------------- esqueleto de Meshy
def cargar_meshy():
    """Trae modelo, esqueleto y pesos de Meshy, pone nombres, y anade raiz y mandibula."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=GLB)
    malla = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    esq = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in (malla, esq):
        m = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = Matrix()
        o.data.transform(m)
    for o in list(bpy.data.objects):
        if o not in (malla, esq):
            bpy.data.objects.remove(o)
    ys, zs = [v.co.y for v in malla.data.vertices], [v.co.z for v in malla.data.vertices]
    m = Matrix.Scale(LARGO / (max(ys) - min(ys)), 4) @ Matrix.Translation(
        (0, -(max(ys) + min(ys)) / 2, -min(zs)))
    malla.data.transform(m)
    esq.data.transform(m)
    malla.name = malla.data.name = ANIMAL
    esq.name, esq.data.name = ANIMAL + "_esqueleto", "esqueleto"
    faltan = {int(b.name.split("_")[1]) for b in esq.data.bones} ^ set(FICHA["huesos"])
    base = ["cadera", "columna_1", "pecho", "cuello_1", "cuello_2", "cabeza", "cola_1"] + [
        f"{n}.{s}" for s in LADOS for n in ("muslo", "espinilla", "metatarso", "dedos")]
    sin = [n for n in base if n not in FICHA["huesos"].values()]
    if faltan or sin:
        sys.exit(f"Ficha incompleta. Numeros que no casan con el modelo: {sorted(faltan)}. Huesos sin asignar: {sin}")
    for b in esq.data.bones:
        b.name = FICHA["huesos"][int(b.name.split("_")[1])]
    bpy.context.view_layer.objects.active = esq
    bpy.ops.object.mode_set(mode="EDIT")
    eb = esq.data.edit_bones
    raiz = eb.new("raiz")
    raiz.head, raiz.tail = (0, 0, 0), (0, -.5, 0)
    raiz.use_deform = False
    eb["cadera"].use_connect = False
    eb["cadera"].parent = raiz
    b = BOCA
    man = eb.new("mandibula")
    labio = b["labios"]
    man.head = V((0, b["atras"], labio[-1].z))
    man.tail = labio[0] - V((0, 0, .05))
    man.parent = eb["cabeza"]
    y = (man.tail - man.head).normalized()
    man.align_roll(V((1, 0, 0)).cross(y))
    bpy.ops.object.mode_set(mode="OBJECT")

    # Une los vertices repetidos por las costuras de la textura, como en el modelo original.
    bpy.ops.object.select_all(action="DESELECT")
    malla.select_set(True)
    bpy.context.view_layer.objects.active = malla
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.object.mode_set(mode="OBJECT")
    for md in list(malla.modifiers):
        malla.modifiers.remove(md)
    malla.parent = esq
    md = malla.modifiers.new("esqueleto", "ARMATURE")
    md.object = esq
    pintar(malla)

    if BOCA["cerrada"]:
        cortar_boca(malla)
    me = malla.data
    nombres = [x.name for x in esq.data.bones]
    idx = {n: i for i, n in enumerate(nombres)}
    gr = {g.index: g.name for g in malla.vertex_groups}
    w = np.zeros((len(me.vertices), len(nombres)))
    for v in me.vertices:
        for g in v.groups:
            w[v.index, idx[gr[g.group]]] = g.weight
    co = np.array([v.co for v in me.vertices])
    # Los pesos de Meshy se respetan. Solo se separa la mandibula, con sus dientes enteros.
    pieza, cuerpo = piezas_sueltas(me)
    separar_mandibula(w, idx["mandibula"], co)
    dientes = (co[:, 1] < b["atras"]) & (co[:, 2] < labio[-1].z + .03) & (co[:, 2] > b["piso"])
    pegar_piezas(w, co, pieza, cuerpo, dientes)
    nombres, w = guardar_pesos(malla, nombres, w)
    print("MESHY vertices", len(co), "huesos", len(nombres), "piezas sueltas", pieza.max())
    return malla, esq, nombres, w, co


# ---------------------------------------------------------------- posturas
def rx(g): return Matrix.Rotation(math.radians(g), 3, "X")   # + = morro abajo
def ry(g): return Matrix.Rotation(math.radians(g), 3, "Y")   # + = cae a su izquierda
def rz(g): return Matrix.Rotation(math.radians(g), 3, "Z")   # + = mira a su izquierda
def giro(x=0, y=0, z=0): return rz(z) @ ry(y) @ rx(x)


class Poses:
    """Calcula los giros de cada hueso. Todo va en los ejes del animal."""

    def __init__(self, esq):
        self.esq = esq
        b = esq.data.bones
        self.h = {x.name: x.head_local.copy() for x in b}
        self.t = {x.name: x.tail_local.copy() for x in b}
        self.r = {x.name: x.matrix_local.to_3x3() for x in b}
        self.padre = {x.name: x.parent.name if x.parent else None for x in b}
        self.orden = [x.name for x in b]
        self.avisos = []
        self.k = ((self.h["muslo.L"] - self.h["espinilla.L"]).length
                  + (self.h["espinilla.L"] - self.h["metatarso.L"]).length) / 1.184   # largo de pata frente al raptor
        self.reparto = {}
        for base, n in (("columna", 2), ("cuello", 4), ("cola", 6)):
            self.reparto[base] = [x for x in self.orden if x.rpartition("_")[0] == base]

    def resolver(self, pose):
        """pose: fk {hueso: (x,y,z)}, mueve (desplazamiento de la cadera),
        pies {lado: dict(pos, pie, dedos, suelto)}. Devuelve giro y sitio de cada hueso."""
        G, sitio = {}, {}
        fk = self.repartir(pose["fk"])
        patas = {}
        for n in self.orden:
            pa = self.padre[n]
            if pa is None:
                G[n], sitio[n] = Matrix.Identity(3), self.h[n].copy()
                continue
            sitio[n] = sitio[pa] + G[pa] @ (self.h[n] - self.h[pa])
            if n == "cadera":
                sitio[n] = sitio[n] + V(pose["mueve"]) * self.k + V((0, 0, pose.get("sube", 0)))
            base, _, lado = n.partition(".")
            if base in ("muslo", "espinilla", "metatarso", "dedos"):
                if base == "muslo":
                    patas[lado] = self.pata(lado, sitio[n], G["cadera"], sitio["cadera"],
                                            pose["pies"][lado])
                G[n] = patas[lado][base]
            elif base.startswith(("pie", "talon", "espolon")):
                G[n] = patas[lado]["metatarso"]
            else:
                G[n] = G[pa] @ giro(*fk.get(n, fk.get(base, (0, 0, 0))))
        return G, sitio

    def repartir(self, fk):
        """Pasa los giros de la animacion a los huesos que tenga este esqueleto."""
        out = dict(fk)
        out["mandibula"] = (fk["mandibula"][0] * BOCA["abre"] if fk["mandibula"][0] > 0
                            else fk["mandibula"][0] * BOCA["cierra"], 0, 0)
        col = self.reparto["columna"]
        for n in col:
            out[n] = tuple(x / len(col) for x in fk["columna"])
        cue = self.reparto["cuello"]
        if len(cue) == 4:
            for i, n in enumerate(cue):
                out[n] = tuple(x / 2 for x in fk["cuello_1" if i < 2 else "cuello_2"])
        cola = self.reparto["cola"]
        if len(cola) != 5:
            m = len(cola)
            tab = np.array([fk[f"cola_{i + 1}"] for i in range(5)], float)
            for i, n in enumerate(cola):
                out[n] = tuple(np.array([np.interp(i * 4 / (m - 1), range(5), tab[:, e]) for e in range(3)]) * 5 / m)
        return out

    def pata(self, lado, cad, Gc, sc, pie):
        h = self.h
        mu, es, me, de = (f"{x}.{lado}" for x in ("muslo", "espinilla", "metatarso", "dedos"))
        k = pie.get("suelto", 0)   # 0: el pie manda en el suelo; 1: va con el cuerpo
        Rm = giro(pie["pie"], 0, pie.get("gz", 0))
        Rd = giro(pie["dedos"], 0, pie.get("gz", 0))
        bola = h[de] + V(pie["pos"]) * self.k + V((0, 0, pie.get("sube", 0)))
        if k > 0:
            f = pie["flojo"]
            bola2 = sc + Gc @ (h[de] + V(f["pos"]) * self.k - h["cadera"])
            bola = bola.lerp(bola2, k)
            Rm = Rm.to_quaternion().slerp((Gc @ giro(f["pie"])).to_quaternion(), k).to_matrix()
            Rd = Rd.to_quaternion().slerp((Gc @ giro(f["dedos"])).to_quaternion(), k).to_matrix()
        tob = bola + Rm @ (h[me] - h[de])
        l1, l2 = (h[es] - h[mu]).length, (h[me] - h[es]).length
        d = tob - cad
        L = d.length
        if L > (l1 + l2) * .985:
            self.avisos.append(("estirada", lado, round(L / (l1 + l2), 3)))
            L = (l1 + l2) * .985
        if L < (l1 + l2) * .42:
            self.avisos.append(("encogida", lado, round(L / (l1 + l2), 3)))
            L = (l1 + l2) * .42
        # Plano de la pata: el de reposo, girado lo justo. La rodilla siempre va delante.
        r1, r2 = h[es] - h[mu], h[me] - h[es]
        bis0 = r1.cross(r2).normalized()
        u = d.normalized()
        bis = Gc @ bis0
        bis = (bis - u * bis.dot(u)).normalized()
        a = math.acos(max(-1, min(1, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L))))
        d1 = Matrix.Rotation(-a, 3, bis) @ u
        rod = cad + d1 * l1
        d2 = (cad + u * L - rod).normalized()

        def marco(x):
            x = x.normalized()
            return x

        def girar(r, t):
            r, t = marco(r), marco(t)
            A = Matrix((r, bis0, r.cross(bis0))).transposed()
            B = Matrix((t, bis, t.cross(bis))).transposed()
            return B @ A.transposed()
        return {"muslo": girar(r1, d1), "espinilla": girar(r2, d2), "metatarso": Rm, "dedos": Rd}

    def claves(self, G, sitio, f, antes):
        pb = self.esq.pose.bones
        for n in self.orden:
            pa = self.padre[n]
            D = G[n] if pa is None else G[pa].transposed() @ G[n]
            q = (self.r[n].transposed() @ D @ self.r[n]).to_quaternion()
            if n in antes and antes[n].dot(q) < 0:
                q.negate()
            antes[n] = q.copy()
            pb[n].rotation_mode = "QUATERNION"
            pb[n].rotation_quaternion = q
            pb[n].keyframe_insert("rotation_quaternion", frame=f, group=n)
            if n == "cadera":
                pb[n].location = self.r[n].transposed() @ (sitio[n] - self.h[n])
                pb[n].keyframe_insert("location", frame=f, group=n)


def curva(t, puntos, bucle=None):
    """Curva suave por [(tiempo, valor)], sin pasarse de los valores dados (PCHIP)."""
    x = [a for a, _ in puntos]
    y = [np.array(b, float) for _, b in puntos]
    if bucle:
        t = (t - x[0]) % bucle + x[0]
        x = [x[-1] - bucle] + x + [x[0] + bucle, x[1] + bucle]
        y = [y[-1]] + y + [y[0], y[1]]
    if t <= x[0]: return y[0]
    if t >= x[-1]: return y[-1]
    n = len(x)
    s = [(y[i + 1] - y[i]) / (x[i + 1] - x[i]) for i in range(n - 1)]
    m = [np.zeros_like(y[0])]
    for i in range(1, n - 1):
        pr = s[i - 1] * s[i]
        su = s[i - 1] + s[i]
        m.append(np.where(pr > 0, 2 * pr / np.where(su == 0, 1, su), 0))
    m.append(np.zeros_like(y[0]))
    i = max(j for j in range(n - 1) if x[j] <= t)
    h = x[i + 1] - x[i]
    u = (t - x[i]) / h
    return ((2*u**3 - 3*u**2 + 1) * y[i] + (u**3 - 2*u**2 + u) * h * m[i]
            + (-2*u**3 + 3*u**2) * y[i + 1] + (u**3 - u**2) * h * m[i + 1])


def c(t, *pts): return float(curva(t, pts))
def onda(fase): return math.sin(2 * math.pi * fase)
def garras(g): return {f"dedo_{x}{i}": (g, 0, 0) for x in "abcd" for i in (1, 2)}   # solo si tiene dedos
def pie_quieto(): return dict(pos=(0, 0, 0), pie=0, dedos=0)


# ---------------------------------------------------------------- animaciones
def idle(f, N):
    t = f / N
    res = onda(t)               # sube al coger aire
    fk = {"cadera": (.6 * res, .7 * onda(t + .1), 0),
          "columna": (-1.2 * res, 0, 0), "pecho": (-1.8 * res, 0, 0),
          "cuello_1": (1.6 * onda(t - .08), 0, 1.5 * onda(t + .2)),
          "cuello_2": (1.4 * onda(t - .14), 0, 2.0 * onda(t + .12)),
          "cabeza": (-1.2 * onda(t - .2), 1.5 * onda(t), 2.5 * onda(t + .05)),
          "mandibula": (1.5 + 1.5 * onda(t - .1), 0, 0),
          "brazo": (2.5 * onda(t - .1), 0, 0), "antebrazo": (-3 * onda(t - .18), 0, 0),
          "mano": (4 * onda(t - .28), 0, 0), **garras(5 * onda(t - .3))}
    for i, a in enumerate((2.5, 4, 5.5, 7, 8.5)):
        fk[f"cola_{i+1}"] = (1.0 * onda(t - .1 - .07 * i), 0, a * onda(t - .11 * i))
    return dict(fk=fk, mueve=(.018 * onda(t + .1), 0, .016 * res - .016),
                pies={s: pie_quieto() for s in LADOS})


APOYO = .38            # parte del ciclo con cada pie en el suelo
DELANTE, DETRAS = -.50, .52


def pie_corriendo(q):
    q %= 1
    if q < APOYO:
        u = q / APOYO
        y = DELANTE + (DETRAS - DELANTE) * u
        pie = c(u, (0, -14), (.35, 0), (.65, 14), (1, 42))
        return dict(pos=(0, y, 0), pie=pie, dedos=c(u, (0, -6), (.15, 0), (.75, 0), (1, 14)))
    u = (q - APOYO) / (1 - APOYO)
    v = (DETRAS - DELANTE) / APOYO * (1 - APOYO)     # misma velocidad al despegar y al pisar
    h = ((2*u**3 - 3*u**2 + 1) * DETRAS + (u**3 - 2*u**2 + u) * v * .6
         + (-2*u**3 + 3*u**2) * DELANTE + (u**3 - u**2) * v * .6)
    return dict(pos=(0, h, c(u, (0, 0), (.3, .36), (.6, .37), (.85, .14), (1, 0))),
                pie=c(u, (0, 42), (.28, 78), (.6, 40), (.85, -8), (1, -14)),
                dedos=c(u, (0, 14), (.28, 70), (.6, 45), (.85, 0), (1, -6)))


def run(f, N):
    t = f / N
    pies = {"L": pie_corriendo(t), "R": pie_corriendo(t + .5)}
    for s, k in (("L", 1), ("R", -1)):       # al correr pisa mas cerca del centro
        x, y, z = pies[s]["pos"]
        pies[s]["pos"] = (-.13 * k, y, z)
    bote = math.cos(4 * math.pi * (t - APOYO / 2))     # 1 con el pie a medio apoyo
    lado = math.cos(2 * math.pi * (t - APOYO / 2))     # 1 apoyando el izquierdo
    paso = math.cos(2 * math.pi * t)                   # 1 con el izquierdo delante
    fk = {"cadera": (5 + 2 * bote, -3 * lado, -6 * paso),
          "columna": (1 - 1.5 * bote, 1.5 * lado, 4 * paso),
          "pecho": (1 - 1.5 * bote, 1.5 * lado, 5 * paso),
          "cuello_1": (17 + 2.5 * bote, 0, -1.5 * paso),
          "cuello_2": (9 + 2 * bote, 0, -1 * paso),
          "cabeza": (-27 - 3.5 * bote, 0, -.5 * paso),
          "mandibula": (5 + 3 * bote, 0, 0),
          "brazo.L": (14 - 9 * paso, 0, 0), "brazo.R": (14 + 9 * paso, 0, 0),
          "antebrazo": (-16 + 4 * bote, 0, 0), "mano": (14 - 6 * bote, 0, 0), **garras(12)}
    for i, a in enumerate((5, 5, 6, 7, 8)):
        fase = .07 * (i + 1)
        fk[f"cola_{i+1}"] = ((-3 if i == 0 else -.5)
                             - (1.5 + .5 * i) * math.cos(4 * math.pi * (t - APOYO / 2 - fase)),
                             0, a * math.cos(2 * math.pi * (t - fase)))
    return dict(fk=fk, mueve=(.05 * lado, 0, -.13 - .055 * bote), pies=pies)


def attack(f, N):
    # 0-7 se agacha, 8 despega, 13 muerde en el aire, 16 cae, 24 vuelve a su sitio
    T = lambda *pts: c(f, *pts)
    fk = {"cadera": (T((0, 0), (6, 9), (8, -4), (11, -12), (14, 7), (17, 10), (24, 0)), 0, 0),
          "columna": (T((0, 0), (6, 4), (10, -5), (14, 4), (17, 4), (24, 0)), 0, 0),
          "pecho": (T((0, 0), (6, 4), (10, -6), (14, 5), (17, 4), (24, 0)), 0, 0),
          "cuello_1": (T((0, 0), (6, -14), (10, -6), (13, 26), (16, 20), (24, 0)), 0, 0),
          "cuello_2": (T((0, 0), (6, -10), (10, -6), (13, 20), (16, 14), (24, 0)), 0, 0),
          "cabeza": (T((0, 0), (6, 6), (10, -4), (13, -18), (15, -10), (17, -16), (24, 0)),
                     T((0, 0), (13, 0), (15, 9), (17, -7), (20, 0)), 0),
          "mandibula": (T((0, 0), (5, 4), (8, 20), (11, 27), (13, -13), (17, -11), (24, 0)), 0, 0),
          "brazo": (T((0, 0), (6, 18), (11, -38), (14, -14), (17, 8), (24, 0)), 0, 0),
          "antebrazo": (T((0, 0), (6, 10), (11, -22), (14, 12), (18, 6), (24, 0)), 0, 0),
          "mano": (T((0, 0), (6, 15), (11, -32), (14, 22), (18, 8), (24, 0)), 0, 0),
          **garras(T((0, 0), (6, 14), (11, -22), (14, 28), (18, 10), (24, 0)))}
    for i in range(5):
        d = i * .6
        fk[f"cola_{i+1}"] = (T((0, 0), (6 + d, -5), (10 + d, 7), (15 + d, -7), (19 + d * .6, 2),
                               (24, 0)), 0,
                             T((0, 0), (7 + d, 3), (13 + d, -5), (18 + d * .5, 2), (24, 0)))
    mueve = (0, T((0, 0), (6, .12), (8, -.10), (13, -.72), (17, -.58), (24, 0)),
             T((0, 0), (6, -.36), (8, .02), (11, .40), (13, .34), (15, -.06), (17, -.28),
               (20, -.12), (24, 0)))
    pies = {}
    for s, aire, vuelve in (("L", 0, 17.5), ("R", .5, 20)):
        e = vuelve + 3.5
        y = T((0, 0), (8 + aire, 0), (13, -.72), (15.5 + aire, -.52), (vuelve, -.52), (e, 0), (24, 0))
        z = T((0, 0), (8 + aire, 0), (11.5, .62), (13.5, .40), (15.5 + aire, 0), (vuelve, 0),
              ((vuelve + e) / 2, .12), (e, 0), (24, 0))
        pie = T((0, 0), (5, 6), (8 + aire, 46), (10.5, 20), (13, -24), (15.5 + aire, -4), (17, 6),
                (vuelve, 4), (vuelve + 1.5, 22), (e, 0), (24, 0))
        ded = T((0, 0), (6.5, 0), (8 + aire, 18), (10.5, 30), (13, -22), (15.5 + aire, 0),
                (vuelve, 0), (vuelve + 1.5, 16), (e, 0), (24, 0))
        pies[s] = dict(pos=(0, y, z), pie=pie, dedos=ded)
    return dict(fk=fk, mueve=mueve, pies=pies)


def death(f, N):
    # 0-5 encaja el golpe, 6-20 se le doblan las patas y cae sobre su izquierda, 27 quieto
    T = lambda *pts: c(f, *pts)
    fk = {"cadera": (T((0, 0), (4, -7), (12, 6), (20, 2), (36, 2)),
                     T((0, 0), (4, -4), (9, 12), (14, 42), (20, 86), (23, 82), (26, 84), (36, 84)),
                     T((0, 0), (20, 10), (36, 10))),
          "columna": (T((0, 0), (4, -5), (12, 6), (22, 3), (36, 3)), 0, T((0, 0), (14, -4), (22, 2), (36, 2))),
          "pecho": (T((0, 0), (4, -6), (12, 7), (22, 2), (36, 2)), 0, T((0, 0), (14, -5), (22, 3), (36, 3))),
          "cuello_1": (T((0, 0), (4, -16), (12, 12), (22, 14), (36, 14)), 0,
                       T((0, 0), (5, -8), (14, -14), (23, 10), (36, 10))),
          "cuello_2": (T((0, 0), (4, -12), (12, 8), (22, 10), (36, 10)), 0,
                       T((0, 0), (5, -6), (15, -14), (24, 8), (36, 8))),
          "cabeza": (T((0, 0), (4, -12), (12, 4), (22, -8), (36, -8)), 0,
                     T((0, 0), (15, -12), (25, 2), (36, 2))),
          "mandibula": (T((0, 0), (4, 20), (12, 10), (22, 16), (27, 11), (36, 11)), 0, 0),
          "brazo": (T((0, 0), (4, -25), (12, -8), (22, 10), (36, 10)), 0, 0),
          "antebrazo": (T((0, 0), (4, -15), (12, 8), (22, 14), (36, 14)), 0, 0),
          "mano": (T((0, 0), (4, -20), (14, 15), (24, 22), (36, 22)), 0, 0),
          **garras(T((0, 0), (4, -18), (14, 10), (24, 20), (36, 20)))}
    for i in range(5):
        d = i * .8
        fk[f"cola_{i+1}"] = (T((0, 0), (5 + d, 5), (13 + d, -6), (22 + d, -1), (36, -1)), 0,
                             T((0, 0), (6 + d, 5), (14 + d, 8), (23 + d, -2), (36, -2)))
    mueve = (T((0, 0), (4, -.06), (12, .25), (20, .62), (36, .62)),
             T((0, 0), (4, .14), (14, .05), (36, .05)),
             T((0, 0), (4, .0), (9, -.28), (14, -.66), (19, -1.0), (36, -1.0)))
    pies = {}
    for s, a in (("L", 7), ("R", 9)):
        flojo = (dict(pos=(-.20, .10, .30), pie=14, dedos=20) if s == "L"
                 else dict(pos=(.42, -.38, .26), pie=30, dedos=30))
        pies[s] = dict(pos=(0, 0, 0), pie=T((0, 0), (4, -3), (12, 16), (36, 16)), dedos=0,
                       suelto=T((a, 0), (a + 11, 1)), flojo=flojo)
    return dict(fk=fk, mueve=mueve, pies=pies, posa=T((11, 0), (21, 1)))


def tumbar(poses, suelo, N):
    """Busca cuanto hay que bajar cuello, cola, brazos y patas para que descansen en el suelo."""
    extra = dict(cuello=0.0, cola=0.0, brazoL=0.0, brazoR=0.0, pataL=0.0, pataR=0.0)

    def alturas():
        G, sitio = poses.resolver(sumar(death(N, N), extra, 1))
        m = suelo.minimos(G, sitio)
        base = min(m["cuerpo"], m["musloL"])
        return {k: v - base for k, v in m.items()}

    for clave, zona, a, b, meta in (("pataL", "bajaL", -.60, .25, 0), ("pataR", "bajaR", -.3, .45, .22),
                                    ("cuello", "cabeza", -25, 35, 0), ("cola", "cola", -20, 14, 0),
                                    ("brazoL", "brazoL", -40, 70, .0), ("brazoR", "brazoR", -60, 20, .30)):
        mejor = None
        for v in np.linspace(a, b, 81):
            extra[clave] = float(v)
            e = abs(alturas()[zona] - meta * poses.k) + 1e-4 * abs(v) / (b - a)
            if mejor is None or e < mejor[0]:
                mejor = (e, float(v))
        extra[clave] = mejor[1]
    print("  tumbado:", {k: round(v, 2) for k, v in extra.items()}, {k: round(v, 2) for k, v in alturas().items()})
    return extra


def sumar(pose, extra, k):
    fk = pose["fk"]
    def mas(n, x=0, y=0, z=0):
        a = fk.get(n, fk.get(n.partition(".")[0], (0, 0, 0)))
        fk[n] = (a[0] + x * k, a[1] + y * k, a[2] + z * k)
    mas("cuello_1", z=extra["cuello"] * .5)
    mas("cuello_2", z=extra["cuello"] * .3)
    mas("cabeza", z=-extra["cuello"] * .3)
    for i in range(5):
        mas(f"cola_{i+1}", z=extra["cola"] * (.6 if i < 2 else -.1))
    mas("brazo.L", y=extra["brazoL"])
    mas("brazo.R", y=extra["brazoR"])
    for s in LADOS:
        f = pose["pies"][s]["flojo"]
        x, y, z = f["pos"]
        f["pos"] = (x + extra["pata" + s], y, z)
    return pose


CLIPS = [("Idle", idle, 60, True), ("Run", run, 18, True),
         ("Attack", attack, 24, False), ("Death", death, 36, False)]


# ---------------------------------------------------------------- comprobaciones
def zona_de(n):
    base, _, lado = n.partition(".")
    if base == "muslo": return "muslo" + lado
    if base.startswith(("dedos", "puntas", "dedo_pie")): return "dedos" + lado
    if base.startswith(("espinilla", "metatarso", "pie", "talon", "espolon")): return "pata" + lado
    if base.startswith(("brazo", "antebrazo", "mano", "dedo_", "clavicula")): return "brazo" + lado
    if base.startswith("cola_"): return "cola"
    if base.startswith(("cabeza", "mandibula", "cuello", "hocico")): return "cabeza"
    return "cuerpo"


ZONAS = ("cabeza", "cuerpo", "cola", "brazoL", "brazoR", "musloL", "musloR", "pataL", "pataR", "dedosL", "dedosR")


class Suelo:
    def __init__(self, poses, nombres, w, co):
        self.p, self.n, self.w, self.co = poses, nombres, w, co
        manda = w.argmax(1)
        de = np.array([zona_de(n) for n in nombres])[manda]
        self.zona = {z: de == z for z in ZONAS}
        for s in LADOS:
            self.zona["baja" + s] = self.zona["pata" + s] | self.zona["dedos" + s]

    def malla(self, G, sitio):
        out = np.zeros_like(self.co)
        for i, n in enumerate(self.n):
            j = self.w[:, i] > 0
            if j.any():
                R, h, s = np.array(G[n]), np.array(self.p.h[n]), np.array(sitio[n])
                out[j] += self.w[j, i:i + 1] * ((self.co[j] - h) @ R.T + s)
        return out

    def minimos(self, G, sitio):
        m = self.malla(G, sitio)
        return {z: float(m[i, 2].min()) for z, i in self.zona.items()}


def ajustar_al_suelo(poses, suelo, pose, clip):
    """Sube cada pie lo justo si alguna garra baja del suelo; en Death, todo el cuerpo."""
    for _ in range(4):
        G, sitio = poses.resolver(pose)
        m = suelo.minimos(G, sitio)
        bien = True
        for s in LADOS:
            hondo = min(m["dedos" + s], m["pata" + s])
            pie = pose["pies"][s]
            if hondo < -.002 and (clip != "Death" or pie.get("suelto", 0) < .3):
                pie["sube"] = pie.get("sube", 0) - hondo
                bien = False
        if clip == "Death":
            hondo = min(m.values())
            k = pose["posa"]
            if hondo < -.002 or (k > 0 and hondo > .002):
                pose["sube"] = pose.get("sube", 0) - (hondo if hondo < 0 else hondo * k)
                bien = hondo > 0 and k < 1
        if bien:
            break
    return poses.resolver(pose)


def rodilla(G, poses, lado):
    """Angulos con signo de rodilla y tobillo: positivos si doblan hacia donde deben."""
    d = {}
    for n, sig in (("muslo", "espinilla"), ("espinilla", "metatarso"), ("metatarso", "dedos")):
        b = f"{n}.{lado}"
        d[n] = (G["cadera"].transposed() @ G[b] @ (poses.h[f"{sig}.{lado}"] - poses.h[b])).normalized()
    def ang(a, b):
        cr = a.cross(b)
        return math.degrees(math.atan2(cr.x, a.dot(b)))
    return ang(d["muslo"], d["espinilla"]), -ang(d["espinilla"], d["metatarso"])


def animar(esq, nombres, w, co):
    poses = Poses(esq)
    suelo = Suelo(poses, nombres, w, co)
    suelo.aristas = np.array([tuple(e.vertices) for e in bpy.data.objects[ANIMAL].data.edges])
    esq.animation_data_create()
    for clip, fun, N, bucle in CLIPS:
        act = bpy.data.actions.new(clip)
        act.use_fake_user = True
        act.use_frame_range = True
        act.frame_start, act.frame_end = 0, N
        act.use_cyclic = bucle
        esq.animation_data.action = act
        poses.avisos.clear()
        antes, todo = {}, []
        extra = tumbar(poses, suelo, N) if clip == "Death" else None
        for f in range(N + 1):
            pose = fun(0 if bucle and f == N else f, N)   # el ultimo es igual al primero
            if extra:
                pose = sumar(pose, extra, pose["posa"])
            G, sitio = ajustar_al_suelo(poses, suelo, pose, clip)
            poses.claves(G, sitio, f, antes)
            todo.append((suelo.minimos(G, sitio), rodilla(G, poses, "L"), rodilla(G, poses, "R"),
                         suelo.malla(G, sitio)))
        for cb in act.layers[0].strips[0].channelbags:
            for fc in cb.fcurves:
                for k in fc.keyframe_points:
                    k.interpolation = "LINEAR"
        print(f"\n== {CUAL} {clip}: {N} fotogramas, {N / FPS:.2f} s")
        for z in ZONAS:
            print(f"  suelo {z:7s}", " ".join(f"{m[z]*100:4.0f}" for m, *_ in todo[::max(1, N // 18)]), "cm")
        for i, l in ((1, "L"), (2, "R")):
            r = [x[i][0] for x in todo]
            a = [x[i][1] for x in todo]
            print(f"  rodilla {l} {min(r):.0f}..{max(r):.0f}  tobillo {min(a):.0f}..{max(a):.0f} grados (positivo = bien)")
        ar = suelo.aristas
        largo = lambda q: np.linalg.norm(q[ar[:, 0]] - q[ar[:, 1]], axis=1)
        l0 = largo(co)
        est = np.array([np.abs(largo(x[3]) / l0 - 1) for x in todo])[:, l0 > .01]
        print(f"  piel estirada o encogida: media {est.mean() * 100:.1f} %, el 1 % peor {np.percentile(est, 99) * 100:.0f} %")
        salto = [np.linalg.norm(todo[i + 1][3] - todo[i][3], axis=1).max() for i in range(N)]
        print(f"  mayor movimiento entre fotogramas {max(salto):.2f} m (en {int(np.argmax(salto))})")
        if bucle:
            print(f"  ultimo igual que el primero: {np.abs(todo[0][3] - todo[-1][3]).max():.5f} m;",
                  f"primer paso {salto[0]:.3f}, ultimo {salto[-1]:.3f}")
        print("  avisos de pata:", sorted(set(poses.avisos)))
        if clip == "Run":
            print(f"  velocidad natural {poses.k * (DETRAS - DELANTE) / (APOYO * N / FPS):.2f} m/s (pata x{poses.k:.2f})")
    esq.animation_data.action = None
    for clip, _, N, _ in CLIPS:
        pista = esq.animation_data.nla_tracks.new()
        pista.name = clip
        st = pista.strips.new(clip, 0, bpy.data.actions[clip])
        st.name = clip
        st.extrapolation = "NOTHING"
        pista.mute = True
    return poses


def listar(esq):
    print("\n== Huesos: nombre | sitio (x izquierda, y atras, z arriba, en m) | hacia donde apunta")
    def sub(b, k):
        a, d = b.head_local, (b.tail_local - b.head_local).normalized()
        e = b.matrix_local.to_3x3().col[0]
        print(f"{'  ' * k}{b.name:14s} ({a.x:+.2f} {a.y:+.2f} {a.z:+.2f})  dir ({d.x:+.2f} {d.y:+.2f} {d.z:+.2f})"
              f"  ejeX ({e.x:+.2f} {e.y:+.2f} {e.z:+.2f})  {b.length:.2f} m")
        for h in b.children:
            sub(h, k + 1)
    for b in esq.data.bones:
        if not b.parent:
            sub(b, 0)


# ---------------------------------------------------------------- fotos y salida
def fotos(malla, esq):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.display.shading.show_shadows = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = 1.0
    sc.world = bpy.data.worlds.new("m")
    sc.world.color = (.25, .28, .32)
    sc.render.film_transparent = False
    bpy.ops.mesh.primitive_plane_add(size=40)
    suelo = bpy.context.object
    suelo.name = "suelo"
    suelo.location.z = -.004
    cam = bpy.data.cameras.new("c")
    oc = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(oc)
    sc.camera = oc
    cam.type = "ORTHO"
    A, H = 440, 300
    sc.render.resolution_x, sc.render.resolution_y = A, H
    vistas = {"perfil": ((1, 0, .06), 6.6), "frente": ((0, -1, .06), 5.2), "picado": ((.7, -.7, .9), 7.0)}
    que = {"Idle": [0, 8, 15, 23, 30, 38, 45, 53], "Run": [0, 2, 4, 6, 7, 9, 11, 13, 15, 17],
           "Attack": [0, 3, 6, 8, 10, 11, 13, 15, 17, 19, 21, 24],
           "Death": [0, 4, 7, 10, 12, 14, 16, 18, 20, 23, 27, 36]}
    tmp = os.path.join(SALIDA, f"_{CUAL}.png")
    for clip, fs in que.items():
        esq.animation_data.action = bpy.data.actions[clip]
        for v, (d, esc) in vistas.items():
            d = V(d).normalized()
            oc.location = V((.5 if clip == "Death" else 0, -.25, .9 if clip == "Death" and v == "picado" else 1.45)) * (LARGO / 4) + d * 15
            oc.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
            cam.ortho_scale = esc * LARGO / 4
            cols = 4
            filas = math.ceil(len(fs) / cols)
            hoja = np.zeros((filas * H, cols * A, 4), np.float32)
            for i, f in enumerate(fs):
                sc.frame_set(f)
                sc.render.filepath = tmp
                bpy.ops.render.render(write_still=True)
                im = bpy.data.images.load(tmp, check_existing=False)
                px = np.empty(A * H * 4, np.float32)
                im.pixels.foreach_get(px)
                bpy.data.images.remove(im)
                px = px.reshape(H, A, 4)
                px[:, -2:] = 1
                px[:2] = 1
                fi = filas - 1 - i // cols
                hoja[fi * H:(fi + 1) * H, (i % cols) * A:(i % cols + 1) * A] = px
            im = bpy.data.images.new("h", cols * A, filas * H)
            im.pixels.foreach_set(hoja.ravel())
            im.filepath_raw = os.path.join(SALIDA, f"{CUAL}_{clip}_{v}.png")
            im.file_format = "PNG"
            im.save()
    os.remove(tmp)
    esq.animation_data.action = None
    bpy.data.objects.remove(suelo)
    bpy.data.objects.remove(oc)


def exportar(malla, esq):
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 0, 60
    sc.frame_set(0)
    for b in esq.pose.bones:
        b.matrix_basis = Matrix()
    for t in esq.animation_data.nla_tracks:
        t.mute = False
    bpy.ops.object.select_all(action="DESELECT")
    malla.select_set(True)
    esq.select_set(True)
    bpy.context.view_layer.objects.active = esq
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(SALIDA, CUAL + ".fbx"), use_selection=True,
        object_types={"ARMATURE", "MESH"}, apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z", axis_up="Y", add_leaf_bones=False, use_armature_deform_only=False,
        mesh_smooth_type="OFF", path_mode="STRIP", embed_textures=False,
        bake_anim=True, bake_anim_use_nla_strips=True, bake_anim_use_all_actions=False,
        bake_anim_use_all_bones=True, bake_anim_force_startend_keying=True,
        bake_anim_step=1, bake_anim_simplify_factor=0)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SALIDA, CUAL + ".blend"))


os.makedirs(SALIDA, exist_ok=True)
if CUAL == "raptor_propio":
    malla = cargar()
    esq = crear_esqueleto(malla)
    nombres, w, co = repartir_pesos(malla, esq)
else:
    malla, esq, nombres, w, co = cargar_meshy()
listar(esq)
animar(esq, nombres, w, co)
if FOTOS:
    fotos(malla, esq)
exportar(malla, esq)
print("LISTO")
