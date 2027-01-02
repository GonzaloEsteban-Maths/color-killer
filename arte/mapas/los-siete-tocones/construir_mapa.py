# Los Siete Tocones en bloques grises.
#
# Uso:  blender -b --factory-startup --python construir_mapa.py
# Deja al lado: los-siete-tocones.blend, .fbx, .json y tres imagenes.
# Tambien se puede ejecutar dentro de Blender: borra lo que hizo la vez anterior y lo rehace.
#
# Las posiciones salen de docs/mapas/los-siete-tocones.svg, en metros desde su esquina de arriba a la izquierda.
import bpy, heapq, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector
from mathutils.geometry import delaunay_2d_cdt

# =====================================================================  MEDIDAS AJUSTABLES (metros)
ANCHO, ALTO = 288, 252              # mapa: 32 x 28 anchos de escuadron
TROZO = 36                          # lado de cada trozo de terreno: 4 anchos
TRIANGULO = 12                      # lado aproximado de los triangulos del llano
SOLDAR = 0.02                       # puntos mas juntos que esto se unen: evita triangulos diminutos
LADOS = 24                          # lados de cada tocon: 3 por cada sector de 45 grados
NIVEL = 3.0                         # alturas que se pisan: 0, 1 y 2 niveles
FILO = 0.9                          # franja de color «bloqueado» arriba de cada acantilado, para verlo desde la camara
PARED_HUECO = 3.0
PARED_HUECO_SUR = 1.5               # mas baja, para que no tape desde la camara
PARED_RAIGON = 9.0                  # decidido por la persona
ALTO_TRONCO, ANCHO_TRONCO = 6.0, 5.6  # el alto, decidido por la persona
RADIO_HOGAR, ALTO_HOGAR = 4.0, 1.0
RADIO_SARKA, LARGO_SARKA, ALTO_SARKA = 56 / 12, 12.4, 76 / 12   # lo que ocupa al chocar, Spec.md y su barra de vida
RADIO_RAPTOR = 14 / 12
ALTO_GUERRERO = 1.8
RITMO = 100 / 12                    # metros por segundo de los dinosaurios al correr (Selva 2)
RUTA_MINIMA = 110                   # una entrada mas cercana que esto no se usa
CAMARA_ANCHO = 113                  # metros que se ven a lo ancho, como en la captura de Godot
CAMARA_MIRA = (62, 177)

# nombre: centro, radio, niveles, cargas de ambar, sitio de la hoguera, radio de la zona de chozas
TOCONES = {
    'hueco':   dict(nombre='El Hueco',   c=(60, 70),   r=27, nivel=0, cargas=2, hogar=(60, 70),   obra=21.5),
    'alto':    dict(nombre='El Alto',    c=(140, 36),  r=21, nivel=2, cargas=1, hogar=(140, 32),  obra=18),
    'raigon':  dict(nombre='El Raigón',  c=(230, 56),  r=27, nivel=0, cargas=2, hogar=(232, 54),  obra=21.5),
    'intacto': dict(nombre='El Intacto', c=(238, 166), r=30, nivel=1, cargas=3, hogar=(238, 166), obra=27),
    'partido': dict(nombre='El Partido', c=(150, 212), r=27, nivel=1, cargas=2, hogar=(150, 212), obra=None),
    'escalon': dict(nombre='El Escalón', c=(52, 176),  r=30, nivel=1, cargas=2, hogar=(36, 176),  obra=27),
    'plaza':   dict(nombre='La Plaza',   c=(142, 122), r=36, nivel=0, cargas=3, hogar=(142, 122), obra=33),
}
# tocon, angulo en el plano (0 este, 90 sur), ancho, cuanto sobresale
RAMPAS = [('alto', 90, 12, 18), ('intacto', 0, 18, 9), ('intacto', 90, 18, 9), ('intacto', 180, 18, 9), ('intacto', 270, 18, 9),
          ('escalon', 315, 18, 9), ('escalon', 60, 18, 9)]
BOCAS_HUECO = [(45, 18), (200, 12)]                 # angulo, ancho
ANILLO_HUECO = (23, 27)                             # radios de la pared
ANILLO_RAIGON, ARCO_RAIGON = (23, 28), (250, 430)   # del angulo 250 al 70, pasando por el norte y el este
CORTE_ESCALON, RAMPA_ESCALON = 46, (46, 170, 54, 182)   # al oeste del corte, la terraza alta
PASO_PARTIDO = (141, 159)                           # el paso de abajo, entre los dos lados
RAMPAS_PARTIDO = [((132, 221, 141, 227), -1), ((159, 197, 168, 203), 1)]   # rectangulo y hacia donde suben
ZONAS_PARTIDO = [(133, 212, 6.5, 16), (167, 212, 6.5, 16)]   # elipses
MIRADORES = [('A', (196, 132), 7, 180), ('B', (94, 148), 7, 0), ('C', (102, 84), 6, 0)]
RAMPA_MIRADOR = (6, 6)                              # ancho y cuanto sobresale
TRONCOS = [((24, 106), (50, 116)), ((186, 84), (204, 106)), ((190, 178), (206, 202)), ((88, 170), (106, 188)), ((94, 42), (106, 58))]
HALLAZGOS = {'hueco': (47, 76, 'madera', 40), 'alto': (152, 39, 'huesos', 60), 'raigon': (217, 68, 'carne', 60),
             'partido': (167, 217, 'huesos', 60), 'escalon': (64, 190, 'carne', 60), 'plaza': (162, 137, 'carne', 80)}
