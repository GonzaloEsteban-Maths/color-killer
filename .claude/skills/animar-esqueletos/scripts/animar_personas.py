"""Anima personas de Meshy que llevan un arma a dos manos: Idle, Run, Attack y Death.

Se usa con Blender 5.3, sin abrir su ventana:
  blender -b --factory-startup -P .claude/skills/animar-esqueletos/scripts/animar_personas.py -- PERSONA salida carpeta_glb [fotos] [Idle Run ...]
Con nombres de clips solo mide esos y no exporta: asi se prueban los cuatro a la vez, cada uno en un proceso.

carpeta_glb lleva cuatro animaciones del mismo esqueleto de Meshy (Mixamo): andar.glb y correr.glb, que
son gratis, y ataque.glb y muerte.glb, de su biblioteca. Aqui se cambia su ritmo, se mezcla andar con
correr, se apoyan los pies, se cierran las manos y se les pone el arma, que va en el mismo modelo con su
propio material y cuelga del hueso «arma».

Deja PERSONA_meshy.fbx y .blend. Mira hacia -Y en Blender, que es +Z en Unity. Lado L es x positiva.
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
PERSONA, SALIDA, GLBS = ARGS[0], os.path.abspath(ARGS[1]), os.path.abspath(ARGS[2])
FOTOS = "fotos" in ARGS
SOLO = [a for a in ARGS[3:] if a != "fotos"]           # nombres de clips: solo se prueban esos y no se exporta
CUAL = PERSONA + "_meshy"
V = Vector

# ---------------------------------------------------------------- fichas
# alto     metros, los mismos que en EscenaPrueba.cs
# arma     carpeta del arma en Modelos, sus metros, y a que altura la coge cada mano desde abajo
# mano     hueco del mango: radio, y donde esta su centro desde la muneca (hacia los dedos, hacia la palma)
# ataque   (fotograma nuestro, fotograma de ataque.glb). El golpe del .glb es el 32,6 y cae en el 9: 0,30 s
# muerte   lo mismo con muerte.glb, y fotogramas en que suelta el arma y en que esta toca el suelo
# correr   cuanto de correr y cuanto de andar, en que momento pisa el pie izquierdo en cada uno, y
#          que parte del paso esta cada pie en el suelo
FICHAS = {
    "guerrero_maza": dict(
        alto=1.8, arma=dict(carpeta="maza_a", metros=1.1, izq=.17, der=.50, tope=.50),
        mano=dict(radio=.068, dedos=.20, palma=.086, pulgar=.083),
        ataque=[(0, 0), (2, 9), (4, 17), (6, 25), (7, 28.5), (8, 31), (9, 32.4), (10, 33.6), (12, 42), (15, 62), (18, 84)],
        muerte=dict(ritmo=[(0, 10), (5, 17), (10, 28), (15, 36), (19, 41), (25, 49), (36, 66)], suelta=5, cae=13,
                    sitio=(-.80, -.10), hacia=(-.75, -.65)),
        correr=dict(mezcla=.5, andar=.24, correr=.28, apoyo=.46)),
}
if PERSONA not in FICHAS:
    sys.exit(f"No hay ficha de «{PERSONA}». Hay: {', '.join(FICHAS)}")
FICHA = FICHAS[PERSONA]
ARMA = FICHA["arma"]
NOMBRES = {"Hips": "cadera", "Spine": "columna_1", "Spine1": "columna_2", "Spine2": "pecho", "Neck": "cuello", "Head": "cabeza"}
for _m, _l in (("Left", "L"), ("Right", "R")):
    NOMBRES.update({f"{_m}Shoulder": f"clavicula.{_l}", f"{_m}Arm": f"brazo.{_l}", f"{_m}ForeArm": f"antebrazo.{_l}",
                    f"{_m}Hand": f"mano.{_l}", f"{_m}UpLeg": f"muslo.{_l}", f"{_m}Leg": f"espinilla.{_l}",
                    f"{_m}Foot": f"pie.{_l}", f"{_m}ToeBase": f"dedos.{_l}"})
LADOS = "LR"


def corto(n): return n.replace("mixamorig:", "")


# ---------------------------------------------------------------- modelo
def importar(nombre):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=os.path.join(GLBS, nombre + ".glb"))
    sc.render.fps = FPS
    esq = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    malla = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    return malla, esq


def leer(nombre):
    """Movimiento de un .glb: giro de cada hueso respecto a su padre, y sitio de la cadera, por fotograma."""
    _, esq = importar(nombre)
    sc, W = bpy.context.scene, esq.matrix_world.copy()
    sobran = {corto(b.name) for b in esq.data.bones} - set(NOMBRES)
    faltan = set(NOMBRES) - {corto(b.name) for b in esq.data.bones}
    if faltan:
        sys.exit(f"A {nombre}.glb le faltan huesos: {sorted(faltan)}")
    reposo = {b.name: (W @ b.matrix_local).to_3x3().normalized() for b in esq.data.bones}
    f0, f1 = bpy.data.actions[0].frame_range
    salida = []
    for f in range(int(f0), int(f1) + 1):
        sc.frame_set(f)
        G = {pb.name: (W @ pb.matrix).to_3x3().normalized() @ reposo[pb.name].transposed() for pb in esq.pose.bones}
        L = {}
        for b in esq.data.bones:
            if corto(b.name) in NOMBRES:
                g = G[b.parent.name].transposed() @ G[b.name] if b.parent else G[b.name]
                L[NOMBRES[corto(b.name)]] = g.to_quaternion()
        cad = next(pb for pb in esq.pose.bones if corto(pb.name) == "Hips")
        salida.append((L, (W @ cad.matrix).translation.copy()))
    print(f"LEIDO {nombre}: {len(salida)} fotogramas; huesos que no se usan: {sorted(sobran)}")
    return salida, (f1 - f0)


def material(nombre, ruta):
    mat = bpy.data.materials.new(nombre)
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(ruta)
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs[0])
    mat.node_tree.nodes.active = tex
    return mat


def ejes_mano(h, l, punta):
    """Ejes de la mano en reposo: hacia los dedos, hacia el indice (por ahi sale el arma) y hacia la palma."""
    f = (punta - h[f"mano.{l}"]).normalized()
    y = V((0, -1, 0))
    y = (y - f * f.dot(y)).normalized()
    p = f.cross(y) * (1 if l == "L" else -1)
    return f, y, p


def cerrar_mano(co, dom, h, l, punta):
    """Enrolla los dedos alrededor del mango. Los dedos de Meshy no tienen huesos: se cierran en la malla."""
    m = FICHA["mano"]
    f, y, p = (np.array(e) for e in ejes_mano(h, l, punta))
    o = np.array(h[f"mano.{l}"])
    quien = dom == f"mano.{l}"
    q = (co - o) @ np.stack([f, y, p], 1)
    pulgar = quien & (q[:, 1] > m["pulgar"]) & (q[:, 2] > .03)
    dedos = quien & ~pulgar & (q[:, 0] > m["dedos"])
    medio = np.interp(q[:, 0], [.19, .26, .30, .34], [.018, .047, .085, .125])      # linea media de los dedos
    s = (q[:, 0] - m["dedos"]) * 1.2
    R, r = m["radio"], q[:, 2] - medio
    ang = np.minimum(s / R, 2.7)
    q2 = q.copy()
    q2[dedos, 0] = (m["dedos"] + (R - r) * np.sin(ang))[dedos]
    q2[dedos, 2] = (m["palma"] - (R - r) * np.cos(ang))[dedos]
    q2[dedos, 1] = (q[:, 1] * (1 - .18 * np.clip(s / .05, 0, 1)))[dedos]
    a = math.radians(-28)                                                           # el pulgar se aparta del mango
    k = np.clip((q[:, 2] - .03) / .05, 0, 1)
    d0, d2 = q[:, 0] - .11, q[:, 2] - .04
    q2[pulgar, 0] = (.11 + d0 * np.cos(a * k) + d2 * np.sin(a * k))[pulgar]
    q2[pulgar, 2] = (.04 - d0 * np.sin(a * k) + d2 * np.cos(a * k))[pulgar]
    co[quien] = (q2 @ np.stack([f, y, p], 0) + o)[quien]
    return co


def cargar():
    malla, esq = importar("andar")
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
    zs = [v.co.z for v in malla.data.vertices]
    esc = FICHA["alto"] / (max(zs) - min(zs))
    m = Matrix.Scale(esc, 4) @ Matrix.Translation((0, 0, -min(zs)))
    malla.data.transform(m)
    esq.data.transform(m)
    malla.name = malla.data.name = PERSONA
    esq.name, esq.data.name = PERSONA + "_esqueleto", "esqueleto"
    puntas = {l: next(b.tail_local.copy() for b in esq.data.bones if corto(b.name) == s + "Hand") for s, l in (("Left", "L"), ("Right", "R"))}
    sobran = {}
    for b in esq.data.bones:
        n = corto(b.name)
        if n not in NOMBRES:
            q = b.parent
            while corto(q.name) not in NOMBRES:
                q = q.parent
            sobran[b.name] = NOMBRES[corto(q.name)]
    # Pesos: los de Meshy; los de huesos que sobran pasan a su padre
    gr = {g.index: sobran.get(g.name) or NOMBRES[corto(g.name)] for g in malla.vertex_groups}
    bpy.context.view_layer.objects.active = esq
    bpy.ops.object.mode_set(mode="EDIT")
    eb = esq.data.edit_bones
    for n in sobran:
        eb.remove(eb[n])
    for b in eb:
        b.name = NOMBRES[corto(b.name)]
        b.use_connect = False
    raiz = eb.new("raiz")
    raiz.head, raiz.tail, raiz.use_deform = (0, 0, 0), (0, -.3, 0), False
    eb["cadera"].parent = raiz
    h = {b.name: b.head.copy() for b in eb}
    f, y, p = ejes_mano(h, "R", puntas["R"])
    agarre = h["mano.R"] + f * FICHA["mano"]["dedos"] + p * FICHA["mano"]["palma"]
    ar = eb.new("arma")
    ar.head, ar.tail = agarre, agarre + y * .3
    ar.parent = eb["mano.R"]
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
    nombres = [b.name for b in esq.data.bones]
    idx = {n: i for i, n in enumerate(nombres)}
    me = malla.data
    w = np.zeros((len(me.vertices), len(nombres)))
    for v in me.vertices:
        for g in v.groups:
            w[v.index, idx[gr[g.group]]] += g.weight
    co = np.array([v.co for v in me.vertices])
    dom = np.array(nombres)[w.argmax(1)]
    for l in LADOS:
        co = cerrar_mano(co, dom, h, l, puntas[l])
        f = np.array(ejes_mano(h, l, puntas[l])[0])
        solo = (dom == f"mano.{l}") & ((co - np.array(h[f"mano.{l}"])) @ f > .07)
        w[solo] = 0
        w[solo, idx[f"mano.{l}"]] = 1
    me.vertices.foreach_set("co", co.ravel())
    n_cuerpo = len(co)
    me.materials.clear()
    me.materials.append(material(PERSONA, os.path.join(MODELOS, PERSONA, PERSONA + ".png")))
    for q in me.polygons:
        q.material_index = 0

    # El arma: tamano real, colocada en la mano derecha y unida al cuerpo con su propio material
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(MODELOS, ARMA["carpeta"], ARMA["carpeta"] + ".fbx"))
    bpy.context.scene.render.fps = FPS
    arma = next(o for o in set(bpy.data.objects) - antes if o.type == "MESH")
    arma.data.transform(arma.matrix_world)
    arma.parent, arma.matrix_world = None, Matrix()
    zs = [v.co.z for v in arma.data.vertices]
    f, y, p = ejes_mano(h, "R", puntas["R"])
    ejes = Matrix((f.cross(y), f, y)).transposed()
    if ejes.determinant() < 0:
        ejes = Matrix((-f.cross(y), f, y)).transposed()
    arma.data.transform(Matrix.Translation(agarre) @ ejes.to_4x4() @ Matrix.Translation((0, 0, -ARMA["der"]))
                        @ Matrix.Scale(ARMA["metros"] / (max(zs) - min(zs)), 4) @ Matrix.Translation((0, 0, -min(zs))))
    arma.data.materials.clear()
    arma.data.materials.append(material(ARMA["carpeta"], os.path.join(MODELOS, ARMA["carpeta"], ARMA["carpeta"] + ".png")))
    for q in arma.data.polygons:
        q.material_index = 0
    for a, b in ((me, arma.data),):
        if a.uv_layers and b.uv_layers:
            b.uv_layers[0].name = a.uv_layers[0].name
    bpy.ops.object.select_all(action="DESELECT")
    arma.select_set(True)
    malla.select_set(True)
    bpy.context.view_layer.objects.active = malla
    bpy.ops.object.join()
    me = malla.data
    if "sharp_edge" in me.attributes:
        me.attributes.remove(me.attributes["sharp_edge"])
    if me.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    me.polygons.foreach_set("use_smooth", [q.material_index == 0 for q in me.polygons])    # la maza, a facetas
    co = np.array([v.co for v in me.vertices])
    w = np.vstack([w, np.zeros((len(co) - n_cuerpo, len(nombres)))])
    w[n_cuerpo:, idx["arma"]] = 1
    orden = np.argsort(-w, 1)[:, 4:]                 # cuatro huesos por vertice, que es lo que usa Unity
    np.put_along_axis(w, orden, 0, 1)
    w /= w.sum(1, keepdims=True)
    malla.vertex_groups.clear()
    for n, i in idx.items():
        g = malla.vertex_groups.new(name=n)
        for v in np.nonzero(w[:, i] > 1e-4)[0]:
            g.add([int(v)], float(w[v, i]), "REPLACE")
    malla.parent = esq
    malla.modifiers.new("esqueleto", "ARMATURE").object = esq
    print("MODELO vertices", len(co), "caras", len(me.polygons), "huesos", len(nombres), "escala", round(esc, 3),
          "materiales", [m.name for m in me.materials], "capas uv", [u.name for u in me.uv_layers])
    return malla, esq, nombres, w, co, puntas, n_cuerpo


# ---------------------------------------------------------------- posturas
def c(t, *puntos):
    """Curva suave por (tiempo, valor), sin pasarse de los valores dados (PCHIP)."""
    x, y = zip(*puntos)
    if t <= x[0]: return float(y[0])
    if t >= x[-1]: return float(y[-1])
    n = len(x)
    s = [(y[i + 1] - y[i]) / (x[i + 1] - x[i]) for i in range(n - 1)]
    m = [s[0]] + [2 * s[i - 1] * s[i] / (s[i - 1] + s[i]) if s[i - 1] * s[i] > 0 else 0 for i in range(1, n - 1)] + [s[-1]]
    i = max(j for j in range(n - 1) if x[j] <= t)
    h = x[i + 1] - x[i]
    u = (t - x[i]) / h
    return ((2*u**3 - 3*u**2 + 1) * y[i] + (u**3 - 2*u**2 + u) * h * m[i]
            + (-2*u**3 + 3*u**2) * y[i + 1] + (u**3 - u**2) * h * m[i + 1])


def onda(f): return math.sin(2 * math.pi * f)
def giro(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"))


def en(clip, t, bucle=0):
    """Postura de un .glb en un momento con decimales. bucle: cuantos fotogramas dura la vuelta."""
    if bucle:
        t %= bucle
    i = min(int(t), len(clip) - 1)
    k = t - i
    j = i + 1
    if j >= len(clip):
        if not bucle:
            return clip[i]
        k, j = (t - i) / max(bucle - i, 1e-6), 0
    a, b = clip[i], clip[j]
    return {n: a[0][n].slerp(b[0][n], k) for n in a[0]}, a[1].lerp(b[1], k)


def mezclar(a, b, k):
    return {n: a[0][n].slerp(b[0][n], k) for n in a[0]}, a[1].lerp(b[1], k)


class Cuerpo:
    def __init__(self, esq, puntas, w, co, nombres, n_cuerpo):
        b = esq.data.bones
        self.esq, self.w, self.co, self.nombres, self.nc = esq, w, co, nombres, n_cuerpo
        self.h = {x.name: x.head_local.copy() for x in b}
        self.r = {x.name: x.matrix_local.to_3x3() for x in b}
        self.padre = {x.name: x.parent.name if x.parent else None for x in b}
        self.orden = sorted((x.name for x in b), key=self.hondo)
        self.dom = np.array(nombres)[w.argmax(1)]
        self.pies = {l: np.isin(self.dom, [f"pie.{l}", f"dedos.{l}"]) for l in LADOS}
        self.mano = {l: ejes_mano(self.h, l, puntas[l]) for l in LADOS}
        m = FICHA["mano"]
        self.agarre = {l: self.mano[l][0] * m["dedos"] + self.mano[l][2] * m["palma"] for l in LADOS}
        self.y_arma = self.mano["R"][1]
        self.tronco = np.isin(self.dom, ["pecho", "cadera", "columna_1", "columna_2", "clavicula.L", "clavicula.R", "muslo.L", "muslo.R"])
        self.tronco[n_cuerpo:] = False

    def hondo(self, n):
        return 0 if self.padre[n] is None else 1 + self.hondo(self.padre[n])

    def fk(self, L, cadera, G=None):
        """Giros y sitios. Si se da G, respeta los giros que ya trae."""
        G2, s = {}, {}
        for n in self.orden:
            pa = self.padre[n]
            if pa is None:
                G2[n], s[n] = Matrix.Identity(3), self.h[n].copy()
                continue
            s[n] = V(cadera) if n == "cadera" else s[pa] + G2[pa] @ (self.h[n] - self.h[pa])
            if G and n in G:
                G2[n] = G[n]
            elif n in L:
                q = L[n]
                G2[n] = G2[pa] @ (q.to_matrix() if isinstance(q, Quaternion) else q)
            else:
                G2[n] = G2[pa].copy()
        return G2, s

    def dos_tramos(self, G, s, a, b, c_, meta):
        """Lleva el final de un brazo o una pierna a su meta; codo y rodilla siguen doblando hacia su lado."""
        A, B, C = s[a], s[b], s[c_]
        l1, l2 = (B - A).length, (C - B).length
        d = meta - A
        D = min(d.length, (l1 + l2) * .995)
        D = max(D, (l1 + l2) * .36)
        u = d.normalized()
        bis = (B - A) - u * u.dot(B - A)
        ref = (C - A).normalized()
        lado = (B - A) - ref * ref.dot(B - A)                     # hacia donde sale el codo ahora
        lado = ref.rotation_difference(u) @ lado
        bis = (lado - u * u.dot(lado)).normalized()
        co_ = max(-1, min(1, (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)))
        B2 = A + u * (l1 * co_) + bis * (l1 * math.sqrt(max(0, 1 - co_ * co_)))
        C2 = A + u * D
        q1 = (B - A).rotation_difference(B2 - A).to_matrix()
        G[a] = q1 @ G[a]
        g2 = q1 @ G[b]
        d2 = q1 @ (C - B)
        G[b] = d2.rotation_difference(C2 - B2).to_matrix() @ g2
        s[b], s[c_] = B2, C2
        return (meta - C2).length

    def malla(self, G, s, cuales=slice(None)):
        co, w = self.co[cuales], self.w[cuales]
        q = np.zeros_like(co)
        for i, n in enumerate(self.nombres):
            u = w[:, i]
            k = u > 0
            if k.any():
                q[k] += u[k, None] * ((co[k] - np.array(self.h[n])) @ np.array(G[n]).T + np.array(s[n]))
        return q

    def coger(self, G, s, centro, hacia, fuerza=1.0):
        """Coloca el arma por el agarre de la mano derecha y lleva a ella las dos manos."""
        hacia = hacia.normalized()
        sep0 = ARMA["der"] - ARMA["izq"]
        fallo = 0
        for l in "RL":
            _, y, _ = self.mano[l]
            nm, na, nb = f"mano.{l}", f"antebrazo.{l}", f"brazo.{l}"
            punto = centro if l == "R" else centro - hacia * sep0
            g0 = (G[nm] @ y).rotation_difference(hacia).to_matrix() @ G[nm]
            mejor = None
            for a in range(-100, 101, 5):                # cuanto gira la mano alrededor del mango
                g = Matrix.Rotation(math.radians(a), 3, hacia) @ g0
                mu = punto - g @ self.agarre[l]
                hom, cod = s[nb], s[na]
                v = (mu - hom)
                falta = max(0, v.length - ((cod - hom).length + (s[nm] - cod).length) * .99)
                ante = (mu - cod).normalized()
                dobla = math.degrees((g @ self.mano[l][0]).angle(ante))
                coste = dobla ** 2 + .35 * (a - self.previo.get(l, 0)) ** 2 + (falta * 2000) ** 2
                if mejor is None or coste < mejor[0]:
                    mejor = (coste, a, g, mu)
            self.previo[l] = mejor[1]
            G[nm] = mejor[2]
            fallo = max(fallo, self.dos_tramos(G, s, nb, na, nm, mejor[3]))
        G["arma"] = self.orientar(G, hacia)
        s["arma"] = centro.copy()
        return fallo

    def orientar(self, G, hacia):
        g = G["mano.R"]
        return (g @ self.y_arma).rotation_difference(hacia).to_matrix() @ g

    def claves(self, G, s, f, antes):
        M = {n: Matrix.Translation(s[n]) @ (G[n] @ self.r[n]).to_4x4() for n in self.orden}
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
            if n in ("cadera", "arma"):
                pb.location = q.translation
                pb.keyframe_insert("location", frame=f)


# ---------------------------------------------------------------- animaciones
# Cada una da la postura de partida: giros, cadera, altura pedida de cada pie (None = la que traiga) y el arma
def base_pelea():
    return en(FUENTE["ataque"], 0)


def idle(f, N):
    L, cad = base_pelea()
    L = {n: q.to_matrix() for n, q in L.items()}
    t = f / N
    for n, g in (("columna_1", giro(1.0 * onda(t))), ("pecho", giro(-1.6 * onda(t + .03), 0, .8 * onda(t - .1))),
                 ("cuello", giro(.8 * onda(t - .1))), ("cabeza", giro(1.0 * onda(t - .15), 0, 2.5 * onda(t + .1))),
                 ("clavicula.L", giro(0, -1.5 * onda(t + .02))), ("clavicula.R", giro(0, 1.5 * onda(t + .02)))):
        L[n] = g @ L[n]
    return dict(L=L, cadera=cad + V((.012 * onda(t + .2), 0, .012 * onda(t) - .012)), planta=dict(L=1, R=1), fijos=True, arma="manos")


def run(f, N):
    k = FICHA["correr"]
    t = f / N
    a = en(FUENTE["andar"], (t + k["andar"]) * DURA["andar"], DURA["andar"])
    b = en(FUENTE["correr"], (t + k["correr"]) * DURA["correr"], DURA["correr"])
    L, cad = mezclar(a, b, k["mezcla"])
    L = {n: q.to_matrix() for n, q in L.items()}
    L["columna_1"] = giro(7) @ L["columna_1"]           # se inclina por el peso de la maza
    # La lleva a dos manos, cruzada y arrastrando la cabeza por su derecha
    bote = onda(2 * t + .1)
    return dict(L=L, cadera=V((cad.x, 0, cad.z)), planta=None, fijos=False,
                arma=dict(centro=V((-.30, -.33, 1.07 + .018 * bote)), hacia=V((-.80, .02 + .05 * onda(t), .34 + .05 * bote))))


def attack(f, N):
    t = c(f, *FICHA["ataque"])
    L, cad = en(FUENTE["ataque"], t)
    paso = 1 - c(f, (5, 0), (6, 1), (7.4, 1), (8, 0)) if f < 12 else 1 - c(f, (14, 0), (15, 1), (16, 1), (17, 0))
    return dict(L=L, cadera=cad, planta=dict(L=1, R=paso), fijos=False, arma="manos")


def death(f, N):
    L, cad = en(FUENTE["muerte"], c(f, *FICHA["muerte"]["ritmo"]))
    L = dict(L)
    x0 = en(FUENTE["muerte"], FICHA["muerte"]["ritmo"][0][1])[1].x
    return dict(L=L, cadera=V((cad.x - x0, cad.y, cad.z)), planta=dict(L=c(f, (13, 1), (15, 0)), R=c(f, (13, 1), (15, 0))), fijos=False, arma="soltar")


CLIPS = [("Idle", idle, 60, True), ("Run", run, 20, True), ("Attack", attack, 18, False), ("Death", death, 36, False)]
CLIPS = [x for x in CLIPS if not SOLO or x[0] in SOLO]


# ---------------------------------------------------------------- resolver un clip entero
def pierna(cu, G, s, l, mueve):
    """Mueve el pie sin girarlo."""
    gp, gd = G[f"pie.{l}"].copy(), G[f"dedos.{l}"].copy()
    cu.dos_tramos(G, s, f"muslo.{l}", f"espinilla.{l}", f"pie.{l}", s[f"pie.{l}"] + mueve)
    G[f"pie.{l}"], G[f"dedos.{l}"] = gp, gd
    s[f"dedos.{l}"] = s[f"pie.{l}"] + gp @ (cu.h[f"dedos.{l}"] - cu.h[f"pie.{l}"])


def resolver(cu, clip, fun, N, bucle):
    fs = list(range(N)) if bucle else list(range(N + 1))
    poses = [fun(f, N) for f in fs]
    fr = [cu.fk(p["L"], p["cadera"]) for p in poses]
    suelo = {l: np.array([cu.malla(G, s, cu.pies[l])[:, 2].min() for G, s in fr]) for l in LADOS}
    datos = {}
    if clip == "Run":                                   # los dos pies apoyan a la misma velocidad
        ap = FICHA["correr"]["apoyo"] * N
        ini = {"L": 0.0, "R": N / 2}
        y = {l: np.array([s[f"dedos.{l}"].y for _, s in fr]) for l in LADOS}
        en_y = lambda l, q: np.interp(q % N, np.arange(N + 1), np.append(y[l], y[l][0]))
        v = np.mean([(en_y(l, ini[l] + ap * .9) - en_y(l, ini[l] + ap * .1)) / (ap * .8) for l in LADOS])
        datos["velocidad"] = v * FPS
        mov = {}
        for l in LADOS:
            medio = en_y(l, ini[l] + ap / 2)
            fuera = lambda q: medio + v * (q - ap / 2) - en_y(l, ini[l] + q)       # lo que se corrige en y
            z = lambda q: -np.interp((ini[l] + q) % N, np.arange(N + 1), np.append(suelo[l], suelo[l][0]))
            mov[l] = []
            for f in fs:
                q = (f - ini[l]) % N
                if q <= ap:
                    mov[l].append(V((0, fuera(q), z(q))))
                else:
                    u = (q - ap) / (N - ap)
                    u = u * u * (3 - 2 * u)
                    alto = suelo[l][f] + z(ap) * (1 - u) + z(0) * u
                    mov[l].append(V((0, fuera(ap) * (1 - u) + fuera(0) * u, max(alto, .012) - suelo[l][f])))
        for i, (G, s) in enumerate(fr):
            for l in LADOS:
                pierna(cu, G, s, l, mov[l][i])
    else:
        p0 = {l: cu.fk(*base_pelea())[1][f"pie.{l}"].copy() for l in LADOS}
        for i, (G, s) in enumerate(fr):
            for l in LADOS:
                k = poses[i]["planta"][l]
                m = V((0, 0, -suelo[l][i] * k + (max(0, -suelo[l][i]) * (1 - k))))
                if poses[i]["fijos"]:
                    m.x, m.y = p0[l].x - s[f"pie.{l}"].x, p0[l].y - s[f"pie.{l}"].y
                    G[f"pie.{l}"] = G0[f"pie.{l}"].copy()
                    G[f"dedos.{l}"] = G0[f"dedos.{l}"].copy()
                    m.z = Z0[l] - s[f"pie.{l}"].z
                pierna(cu, G, s, l, m)
            if clip == "Death":                         # el cuerpo entero, a ras de suelo
                k = c(fs[i], (11, 0), (17, 1))
                baja = np.percentile(cu.malla(G, s, cu.tronco)[:, 2], 3)     # unos pelos de la falda pueden hundirse
                for n in s:
                    s[n] = s[n] + V((0, 0, -baja if baja < 0 else -baja * k))
                for l in LADOS:                         # botas y manos descansan en el suelo, no lo atraviesan
                    z = cu.malla(G, s, cu.pies[l])[:, 2].min()
                    kp = c(fs[i], (15, 0), (28, 1))
                    pierna(cu, G, s, l, V((0, 0, -z if z < 0 else -z * kp)))
                    z = cu.malla(G, s, cu.dom == f"mano.{l}")[:, 2].min()
                    if z < 0:
                        gm = G[f"mano.{l}"].copy()
                        cu.dos_tramos(G, s, f"brazo.{l}", f"antebrazo.{l}", f"mano.{l}", s[f"mano.{l}"] + V((0, 0, -z)))
                        G[f"mano.{l}"] = gm
                for _ in range(12):                     # la nuca se apoya
                    if cu.malla(G, s, cu.dom == "cabeza")[:, 2].min() > -.02:
                        break
                    G["cabeza"] = giro(4) @ G["cabeza"]
                    G["cuello"] = giro(4) @ G["cuello"]
                    s["cabeza"] = s["cuello"] + G["cuello"] @ (cu.h["cabeza"] - cu.h["cuello"])
    # El arma y las manos
    cu.previo = {}
    suelta = None
    fallos = []
    for i, (G, s) in enumerate(fr):
        a = poses[i]["arma"]
        palma = {l: s[f"mano.{l}"] + G[f"mano.{l}"] @ cu.agarre[l] for l in LADOS}
        if a == "manos":
            centro, hacia = palma["R"], (palma["R"] - palma["L"]).normalized()
            for _ in range(60):                         # el golpe se para en el cuerpo del enemigo, no en el suelo
                punta = centro + hacia * (ARMA["metros"] - ARMA["der"] - .27)
                if punta.z > ARMA["tope"]:
                    break
                centro = centro + V((0, 0, .012))
                hacia = (centro - palma["L"]).normalized()
            fallos.append(cu.coger(G, s, centro, hacia))
        elif a == "soltar":
            f, m = fs[i], FICHA["muerte"]
            if f <= m["suelta"]:
                # De la guardia a colgar de la mano derecha; la izquierda ya la ha soltado
                hacia = (G["mano.R"] @ cu.mano["R"][1] + V((-.25, 0, -.35))).normalized()
                s["arma"] = s["mano.R"] + G["mano.R"] @ cu.agarre["R"]
                G["arma"] = cu.orientar(G, hacia)
                suelta = (G["arma"].copy(), s["arma"].copy())
            else:
                u = min(1, (f - m["suelta"]) / (m["cae"] - m["suelta"]))
                d = V((*m["hacia"], 0)).normalized()
                tumbada = MAZA_PLANA(d)
                G["arma"] = suelta[0].to_quaternion().slerp(tumbada.to_quaternion(), u).to_matrix()
                x, y_ = (suelta[1][j] + (m["sitio"][j] - suelta[1][j]) * u for j in (0, 1))
                s["arma"] = V((x, y_, suelta[1].z * (1 - u * u) + .3 * u * u))
                z = cu.malla(G, s, slice(cu.nc, None))[:, 2].min()
                s["arma"].z -= z if u >= 1 or z < 0 else 0
            fallos.append(0)
        else:
            fallos.append(cu.coger(G, s, a["centro"], a["hacia"]))
    datos["fallo"] = max(fallos)
    if bucle:
        fr.append(fr[0])
    return fr, datos


def MAZA_PLANA(d):
    """Giro que deja el arma tumbada de plano, con la cabeza hacia d."""
    f, y, _ = CU.mano["R"]
    fino = f                                            # la maza es delgada en este eje del reposo
    a = Matrix((y, fino, y.cross(fino))).transposed()
    b = Matrix((d, V((0, 0, 1)), d.cross(V((0, 0, 1))))).transposed()
    return b @ a.transposed()


def medir(cu, clip, fr, datos, N, bucle, ar, l0):
    mallas = [cu.malla(G, s) for G, s in fr]
    print(f"\n== {clip}: {N} fotogramas, {N / FPS:.2f} s")
    paso = max(1, N // 20)
    for l in LADOS:
        print(f"  suelo pie {l}", " ".join(f"{q[cu.pies[l], 2].min() * 100:4.1f}" for q in mallas[::paso]), "cm")
    print("  suelo cuerpo", " ".join(f"{q[:cu.nc, 2].min() * 100:4.1f}" for q in mallas[::paso]), "cm")
    print("  suelo arma  ", " ".join(f"{q[cu.nc:, 2].min() * 100:4.0f}" for q in mallas[::paso]), "cm")
    for l in LADOS:
        rod = [math.degrees((s[f"espinilla.{l}"] - s[f"muslo.{l}"]).angle(s[f"pie.{l}"] - s[f"espinilla.{l}"])) for _, s in fr]
        cod = [math.degrees((s[f"antebrazo.{l}"] - s[f"brazo.{l}"]).angle(s[f"mano.{l}"] - s[f"antebrazo.{l}"])) for _, s in fr]
        mu = [math.degrees((G[f"mano.{l}"] @ cu.mano[l][0]).angle(s[f"mano.{l}"] - s[f"antebrazo.{l}"])) for G, s in fr]
        print(f"  {l}: rodilla {min(rod):.0f}..{max(rod):.0f}  codo {min(cod):.0f}..{max(cod):.0f}  muneca hasta {max(mu):.0f} grados (en {int(np.argmax(mu))})")
    est = np.array([np.abs(np.linalg.norm(q[ar[:, 0]] - q[ar[:, 1]], axis=1) / l0 - 1) for q in mallas])[:, l0 > .02]
    print(f"  piel estirada: media {est.mean() * 100:.1f} %, el 1 % peor {np.percentile(est, 99) * 100:.0f} %")
    print(f"  las manos no llegan al arma por {datos['fallo'] * 100:.1f} cm")
    # Cuanto se mete el arma en el cuerpo, con el cuerpo como capsulas entre huesos (sin las manos)
    hondo = []
    for q, (G, s) in zip(mallas, fr):
        arma, peor = q[cu.nc:], 0
        cabeza = s["cabeza"] + G["cabeza"] @ V((0, 0, .11))
        for a, b, r in [(cabeza, cabeza, .12), (s["cadera"], s["pecho"], .14), (s["pecho"], s["cuello"], .14)] + [
                (s[f"{x}.{l}"], s[f"{y}.{l}"], r) for l in LADOS for x, y, r in (("muslo", "espinilla", .09), ("espinilla", "pie", .08))]:
            a, d = np.array(a), np.array(b) - np.array(a)
            k = np.clip((arma - a) @ d / max(d @ d, 1e-9), 0, 1)
            peor = max(peor, r - np.linalg.norm(arma - a - k[:, None] * d, axis=1).min())
        hondo.append(peor)
    print("  arma dentro del cuerpo", " ".join(f"{x * 100:4.1f}" for x in hondo[::paso]), "cm")
    salto = [np.linalg.norm(mallas[i + 1] - mallas[i], axis=1).max() for i in range(N)]
    print(f"  mayor movimiento entre fotogramas {max(salto):.2f} m (en {int(np.argmax(salto))})")
    if bucle:
        print(f"  ultimo igual que el primero: {np.abs(mallas[0] - mallas[-1]).max():.5f} m; primer paso {salto[0]:.3f}, ultimo {salto[-1]:.3f}")
    if "velocidad" in datos:
        print(f"  velocidad natural {datos['velocidad']:.2f} m/s")


def animar(cu, malla):
    me = malla.data
    ar = np.array([tuple(e.vertices) for e in me.edges])
    l0 = np.linalg.norm(cu.co[ar[:, 0]] - cu.co[ar[:, 1]], axis=1)
    cu.esq.animation_data_create()
    for clip, fun, N, bucle in CLIPS:
        act = bpy.data.actions.new(clip)
        act.use_fake_user = act.use_frame_range = True
        act.frame_start, act.frame_end, act.use_cyclic = 0, N, bucle
        cu.esq.animation_data.action = act
        fr, datos = resolver(cu, clip, fun, N, bucle)
        antes = {}
        for f, (G, s) in enumerate(fr):
            cu.claves(G, s, f, antes)
        for cb in act.layers[0].strips[0].channelbags:
            for fc in cb.fcurves:
                for k in fc.keyframe_points:
                    k.interpolation = "LINEAR"
        medir(cu, clip, fr, datos, N, bucle, ar, l0)
    cu.esq.animation_data.action = None
    for clip, _, N, _ in CLIPS:
        pista = cu.esq.animation_data.nla_tracks.new()
        pista.name = clip
        st = pista.strips.new(clip, 0, bpy.data.actions[clip])
        st.name = clip
        st.extrapolation = "NOTHING"
        pista.mute = True


def fotos(esq):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "TEXTURE"
    sc.display.shading.show_shadows = True
    sc.view_settings.view_transform, sc.view_settings.exposure = "Standard", 1.0
    sc.world = bpy.data.worlds.new("m")
    sc.world.color = (.25, .28, .32)
    bpy.ops.mesh.primitive_plane_add(size=30)
    suelo = bpy.context.object
    suelo.location.z = -.004
    cam = bpy.data.cameras.new("c")
    oc = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(oc)
    sc.camera, cam.type = oc, "ORTHO"
    A, H, cols = 400, 400, 6
    sc.render.resolution_x, sc.render.resolution_y = A, H
    tmp = os.path.join(SALIDA, f"_{CUAL}.png")
    for clip, _, N, _ in CLIPS:
        esq.animation_data.action = bpy.data.actions[clip]
        n = 6 if clip == "Idle" else 12
        fs = [round(i * N / (n if clip in ("Idle", "Run") else n - 1)) for i in range(n)]
        vistas = {"perfil": (1, 0, .08), "frente": (0, -1, .08), "picado": (-.6, -.6, .85)}
        hojas = []
        for d in vistas.values():
            d = V(d).normalized()
            oc.location = V((-.1, .5 if clip == "Death" else -.15, 1.0)) + d * 20
            oc.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
            cam.ortho_scale = 3.2 if clip == "Death" else 2.9
            for f in fs:
                sc.frame_set(f)
                sc.render.filepath = tmp
                bpy.ops.render.render(write_still=True)
                im = bpy.data.images.load(tmp, check_existing=False)
                px = np.empty(A * H * 4, np.float32)
                im.pixels.foreach_get(px)
                bpy.data.images.remove(im)
                px = px.reshape(H, A, 4)
                px[:, -2:] = px[:2] = 1
                hojas.append(px)
        filas = math.ceil(len(hojas) / cols)
        hoja = np.zeros((filas * H, cols * A, 4), np.float32)
        for i, px in enumerate(hojas):
            fi = filas - 1 - i // cols
            hoja[fi * H:(fi + 1) * H, (i % cols) * A:(i % cols + 1) * A] = px
        im = bpy.data.images.new("h", cols * A, filas * H)
        im.pixels.foreach_set(hoja.ravel())
        im.filepath_raw, im.file_format = os.path.join(SALIDA, f"{CUAL}_{clip}.png"), "PNG"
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
        mesh_smooth_type="FACE", path_mode="STRIP", embed_textures=False,
        bake_anim=True, bake_anim_use_nla_strips=True, bake_anim_use_all_actions=False,
        bake_anim_use_all_bones=True, bake_anim_force_startend_keying=True,
        bake_anim_step=1, bake_anim_simplify_factor=0)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SALIDA, CUAL + ".blend"))


os.makedirs(SALIDA, exist_ok=True)
FUENTE, DURA = {}, {}
for _n in ("andar", "correr", "ataque", "muerte"):
    FUENTE[_n], DURA[_n] = leer(_n)
malla, esq, nombres, w, co, puntas, n_cuerpo = cargar()
CU = Cuerpo(esq, puntas, w, co, nombres, n_cuerpo)
G0, S0 = CU.fk(*base_pelea())
Z0 = {l: S0[f"pie.{l}"].z - CU.malla(G0, S0, CU.pies[l])[:, 2].min() for l in LADOS}
animar(CU, malla)
if FOTOS:
    fotos(esq)
if not SOLO:
    exportar(malla, esq)
print("LISTO")
