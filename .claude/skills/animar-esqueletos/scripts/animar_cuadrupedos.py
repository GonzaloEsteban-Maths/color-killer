"""Anima animales de cuatro patas de Meshy: Idle, Run (andar), Attack y Death.

Se usa con Blender 5.3, sin abrir su ventana:
  blender -b --factory-startup -P .claude/skills/animar-esqueletos/scripts/animar_cuadrupedos.py -- ANIMAL carpeta_de_salida andar.glb [fotos]

andar.glb es la animacion de andar que Meshy regala con el esqueleto de cuatro patas (se pide como
animacion "walking"). De ella salen el modelo, los huesos, los pesos y el andar. El andar conserva su
ritmo, su zancada y los movimientos del cuerpo; aqui se rehace el apoyo, porque Meshy deja unos pies
en el aire y hunde otros. Las demas animaciones se escriben aqui.

Deja ANIMAL_meshy.fbx y .blend. El animal mira hacia -Y en Blender, que es +Z en Unity.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
MODELOS = os.path.join(AQUI, "..", "..", "..", "..", "unity", "Assets", "Modelos")
FPS = 30
ARGS = sys.argv[sys.argv.index("--") + 1:]
ANIMAL, SALIDA, GLB = ARGS[0], os.path.abspath(ARGS[1]), os.path.abspath(ARGS[2])
FOTOS = "fotos" in ARGS
CUAL = ANIMAL + "_meshy"
V = Vector

# ---------------------------------------------------------------- fichas
# largo   metros de la nariz a la cola, los mismos que en EscenaPrueba.cs
# huesos  nombre en Meshy -> nombre aqui. Mira que mueve cada uno: su "jaw" resulto ser un colgante
# boca    como en animar_dinosaurios.py: labios (y, z), donde empieza la mandibula, y piso
# andar   fotograma en que pisa cada pata y cuantos sigue en el suelo (de la animacion de Meshy),
#         y cuanto se retrasan las huellas traseras para que no pisen a las delanteras (m)
NOMBRES = {"root": "cuerpo", "chest": "pecho", "head": "cuello", "head_01": "cabeza", "hips": "cadera",
           "head_04": "cuerno_1.R", "head_03": "cuerno_2.R", "head_02": "cuerno_3.R",
           "head_06": "cuerno_1.L", "head_05": "cuerno_2.L", "jaw_01": "colgante_1", "jaw": "colgante_2",
           "tail_01": "cola_1", "tail1": "cola_2", "tail2": "cola_3", "tail3": "cola_4", "tail4": "cola_5",
           "tail_06": "cola_6", "tail_07": "cola_7"}
for _l in "LR":
    NOMBRES.update({f"frontUpr.{_l}": f"brazo.{_l}", f"frontLwr.{_l}": f"antebrazo.{_l}",
                    f"frontHorselink.{_l}": f"mano.{_l}", f"frontToe.{_l}": f"dedos_mano.{_l}",
                    f"rearLeg.{_l}_01": f"muslo.{_l}", f"rearLwr.{_l}": f"espinilla.{_l}",
                    f"rearFoot.{_l}": f"metatarso.{_l}", f"rearToe.{_l}": f"dedos.{_l}"})
FICHAS = {
    "triceratops": dict(
        largo=8.0, huesos=NOMBRES,
        boca=dict(labios=[(-3.51, 1.09), (-3.485, 1.27), (-3.29, 1.41), (-3.10, 1.50), (-2.77, 1.60)],
                  atras=-2.70, delante=-2.95, piso=.95),
        andar=dict(pisa={"D.R": 4.5, "D.L": 14.5, "T.R": 0, "T.L": 10}, apoyo={"D": 12, "T": 14.5}, atras=.25)),
}
if ANIMAL not in FICHAS:
    sys.exit(f"No hay ficha de «{ANIMAL}». Hay: {', '.join(FICHAS)}")
FICHA = FICHAS[ANIMAL]
LARGO, BOCA = FICHA["largo"], FICHA["boca"]
PATAS = {f"{p}.{l}": [f"{n}.{l}" for n in ns] for l in "LR" for p, ns in (
    ("D", ("brazo", "antebrazo", "mano", "dedos_mano")), ("T", ("muslo", "espinilla", "metatarso", "dedos")))}
TRONCO = {"D": "pecho", "T": "cadera"}
COLA = [f"cola_{i}" for i in range(1, 8)]


# ---------------------------------------------------------------- modelo
def cargar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=GLB)
    sc.render.fps = FPS
    malla = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    esq = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    if set(b.name for b in esq.data.bones) != set(FICHA["huesos"]):
        sys.exit(f"Ficha incompleta. Huesos que no casan: {sorted(set(b.name for b in esq.data.bones) ^ set(FICHA['huesos']))}")
    if not bpy.data.actions:
        sys.exit("Este .glb no trae la animacion de andar: descargala de Meshy como «walking».")
    # El andar de Meshy: giro y sitio de cada hueso respecto al reposo, en los ejes del animal
    f0, f1 = (int(round(x)) for x in bpy.data.actions[0].frame_range)
    W = esq.matrix_world.copy()
    reposo = {b.name: (W @ b.matrix_local).to_quaternion().to_matrix() for b in esq.data.bones}
    andar = []
    for f in range(f0, f1):
        sc.frame_set(f)
        bpy.context.view_layer.update()
        andar.append({FICHA["huesos"][pb.name]: ((W @ pb.matrix).to_quaternion().to_matrix() @ reposo[pb.name].transposed(),
                                                 (W @ pb.matrix).translation.copy()) for pb in esq.pose.bones})
    esq.animation_data_clear()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in esq.pose.bones:
        pb.matrix_basis = Matrix()
    for o in (malla, esq):
        m = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = Matrix()
        o.data.transform(m)
    for o in list(bpy.data.objects):
        if o not in (malla, esq):
            bpy.data.objects.remove(o)
    _, ys, zs = zip(*(v.co for v in malla.data.vertices))
    m = Matrix.Scale(LARGO / (max(ys) - min(ys)), 4) @ Matrix.Translation((0, -(max(ys) + min(ys)) / 2, -min(zs)))
    malla.data.transform(m)
    esq.data.transform(m)
    andar = [{n: (g, m @ p) for n, (g, p) in f.items()} for f in andar]
    malla.name = malla.data.name = ANIMAL
    esq.name, esq.data.name = ANIMAL + "_esqueleto", "esqueleto"
    for b in esq.data.bones:
        b.name = FICHA["huesos"][b.name]
    bpy.context.view_layer.objects.active = esq
    bpy.ops.object.mode_set(mode="EDIT")
    eb = esq.data.edit_bones
    raiz = eb.new("raiz")
    raiz.head, raiz.tail = (0, 0, 0), (0, -.5, 0)
    raiz.use_deform = False
    eb["cuerpo"].use_connect = False
    eb["cuerpo"].parent = raiz
    man, labio = eb.new("mandibula"), BOCA["labios"]
    man.head, man.tail = (0, BOCA["atras"], labio[-1][1]), (0, labio[1][0], labio[1][1] - .05)
    man.parent = eb["cabeza"]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    malla.select_set(True)
    bpy.context.view_layer.objects.active = malla
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-5)      # costuras de la textura
    bpy.ops.object.mode_set(mode="OBJECT")
    for md in list(malla.modifiers):
        malla.modifiers.remove(md)
    malla.parent = esq
    malla.modifiers.new("esqueleto", "ARMATURE").object = esq
    pintar(malla)
    # Pesos: los de Meshy, y la mandibula se separa de la cabeza por la linea de los labios
    nombres = [b.name for b in esq.data.bones]
    idx = {n: i for i, n in enumerate(nombres)}
    gr = {g.index: g.name for g in malla.vertex_groups}
    me = malla.data
    w = np.zeros((len(me.vertices), len(nombres)))
    for v in me.vertices:
        for g in v.groups:
            w[v.index, idx[gr[g.group]]] = g.weight
    co = np.array([v.co for v in me.vertices])
    linea = np.interp(co[:, 1], [q[0] for q in labio], [q[1] for q in labio])
    u = np.clip((BOCA["atras"] - co[:, 1]) / (BOCA["atras"] - BOCA["delante"]), 0, 1)
    baja = (co[:, 2] < linea) * (co[:, 2] > BOCA["piso"]) * u * u * (3 - 2 * u)
    w *= (1 - baja)[:, None]
    w[:, idx["mandibula"]] += baja
    # Cuatro huesos por vertice, que es lo que usa Unity
    orden = np.argsort(-w, 1)[:, 4:]
    np.put_along_axis(w, orden, 0, 1)
    w /= w.sum(1, keepdims=True)
    malla.vertex_groups.clear()
    for n, i in idx.items():
        g = malla.vertex_groups.new(name=n)
        for v in np.nonzero(w[:, i] > 1e-4)[0]:
            g.add([int(v)], float(w[v, i]), "REPLACE")
    print("MODELO vertices", len(co), "caras", len(me.polygons), "huesos", len(nombres), "mandibula", int((baja > .5).sum()),
          "andar de Meshy", len(andar), "fotogramas")
    return malla, esq, nombres, w, co, andar


def pintar(malla):
    mat = bpy.data.materials.new(ANIMAL)
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(MODELOS, ANIMAL, ANIMAL + ".png"))
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs[0])
    mat.node_tree.nodes.active = tex
    malla.data.materials.clear()
    malla.data.materials.append(mat)


# ---------------------------------------------------------------- posturas
def rx(g): return Matrix.Rotation(math.radians(g), 3, "X")   # + = morro abajo
def ry(g): return Matrix.Rotation(math.radians(g), 3, "Y")   # + = cae a su izquierda
def rz(g): return Matrix.Rotation(math.radians(g), 3, "Z")   # + = mira a su izquierda
def giro(x=0, y=0, z=0): return rz(z) @ ry(y) @ rx(x)


class Poses:
    """Giro y sitio de cada hueso, en los ejes del animal. Las patas van por su pie (IK)."""

    def __init__(self, esq):
        self.esq = esq
        b = esq.data.bones
        self.h = {x.name: x.head_local.copy() for x in b}
        self.r = {x.name: x.matrix_local.to_3x3() for x in b}
        self.padre = {x.name: x.parent.name if x.parent else None for x in b}
        self.orden = [x.name for x in b]
        self.orden.sort(key=self.hondo)
        self.de_pata = {n: (p, i) for p, ns in PATAS.items() for i, n in enumerate(ns)}
        self.avisos = []

    def hondo(self, n):
        return 0 if self.padre[n] is None else 1 + self.hondo(self.padre[n])

    def resolver(self, pose):
        """pose: fk {hueso: (x,y,z) o matriz}, mueve, pies {pata: dict(pos, pie, dedos, suelto, flojo)}"""
        G, sitio, patas = {}, {}, {}
        for n in self.orden:
            pa = self.padre[n]
            if pa is None:
                G[n], sitio[n] = Matrix.Identity(3), self.h[n].copy()
                continue
            sitio[n] = sitio[pa] + G[pa] @ (self.h[n] - self.h[pa])
            if n == "cuerpo":
                sitio[n] = sitio[n] + V(pose["mueve"]) + V((0, 0, pose.get("sube", 0)))
            if n in self.de_pata:
                p, i = self.de_pata[n]
                if i == 0:
                    t = TRONCO[p[0]]
                    patas[p] = self.pata(p, sitio[n], G[t], sitio[t], self.h[t], pose["pies"][p])
                G[n] = patas[p][i]
            else:
                l = pose["fk"].get(n, (0, 0, 0))
                G[n] = G[pa] @ (l if isinstance(l, Matrix) else giro(*l))
        return G, sitio

    def pata(self, p, cad, Gc, sc, hc, pie):
        a, b, c_, d_ = (self.h[n] for n in PATAS[p])
        k = pie.get("suelto", 0)       # 0: el pie manda en el suelo; 1: va con el cuerpo
        Rm, Rd = rx(pie["pie"]), rx(pie["dedos"])
        bola = d_ + V(pie["pos"])
        if k > 0:
            f = pie["flojo"]
            bola = bola.lerp(sc + Gc @ (d_ + V(f["pos"]) - hc), k)
            Rm = Rm.to_quaternion().slerp((Gc @ rx(f["pie"])).to_quaternion(), k).to_matrix()
            Rd = Rd.to_quaternion().slerp((Gc @ rx(f["dedos"])).to_quaternion(), k).to_matrix()
        bola = bola + V((0, 0, pie.get("sube", 0)))
        tob = bola + Rm @ (c_ - d_)
        l1, l2 = (b - a).length, (c_ - b).length
        d = tob - cad
        L = d.length
        if L > (l1 + l2) * .99:
            self.avisos.append(("estirada", p, round(L / (l1 + l2), 3)))
            L = (l1 + l2) * .99
        if L < (l1 + l2) * .42:
            self.avisos.append(("encogida", p, round(L / (l1 + l2), 3)))
            L = (l1 + l2) * .42
        bis0 = (b - a).cross(c_ - b).normalized()        # cada pata dobla hacia donde ya doblaba en reposo
        u = d.normalized()
        bis = Gc @ bis0
        bis = (bis - u * bis.dot(u)).normalized()
        ang = math.acos(max(-1, min(1, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L))))
        d1 = Matrix.Rotation(-ang, 3, bis) @ u
        d2 = (u * L - d1 * l1).normalized()

        def girar(r, t):
            r = r.normalized()
            return (Matrix((t, bis, t.cross(bis))).transposed()) @ Matrix((r, bis0, r.cross(bis0)))
        return girar(b - a, d1), girar(c_ - b, d2), Rm, Rd

    def codo(self, G, p):
        """Cuanto dobla la articulacion del medio, con signo: positivo = hacia su lado."""
        a, b, c_, _ = (self.h[n] for n in PATAS[p])
        n1, n2 = PATAS[p][:2]
        t = G[TRONCO[p[0]]].transposed()
        d1, d2 = t @ G[n1] @ (b - a).normalized(), t @ G[n2] @ (c_ - b).normalized()
        bis = (b - a).cross(c_ - b).normalized()
        return math.degrees(math.atan2(d1.cross(d2).dot(bis), d1.dot(d2)))

    def claves(self, G, sitio, f, antes):
        M = {n: Matrix.Translation(sitio[n]) @ (G[n] @ self.r[n]).to_4x4() for n in self.orden}
        for n in self.orden:
            b, pb, pa = self.esq.data.bones[n], self.esq.pose.bones[n], self.padre[n]
            base = M[pa] @ (self.esq.data.bones[pa].matrix_local.inverted() @ b.matrix_local) if pa else b.matrix_local
            q = base.inverted() @ M[n]
            pb.rotation_mode = "QUATERNION"
            r = q.to_quaternion()
            if n in antes and antes[n].dot(r) < 0:
                r.negate()
            antes[n] = r.copy()
            pb.rotation_quaternion = r
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if n == "cuerpo":
                pb.location = q.translation
                pb.keyframe_insert("location", frame=f)


def c(t, *puntos):
    """Curva suave por (tiempo, valor), sin pasarse de los valores dados (PCHIP)."""
    x, y = zip(*puntos)
    if t <= x[0]: return float(y[0])
    if t >= x[-1]: return float(y[-1])
    n = len(x)
    s = [(y[i + 1] - y[i]) / (x[i + 1] - x[i]) for i in range(n - 1)]
    m = [0] + [2 * s[i - 1] * s[i] / (s[i - 1] + s[i]) if s[i - 1] * s[i] > 0 else 0 for i in range(1, n - 1)] + [0]
    i = max(j for j in range(n - 1) if x[j] <= t)
    h = x[i + 1] - x[i]
    u = (t - x[i]) / h
    return ((2*u**3 - 3*u**2 + 1) * y[i] + (u**3 - 2*u**2 + u) * h * m[i]
            + (-2*u**3 + 3*u**2) * y[i + 1] + (u**3 - u**2) * h * m[i + 1])


def onda(fase): return math.sin(2 * math.pi * fase)
def pie_quieto(): return dict(pos=(0, 0, 0), pie=0, dedos=0)


# ---------------------------------------------------------------- animaciones
def idle(f, N):
    t = f / N
    res = onda(t)
    fk = {"cuerpo": (.5 * onda(t + .1), .5 * onda(t + .05), 0),
          "pecho": (-.8 * res, 0, 0), "cadera": (.4 * res, 0, 0),
          "cuello": (1.4 * onda(t - .1), 0, 2.0 * onda(t + .15)),
          "cabeza": (1.6 * onda(t - .2), 1.5 * onda(t), 2.2 * onda(t + .08)),
          "mandibula": (1.5 + 1.5 * onda(t - .1), 0, 0),
          "colgante_1": (2 * onda(t - .2), 4 * onda(t - .05), 0), "colgante_2": (2 * onda(t - .3), 5 * onda(t - .15), 0)}
    for i, n in enumerate(COLA):
        fk[n] = (.7 * onda(t - .1 - .06 * i), 0, (1.5 + .9 * i) * onda(t - .09 * i))
    return dict(fk=fk, mueve=(.02 * onda(t + .05), 0, .018 * res - .03), pies={p: pie_quieto() for p in PATAS})


ANDAR, VEL = [], [0]
def run(f, N):
    """El andar de Meshy, con los pies apoyados a la misma velocidad y a ras de suelo."""
    fr = ANDAR[f % N]
    fk = {}
    for n in POSES.orden:
        if n in fr and n not in POSES.de_pata:
            pa = POSES.padre[n]
            fk[n] = (fr[pa][0].transposed() if pa in fr else Matrix.Identity(3)) @ fr[n][0]
    t = f / N
    for n, k in (("colgante_1", 5), ("colgante_2", 7)):
        fk[n] = (k * onda(2 * t - .1), k * onda(t - .1), 0)
    fk["mandibula"] = (2 + 1.5 * onda(2 * t), 0, 0)
    a = FICHA["andar"]
    rango = {g: np.mean([np.ptp([fr2[PATAS[f"{g}.{s}"][3]][1].y for fr2 in ANDAR]) for s in "LR"]) for g in "DT"}
    centro = {g: np.mean([max(ys) + min(ys) for ys in ([fr2[PATAS[f"{g}.{s}"][3]][1].y for fr2 in ANDAR] for s in "LR")]) / 2
              for g in "DT"}
    v = np.mean([rango[g] / a["apoyo"][g] for g in "DT"])        # metros por fotograma, igual en las cuatro
    VEL[0] = v * FPS
    pies = {}
    for p, ns in PATAS.items():
        g, lado = p[0], 1 if p[-1] == "L" else -1
        q, ap = (f - a["pisa"][p]) % N, a["apoyo"][g]
        largo = v * ap
        y0 = centro[g] - POSES.h[ns[3]].y + (a["atras"] if g == "T" else 0) - largo / 2
        if q <= ap:
            u = q / ap
            pos, pie, ded = (0, y0 + v * q, 0), c(u, (0, -6), (.18, 0), (.62, 3), (1, 26)), c(u, (0, -4), (.18, 0), (.8, 0), (1, 6))
        else:
            u = (q - ap) / (N - ap)
            s = v * (N - ap) * .5
            y = ((2*u**3 - 3*u**2 + 1) * (y0 + largo) + (u**3 - 2*u**2 + u) * s
                 + (-2*u**3 + 3*u**2) * y0 + (u**3 - u**2) * s)
            pos = (0, y, c(u, (0, 0), (.4, .30), (.65, .26), (1, 0)))
            pie, ded = c(u, (0, 26), (.35, 42), (.75, 4), (1, -6)), c(u, (0, 6), (.35, 45), (.75, 10), (1, -4))
        pies[p] = dict(pos=pos, pie=pie, dedos=ded)
    return dict(fk=fk, mueve=fr["cuerpo"][1] - POSES.h["cuerpo"] + V((0, 0, FICHA["andar"].get("baja", 0))), pies=pies)


def attack(f, N):
    # 0-4 recoge y agacha los cuernos, 9 embiste (golpe a 0,30 s), 11 cornada hacia arriba, 18 en su sitio
    T = lambda *pts: c(f, *pts)
    fk = {"cuerpo": (T((0, 0), (4, 3), (9, 2), (11, -5), (14, -2), (18, 0)), 0, 0),
          "pecho": (T((0, 0), (4, 4), (9, 1), (11, -5), (14, -1), (18, 0)), 0, 0),
          "cuello": (T((0, 0), (4, 12), (7, 15), (9, 6), (11, -14), (13, -10), (18, 0)), 0, 0),
          "cabeza": (T((0, 0), (4, 15), (7, 20), (9, 8), (11, -20), (13, -14), (18, 0)),
                     T((0, 0), (8, 0), (11, 6), (14, 2), (18, 0)), 0),
          "mandibula": (T((0, 0), (5, 2), (9, 14), (12, 12), (17, 0)), 0, 0),
          "cadera": (T((0, 0), (4, -2), (9, 2), (11, 2), (18, 0)), 0, 0),
          "colgante_1": (T((0, 0), (4, 8), (9, -22), (13, 18), (16, -6), (18, 0)), 0, 0),
          "colgante_2": (T((0, 0), (5, 8), (10, -25), (14, 20), (17, -6), (18, 0)), 0, 0)}
    for i, n in enumerate(COLA):
        d = i * .35
        fk[n] = (T((0, 0), (4 + d, -3), (9 + d, 4), (13 + d, -2.5), (18, 0)), 0,
                 T((0, 0), (5 + d, 2.5), (10 + d, -3.5), (14 + d * .6, 1.5), (18, 0)))
    mueve = (0, T((0, 0), (4, .24), (9, -.62), (11, -.60), (18, 0)),
             T((0, 0), (4, -.20), (7, -.16), (9, -.12), (11, -.06), (14, -.08), (18, 0)))
    pies = {}
    for p in PATAS:
        d = 0 if p[-1] == "L" else .8
        if p[0] == "D":       # las manos dan un paso y pisan con el golpe
            y = T((0, 0), (4 + d, 0), (8.2 + d, -.60), (12 + d, -.60), (16 + d, 0), (18, 0))
            z = T((0, 0), (4 + d, 0), (6.2 + d, .26), (8.2 + d, 0), (12 + d, 0), (14 + d, .14), (16 + d, 0), (18, 0))
            pie = T((0, 0), (4 + d, 18), (6.2 + d, 30), (8.2 + d, -4), (9.5 + d, 0), (12 + d, 8), (14 + d, 22), (16 + d, 0), (18, 0))
            pies[p] = dict(pos=(0, y, z), pie=pie, dedos=pie * .5)
        else:                 # los pies empujan clavados, levantando el talon
            pie = T((0, 0), (4, 0), (9, 38), (11, 38), (16, 2), (18, 0))
            pies[p] = dict(pos=(0, 0, 0), pie=pie, dedos=0)
    return dict(fk=fk, mueve=mueve, pies=pies)


def death(f, N):
    # 0-4 encaja el golpe, 5-13 se le doblan las manos, 12-23 cae sobre su izquierda, 28 quieto
    T = lambda *pts: c(f, *pts)
    fk = {"cuerpo": (T((0, 0), (4, -4), (11, 8), (19, 1), (36, 1)),
                     T((0, 0), (4, -3), (10, 6), (16, 36), (23, 82), (36, 82)),
                     T((0, 0), (23, 6), (36, 6))),
          "pecho": (T((0, 0), (4, -4), (12, 5), (23, 2), (36, 2)), 0, 0),
          "cadera": (T((0, 0), (12, -4), (23, 0), (36, 0)), 0, 0),
          # Cuello y cola se vencen hacia el lado al que cae, algo despues que el cuerpo: el giro z los baja al
          # suelo y el giro x los curva hacia el lomo, que es hacia donde rueda
          "cuello": (T((0, 0), (4, -14), (12, 8), (20, 2), (28, -15), (36, -15)), T((0, 0), (14, -8), (25, 0), (36, 0)),
                     T((0, 0), (14, -6), (20, 0), (28, 14), (36, 14))),
          "cabeza": (T((0, 0), (4, -16), (12, 10), (21, 4), (30, -20), (36, -20)), T((0, 0), (14, -10), (28, 14), (36, 14)),
                     T((0, 0), (15, -8), (21, 0), (30, 4), (36, 4))),
          "mandibula": (T((0, 0), (4, 14), (12, 6), (24, 10), (28, 8), (36, 8)), 0, 0),
          "colgante_1": (T((0, 0), (5, -18), (13, 14), (24, 0), (36, 0)), T((0, 0), (16, -30), (25, 0), (36, 0)), 0)}
    cae = (-9, -9, -8, -6, -4, -1, 2)      # la base baja y la punta se tiende en el suelo
    for i, n in enumerate(COLA):
        d = i * .7
        fk[n] = (T((0, 0), (5 + d, 4), (13 + d, -3), (18 + d, 0), (28 + d, 4 + 1.2 * i), (36, 4 + 1.2 * i)), 0,
                 T((0, 0), (6 + d, 2), (14 + d, 5), (19 + d, 0), (27 + d, cae[i]), (36, cae[i])))
    mueve = (T((0, 0), (12, .1), (23, .9), (36, .9)), T((0, 0), (4, .12), (14, -.10), (36, -.10)),
             T((0, 0), (4, 0), (12, -.36), (17, -.72), (21, -.95), (36, -.95)))
    pies = {}
    for p in PATAS:
        izq = p[-1] == "L"
        if p[0] == "D":
            flojo = dict(pos=(-.10, .25, .32) if izq else (.75, -.15, .25), pie=35, dedos=30)
            k = T((9, 0), (21 if izq else 18, 1))
        else:
            flojo = dict(pos=(-.10, -.20, .28) if izq else (.70, .20, .20), pie=20, dedos=25)
            k = T((9, 0), (22 if izq else 18, 1))
        # Cae sobre las patas izquierdas: sus pies resbalan hacia fuera antes de que llegue el cuerpo
        pies[p] = dict(pos=(T((7, 0), (15, -1.0)) if izq else T((7, 0), (15, .2)), T((7, 0), (15, -.25 if p[0] == "D" else 0)), 0),
                       pie=T((0, 0), (4, 0), (13, 22), (36, 22)), dedos=0, suelto=k, flojo=flojo)
    return dict(fk=fk, mueve=mueve, pies=pies, posa=T((12, 0), (20, 1)))


# ---------------------------------------------------------------- comprobar y grabar
class Piel:
    """Mueve la malla sin Blender, para medir suelo y estiramiento."""

    def __init__(self, poses, nombres, w, co, aristas):
        self.p, self.nombres, self.w, self.co, self.ar = poses, nombres, w, co, aristas
        dom = np.array(nombres)[w.argmax(1)]
        self.zonas = {p: np.isin(dom, PATAS[p][2:]) for p in PATAS}
        self.zonas["cola"] = np.isin(dom, COLA)
        self.zonas["cabeza"] = np.array([n.startswith(("cabeza", "cuerno", "mandibula")) for n in dom])
        self.zonas["resto"] = ~np.any(list(self.zonas.values()), 0)

    def malla(self, G, sitio):
        q = np.zeros_like(self.co)
        for i, n in enumerate(self.nombres):
            u = self.w[:, i]
            s = u > 0
            if s.any():
                q[s] += u[s, None] * ((self.co[s] - np.array(self.p.h[n])) @ np.array(G[n]).T + np.array(sitio[n]))
        return q

    def minimos(self, q):
        return {z: q[s, 2].min() for z, s in self.zonas.items()}


def ajustar(poses, piel, pose, clip):
    """Sube cada pie lo justo para que no se hunda. En Death, el cuerpo cae hasta apoyarse; los pies no lo empujan."""
    for vez in range(14):
        G, sitio = poses.resolver(pose)
        m = piel.minimos(piel.malla(G, sitio))
        bien = True
        if clip == "Death" and pose["posa"] > 0:
            hondo, k = min(m["resto"], m["cabeza"], m["cola"]), pose["posa"]
            sube = pose.get("sube", 0)
            # En el aire baja solo su parte, mas lo que un codo lo hubiera levantado antes de doblarse
            baja = hondo if hondo < 0 or k == 1 else hondo * k if vez == 0 else min(hondo, max(sube, 0))
            if abs(baja) > .002:
                pose["sube"] = sube - baja
                bien = False
                G, sitio = poses.resolver(pose)
                m = piel.minimos(piel.malla(G, sitio))
        for p, pie in pose["pies"].items():
            # Con el pie apoyado (altura pedida 0) tambien lo baja si quedo en el aire
            if m[p] < -.002 or (m[p] > .002 and pie["pos"][2] == 0 and not pie.get("suelto")):
                pie["sube"] = pie.get("sube", 0) - m[p]
                bien = False
        if bien:
            break
    return poses.resolver(pose)


CLIPS = [("Idle", idle, 60, True), ("Run", run, 20, True), ("Attack", attack, 18, False), ("Death", death, 36, False)]


def animar(esq, nombres, w, co):
    poses = POSES
    me = bpy.data.objects[ANIMAL].data
    piel = Piel(poses, nombres, w, co, np.array([tuple(e.vertices) for e in me.edges]))
    largo = lambda q: np.linalg.norm(q[piel.ar[:, 0]] - q[piel.ar[:, 1]], axis=1)
    l0 = largo(co)
    esq.animation_data_create()
    for clip, fun, N, bucle in CLIPS:
        act = bpy.data.actions.new(clip)
        act.use_fake_user = act.use_frame_range = True
        act.frame_start, act.frame_end, act.use_cyclic = 0, N, bucle
        esq.animation_data.action = act
        antes, mallas, codos = {}, [], []
        avisos = set()
        for f in range(N + 1):
            pose = fun(0 if bucle and f == N else f, N)      # el ultimo es igual al primero
            G, sitio = ajustar(poses, piel, pose, clip)
            poses.avisos.clear()
            poses.resolver(pose)
            avisos |= {(f, *a) for a in poses.avisos}
            poses.claves(G, sitio, f, antes)
            mallas.append(piel.malla(G, sitio))
            codos.append([poses.codo(G, p) for p in PATAS])
        for cb in act.layers[0].strips[0].channelbags:
            for fc in cb.fcurves:
                for k in fc.keyframe_points:
                    k.interpolation = "LINEAR"
        print(f"\n== {clip}: {N} fotogramas, {N / FPS:.2f} s")
        for z in piel.zonas:
            print(f"  suelo {z:5s}", " ".join(f"{piel.minimos(q)[z] * 100:4.0f}" for q in mallas[::max(1, N // 20)]), "cm")
        for p, r in zip(PATAS, zip(*codos)):
            print(f"  dobla {p} {min(r):.0f}..{max(r):.0f} grados (positivo = bien)")
        est = np.array([np.abs(largo(q) / l0 - 1) for q in mallas])[:, l0 > .02]
        print(f"  piel estirada o encogida: media {est.mean() * 100:.1f} %, el 1 % peor {np.percentile(est, 99) * 100:.0f} %")
        salto = [np.linalg.norm(mallas[i + 1] - mallas[i], axis=1).max() for i in range(N)]
        print(f"  mayor movimiento entre fotogramas {max(salto):.2f} m (en {int(np.argmax(salto))})")
        if bucle:
            print(f"  ultimo igual que el primero: {np.abs(mallas[0] - mallas[-1]).max():.5f} m; primer paso {salto[0]:.3f}, ultimo {salto[-1]:.3f}")
        if clip == "Run":
            print(f"  velocidad natural {VEL[0]:.2f} m/s")
            for p in PATAS:      # patinazo: lo que se desvia un pie apoyado de esa velocidad
                ys = [q[piel.zonas[p], 1].mean() for q in mallas]
                ap = [i for i in range(N) if 2 <= (i - FICHA["andar"]["pisa"][p]) % N <= FICHA["andar"]["apoyo"][p[0]] * .6]
                print(f"  patina {p}: {max(abs(ys[i + 1] - ys[i] - VEL[0] / FPS) for i in ap) * 100:.1f} cm por fotograma")
        print("  avisos de pata:", sorted(avisos))
    esq.animation_data.action = None
    for clip, _, N, _ in CLIPS:
        pista = esq.animation_data.nla_tracks.new()
        pista.name = clip
        st = pista.strips.new(clip, 0, bpy.data.actions[clip])
        st.name = clip
        st.extrapolation = "NOTHING"
        pista.mute = True


def fotos():
    sc, esq = bpy.context.scene, bpy.data.objects[ANIMAL + "_esqueleto"]
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
    sc.display.shading.show_shadows = True
    sc.view_settings.view_transform, sc.view_settings.exposure = "Standard", 1.0
    sc.world = bpy.data.worlds.new("m")
    sc.world.color = (.25, .28, .32)
    bpy.ops.mesh.primitive_plane_add(size=60)
    suelo = bpy.context.object
    suelo.location.z = -.004
    cam = bpy.data.cameras.new("c")
    oc = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(oc)
    sc.camera, cam.type = oc, "ORTHO"
    A, H, cols = 470, 290, 4
    sc.render.resolution_x, sc.render.resolution_y = A, H
    tmp = os.path.join(SALIDA, f"_{CUAL}.png")
    for clip, _, N, _ in CLIPS:
        esq.animation_data.action = bpy.data.actions[clip]
        fs = [round(i * N / (7 if clip == "Idle" else 11)) for i in range(8 if clip == "Idle" else 12)]
        for v, (d, esc) in {"perfil": ((1, 0, .08), 9.4), "frente": ((0, -1, .08), 7.5), "picado": ((.7, -.7, .9), 10.5)}.items():
            d = V(d).normalized()
            oc.location = V((.4 if clip == "Death" else 0, -.2, 1.5)) * (LARGO / 8) + d * 30
            oc.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
            cam.ortho_scale = esc * LARGO / 8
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
                px[:, -2:] = px[:2] = 1
                fi = filas - 1 - i // cols
                hoja[fi * H:(fi + 1) * H, (i % cols) * A:(i % cols + 1) * A] = px
            im = bpy.data.images.new("h", cols * A, filas * H)
            im.pixels.foreach_set(hoja.ravel())
            im.filepath_raw, im.file_format = os.path.join(SALIDA, f"{CUAL}_{clip}_{v}.png"), "PNG"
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
malla, esq, nombres, w, co, ANDAR = cargar()
POSES = Poses(esq)
animar(esq, nombres, w, co)
if FOTOS:
    fotos()
exportar(malla, esq)
print("LISTO")