BROTE, TRINEO = (253, 180), (191, 151, 15)          # x, y; el trineo, ademas, su giro
ENTRADAS = {'noroeste': (96, 0), 'noreste': (190, 0), 'este': (288, 112), 'sureste': (200, 252), 'suroeste': (98, 252), 'oeste': (0, 122)}

COLORES = {'transitable': '#7A6446', 'bloqueado': '#4B4036', 'construible': '#979A4C', 'rampa': '#E0CDA0', 'recurso': '#FF942E',
           'base': '#D9481F', 'guerrero': '#4F92DC', 'dinosaurio': '#C2402E', 'ruta': '#FF3B1F'}
# =====================================================================

NOMBRE = 'los-siete-tocones'
RAIZ = 'SieteTocones'
AQUI = os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else bpy.path.abspath('//')
TIPOS = list(COLORES)
E = 1e-4


# ---------------------------------------------------------------- plano -> mundo
def mundo(x, y):
    """El centro del mapa es el 0,0 y el norte queda arriba. En Unity, este Y es la Z."""
    return x - ANCHO / 2, ALTO / 2 - y


def polar(c, r, grados):
    a = math.radians(grados)
    return c[0] + r * math.cos(a), c[1] + r * math.sin(a)


def circulo(c, r, n=LADOS, ry=None):
    return [(c[0] + r * math.cos(k * math.tau / n), c[1] + (ry or r) * math.sin(k * math.tau / n)) for k in range(n)]


