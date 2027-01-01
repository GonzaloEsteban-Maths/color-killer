"""Fase 1 de la migracion a 3D: guerrero de maza 1 con superficie continua y detalle para verse de cerca.

    blender --background --factory-startup --python refinar_guerrero.py

Lee ../modelos/guerrero_maza_1.blend, que no cambia, y usa su esqueleto, sus animaciones y sus materiales.
Crea guerrero_maza_1/guerrero_maza_1_3d.blend con cuatro mallas: guerrero_alto (el detallado, para hornear) y
guerrero_lod0, lod1 y lod2 (las ligeras, de cerca a lejos). Los rasgos que no pueden cambiar estan en su ficha.md.
Mide en metros, pisa en (0, 0, 0) y mira hacia -Y. El esqueleto sigue siendo el antiguo: se rehace en la fase 2.
"""
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Matrix, Vector as V, kdtree, noise

AQUI = os.path.dirname(os.path.abspath(__file__))
TRIANGULOS_LOD0 = 12000
# De lejos, cada parte tiene su limite y las piedras no se recortan: si se reduce todo a la vez, desaparecen las piezas pequenas.
# Lo que no esta aqui (cordones, anillos, ojos...) se cambia por las piezas simples de LEJOS.
LIMITES = {'guerrero_lod1': dict(piel=1700, pelo=650, manto=950, falda=450, calzado=200, canas=250, madera=350, piedra=999),
           'guerrero_lod2': dict(piel=650, pelo=260, manto=360, falda=210, calzado=90, canas=120, madera=160, piedra=999)}
random.seed(7)
bpy.ops.wm.open_mainfile(filepath=os.path.join(AQUI, '..', 'modelos', 'guerrero_maza_1.blend'))
bpy.context.preferences.filepaths.save_version = 0
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
MATS = {m.name: m for m in bpy.data.materials}
for o in [o for o in bpy.data.objects if o.type == 'MESH']: bpy.data.objects.remove(o)
arm.animation_data.action = None
for pb in arm.pose.bones: pb.matrix_basis = Matrix()

# ---- Articulaciones: las mismas que en modelar_guerrero.py ----
HOMBRO, CODO, MUNECA = V((.36, 0, 1.38)), V((.56, .03, 1.09)), V((.72, -.03, .82))
INGLE, RODILLA, TOBILLO = V((.17, 0, .78)), V((.22, -.04, .44)), V((.24, .03, .10))
LADOS = {'d': -1, 'i': 1}
espejo = lambda v, s: V((v.x * s, v.y, v.z))
MANO_D = arm.data.bones['maza'].head_local.copy()


# ---- Piezas: se apuntan en grupos y cada grupo acaba siendo una sola superficie ----
class Grupo:
    def __init__(self, mat, voxel=None, suaviza=0, relieve=None, mezcla=0, liso=True):
        self.mat, self.voxel, self.suaviza, self.relieve, self.mezcla, self.liso = mat, voxel, suaviza, relieve, mezcla, liso
        self.v, self.c, self.h = [], [], []
    def pieza(self, pts, caras, hueso):
        n = len(self.v)
        if hueso == 'cabeza': pts = [CARA + (p - CARA) * 1.05 for p in pts]       # cabeza algo mayor, sin salirse de la silueta
        self.v += pts; self.c += [[n + i for i in q] for q in caras]; self.h += [hueso(p) for p in pts] if callable(hueso) else [hueso] * len(pts)
CARA = V((0, -.08, 1.50))
_ico = {}
def ico(n):
    if n not in _ico:
        b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=n, radius=1); b.verts.index_update()
        _ico[n] = ([v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces]); b.free()
    return _ico[n]
def bola(g, c, r, hueso, eje=None, detalle=3):
    """eje: hacia donde mira el lado Z de la bola."""
    q = V(eje).to_track_quat('Z', 'Y').to_matrix() if eje else Matrix.Identity(3)
    pts, caras = ico(detalle); g.pieza([V(c) + q @ V((p.x * r[0], p.y * r[1], p.z * r[2])) for p in pts], caras, hueso)
