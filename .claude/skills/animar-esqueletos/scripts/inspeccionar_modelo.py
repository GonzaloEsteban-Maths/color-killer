"""Mira un modelo con esqueleto antes de animarlo: lista sus huesos y dibuja sus numeros.

  blender -b --factory-startup -P .claude/skills/animar-esqueletos/scripts/inspeccionar_modelo.py -- modelo.glb LARGO carpeta_de_salida

LARGO son los metros de la nariz a la cola. Las medidas salen ya a ese tamano, centradas y con los
pies en z = 0, igual que las usa animar_dinosaurios.py: se copian tal cual a su ficha.
Deja huesos_perfil.png (solo su lado izquierdo), huesos_frente.png y cabeza.png, esta con una cuadricula en metros.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

a = sys.argv[sys.argv.index("--") + 1:]
GLB, LARGO, SALIDA = a[0], float(a[1]), os.path.abspath(a[2])
os.makedirs(SALIDA, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(GLB))
esq = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
malla = next((o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups), None)
if not esq or not malla:
    sys.exit("Este .glb no trae esqueleto: descargalo de Meshy despues de ponerselo.")
if esq.animation_data:
    esq.animation_data_clear()
for o in (malla, esq):
    m = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = Matrix()
    o.data.transform(m)
for o in list(bpy.data.objects):
    if o not in (malla, esq):
        bpy.data.objects.remove(o)
for md in list(malla.modifiers):
    malla.modifiers.remove(md)
xs, ys, zs = zip(*(v.co for v in malla.data.vertices))
print("TAMANO original (x, y, z):", *(round(max(q) - min(q), 3) for q in (xs, ys, zs)))
if max(xs) - min(xs) > max(ys) - min(ys):
    print("OJO: es mas ancho que largo. O no mira hacia -Y, o no es un animal alargado.")
m = Matrix.Scale(LARGO / (max(ys) - min(ys)), 4) @ Matrix.Translation((0, -(max(ys) + min(ys)) / 2, -min(zs)))
malla.data.transform(m)
esq.data.transform(m)
co = [v.co.copy() for v in malla.data.vertices]
alto = max(c.z for c in co)
print(f"MODELO {len(co)} vertices, {len(malla.data.polygons)} caras, {len(esq.data.bones)} huesos, alto {alto:.2f} m")

grupo = {g.index: g.name for g in malla.vertex_groups}
cuantos = {}
for v in malla.data.vertices:
    if v.groups:
        n = grupo[max(v.groups, key=lambda g: g.weight).group]
        cuantos[n] = cuantos.get(n, 0) + 1


def num(n):
    return str(int(n[5:])) if n.startswith("Bone_") and n[5:].isdigit() else n


print("\nHUESOS: numero | sitio (x + es su izquierda, y - es delante, z arriba, en m) | punta | vertices que mueve")


def sub(b, k):
    h, t = b.head_local, b.tail_local
    print(f"{'  ' * k}{num(b.name)}  ({h.x:+.2f} {h.y:+.2f} {h.z:+.2f})  -> ({t.x:+.2f} {t.y:+.2f} {t.z:+.2f})  {cuantos.get(b.name, 0)}")
    for c in b.children:
        sub(c, k + 1)


for b in esq.data.bones:
    if not b.parent:
        sub(b, 0)

# ---------------------------------------------------------------- fotos
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "FLAT"
sc.display.shading.color_type = "OBJECT"
sc.view_settings.view_transform = "Standard"
sc.world = bpy.data.worlds.new("m")
sc.world.color = (.9, .9, .9)
malla.color = (.62, .62, .62, 1)
esq.hide_render = True
cam = bpy.data.cameras.new("c")
oc = bpy.data.objects.new("c", cam)
sc.collection.objects.link(oc)
sc.camera = oc
cam.type = "ORTHO"
cam.clip_end = 1000


def lineas(pares, grueso, color):
    cu = bpy.data.curves.new("l", "CURVE")
    cu.dimensions, cu.bevel_depth = "3D", grueso
    for p, q in pares:
        s = cu.splines.new("POLY")
        s.points.add(1)
        s.points[0].co, s.points[1].co = (*p, 1), (*q, 1)
    o = bpy.data.objects.new("l", cu)
    o.color = color
    sc.collection.objects.link(o)
    return o


def texto(t, donde, giro, tam, color):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.align_x, cu.align_y = t, tam, "CENTER", "CENTER"
    o = bpy.data.objects.new("t", cu)
    o.location, o.rotation_euler, o.color = donde, giro, color
    sc.collection.objects.link(o)
    return o


def foto(nombre, d, centro, ancho, alto_px, cosas):
    oc.location = centro + d * 50
    oc.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.ortho_scale = ancho
    sc.render.resolution_x, sc.render.resolution_y = 1600, alto_px
    sc.render.filepath = os.path.join(SALIDA, nombre)
    bpy.ops.render.render(write_still=True)
    for o in cosas:
        bpy.data.objects.remove(o)


def con_huesos(nombre, d, centro, ancho):
    giro = (-d).to_track_quat("-Z", "Y").to_euler()
    pegar = lambda p, k: p - d * p.dot(d) + d * (20 + k)      # delante del modelo, para que no lo tape
    pares, nums = [], []
    for b in esq.data.bones:
        if d.x and b.head_local.x < -.01 * LARGO:
            continue            # de perfil, solo su lado izquierdo: si no, los numeros se pisan
        pares.append((pegar(b.head_local, 0), pegar(b.tail_local, 0)))
        medio = b.head_local.lerp(b.tail_local, .4)
        nums.append(texto(num(b.name), pegar(medio, 1), giro, ancho * .013, (.75, 0, 0, 1)))
    foto(nombre, d, centro, ancho, 1100, [lineas(pares, ancho * .0009, (0, .2, .8, 1)), *nums])


con_huesos("huesos_perfil.png", Vector((1, 0, 0)), Vector((0, 0, alto / 2)), max(LARGO * 1.08, alto * 1.6))
con_huesos("huesos_frente.png", Vector((0, -1, 0)), Vector((0, 0, alto / 2)), alto * 1.6)

# Cabeza de perfil, con textura: de aqui se leen los puntos (y, z) de la linea de los labios.
morro = min(co, key=lambda c: c.y)
ancho = LARGO * .2
centro = Vector((0, morro.y + ancho * .45, morro.z + ancho * .05))
paso = .05 if ancho < 1.2 else .1
d = Vector((1, 0, 0))
giro = (-d).to_track_quat("-Z", "Y").to_euler()
pares, nums = [], []
for eje, lado in ((1, ancho / 2), (2, ancho * .36)):
    i = math.ceil((centro[eje] - lado) / paso)
    while i * paso < centro[eje] + lado:
        p, q = Vector((20, 0, 0)), Vector((20, 0, 0))
        p[eje] = q[eje] = i * paso
        o = 3 - eje
        fuera = ancho * .36 if eje == 1 else ancho / 2
        p[o], q[o] = centro[o] - fuera, centro[o] + fuera
        pares.append((p, q))
        t = p.copy()
        t[o] += ancho * .025
        t.x = 21
        nums.append(texto(f"{i * paso:.2f}", t, giro, ancho * .016, (0, 0, .8, 1)))
        i += 1
sc.display.shading.color_type = "TEXTURE"
sc.world.color = (.08, .08, .08)      # con textura las letras salen blancas
foto("cabeza.png", d, centro, ancho, 1150, [lineas(pares, ancho * .0004, (0, 0, .8, 1)), *nums])
print("\nLISTO", SALIDA)