def caja(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def caja_girada(c, grados, u0, u1, ancho):
    a = math.radians(grados)
    return [(c[0] + u * math.cos(a) - v * math.sin(a), c[1] + u * math.sin(a) + v * math.cos(a))
            for u, v in ((u0, -ancho / 2), (u1, -ancho / 2), (u1, ancho / 2), (u0, ancho / 2))]


def dentro(p, pol):
    x, y = p
    si = False
    for (x1, y1), (x2, y2) in zip(pol, pol[1:] + pol[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            si = not si
    return si


def arco(c, r0, r1, a0, a1):
    n = max(2, round((a1 - a0) / (360 / LADOS)))
    ang = [a0 + (a1 - a0) * k / n for k in range(n + 1)]
    return [polar(c, r1, a) for a in ang] + [polar(c, r0, a) for a in reversed(ang)]


# ---------------------------------------------------------------- zonas del terreno
class Rampa:
    """Sube de z0 a z1 entre los dos lados de un rectangulo girado."""
    def __init__(self, nombre, pol, z0, z1, quien, ancho):
        self.nombre, self.pol, self.z0, self.z1, self.quien, self.ancho = nombre, pol, z0, z1, quien, ancho
        self.abajo = ((pol[1][0] + pol[2][0]) / 2, (pol[1][1] + pol[2][1]) / 2)
        self.arriba = ((pol[0][0] + pol[3][0]) / 2, (pol[0][1] + pol[3][1]) / 2)
        self.largo = math.dist(self.abajo, self.arriba)

    def z(self, p):
        d = ((self.arriba[0] - self.abajo[0]) / self.largo, (self.arriba[1] - self.abajo[1]) / self.largo)
        t = ((p[0] - self.abajo[0]) * d[0] + (p[1] - self.abajo[1]) * d[1]) / self.largo
        return self.z0 + (self.z1 - self.z0) * min(1, max(0, t))


def pie(r, ancho):
    """Donde empieza la rampa: justo por dentro del borde, para que no quede hueco en las esquinas."""
    return math.sqrt(r * r - ancho * ancho / 4) * math.cos(math.pi / LADOS) - 0.2


rampas = []
for t, a, w, l in RAMPAS:
    k = TOCONES[t]
    rampas.append(Rampa(f'{t}_{a}', caja_girada(k['c'], a, pie(k['r'], w), k['r'] + l, w), 0, NIVEL * k['nivel'], 'todos', w))
x0, y0, x1, y1 = RAMPA_ESCALON
rampas.append(Rampa('escalon_interior', caja(x0, y0, x1, y1), NIVEL, 2 * NIVEL, 'todos', y1 - y0))
for (x0, y0, x1, y1), lado in RAMPAS_PARTIDO:
    pol = caja(x0, y0, x1, y1) if lado < 0 else [(x1, y1), (x0, y1), (x0, y0), (x1, y0)]
    rampas.append(Rampa('partido_' + ('oeste' if lado < 0 else 'este'), pol, 0, NIVEL, 'tribu', y1 - y0))
for n, c, r, a in MIRADORES:
    w, l = RAMPA_MIRADOR
    rampas.append(Rampa('mirador_' + n, caja_girada(c, a, pie(r, w), r + l, w), 0, NIVEL, 'tribu', w))

bordes = {n: circulo(t['c'], t['r']) for n, t in TOCONES.items()}
cimas = {n: circulo(c, r, 12) for n, c, r, a in MIRADORES}
bocas = [caja_girada(TOCONES['hueco']['c'], a, 19, 31, w) for a, w in BOCAS_HUECO]
a_se, a_o = BOCAS_HUECO[0][0], BOCAS_HUECO[1][0]
# La boca recorta despues la pared: asi sus dos lados quedan paralelos y mide lo que dice el plano
pared_sur = arco(TOCONES['hueco']['c'], *ANILLO_HUECO, a_se, a_o)
pared_norte = arco(TOCONES['hueco']['c'], *ANILLO_HUECO, a_o, a_se + 360)
pared_raigon = arco(TOCONES['raigon']['c'], *ANILLO_RAIGON, *ARCO_RAIGON)
zonas = {n: [circulo(t['c'], t['obra'])] for n, t in TOCONES.items() if t['obra']}
zonas['partido'] = [circulo((x, y), rx, 16, ry) for x, y, rx, ry in ZONAS_PARTIDO]


filos = {n: circulo(t['c'], t['r'] - FILO) for n, t in TOCONES.items() if t['nivel']}
filos_cima = {n: circulo(c, r - FILO, 12) for n, c, r, a in MIRADORES}


def en_filo(n, p):
    if not dentro(p, filos[n]):
        return True
    if n == 'escalon':
        return CORTE_ESCALON - FILO < p[0] < CORTE_ESCALON and not RAMPA_ESCALON[1] < p[1] < RAMPA_ESCALON[3]
    return n == 'partido' and PASO_PARTIDO[0] - FILO < p[0] < PASO_PARTIDO[1] + FILO


def suelo(p):
    """Que hay en un punto: funcion de altura, tipo y quien puede estar ahi."""
    obra = any(dentro(p, z) for zs in zonas.values() for z in zs)
    for r in rampas:
        if dentro(p, r.pol):
            return r.z, 'rampa', r.quien
    for pol, z in ((pared_sur, PARED_HUECO_SUR), (pared_norte, PARED_HUECO), (pared_raigon, PARED_RAIGON)):
        if dentro(p, pol) and not any(dentro(p, b) for b in bocas):
            return (lambda q, z=z: z), 'bloqueado', 'nadie'
    for n, t in TOCONES.items():
        if t['nivel'] and dentro(p, bordes[n]):
            tipo = 'bloqueado' if en_filo(n, p) else 'construible' if obra else 'transitable'
            if n == 'partido':
                if PASO_PARTIDO[0] < p[0] < PASO_PARTIDO[1]:
                    break
                return (lambda q: NIVEL), tipo, 'tribu'
            z = NIVEL * t['nivel'] + (NIVEL if n == 'escalon' and p[0] < CORTE_ESCALON else 0)
            return (lambda q, z=z: z), tipo, 'todos'
    for n, pol in cimas.items():
        if dentro(p, pol):
            return (lambda q: NIVEL), 'transitable' if dentro(p, filos_cima[n]) else 'bloqueado', 'tribu'
    return (lambda q: 0.0), 'construible' if obra else 'transitable', 'todos'


def altura(x, y):
    return suelo((x, y))[0]((x, y))


# ---------------------------------------------------------------- triangular
def dseg(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def triangular():
    lineas = []
    def cerrar(pol):
        lineas.extend(zip(pol, pol[1:] + pol[:1]))
    for pol in [r.pol for r in rampas] + list(bordes.values()) + list(cimas.values()) + list(filos.values()) + list(filos_cima.values()) + bocas + [pared_sur, pared_norte, pared_raigon]:
        cerrar(pol)
    for zs in zonas.values():
        for z in zs:
            cerrar(z)
    def cortar_x(x, pol):
        ys = []
        for (x1, y1), (x2, y2) in zip(pol, pol[1:] + pol[:1]):
            if (x1 > x) != (x2 > x):
                ys.append(y1 + (y2 - y1) * (x - x1) / (x2 - x1))
        lineas.append(((x, min(ys)), (x, max(ys))))
    for x in (CORTE_ESCALON, CORTE_ESCALON - FILO):
        cortar_x(x, bordes['escalon'])
    for y in (RAMPA_ESCALON[1], RAMPA_ESCALON[3]):
        lineas.append(((CORTE_ESCALON - FILO, y), (CORTE_ESCALON, y)))
    for x in (*PASO_PARTIDO, PASO_PARTIDO[0] - FILO, PASO_PARTIDO[1] + FILO):
        cortar_x(x, bordes['partido'])
    for x in range(0, ANCHO + 1, TROZO):
        lineas.append(((x, 0), (x, ALTO)))
    for y in range(0, ALTO + 1, TROZO):
        lineas.append(((0, y), (ANCHO, y)))
    pts, aristas = [], []
    for a, b in lineas:
        aristas.append((len(pts), len(pts) + 1))
        pts += [Vector(a), Vector(b)]
    # Puntos sueltos para que los triangulos salgan de tamano parecido, al tresbolillo
    fila = 0
    y = TRIANGULO * 0.43
    while y < ALTO:
        x = TRIANGULO * (0.5 if fila % 2 else 1.0)
        while x < ANCHO:
            if all(dseg((x, y), a, b) > TRIANGULO * 0.35 for a, b in lineas):
                pts.append(Vector((x, y)))
            x += TRIANGULO
        y += TRIANGULO * 0.866
        fila += 1
    v, _, caras, *_ = delaunay_2d_cdt(pts, aristas, [], 0, SOLDAR)
    return [(p.x, p.y) for p in v], [list(c) for c in caras]


def construir_terreno():
    """Cada triangulo lleva la altura de su zona. Donde dos vecinos no coinciden, se levanta una pared."""
    V, caras = triangular()
    info, alturas_v, arista = [], {}, {}
    for i, c in enumerate(caras):
        (ax, ay), (bx, by), (cx, cy) = (V[k] for k in c)
        if (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) > 0:
            c.reverse()                                     # el plano tiene la Y hacia abajo: al darle la vuelta mira arriba
        f, tipo, quien = suelo(((ax + bx + cx) / 3, (ay + by + cy) / 3))
        zs = {k: round(f(V[k]), 4) for k in c}
        info.append((zs, tipo, quien, (int((ax + bx + cx) / 3 // TROZO), int((ay + by + cy) / 3 // TROZO))))
        for k in c:
            alturas_v.setdefault(k, set()).add(zs[k])
        for a, b in zip(c, c[1:] + c[:1]):
            arista.setdefault((min(a, b), max(a, b)), []).append(i)
    trozos, estorbos = {}, []
    def poner(trozo, tri, tipo):
        trozos.setdefault(trozo, []).append((tri, tipo))
    for i, c in enumerate(caras):
        poner(info[i][3], [(*V[k], info[i][0][k]) for k in c], info[i][1])
    for (a, b), suyas in arista.items():
        if len(suyas) != 2:
            continue
        i, j = suyas
        zi, zj = info[i][0], info[j][0]
        da, db = zi[a] - zj[a], zi[b] - zj[b]
        if max(abs(da), abs(db)) > 0.3 or (info[i][2] == 'todos') != (info[j][2] == 'todos'):
            estorbos.append((V[a], V[b]))
        if abs(da) < E and abs(db) < E:
            continue
        assert da * db > -E, f'dos zonas se cruzan en {V[a]}'
        if da + db < 0:
            i, j, zi, zj = j, i, zj, zi                     # i es la de arriba
        c = caras[i]
        if (c.index(a) + 1) % 3 != c.index(b):
            a, b = b, a                                     # a -> b en el sentido de la cara de arriba
        izq = [(*V[a], z) for z in sorted(h for h in alturas_v[a] if zj[a] - E <= h <= zi[a] + E)]
        der = [(*V[b], z) for z in sorted(h for h in alturas_v[b] if zj[b] - E <= h <= zi[b] + E)]
        m = n = 0
        while m < len(izq) - 1 or n < len(der) - 1:
            if n == len(der) - 1 or m < len(izq) - 1 and izq[m + 1][2] <= der[n + 1][2]:
                poner(info[i][3], [izq[m], der[n], izq[m + 1]], 'bloqueado'); m += 1
            else:
                poner(info[i][3], [izq[m], der[n], der[n + 1]], 'bloqueado'); n += 1
    return trozos, estorbos


# ---------------------------------------------------------------- Blender
def limpiar():
    if bpy.app.background and not bpy.data.filepath:
        for o in list(bpy.data.objects):                    # el cubo, la luz y la camara de un archivo nuevo
            bpy.data.objects.remove(o)
        for c in list(bpy.data.collections):
            bpy.data.collections.remove(c)
    vieja = bpy.data.collections.get(RAIZ)
    if vieja:
        for c in list(vieja.children_recursive):
            for o in list(c.objects):
                bpy.data.objects.remove(o)
            bpy.data.collections.remove(c)
        bpy.data.collections.remove(vieja)
    bpy.data.orphans_purge(do_recursive=True)


def crear_materiales():
    mats = {}
    for t, h in COLORES.items():
        m = bpy.data.materials.get('M_' + t) or bpy.data.materials.new('M_' + t)
        rgb = [int(h[k:k + 2], 16) / 255 for k in (1, 3, 5)]
        col = (*[c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb], 1)
        m.diffuse_color = col
        if not m.node_tree:
            m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = col
        b.inputs['Roughness'].default_value = 1
        b.inputs['Specular IOR Level'].default_value = 0
        mats[t] = m
    return mats


def malla(nombre, tris, col, centro=(0, 0, 0)):
    """tris: [(tres puntos del mundo, tipo)]"""
    ind, v, f, tipos = {}, [], [], sorted({t for _, t in tris}, key=TIPOS.index)
    for tri, _ in tris:
        cara = []
        for p in tri:
            k = tuple(round(c, 4) for c in p)
            if k not in ind:
                ind[k] = len(v)
                v.append([a - b for a, b in zip(k, centro)])
            cara.append(ind[k])
        f.append(cara)
    me = bpy.data.meshes.new(nombre)
    me.from_pydata(v, [], f)
    for t in tipos:
        me.materials.append(MATS[t])
    me.polygons.foreach_set('material_index', [tipos.index(t) for _, t in tris])
    me.update()
    o = bpy.data.objects.new(nombre, me)
    o.location = centro
    col.objects.link(o)
    return o


def prisma(nombre, pol, z0, z1, tipo, col, punta=False):
    """Un bloque de base poligonal. pol, en coordenadas del plano."""
    w = [mundo(*p) for p in pol]
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(w, w[1:] + w[:1])) < 0:
        w.reverse()
    n = len(w)
    cx, cy = sum(p[0] for p in w) / n, sum(p[1] for p in w) / n
    tris = []
    for k in range(n):
        a, b = w[k], w[(k + 1) % n]
        if punta:
            tris.append([(*a, z0), (*b, z0), (cx, cy, z1)])
        else:
            tris += [[(*a, z0), (*b, z0), (*b, z1)], [(*a, z0), (*b, z1), (*a, z1)]]
        if 0 < k < n - 1:
            if not punta:
                tris.append([(*w[0], z1), (*a, z1), (*b, z1)])
            tris.append([(*w[0], z0), (*b, z0), (*a, z0)])
    return malla(nombre, [(t, tipo) for t in tris], col, (cx, cy, z0))


limpiar()
MATS = crear_materiales()
raiz = bpy.data.collections.new(RAIZ)
bpy.context.scene.collection.children.link(raiz)
COL = {}
for n in ('Terreno', 'Bloques', 'Referencias', 'Rutas_no_exportar', 'Camaras_y_luz'):
    COL[n] = bpy.data.collections.new(n)
    raiz.children.link(COL[n])

trozos, estorbos = construir_terreno()
for (i, j), tris in sorted(trozos.items()):
    centro = (*mundo((i + .5) * TROZO, (j + .5) * TROZO), 0)
    malla(f'Terreno_{i}_{j}', [([(*mundo(p[0], p[1]), p[2]) for p in t], tipo) for t, tipo in tris], COL['Terreno'], centro)

hogares_estorbo = {}
solidos = []                                                # bloques que estorban al andar
for n, t in TOCONES.items():
    hx, hy = t['hogar']
    z = altura(hx, hy)
    pol = circulo((hx, hy), RADIO_HOGAR, 12)
    hogares_estorbo[n] = pol
    prisma('Base_' + n, pol, z, z + ALTO_HOGAR, 'base', COL['Bloques'])
    for k in range(t['cargas']):
        x, y = hx + (k - (t['cargas'] - 1) / 2) * 5, hy + 7.5
        prisma(f'Recurso_ambar_{n}_{k + 1}', circulo((x, y), 1.9, 8), altura(x, y), altura(x, y) + 0.3, 'recurso', COL['Bloques'])
for n, (x, y, que, cuanto) in HALLAZGOS.items():
    pol = [(x, y - 3.2), (x + 3.2, y), (x, y + 3.2), (x - 3.2, y)]
    prisma(f'Recurso_hallazgo_{n}', pol, altura(x, y), altura(x, y) + 1.5, 'recurso', COL['Bloques'])
    solidos.append(pol)
pol = circulo(BROTE, 4, 6)
prisma('Recurso_brote', pol, altura(*BROTE), altura(*BROTE) + 5, 'recurso', COL['Bloques'], punta=True)
solidos.append(pol)
pol = caja_girada(TRINEO[:2], TRINEO[2], -6, 6, 5)
prisma('Trineo_roto', pol, 0, 1, 'bloqueado', COL['Bloques'])
solidos.append(pol)
for k, (a, b) in enumerate(TRONCOS, 1):
    g = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
    pol = caja_girada(a, g, 0, math.dist(a, b), ANCHO_TRONCO)
    prisma(f'Tronco_{k}', pol, 0, ALTO_TRONCO, 'bloqueado', COL['Bloques'])
    solidos.append(pol)

# El dinosaurio mas grande, metido en el paso mas estrecho: la boca oeste de El Hueco. Delante, el guerrero
ang, _ = BOCAS_HUECO[1]
c = TOCONES['hueco']['c']
prisma('REF_Sarka', caja_girada(polar(c, 25, ang), ang, -LARGO_SARKA / 2, LARGO_SARKA / 2, RADIO_SARKA * 2), 0, ALTO_SARKA, 'dinosaurio', COL['Referencias'])
prisma('REF_Guerrero', caja_girada(polar(c, 35, ang), ang, -.25, .25, .7), 0, ALTO_GUERRERO, 'guerrero', COL['Referencias'])


# ---------------------------------------------------------------- rutas: quien cabe y por donde
def lados(pols):
    return np.array([(*a, *b) for p in pols for a, b in zip(p, p[1:] + p[:1])], float)


def holgura(P, S):
    """Distancia de cada punto al estorbo mas cercano."""
    P = np.asarray(P, float)
    d = np.full(len(P), 1e9)
    for x1, y1, x2, y2 in S:
        dx, dy = x2 - x1, y2 - y1
        t = np.clip(((P[:, 0] - x1) * dx + (P[:, 1] - y1) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
        np.minimum(d, np.hypot(P[:, 0] - x1 - t * dx, P[:, 1] - y1 - t * dy), out=d)
    return d


S_FIJO = np.vstack([np.array([(*a, *b) for a, b in estorbos]), lados(solidos)])
gx, gy = np.meshgrid(np.arange(ANCHO) + .5, np.arange(ALTO) + .5)
REJA = np.column_stack([gx.ravel(), gy.ravel()])
H_FIJO = holgura(REJA, S_FIJO)
H_HOGAR = {n: holgura(REJA, lados([p])) for n, p in hogares_estorbo.items()}


def muestras(ruta, paso=0.25):
    s = []
    for a, b in zip(ruta, ruta[1:]):
        k = max(1, int(math.dist(a, b) / paso))
        s += [(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k) for i in range(k)]
    return s + [ruta[-1]]


PASOS = [(a, b) for a in range(-2, 3) for b in range(-2, 3) if math.gcd(a, b) == 1]


def rutas_hacia(n, radio):
    """De cada entrada al hogar. Las demas bases cuentan como estorbo."""
    H = H_FIJO.copy()
    for m in H_HOGAR:
        if m != n:
            np.minimum(H, H_HOGAR[m], out=H)
    libre = (H > radio + 0.1).reshape(ALTO, ANCHO)
    meta = TOCONES[n]['hogar']
    # Llega cuando toca la hoguera
    dm = np.hypot(REJA[:, 0] - meta[0], REJA[:, 1] - meta[1]).reshape(ALTO, ANCHO)
    D, P, cola = {}, {}, []
    for y, x in zip(*np.where(libre & (dm < radio + RADIO_HOGAR + 1.2) & (dm > RADIO_HOGAR))):
        D[x, y] = dm[y, x]
        heapq.heappush(cola, (D[x, y], x, y))
    while cola:
        d, x, y = heapq.heappop(cola)
        if d > D[x, y]:
            continue
        for a, b in PASOS:
            u, v = x + a, y + b
            if 0 <= u < ANCHO and 0 <= v < ALTO and libre[v, u]:
                e = d + math.hypot(a, b)
                if e < D.get((u, v), 1e9) - 1e-9:
                    D[u, v], P[u, v] = e, (x, y)
                    heapq.heappush(cola, (e, u, v))
    def recto(a, b):
        q = muestras([a, b], 0.5)
        return all(libre[min(ALTO - 1, int(y)), min(ANCHO - 1, int(x))] for x, y in q) and holgura(q, S).min() >= radio + 0.05
    S = np.vstack([S_FIJO, lados([p for m, p in hogares_estorbo.items() if m != n])])
    salida = {}
    for e, (ex, ey) in ENTRADAS.items():
        k = min(ANCHO - 1, int(ex)), min(ALTO - 1, int(ey))
        if k not in D:
            salida[e] = None
            continue
        pts = [k]
        while pts[-1] in P:
            pts.append(P[pts[-1]])
        pts = [(x + .5, y + .5) for x, y in pts]
        r, i = [pts[0]], 0
        while i < len(pts) - 1:
            j = len(pts) - 1
            while j > i + 1 and not recto(pts[i], pts[j]):
                j -= 1 if j - i < 12 else 4
            j = max(j, i + 1)
            r.append(pts[j])
            i = j
        r.insert(0, (float(ex), float(ey)))
        largo = sum(math.dist(a, b) for a, b in zip(r, r[1:])) + math.dist(r[-1], meta)
        salida[e] = dict(puntos=r, largo=largo, holgura=float(holgura(muestras(r), S).min()))
    return salida


rutas = {n: {'raptor': rutas_hacia(n, RADIO_RAPTOR), 'sarka': rutas_hacia(n, RADIO_SARKA)} for n in TOCONES}
# Entrada valida: la ruta mas corta mide lo suficiente
validas = {n: [e for e in ENTRADAS if rutas[n]['raptor'][e] and rutas[n]['raptor'][e]['largo'] >= RUTA_MINIMA] for n in TOCONES}

for e in ENTRADAS:                                          # las mismas que ensena el plano: con el hogar en La Plaza
    tris = []
    for a, b in zip(*(lambda r: (r, r[1:]))(rutas['plaza']['raptor'][e]['puntos'])):
        g = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        q = [(*mundo(*p), 12.0) for p in caja_girada(a, g, 0, math.dist(a, b), 0.8)]
        tris += [([q[0], q[2], q[1]], 'ruta'), ([q[0], q[3], q[2]], 'ruta')]
    malla('Ruta_plaza_' + e, tris, COL['Rutas_no_exportar']).visible_shadow = False


# ---------------------------------------------------------------- comprobaciones
def revisar():
    cuenta, minima, tri_t, tri_b = {}, 1e9, 0, 0        # minima: el triangulo de terreno mas pequeno
    for o in COL['Terreno'].objects:
        for p in o.data.polygons:
            tri_t += 1
            minima = min(minima, p.area)
            q = [tuple(round(c, 3) for c in o.location + o.data.vertices[k].co) for k in p.vertices]
            for a, b in zip(q, q[1:] + q[:1]):
                cuenta.setdefault((min(a, b), max(a, b)), []).append(1 if a < b else -1)
    X, Y = ANCHO / 2, ALTO / 2
    def orilla(a, b):
        return any(abs(abs(a[i]) - m) < .01 and abs(a[i] - b[i]) < .01 for i, m in ((0, X), (1, Y)))
    peques = sum(p.area < 0.05 for o in COL['Terreno'].objects for p in o.data.polygons)
    huecos = [k for k, v in cuenta.items() if len(v) == 1 and not orilla(*k)]
    giradas = [k for k, v in cuenta.items() if len(v) == 2 and sum(v)]
    raras = [k for k, v in cuenta.items() if len(v) > 2]
    for c in ('Bloques', 'Referencias'):
        tri_b += sum(len(o.data.polygons) for o in COL[c].objects)
    return dict(triangulos_terreno=tri_t, triangulos_bloques=tri_b, trozos=len(COL['Terreno'].objects), huecos=len(huecos),
                caras_al_reves=len(giradas), aristas_compartidas_de_mas=len(raras), triangulo_mas_pequeno_m2=round(minima, 4), menores_de_0_05_m2=peques)


informe = revisar()
print('INFORME', json.dumps(informe))
for n in TOCONES:
    print('RUTAS', n, {e: (round(rutas[n]['raptor'][e]['largo']), f"{rutas[n]['sarka'][e]['largo']:.0f} holgura {rutas[n]['sarka'][e]['holgura']:.2f}" if rutas[n]['sarka'][e] else 'NO CABE') for e in validas[n]})


# ---------------------------------------------------------------- JSON
def pt(x, y, z=None):
    a, b = mundo(x, y)
    return dict(x=round(a, 2), y=round(altura(x, y) if z is None else z, 2), z=round(b, 2))


def enlistar(r):
    return None if r is None else dict(largo=round(r['largo'], 1), segundos=round(r['largo'] / RITMO, 1),
                                       hueco_minimo_a_cada_lado=round(r['holgura'], 2), puntos=[pt(*p) for p in r['puntos']])


datos = dict(
    mapa='Los Siete Tocones', version='bloques grises',
    coordenadas='Metros, como en Unity: x al este, y arriba, z al norte. El 0,0,0 es el centro del mapa.',
    ancho=ANCHO, alto=ALTO, lado_trozo=TROZO, alturas_que_se_pisan=[0, NIVEL, 2 * NIVEL],
    entradas=[dict(id=n, posicion=pt(*p, 0)) for n, p in ENTRADAS.items()],
    bases=[dict(id=n, nombre=t['nombre'], posicion=pt(*t['hogar']), radio=RADIO_HOGAR, cargas_ambar=t['cargas'],
                primer_hogar=n in ('hueco', 'escalon', 'plaza'), entradas_validas=validas[n]) for n, t in TOCONES.items()],
    zonas_construibles=[dict(base=n, contorno=[pt(*p, 0 if n in ('hueco', 'raigon', 'plaza') else None) for p in z],
                             nota='Dos alturas: la y de cada punto es la de su terraza' if n == 'escalon' else '') for n, zs in zonas.items() for z in zs],
    recursos=[dict(tipo='hallazgo', base=n, da=q, cantidad=k, posicion=pt(x, y)) for n, (x, y, q, k) in HALLAZGOS.items()]
        + [dict(tipo='ambar', base=n, cargas=t['cargas'], posicion=pt(*t['hogar'])) for n, t in TOCONES.items()]
        + [dict(tipo='brote', base='intacto', da='madera', cantidad=20, posicion=pt(*BROTE))],
    rampas=[dict(id=r.nombre, suben=r.quien, ancho=r.ancho, abajo=pt(*r.abajo, r.z0), arriba=pt(*r.arriba, r.z1),
                 grados=round(math.degrees(math.atan2(r.z1 - r.z0, r.largo)), 1)) for r in rampas],
    miradores=[dict(id=n, posicion=pt(*c, NIVEL), radio=r, suben='tribu') for n, c, r, a in MIRADORES],
    obstaculos=[dict(tipo='tronco', desde=pt(*a, 0), hasta=pt(*b, 0), ancho=ANCHO_TRONCO, alto=ALTO_TRONCO) for a, b in TRONCOS]
        + [dict(tipo='trineo', posicion=pt(*TRINEO[:2], 0))],
    rutas_enemigas=[dict(entrada=e, base=n, raptor=enlistar(rutas[n]['raptor'][e]), sarka=enlistar(rutas[n]['sarka'][e])) for n in TOCONES for e in validas[n]],
    comprobacion=informe)
with open(os.path.join(AQUI, NOMBRE + '.json'), 'w', encoding='utf-8') as f:
    json.dump(datos, f, ensure_ascii=False, indent=1)


# ---------------------------------------------------------------- FBX: x al este, y arriba y z al norte al abrirlo en Unity
def media_vuelta():
    """Unity ensena girado media vuelta lo que sale de Blender. Se gira antes de exportar y se deshace despues."""
    for c in ('Terreno', 'Bloques', 'Referencias'):
        for o in COL[c].objects:
            o.data.transform(Matrix.Diagonal((-1, -1, 1, 1)))
            o.location = (-o.location.x, -o.location.y, o.location.z)
    bpy.context.view_layer.update()


media_vuelta()
for o in bpy.data.objects:
    o.select_set(False)
for c in ('Terreno', 'Bloques', 'Referencias'):
    for o in COL[c].objects:
        o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(AQUI, NOMBRE + '.fbx'), use_selection=True, object_types={'MESH'}, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_ALL', bake_space_transform=True, mesh_smooth_type='FACE', bake_anim=False, path_mode='STRIP')
media_vuelta()
for o in bpy.data.objects:
    o.select_set(False)


# ---------------------------------------------------------------- imagenes
esc = bpy.context.scene
esc.unit_settings.system, esc.unit_settings.scale_length = 'METRIC', 1
esc.render.engine = 'BLENDER_EEVEE'
esc.view_settings.view_transform = 'Standard'
esc.render.image_settings.file_format = 'PNG'
esc.render.resolution_percentage = 100
mundo_luz = esc.world or bpy.data.worlds.new('World')
esc.world = mundo_luz
if not mundo_luz.node_tree:
    mundo_luz.use_nodes = True
fondo = next(n for n in mundo_luz.node_tree.nodes if n.type == 'BACKGROUND')
fondo.inputs[0].default_value, fondo.inputs[1].default_value = (1, 1, 1, 1), 0.45
sol = bpy.data.objects.new('Sol', bpy.data.lights.new('Sol', 'SUN'))
sol.data.energy, sol.data.angle = 2.4, 0.01
sol.rotation_euler = Vector((1, -0.8, -1.5)).to_track_quat('-Z', 'Y').to_euler()   # desde arriba a la izquierda
COL['Camaras_y_luz'].objects.link(sol)


def foto(nombre, mira, lejos, grados, ancho_m, px, rumbo=0, rutas_vistas=False):
    cam = bpy.data.objects.new('Camara_' + nombre, bpy.data.cameras.new('Camara_' + nombre))
    cam.data.type, cam.data.ortho_scale = 'ORTHO', ancho_m
    cam.data.clip_end = 1000
    g, r = math.radians(grados), math.radians(rumbo)
    cam.location = Vector(mira) + Vector((-math.sin(r) * math.cos(g), -math.cos(r) * math.cos(g), math.sin(g))) * lejos
    cam.rotation_euler = (math.pi / 2 - g, 0, -r)
    COL['Camaras_y_luz'].objects.link(cam)
    esc.camera = cam
    esc.render.resolution_x, esc.render.resolution_y = px
    COL['Rutas_no_exportar'].hide_render = not rutas_vistas
    esc.render.filepath = os.path.join(AQUI, nombre + '.png')
    bpy.ops.render.render(write_still=True)
    return cam


foto('cenital', (0, 0, 0), 300, 90, ANCHO, (ANCHO * 6, ALTO * 6), rutas_vistas=True)
bx, by = mundo(*polar(TOCONES['hueco']['c'], 27, BOCAS_HUECO[1][0]))
foto('paso-mas-estrecho', (bx, by, 1), 200, 50, 40, (1600, 1000), rumbo=105)
mx, my = mundo(*CAMARA_MIRA)
foto('camara-de-juego', (mx, my, 0), 300, 45, CAMARA_ANCHO, (1920, 991))

if bpy.app.background or os.path.basename(bpy.data.filepath) == NOMBRE + '.blend':
    bpy.context.preferences.filepaths.save_version = 0      # sin copia .blend1 al lado
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, NOMBRE + '.blend'), compress=True)
print('HECHO', AQUI, 'objetos', len(raiz.all_objects))