def suave(pts, r, pasos=4):
    """Curva que pasa por todos los puntos."""
    pts = [V(p) for p in pts]; P, R = [], []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(pasos):
            t = k / pasos
            P.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); R.append(r[i] + (r[i + 1] - r[i]) * t)
    return P + [pts[-1]], R + [r[-1]]
def cadena(g, pts, r, hueso, lados=10, plano=1, ref=(0, -1, .01), cierra=False, pasos=4):
    """Tubo por una curva, con grosor r en cada punto. plano < 1 lo aplasta en la direccion ref."""
    if cierra: P, R = [V(p) for p in pts], list(r)
    else: P, R = suave(pts, r, pasos)
    n = len(P); ref = V(ref).normalized(); aros = []; centro = sum(P, V()) / n
    for i, p in enumerate(P):
        u = ((P[(i + 1) % n] - P[i - 1]) if cierra else (P[min(i + 1, n - 1)] - P[max(i - 1, 0)])).normalized()
        q = (p - centro) if cierra else ref
        z = q - u * q.dot(u)
        if z.length < 1e-3: z = u.orthogonal()
        z.normalize(); x = u.cross(z)
        aros.append([p + (x * math.cos(a) + z * math.sin(a) * plano) * R[i] for a in (k * math.tau / lados for k in range(lados))])
    pts2 = [q for a in aros for q in a]
    caras = [[i * lados + k, i * lados + (k + 1) % lados, ((i + 1) % n) * lados + (k + 1) % lados, ((i + 1) % n) * lados + k] for i in range(n if cierra else n - 1) for k in range(lados)]
    if not cierra:
        for i, s in ((0, -1), (n - 1, 1)):
            u = (P[1] - P[0] if i == 0 else P[-1] - P[-2]).normalized(); pts2.append(P[i] + u * s * R[i] * .6 * min(plano * 1.3, 1)); j = len(pts2) - 1
            caras += [[i * lados + k, i * lados + (k + 1) % lados, j] for k in range(lados)]
    g.pieza(pts2, caras, hueso)
def aro(g, c, eje, radio, grueso, hueso, plano=1, n=20, lados=7):
    eje = V(eje).normalized(); x = eje.orthogonal().normalized(); y = eje.cross(x)
    cadena(g, [V(c) + (x * math.cos(a) + y * math.sin(a)) * radio for a in (k * math.tau / n for k in range(n))], [grueso] * n, hueso, lados, plano, cierra=True)
def roca(g, c, r, hueso):
    b = bmesh.new()
    for k in range(26):
        q = V((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized(); b.verts.new(V(c) + V((q.x * r[0], q.y * r[1], q.z * r[2])) * random.uniform(.94, 1.06))
    s = bmesh.ops.convex_hull(b, input=b.verts); bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context='VERTS')
    b.verts.index_update()
    g.pieza([v.co.copy() for v in b.verts], [[v.index for v in f.verts] for f in b.faces], hueso); b.free()

veta = lambda e, f: lambda p: e * noise.noise(V((p.x * f[0], p.y * f[1], p.z * f[2])))
piel = Grupo('piel', .0105, 5, None, 10)
pelo = Grupo('pelo', .0085, 1, veta(.007, (38, 38, 8)))
manto = Grupo('manto', .0095, 1, veta(.008, (34, 34, 8)))
falda = Grupo('cuero', .0105, 2, veta(.005, (26, 26, 9)))
cuero = Grupo('cuero'); calzado = Grupo('cuero', .0105, 3, veta(.006, (22, 22, 22)))
hueso = Grupo('hueso'); canas = Grupo('hueso', .0095, 2)
pintura = Grupo('pintura'); iris = Grupo('pelo')
madera = Grupo('madera', .0105, 2, veta(.011, (24, 5, 24))); piedra = Grupo('piedra', liso=False)
GRUPOS = dict(piel=piel, pelo=pelo, manto=manto, falda=falda, cuero=cuero, calzado=calzado, hueso=hueso, canas=canas, pintura=pintura, iris=iris, madera=madera, piedra=piedra)
LEJOS = {m: Grupo(m) for m in ('hueso', 'pintura', 'cuero', 'pelo')}

# ---- Tronco ----
bola(piel, (0, .01, .86), (.25, .20, .17), 'cadera')
bola(piel, (0, -.02, 1.02), (.242, .192, .22), 'torso')
bola(piel, (0, .00, 1.24), (.365, .235, .235), 'torso')
for s in (-1, 1):
    bola(piel, (.15 * s, -.155, 1.265), (.168, .105, .122), 'torso')                          # pectorales
    for z, y in ((1.125, -.198), (1.04, -.200), (.955, -.184)): bola(piel, (.062 * s, y, z), (.060, .036, .043), 'torso')
    for k in range(3): bola(piel, (.215 * s, -.125 + k * .02, 1.13 - k * .055), (.05, .06, .024), 'torso', (-.5 * s, 0, 1))      # costados
    bola(piel, (.26 * s, .07, 1.19), (.10, .12, .19), 'torso'); bola(piel, (.11 * s, .125, .84), (.12, .10, .13), 'cadera')
    cadena(piel, [(0, .03, 1.49), (.15 * s, .03, 1.47), (.30 * s, .01, 1.42)], [.08, .085, .08], 'torso')
cadena(piel, [(0, .01, 1.36), (0, -.03, 1.46), (0, -.08, 1.58)], [.13, .118, .11], 'torso')

# ---- Cabeza ----
bola(piel, (0, -.12, 1.62), (.142, .150, .165), 'cabeza'); bola(piel, (0, -.165, 1.53), (.108, .105, .08), 'cabeza')
cadena(piel, [(-.118, -.205, 1.66), (-.06, -.252, 1.676), (0, -.262, 1.670), (.06, -.252, 1.676), (.118, -.205, 1.66)], [.022, .031, .027, .031, .022], 'cabeza')
cadena(piel, [(0, -.258, 1.665), (0, -.288, 1.63), (0, -.312, 1.598)], [.018, .024, .034], 'cabeza')
for s in (-1, 1):
    bola(piel, (.027 * s, -.288, 1.594), (.024, .026, .019), 'cabeza'); bola(piel, (.082 * s, -.212, 1.588), (.05, .048, .034), 'cabeza')
    bola(piel, (.148 * s, -.085, 1.615), (.02, .038, .052), 'cabeza')
    bola(hueso, (.056 * s, -.250, 1.633), (.029, .025, .021), 'cabeza', detalle=2); bola(iris, (.053 * s, -.268, 1.632), (.0135, .011, .0145), 'cabeza', detalle=2)
    cadena(pintura, [(.040 * s, -.262, 1.600), (.085 * s, -.250, 1.592), (.125 * s, -.212, 1.598)], [.016, .021, .014], 'cabeza', plano=.7)
    cadena(pelo, [(.014 * s, -.282, 1.674), (.065 * s, -.276, 1.693), (.122 * s, -.226, 1.680)], [.019, .022, .010], 'cabeza')
    cadena(pelo, [(.004 * s, -.306, 1.566), (.05 * s, -.292, 1.556), (.098 * s, -.255, 1.500)], [.021, .027, .008], 'cabeza')      # bigote
bola(pelo, (0, -.045, 1.700), (.164, .154, .120), 'cabeza')
for k in range(11):                                       # melena: mechones gruesos que se separan y acaban en punta
    a = math.radians(-115 + k * 23); x, y = math.sin(a), math.cos(a); baja = (0, .055, .02)[k % 3]
    cadena(pelo, [(x * .10, y * .09 - .04, 1.79), (x * .158, y * .150 - .04, 1.70), (x * .198, y * .198 - .035, 1.605), (x * .250, y * .255 - .03, 1.485 + baja)],
           [.046, .060, .046, .004], 'cabeza', 8)
for k in range(10):                                       # segunda capa, mas corta, en los huecos
    a = math.radians(-103 + k * 23); x, y = math.sin(a), math.cos(a)
    cadena(pelo, [(x * .06, y * .05 - .03, 1.825), (x * .138, y * .124 - .04, 1.775), (x * .186, y * .178 - .035, 1.69), (x * .234, y * .230 - .03, 1.590 + (k % 2) * .03)],
           [.036, .046, .036, .004], 'cabeza', 8)
bola(pelo, (0, -.195, 1.515), (.112, .088, .092), 'cabeza')
for k in range(-4, 5):                                    # barba en punta
    x = k * .027; fin = 1.285 + abs(k) * .034
    cadena(pelo, [(x, -.245 + abs(x) * .5, 1.54), (x * .95, -.275 + abs(x) * .4, 1.46), (x * .55, -.262, fin)], [.034, .038, .008], 'cabeza', 8)
cadena(pelo, [(0, -.01, 1.80), (0, .035, 1.865), (0, .07, 1.905), (0, .165, 1.94)], [.060, .078, .060, .007], 'cabeza')       # mono
for s in (-1, 1): cadena(pelo, [(.02 * s, .04, 1.87), (.04 * s, .09, 1.90), (.055 * s, .145, 1.895)], [.045, .04, .006], 'cabeza', 8)
aro(cuero, (0, .003, 1.822), (0, .5, .8), .062, .014, 'cabeza')
cadena(hueso, [(-.150, .02, 1.862), (0, .025, 1.852), (.150, .02, 1.862)], [.023, .019, .023], 'cabeza', 8)
for s in (-1, 1):
    for z in (-.016, .016): bola(hueso, (.157 * s, .02, 1.862 + z), (.022, .022, .022), 'cabeza', detalle=2)

# ---- Manto azul: base y tres capas de mechones ----
CM, RM = V((0, .06, 1.40)), V((.385, .205, .118))
bola(manto, CM, RM, 'torso'); bola(manto, (.30, .02, 1.42), (.185, .190, .135), 'torso', (.35, 0, 1)); bola(manto, (-.285, .04, 1.42), (.170, .178, .125), 'torso', (-.35, 0, 1))
en_manto = lambda a, e, k=1: CM + V((math.sin(a) * math.cos(e) * RM.x, math.cos(a) * math.cos(e) * RM.y, math.sin(e) * RM.z)) * k
for k in range(21):                                       # flecos largos de la espalda: largos y cortos, como los del sprite
    a = math.radians(-115 + k * 11.5); x, y = math.sin(a) * .36, math.cos(a) * .19 + .06; j = k / 2
    largo = .19 if k % 2 else (.37 if abs(j - 5) < 2.6 else .25) + ((k // 2) % 2) * .06
    cadena(manto, [(x * .93, y * .95, 1.45), (x * 1.08, y * 1.13 + .01, 1.38), (x * 1.11, y * 1.24 + .02, 1.40 - largo * .6), (x * 1.13, y * 1.27 + .02, 1.38 - largo)],
           [.055, .060, .036 if k % 2 else .050, .005], 'torso', 8, .7, (x, y, 0))
for capa, (n, e, abre) in enumerate(((19, .35, 128), (15, .85, 150))):
    for k in range(n):
        a = math.radians(-abre + (k + .5 * capa) * 2 * abre / (n - 1)); baja = random.uniform(.75, 1)
        cadena(manto, [en_manto(a, e + .45, .97), en_manto(a, e + .1, 1.06), en_manto(a, e - .35 * baja, 1.13), en_manto(a, e - .75 * baja, 1.16)],
               [.040, .048, .036, .007], 'torso', 8, .75, (math.sin(a), math.cos(a), .4))
for s in (-1, 1):                                         # mechones que caen sobre los hombros
    for k in range(7):
        a = math.radians(-75 + k * 25); d = V((math.cos(a) * s, math.sin(a), 0)); c = V((.29 * s, .03, 1.42))
        cadena(manto, [c + d * .05 + V((0, 0, .10)), c + d * .125 + V((0, 0, .07)), c + d * .172 + V((0, 0, -.005)), c + d * .182 + V((0, 0, -.085 - (k % 2) * .03))],
               [.040, .046, .036, .007], 'torso', 8, .75, d)

# ---- Collar de colmillos, sobre un cordon ----
collar = []
for k in range(13):
    a = math.radians(-78 + k * 13); collar.append((math.sin(a) * .222, -math.cos(a) * .215 - .055, 1.395 + .03 * (1 - math.cos(a))))
cadena(cuero, collar, [.015] * 13, 'torso', 6)
for k in range(7):
    a = math.radians(-60 + k * 20); x, y = math.sin(a) * .225, -math.cos(a) * .218 - .06; l = .135 - abs(k - 3) * .012
    cadena(hueso, [(x, y, 1.405), (x * 1.06, y - .024, 1.345), (x * 1.05, y - .018, 1.40 - l)], [.030, .025, .004], 'torso', 8)

# ---- Taparrabos ----
bola(falda, (0, .01, .825), (.278, .228, .105), 'cadera')
for k in range(24):                                       # dos capas de tiras, con las puntas desiguales
    a = k * math.tau / 24; dentro = k % 2; x, y = math.sin(a), math.cos(a); largo = (.31 if k % 4 == 2 else .25) - dentro * .07 + random.uniform(-.015, .015)
    cadena(falda, [(x * .235, y * .185 + .01, .87), (x * .285, y * .238 + .01, .80), (x * (.318 - .03 * dentro), y * (.276 - .03 * dentro) + .01, .86 - largo * .7), (x * (.318 - .03 * dentro), y * (.282 - .03 * dentro) + .01, .81 - largo)],
           [.046, .052, .041, .012], 'cadera', 8, .6, (x, y, 0))
cadena(falda, [V((math.sin(a) * .262, math.cos(a) * .222 + .012, .872)) for a in (k * math.tau / 24 for k in range(24))], [.042] * 24, 'cadera', 8, .8, cierra=True)
CINTO = [V((math.sin(a) * .272, math.cos(a) * .225 + .005, .905)) for a in (k * math.tau / 24 for k in range(24))]
cadena(cuero, CINTO, [.030] * 24, 'cadera', 8, .6, cierra=True)
bola(hueso, (0, -.243, .875), (.070, .030, .056), 'cadera'); aro(hueso, (0, -.262, .875), (0, 1, 0), .042, .013, 'cadera')

# ---- Brazos, manos y piernas ----
def dedo(l, pts, r):
    b = arm.data.bones['mano_' + l].matrix_local; cadena(piel, [b @ (V((0, .09, 0)) + (V(p) - V((0, .09, 0))) * 1.10) for p in pts], [q * 1.10 for q in r], 'mano_' + l, 8)
for l, s in LADOS.items():
    h, c, m, i, r, t = (espejo(p, s) for p in (HOMBRO, CODO, MUNECA, INGLE, RODILLA, TOBILLO))
    B, A, M, U, P_, F = (n + '_' + l for n in ('brazo', 'antebrazo', 'mano', 'muslo', 'pierna', 'pie'))
    u = (c - h).normalized(); delante = V((0, -1, 0)); fuera = V((s, 0, .4)).normalized()
    bola(piel, h + u * .012, (.143, .143, .150), B, u); cadena(piel, [h, h.lerp(c, .35), h.lerp(c, .7), c], [.120, .116, .104, .092], B, 14)
    bola(piel, h.lerp(c, .55) + delante * .045, (.070, .066, .115), B, u); bola(piel, h.lerp(c, .48) - delante * .045, (.066, .060, .12), B, u)
    u = (m - c).normalized(); largo = (m - c).length
    cadena(piel, [c, c.lerp(m, .3), c.lerp(m, .65), m], [.095, .111, .092, .070], A, 14); corte = (c - h).normalized() + u; bola(piel, c, (.124, .124, .124), lambda q, c=c, n=corte, a=A, b=B: a if (q - c).dot(n) > 0 else b)
    for q, mat, g, d in ((.10, pintura, .020, .100), (.135, pintura, .024, .103), (.17, pintura, .020, .099), (.23, cuero, .019, .092), (.27, cuero, .022, .091), (.31, cuero, .019, .085)):
        aro(mat, c + u * q, u, d, g, A)
    cadena(pintura, [c + u * .088, c + u * .135, c + u * .182], [.108, .114, .106], A, 16); cadena(cuero, [c + u * .218, c + u * .27, c + u * .322], [.101, .101, .093], A, 16)
    # Puno cerrado: dorso por fuera, cuatro dedos que rodean el mango y el pulgar por encima
    ml = arm.data.bones[M].matrix_local; med = 1 if (ml.to_3x3().inverted() @ V((-s, 0, 0))).x > 0 else -1; ap = 1 if l == 'd' else .72
    bola(piel, ml @ V((-med * .045, .07, .002)), (.052, .088, .094), M, ml.to_3x3() @ V((0, 0, 1))); cadena(piel, [ml @ V((0, -.03, 0)), ml @ V((-med * .012, .035, 0))], [.072, .066], M)
    if l == 'i': bola(piel, ml @ V((0, .085, 0)), (.05, .05, .075), M, ml.to_3x3() @ V((0, 0, 1)))
    for k in range(4):
        z = .066 - k * .044; g = (.0265, .028, .027, .023)[k]
        dedo(l, [(-med * .062, .115, z), (-med * .022, .172, z), (med * .046 * ap, .158, z), (med * .078 * ap, .10, z), (med * .052 * ap, .052, z)], [g * 1.05, g * 1.12, g, g, g * .85])
    dedo(l, [(-med * .03, .025, .066), (med * .030, .040, .098), (med * .078 * ap, .085, .094), (med * .082 * ap, .125, .070)], [.036, .034, .030, .024])
    # Piernas
    u = (r - i).normalized(); cadena(piel, [i, i.lerp(r, .35), i.lerp(r, .7), r], [.142, .145, .122, .102], U, 14); bola(piel, i.lerp(r, .5) + delante * .03, (.095, .09, .16), U, u)
    cadena(piel, [r, r.lerp(t, .35), r.lerp(t, .7), t], [.102, .112, .09, .075], P_, 14); bola(piel, r + delante * .05, (.07, .06, .07), P_)
    # Espinilleras: laminas de hueso atadas
    u = (t - r).normalized(); x = u.orthogonal().normalized(); y = u.cross(x); a0, a1 = r + (t - r) * .33, r + (t - r) * .97
    cadena(canas, [a0, a0.lerp(a1, .5), a1], [.102, .106, .098], P_, 14)
    for k in range(8):
        a = k * math.tau / 8 + .2; d = x * math.cos(a) + y * math.sin(a); alto = random.uniform(-.03, .015)
        cadena(canas, [a0 + d * .088 + u * alto, a0.lerp(a1, .25) + d * .097, a0.lerp(a1, .7) + d * .092, a1 + d * .084], [.034, .043, .039, .034], P_, 8, .75, d)
    for q, d in ((.16, .124), (.86, .119)): aro(cuero, a0.lerp(a1, q), u, d, .010, P_)
    # Botas de piel, con vuelta en el tobillo
    bola(calzado, t + V((0, .035, -.036)), (.080, .085, .064), F); bola(calzado, t + V((0, -.065, -.030)), (.092, .135, .070), F); bola(calzado, t + V((.004 * s, -.172, -.046)), (.097, .088, .054), F)
    cadena(calzado, [t + V((0, .01, -.02)), t + V((0, 0, .03))], [.085, .092], F)
    for q in (-.10, -.16): cadena(cuero, [t + V((x * .1, q + .02 * x, -.032 + .068 * math.sqrt(max(0, 1 - x * x)) * (1 if q > -.12 else .78))) for x in (-.95, -.6, 0, .6, .95)], [.011] * 5, F, 6)

# ---- Maza: tronco nudoso, piedras encajadas y ataduras ----
p = lambda d, x=0, z=0: MANO_D + V((x, -d, z))
cadena(madera, [p(-.235), p(-.18), p(-.02), p(.22, .006), p(.42, -.004), p(.60), p(.78, .006), p(.95), p(1.07)], [.050, .057, .046, .054, .078, .116, .160, .186, .128], 'maza', 16)
for k in range(7):
    a = k * 2.4; d = (.30, .60, .70, .78, .90, 1.02, 1.05)[k]; g = (.055, .11, .135, .155, .17, .15, .12)[k]
    bola(madera, p(d, math.cos(a) * g, math.sin(a) * g), (.036, .045, .036), 'maza')
for k in range(5):
    a = k * math.tau / 5 + .3; d = .82 + (k % 2) * .13; roca(piedra, p(d, math.cos(a) * .165, math.sin(a) * .165), (.108, .114, .108), 'maza')
for k in range(4): aro(hueso, p(.452 + k * .032), (0, 1, 0), .088 + k * .006, .022, 'maza')
aro(cuero, p(.725), (0, 1, .10), .150, .017, 'maza'); aro(cuero, p(1.055), (0, 1, -.06), .142, .016, 'maza')
cadena(cuero, [p(.12 + k * .005, math.cos(k * .8) * .056, math.sin(k * .8) * .056) for k in range(36)], [.011] * 36, 'maza', 5)


# ---- Adornos simples para las versiones de lejos ----
tubo = lambda g, a, b, r1, r2, h, n: cadena(LEJOS[g], [a, b], [r1, r2], h, n, pasos=1)
tubo('hueso', p(.44), p(.56), .106, .124, 'maza', 9); tubo('hueso', V((-.165, .02, 1.862)), V((.165, .02, 1.862)), .028, .028, 'cabeza', 5)
bola(LEJOS['hueso'], (0, -.250, .875), (.072, .032, .058), 'cadera', detalle=1)
for k in range(7):
    a = math.radians(-60 + k * 20); bola(LEJOS['hueso'], (math.sin(a) * .233, -math.cos(a) * .225 - .078, 1.345), (.026, .022, .072), 'torso', detalle=1)
for l, s in LADOS.items():
    c, m = espejo(CODO, s), espejo(MUNECA, s); u = (m - c).normalized()
    tubo('pintura', c + u * .085, c + u * .185, .121, .117, 'antebrazo_' + l, 9); tubo('cuero', c + u * .215, c + u * .325, .110, .102, 'antebrazo_' + l, 9)
    bola(LEJOS['pintura'], (.085 * s, -.245, 1.595), (.044, .026, .020), 'cabeza', detalle=1); bola(LEJOS['hueso'], (.056 * s, -.252, 1.633), (.029, .024, .019), 'cabeza', detalle=1)
    bola(LEJOS['pelo'], (.053 * s, -.274, 1.632), (.014, .010, .015), 'cabeza', detalle=1); bola(LEJOS['pelo'], (.066 * s, -.262, 1.686), (.060, .030, .020), 'cabeza', detalle=1)


# ---- De piezas a mallas ----
def levantar(g, n):
    me = bpy.data.meshes.new(f'{g.mat}_{n}'); me.from_pydata(g.v, [], g.c); o = bpy.data.objects.new(me.name, me); bpy.context.scene.collection.objects.link(o)
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    huesos = g.h
    if g.voxel:
        q = o.modifiers.new('unir', 'REMESH'); q.mode, q.voxel_size = 'VOXEL', g.voxel; bpy.ops.object.modifier_apply(modifier=q.name)
        if g.suaviza: q = o.modifiers.new('alisar', 'SMOOTH'); q.factor, q.iterations = .5, g.suaviza; bpy.ops.object.modifier_apply(modifier=q.name)
        arbol = kdtree.KDTree(len(g.v))
        for i, v in enumerate(g.v): arbol.insert(v, i)
        arbol.balance(); huesos = [g.h[arbol.find(v.co)[1]] for v in me.vertices]
    if g.relieve:
        normales = [v.normal.copy() for v in me.vertices]
        for v, nn in zip(me.vertices, normales): v.co += nn * g.relieve(v.co)
    me.materials.clear(); me.materials.append(MATS[g.mat])
    for f in me.polygons: f.use_smooth = g.liso
    # Peso de cada hueso; en la piel se reparte en las articulaciones
    nombres = sorted(set(huesos)); w = np.zeros((len(huesos), len(nombres))); w[np.arange(len(huesos)), [nombres.index(q) for q in huesos]] = 1
    if g.mezcla:
        e = np.array([q.vertices[:] for q in me.edges]); cuantos = np.bincount(e.ravel(), minlength=len(w))[:, None]
        for _ in range(g.mezcla):
            s = np.zeros_like(w); np.add.at(s, e[:, 0], w[e[:, 1]]); np.add.at(s, e[:, 1], w[e[:, 0]]); w = (w + s / np.maximum(cuantos, 1)) / 2
        w[w < np.sort(w, 1)[:, -min(4, w.shape[1])][:, None]] = 0; w[w < .01] = 0; w /= w.sum(1, keepdims=True)
    for j, nombre in enumerate(nombres):
        vg = o.vertex_groups.new(name=nombre)
        for i in np.nonzero(w[:, j])[0]: vg.add([int(i)], float(w[i, j]), 'REPLACE')
    print('PIEZA', o.name, len(me.polygons), 'caras'); return o

triangulos = lambda o: sum(len(f.vertices) - 2 for f in o.data.polygons)
def copiar(o):
    q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); return q
def aligerar(o, cuantos):
    if triangulos(o) > cuantos:
        bpy.context.view_layer.objects.active = o
        q = o.modifiers.new('ligera', 'DECIMATE'); q.ratio = cuantos / triangulos(o); q.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier=q.name)
    return o
def unir(objetos, nombre):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objetos: o.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = o.data.name = nombre; return o

piezas = {n: levantar(g, n) for n, g in GRUPOS.items()}
simples = [levantar(g, 'lejos_' + n) for n, g in LEJOS.items()]
lejanas = [unir([aligerar(copiar(piezas[n]), q) for n, q in limites.items()] + [copiar(o) for o in simples], nombre) for nombre, limites in LIMITES.items()]
for o in simples: bpy.data.objects.remove(o)
alto = unir(list(piezas.values()), 'guerrero_alto')
ligero = aligerar(copiar(alto), TRIANGULOS_LOD0); ligero.name = ligero.data.name = 'guerrero_lod0'
mallas = [alto, ligero] + lejanas
for o in mallas:
    o.parent = arm; o.modifiers.new('esqueleto', 'ARMATURE').object = arm; o.hide_set(o is not mallas[1]); o.hide_render = o is not mallas[1]
    z = [v.co.z for v in o.data.vertices]; print('MALLA', o.name, triangulos(o), 'triangulos, de', round(min(z), 3), 'a', round(max(z), 3), 'm')
ac = bpy.data.actions['reposo']; arm.animation_data.action = ac; arm.animation_data.action_slot = ac.slots[0]
destino = os.path.join(AQUI, 'guerrero_maza_1', 'guerrero_maza_1_3d.blend')
bpy.ops.wm.save_as_mainfile(filepath=destino, compress=True)
print('HECHO', os.path.getsize(destino) // 1024, 'KB')
