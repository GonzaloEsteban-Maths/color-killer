"""Modela el guerrero con maza, le pone esqueleto y lo anima. Crea guerrero_maza_1.blend.

    blender --background --factory-startup --python modelar_guerrero.py
    blender --background --factory-startup --python modelar_guerrero.py -- lancero      (crea lancero_1.blend)
    blender --background --factory-startup --python modelar_guerrero.py -- arquero (crea arquero_1.blend)
    blender --background --factory-startup --python modelar_guerrero.py -- hechicero    (crea hechicero_1.blend)

    blender --background --factory-startup --python modelar_guerrero.py -- guardian

Con rango2 o rango3 detras (por ejemplo: -- lancero rango3) sale el aspecto intermedio o avanzado: lancero_3.blend.
El intermedio lleva hombreras de hueso y plumas; el avanzado, casco con cuernos, cresta y capa larga. El arma tambien crece.

El lancero tiene el mismo cuerpo, con jabalina en vez de maza, dos de repuesto a la espalda y sus propias posturas.
El arquero lleva un arco de madera y un carcaj a la espalda. La cuerda, las palas y la flecha son huesos aparte: al tensar,
la cuerda va con la mano y las palas se doblan. Entre dos disparos hace "tensar": coge otra flecha, la pone y empieza a tirar.
El hechicero tiene tunica larga, pelo blanco, cuernos y un baston con un cristal que crece al lanzar el hechizo.

Mide 1,8 m, pisa en (0, 0, 0) y mira hacia -Y, asi que su derecha es -X. La maza va en la mano derecha.
"""
import bpy, math, os, random, sys
from mathutils import Matrix, Vector as V

GUARDIAN = 'guardian' in sys.argv
LANCERO, ARCO, MAGO = ('lancero' in sys.argv, 'arquero' in sys.argv, 'hechicero' in sys.argv)
RANGO = 3 if 'rango3' in sys.argv else 2 if 'rango2' in sys.argv else 1
VARA = LANCERO or MAGO or ARCO      # llevan el arma de pie, a su lado
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0

# ---- Materiales: "paleta" dice de que familia de paleta.json salen sus colores ----
MATS = {}
for nombre, paleta, relieve, grano in (('piel', 'piel', .25, 9), ('pelo', 'pelo', .6, 16), ('cuero', 'cuero', .5, 12), ('manto', 'azul', .55, 13),
                                       ('pintura', 'azul', 0, 1), ('hueso', 'hueso', .2, 10), ('madera', 'cuero', .6, 9), ('piedra', 'roca', .5, 8)):
    m = bpy.data.materials.new(nombre); m['paleta'], m['relieve'], m['grano'] = paleta, relieve, float(grano)
    MATS[nombre] = m
if MAGO:
    MATS['pelo']['paleta'] = 'hueso'
    m = MATS['cristal'] = bpy.data.materials.new('cristal'); m['paleta'], m['relieve'], m['grano'] = 'magia', 0.0, 1.0

# ---- Articulaciones en la postura A ----
CADERA, CUELLO = V((0, 0, .80)), V((0, -.04, 1.46))
def espejo(v, lado): return V((v[0] * lado, v[1], v[2]))
HOMBRO, CODO, MUNECA = V((.36, 0, 1.38)), V((.56, .03, 1.09)), V((.72, -.03, .82))
INGLE, RODILLA, TOBILLO = V((.17, 0, .78)), V((.22, -.04, .44)), V((.24, .03, .10))
LADOS = {'d': -1, 'i': 1}
FRENTE, ARRIBA = V((0, -1, 0)), V((0, 0, 1))

HUESOS = {'cadera': (CADERA, V((0, 0, 1)), FRENTE, .15), 'torso': (V((0, 0, .86)), CUELLO - V((0, 0, .86)), FRENTE, .6),
          'cabeza': (CUELLO, V((0, -.10, 1)), FRENTE, .3)}
for l, s in LADOS.items():
    h, c, m, i, r, t = (espejo(p, s) for p in (HOMBRO, CODO, MUNECA, INGLE, RODILLA, TOBILLO))
    HUESOS.update({'brazo_' + l: (h, c - h, FRENTE, (c - h).length), 'antebrazo_' + l: (c, m - c, FRENTE, (m - c).length),
                   'mano_' + l: (m, m - c, FRENTE, .14), 'muslo_' + l: (i, r - i, FRENTE, (r - i).length),
                   'pierna_' + l: (r, t - r, FRENTE, (t - r).length), 'pie_' + l: (t, V((0, -1, 0)), ARRIBA, .2)})
MANO_D = espejo(MUNECA, -1) + (espejo(MUNECA, -1) - espejo(CODO, -1)).normalized() * .09
HUESOS['maza'] = (MANO_D, V((0, -1, 0)), ARRIBA, 1.0)
if GUARDIAN: HUESOS['escudo'] = (MUNECA, FRENTE, ARRIBA, .25)
# El arco, desde la mano: donde empieza a doblarse cada pala, donde acaba y donde queda la cuerda en reposo.
PALA, PUNTA, CUERDA = V((0, .20, -.01)), V((0, .84, -.32)), .32
if ARCO:
    HUESOS['flecha'] = HUESOS['maza']
    en_arco = lambda d, z: MANO_D + V((0, -d, z))
    for l, s in LADOS.items():
        a, b, c = en_arco(s * PALA.y, PALA.z), en_arco(s * PUNTA.y, PUNTA.z), en_arco(0, -CUERDA)
        HUESOS['pala_' + l] = (a, b - a, ARRIBA, (b - a).length); HUESOS['cuerda_' + l] = (b, c - b, ARRIBA, (c - b).length)
if MAGO: HUESOS['cristal'] = (MANO_D + V((0, -1.02, 0)), V((0, -1, 0)), ARRIBA, .2)      # crece desde su centro


def marco(cabeza, direccion, ref):
    """Matriz de un hueso: el eje Y sigue la direccion y el Z mira hacia ref."""
    y = direccion.normalized(); z = ref - y * ref.dot(y)
    if z.length < 1e-4: z = V((1, 0, 0)) - y * y.x
    z.normalize(); x = y.cross(z)
    return Matrix(((x.x, y.x, z.x, cabeza.x), (x.y, y.y, z.y, cabeza.y), (x.z, y.z, z.z, cabeza.z), (0, 0, 0, 1)))


arm = bpy.data.objects.new('esqueleto', bpy.data.armatures.new('esqueleto'))
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
for nombre, (cab, d, ref, largo) in HUESOS.items():
    b = arm.data.edit_bones.new(nombre); b.head = cab; b.tail = cab + d.normalized() * largo; b.align_roll(ref)
bpy.ops.object.mode_set(mode='OBJECT')
REPOSO = {n: marco(c, d, r) for n, (c, d, r, _) in HUESOS.items()}

# ---- Piezas ----
piezas = []
def acabar(o, mat, hueso, suave=True):
    o.data.materials.append(MATS[mat])
    for p in o.data.polygons: p.use_smooth = suave
    o.vertex_groups.new(name=hueso).add(range(len(o.data.vertices)), 1, 'REPLACE')
    piezas.append(o); return o
def bola(c, radios, mat, hueso, giro=(0, 0, 0), detalle=3, rugoso=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detalle, radius=1); o = bpy.context.object
    m = Matrix.Translation(V(c)) @ Matrix.Rotation(giro[2], 4, 'Z') @ Matrix.Rotation(giro[1], 4, 'Y') @ Matrix.Rotation(giro[0], 4, 'X') @ Matrix.Diagonal((*radios, 1))
    for v in o.data.vertices: v.co = m @ (v.co * (1 + random.uniform(-rugoso, rugoso)))
    return acabar(o, mat, hueso)
def tubo(a, b, r1, r2, mat, hueso, lados=12, tapas=True):
    a, b = V(a), V(b); m = marco(a, b - a, V((.13, -1, .21))); largo = (b - a).length
    pts, caras = [], []
    anillos = [(-r1 * .7, r1 * .7), (0, r1)] if tapas else [(0, r1)]
    anillos += [(largo * t, r1 + (r2 - r1) * t) for t in (.25, .5, .75)] + [(largo, r2)] + ([(largo + r2 * .7, r2 * .7)] if tapas and r2 > .02 else [])
    for alto, r in anillos:
        pts += [m @ V((math.cos(k * math.tau / lados) * r, alto, math.sin(k * math.tau / lados) * r)) for k in range(lados)]
    for q in range(len(anillos) - 1):
        caras += [(q * lados + k, q * lados + (k + 1) % lados, (q + 1) * lados + (k + 1) % lados, (q + 1) * lados + k) for k in range(lados)]
    caras += [tuple(range(lados)), tuple(reversed(range(len(pts) - lados, len(pts))))]
    malla = bpy.data.meshes.new('tubo'); malla.from_pydata(pts, [], caras); malla.validate()
    o = bpy.data.objects.new('tubo', malla); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    return acabar(o, mat, hueso)
def pincho(a, b, r, mat, hueso): return tubo(a, b, r, .008, mat, hueso, 7, False)

# Tronco robusto y algo encorvado
bola((0, .01, .86), (.25, .20, .17), 'piel', 'cadera')
bola((0, -.02, 1.02), (.25, .20, .22), 'piel', 'torso')
bola((0, .00, 1.24), (.37, .24, .24), 'piel', 'torso')
for s in (-1, 1): bola((.15 * s, -.15, 1.26), (.17, .11, .13), 'piel', 'torso')     # pectorales
# Taparrabos de cuero, con cinturon de hueso delante
bola((0, .01, .82), (.29, .24, .12), 'cuero', 'cadera')
for k in range(12):
    a = k * math.tau / 12; largo = .30 if k % 2 else .24
    tubo((math.sin(a) * .23, math.cos(a) * .18 + .01, .82), (math.sin(a) * .29, math.cos(a) * .25 + .01, .82 - largo), .085, .045, 'cuero', 'cadera', 6)
bola((0, -.24, .86), (.075, .04, .06), 'hueso', 'cadera')
# Manto de piel tenida de azul: es lo que mas se ve desde arriba y lo que dice de que bando es.
bola((0, .06, 1.40), (.40, .22, .13), 'manto', 'torso', rugoso=.05)
bola((.31, .02, 1.42), (.18, .19, .13), 'manto', 'torso', (0, .35, 0), rugoso=.06)
bola((-.29, .04, 1.42), (.15, .17, .11), 'manto', 'torso', (0, -.35, 0), rugoso=.06)
for k in range(11):   # flecos que cuelgan por la espalda y los hombros
    a = math.radians(-115 + k * 23); x, y = math.sin(a) * .36, math.cos(a) * .19 + .06
    tubo((x, y, 1.40), (x * 1.12, y * 1.25 + .02, 1.40 - (.34 if abs(k - 5) < 3 else .22) - (k % 2) * .06), .085, .03, 'manto', 'torso', 6)
# Collar de colmillos
for k in range(7):
    a = math.radians(-60 + k * 20); x, y = math.sin(a) * .22, -math.cos(a) * .20 - .06
    pincho((x, y, 1.40), (x * 1.1, y - .04, 1.27), .032, 'hueso', 'torso')
# Cabeza: no es grande; destacan la barba y la melena
bola((0, -.12, 1.62), (.145, .155, .165), 'piel', 'cabeza')
bola((0, -.26, 1.60), (.04, .05, .045), 'piel', 'cabeza')
bola((0, -.235, 1.665), (.12, .05, .03), 'pelo', 'cabeza')
bola((0, -.20, 1.51), (.125, .10, .12), 'pelo', 'cabeza', rugoso=.06)
pincho((0, -.24, 1.48), (0, -.25, 1.30), .09, 'pelo', 'cabeza')
bola((0, -.05, 1.70), (.175, .165, .13), 'pelo', 'cabeza', rugoso=.05)
for k in range(9):
    a = math.radians(-105 + k * 26); pincho((math.sin(a) * .11, math.cos(a) * .09 - .04, 1.70), (math.sin(a) * .24, math.cos(a) * .24 - .03, 1.52 + (k % 3) * .04), .085, 'pelo', 'cabeza')
tubo((0, .00, 1.80), (0, .05, 1.88), .06, .075, 'pelo', 'cabeza', 8); pincho((0, .05, 1.88), (0, .17, 1.93), .075, 'pelo', 'cabeza')
tubo((-.13, .01, 1.82), (.13, .01, 1.82), .026, .026, 'hueso', 'cabeza', 6)   # hueso que sujeta el mono
for s in (-1, 1): bola((.085 * s, -.235, 1.60), (.045, .035, .022), 'pintura', 'cabeza', (0, 0, .3 * s))
# Brazos gruesos y manos grandes
for l, s in LADOS.items():
    h, c, m, i, r, t = (espejo(p, s) for p in (HOMBRO, CODO, MUNECA, INGLE, RODILLA, TOBILLO))
    bola(h, (.15, .15, .15), 'piel', 'brazo_' + l); tubo(h, c, .125, .095, 'piel', 'brazo_' + l)
    tubo(c, m, .11, .075, 'piel', 'antebrazo_' + l)
    u = (m - c).normalized(); tubo(c + u * .10, c + u * .17, .118, .112, 'pintura', 'antebrazo_' + l)
    tubo(c + u * .23, c + u * .31, .105, .095, 'cuero', 'antebrazo_' + l)
    bola(m + u * .08, (.10, .10, .10), 'piel', 'mano_' + l)
    tubo(i, r, .145, .105, 'piel', 'muslo_' + l); tubo(r, t, .11, .075, 'piel', 'pierna_' + l)
    tubo(r + (t - r) * .35, t, .125, .115, 'hueso', 'pierna_' + l)
    bola(t + V((0, -.08, -.035)), (.105, .18, .068), 'cuero', 'pie_' + l)
# Maza enorme: tronco que engorda, con piedras encajadas y una atadura de hueso
ej = V((0, -1, 0)); p = lambda d, x=0, z=0: MANO_D + ej * d + V((x, 0, z))
def jabalina(a, b, hueso):   # palo con atadura azul y punta ancha de hueso en el extremo b
    a, b = V(a), V(b); u = (b - a).normalized()
    tubo(a, b, .038, .038, 'madera', hueso, 7); tubo(b - u * .20, b - u * .04, .062, .062, 'pintura', hueso, 7)
    tubo(b, b + u * .10, .05, .09, 'hueso', hueso, 6, False); pincho(b + u * .10, b + u * .40, .09, 'hueso', hueso)
if LANCERO:
    jabalina(p(-.98), p(.92), 'maza')
    for x in (-.05, .10): jabalina((x - .16, .30, .80), (x + .22, .34, 1.88), 'torso')
elif ARCO:
    # El arco se sostiene por el centro. Los extremos de hueso se curvan hacia la cuerda.
    for l, lado in LADOS.items():
        rama = [p(lado * d, 0, z) for d, z in [(0, 0), (.28, -.02), (.52, -.11), (.73, -.29), (.84, -.32)]]
        for j, material in enumerate(('madera', 'madera', 'cuero', 'hueso')):
            tubo(rama[j], rama[j+1], .056 - .006*j, .052 - .006*j, material, 'pala_' + l if j else 'maza')
        tubo(rama[-1], p(0, 0, -CUERDA), .024, .024, 'hueso', 'cuerda_' + l, 5)
        tubo(p(lado*.22), p(lado*.28), .065, .065, 'pintura', 'maza')
    tubo(p(.03, 0, -.32), p(.03, 0, .60), .026, .026, 'madera', 'flecha')
    pincho(p(.03, 0, .60), p(.03, 0, .84), .075, 'hueso', 'flecha')
    tubo(p(.03, 0, -.30), p(.03, 0, -.14), .05, .05, 'pintura', 'flecha', 6)
    tubo((-.10,.28,.84), (.32,.31,1.58), .13,.17,'cuero','torso')
    tubo((.28,.31,1.51), (.32,.31,1.58), .18,.18,'pintura','torso')
    for j in (-1, 0, 1):
        x = .32 + .09*j
        tubo((x,.31,1.55), (x+.18,.31,1.94), .025,.025,'madera','torso')
        tubo((x+.13,.31,1.83), (x+.20,.31,1.99), .04,.055,'hueso','torso')
elif MAGO:
    tubo(p(-.98), p(.84), .04, .05, 'madera', 'maza', 7); tubo(p(.66), p(.78), .075, .085, 'hueso', 'maza', 8)
    for k in range(3):                                      # garras que sujetan el cristal
        a = k * math.tau / 3 + .5; q = V((math.cos(a), 0, math.sin(a)))
        tubo(p(.80) + q * .04, p(.98) + q * .16, .04, .035, 'madera', 'maza', 6, False); pincho(p(.98) + q * .16, p(1.18) + q * .10, .035, 'madera', 'maza')
    bola(p(1.02), (.135, .16, .135), 'cristal', 'cristal', detalle=2)
    tubo((0, .01, .92), (0, .02, .30), .27, .37, 'manto', 'cadera', 14, False)      # tunica hasta los tobillos
    for k in range(14):
        a = k * math.tau / 14; x, y = math.sin(a), math.cos(a)
        tubo((x * .31, y * .31 + .02, .40), (x * .40, y * .40 + .02, .14 + (k % 2) * .06), .085, .05, 'manto', 'cadera', 6)
    tubo((0, .01, .86), (0, .01, .94), .30, .29, 'cuero', 'cadera', 12); bola((0, -.29, .90), (.07, .04, .07), 'cristal', 'cadera', detalle=2)
    pincho((0, -.25, 1.46), (0, -.33, 1.02), .10, 'pelo', 'cabeza')                 # barba larga
    for s in (-1, 1):                                       # cuernos de ciervo
        a, b, d = V((.09 * s, -.04, 1.80)), V((.24 * s, .00, 1.98)), V((.27 * s, -.02, 2.22))
        tubo(a, b, .045, .04, 'hueso', 'cabeza', 6); pincho(b, d, .04, 'hueso', 'cabeza'); pincho(b, V((.42 * s, .00, 2.06)), .035, 'hueso', 'cabeza')
elif GUARDIAN:
    # Macana corta de basalto con ligaduras de piel.
    tubo(p(-.19), p(.75), .052, .06, 'madera', 'maza')
    bola(p(.67), (.18, .16, .22), 'piedra', 'maza', detalle=2, rugoso=.09)
    for d in (.45, .54, .79):
        tubo(p(d), p(d+.035), .091, .091, 'hueso', 'maza')
    for l, s in LADOS.items():
        h = espejo(HOMBRO, s)
        bola(h, (.23, .21, .19), 'manto', 'brazo_'+l)
        for k in range(3):
            bola(h+V((s*(.04+k*.068), 0, .14-k*.05)), (.077,.22,.07), 'hueso', 'brazo_'+l, (0,s*.48,0))
    # Casquete con cresta de vertebras.
    bola((0, -.02, 1.8), (.226,.232,.13), 'cuero', 'cabeza')
    for k in range(-2,3):
        bola((0,k*.09,1.93-.022*k*k), (.096,.083,.09), 'hueso','cabeza',detalle=2)
    # El escudo tiene un hueso propio. La cara exterior mira hacia -Y.
    def q(x,y,z): return MUNECA + V((x,y,z))
    tubo(q(0,0,-.22), q(0,0,.22), .04,.04,'madera','escudo')
    bola(q(0,-.14,0), (.59,.105,.76), 'cuero','escudo')
    bola(q(0,-.17,0), (.52,.11,.69), 'manto','escudo')
    for s in (-1,1):
        for k in range(4):
            z = .38-k*.21
            ancho = .49-.08*abs(k-1.5)
            a, b, d = q(s*.045,-.29,z), q(s*ancho,-.23,z+.09), q(s*(ancho+.07),-.19,z+.21)
            tubo(a,b,.055,.047,'hueso','escudo',8)
            pincho(b,d,.054,'hueso','escudo')
        # Colmillos que enmarcan la parte alta.
        a,b = q(s*.49,-.16,.22),q(s*.54,-.17,.54)
        tubo(a,b,.082,.068,'hueso','escudo')
        pincho(b,q(s*.45,-.18,.81),.072,'hueso','escudo')
    tubo(q(0,-.26,-.53),q(0,-.26,.54),.055,.091,'hueso','escudo')
    bola(q(0,-.31,.1),(.18,.087,.19),'cuero','escudo')
    bola(q(0,-.38,.1),(.115,.062,.123),'piedra','escudo',detalle=2)
else:
    tubo(p(-.20), p(.45), .045, .065, 'madera', 'maza'); tubo(p(.42), p(.92), .085, .175, 'madera', 'maza')
    bola(p(.98), (.18, .13, .18), 'madera', 'maza', rugoso=.04)
    tubo(p(.46), p(.54), .105, .115, 'hueso', 'maza')
    for k in range(5):
        a = k * math.tau / 5 + .3; q = V((math.cos(a), 0, math.sin(a)))
        bola(p(.82 + (k % 2) * .13) + q * .165, (.105, .11, .105), 'piedra', 'maza', detalle=1)

# ---- Lo que ganan al subir de rango ----
if RANGO > 1:
    alto = RANGO == 3
    for s in (-1, 1):                                       # hombreras de hueso con puas
        bola((.38 * s, .02, 1.47), (.23, .23, .14) if alto else (.19, .20, .12), 'hueso', 'torso', (0, .4 * s, 0), 2)
        for k in range(3 if alto else 2):
            y = .13 - k * (.13 if alto else .20); pincho((.44 * s, y, 1.52), ((.66 if alto else .60) * s, y * 1.3, 1.72 if alto else 1.64), .065, 'hueso', 'torso')
    if alto:                                                # capa hasta las corvas
        for k in range(7):
            x = (k - 3) * .105; tubo((x, .20, 1.44), (x * 1.45, .38 - abs(k - 3) * .02, .98), .085, .095, 'manto', 'torso', 6, False)
            tubo((x * 1.45, .38 - abs(k - 3) * .02, .98), (x * 1.75, .44 - abs(k - 3) * .02, .52 + (k % 2) * .07), .095, .06, 'manto', 'torso', 6)
if RANGO == 2 and not MAGO:
    tubo((0, -.05, 1.70), (0, -.05, 1.745), .195, .19, 'hueso', 'cabeza', 12)      # diadema con dos plumas
    for s in (-1, 1): pincho((.09 * s, .02, 1.74), (.20 * s, .12, 2.10), .06, 'pintura', 'cabeza')
if RANGO == 3 and not MAGO:
    bola((0, -.06, 1.74), (.21, .21, .16), 'hueso', 'cabeza', detalle=2); bola((0, -.27, 1.73), (.09, .12, .05), 'hueso', 'cabeza', detalle=2)
    for s in (-1, 1): tubo((.15 * s, -.05, 1.77), (.36 * s, -.05, 1.86), .07, .055, 'hueso', 'cabeza', 7); pincho((.36 * s, -.05, 1.86), (.42 * s, -.12, 2.10), .055, 'hueso', 'cabeza')
    for k in range(5): pincho((0, -.16 + k * .07, 1.86 - k * .02), (0, -.06 + k * .13, 2.14 - k * .05), .065, 'pintura', 'cabeza')
if RANGO > 1:
    m = 1.5 if RANGO == 3 else 1.0
    if GUARDIAN:
        for s in (-1,1):
            pincho(q(.38*s,-.22,.42), q(.28*s,-.25,.78), .082, 'hueso','escudo')
        if RANGO == 3:
            pincho(q(0,-.39,.10), q(0,-.68,.10), .15, 'hueso','escudo')
    elif LANCERO:                                             # punta mas grande, con barbas, y cintas azules
        tubo(p(.94), p(1.06), .05, .11 * m, 'hueso', 'maza', 6, False); pincho(p(1.06), p(1.36 + .10 * m), .11 * m, 'hueso', 'maza')
        for s in (-1, 1): pincho(p(1.05, .06 * s), p(.86, (.12 + .07 * m) * s), .05, 'hueso', 'maza'); pincho(p(.74, .04 * s), p(.44, .14 * s), .05, 'pintura', 'maza')
    elif ARCO:
        for lado in (-1, 1):
            tubo(p(lado*.38, 0, -.06), p(lado*.48, 0, -.10), .065, .06, 'pintura', 'maza')
    elif MAGO:                                              # cristales: en el baston, los hombros y los cuernos
        for k in range(3 + 2 * (RANGO - 2)):
            a = k * math.tau / (3 + 2 * (RANGO - 2)); q = V((math.cos(a), 0, math.sin(a))); pincho(p(.86) + q * .08, p(1.02) + q * (.24 + .06 * m), .05, 'cristal', 'maza')
        for s in (-1, 1): pincho((.36 * s, .04, 1.52), (.42 * s, .08, 1.80 + .10 * (RANGO - 2)), .075, 'cristal', 'torso')
        if RANGO == 3:
            for s in (-1, 1):
                a, b = V((.24 * s, .00, 1.98)), V((.46 * s, .04, 2.20)); tubo(a, b, .045, .04, 'hueso', 'cabeza', 6)
                for q in (V((.27 * s, -.02, 2.24)), V((.42 * s, .00, 2.07)), b): bola(q, (.055, .055, .075), 'cristal', 'cabeza', detalle=1)
            tubo((0, -.05, 1.76), (0, -.05, 1.81), .19, .185, 'pintura', 'cabeza', 12); bola((0, -.25, 1.78), (.05, .04, .06), 'cristal', 'cabeza', detalle=1)
    else:                                                   # puas de hueso en la maza; al final, cabeza de piedra
        if RANGO == 3: bola(p(.92), (.25, .24, .25), 'piedra', 'maza', detalle=2, rugoso=.05); tubo(p(.60), p(.68), .15, .17, 'pintura', 'maza')
        for k in range(8):
            a = k * math.tau / 4 + (k > 3) * .8; q = V((math.cos(a), 0, math.sin(a))); d = .70 + (k > 3) * .24; pincho(p(d) + q * .13, p(d + .04) + q * (.28 + .06 * m), .06, 'hueso', 'maza')

bpy.ops.object.select_all(action='DESELECT')
for o in piezas: o.select_set(True)
bpy.context.view_layer.objects.active = piezas[0]
bpy.ops.object.join()
cuerpo = bpy.context.object; cuerpo.name = 'guerrero'
mod = cuerpo.modifiers.new('esqueleto', 'ARMATURE'); mod.object = arm
cuerpo.parent = arm

# ---- Animacion: se dice donde van pies, manos y maza, y los codos y rodillas salen solos ----
def doblar(a, b, l1, l2, polo):
    d = b - a; largo = min(d.length, (l1 + l2) * .999); u = d.normalized()
    x = (l1 * l1 - l2 * l2 + largo * largo) / (2 * largo); alto = math.sqrt(max(0, l1 * l1 - x * x))
    lado = (polo - u * polo.dot(u)).normalized()
    return a + u * x + lado * alto, a + u * largo

def postura(k, cadera=(0, 0, .76), giro=0, inclina=.16, vuelta=0, ladeo=0, cabeza=(0, 0), pies=None, manos=None, maza=(-.3, .3, 1), agarre=False, todo=Matrix(), lanzada=False, brillo=1, tensa=.32, tira=False):
    """giro: de la cadera; inclina, vuelta y ladeo: del torso; cabeza: (vuelta, inclinacion); pies: {lado: (x, y, z, punta)}; lanzada: ya ha soltado la jabalina o la flecha; brillo: tamano del cristal; tensa: lo que queda la cuerda por detras de la mano del arco; tira: la otra mano va en la cuerda."""
    P = {}; estira = {}
    c = V(cadera); Rc = Matrix.Rotation(giro, 3, 'Z')
    P['cadera'] = marco(c, ARRIBA, Rc @ FRENTE)
    Rt = Matrix.Rotation(vuelta, 3, 'Z') @ Matrix.Rotation(inclina, 3, 'X') @ Matrix.Rotation(ladeo, 3, 'Y')
    P['torso'] = marco(c + V((0, 0, .06)), Rt @ HUESOS['torso'][1], Rt @ FRENTE)
    En_torso = P['torso'] @ REPOSO['torso'].inverted()
    Rk = Matrix.Rotation(cabeza[0], 3, 'Z') @ Matrix.Rotation(cabeza[1], 3, 'X')
    if GUARDIAN: Rk = Matrix.Rotation(-.22, 3, 'X') @ Rk
    P['cabeza'] = marco(En_torso @ CUELLO, Rk @ HUESOS['cabeza'][1], Rk @ FRENTE)
    d_maza = V(maza).normalized()
    for l, s in LADOS.items():
        i = c + Rc @ (espejo(INGLE, s) - CADERA); x, y, z, punta = pies[l]
        rod, tob = doblar(i, V((x, y, z)), (RODILLA - INGLE).length, (TOBILLO - RODILLA).length, V((s * .25, -1, .2)))
        P['muslo_' + l] = marco(i, rod - i, FRENTE); P['pierna_' + l] = marco(rod, tob - rod, FRENTE)
        P['pie_' + l] = marco(tob, V((s * .15, -math.cos(punta), -math.sin(punta))), ARRIBA)
        h = En_torso @ espejo(HOMBRO, s); m = V(manos[l]) if manos.get(l) else V(manos['d']) + d_maza * -.17 + V((.05, 0, 0))
        if GUARDIAN and l == 'i':
            m = V((.47 + .35*max(0, inclina-.22), -.51+.05*math.sin(k*math.pi/4), c.z+.13))
        polo = V((s * 1.0, .7, -.5))
        if tira and l == 'i':      # la mano, justo detras de la cuerda, y el codo en alto
            m = marco(P['mano_d'] @ V((0, .09, 0)), d_maza, FRENTE) @ V((0, 0, -tensa - .07)); polo = V((s * .8, 1, .35))
        cod, mun = doblar(h, m, (CODO - HOMBRO).length, (MUNECA - CODO).length, polo)
        P['brazo_' + l] = marco(h, cod - h, FRENTE); P['antebrazo_' + l] = marco(cod, mun - cod, FRENTE); P['mano_' + l] = marco(mun, mun - cod, FRENTE)
    if GUARDIAN:
        P['escudo'] = marco(P['mano_i'] @ V((0,.08,0)), V((.28+inclina*.35,-1,.27)), ARRIBA)
    en_mano = P['mano_d'] @ V((0, .09, 0))
    P['maza'] = marco(en_mano, d_maza, ARRIBA if abs(d_maza.z) < .95 else FRENTE)
    if ARCO:
        M = P['maza'] = marco(en_mano, d_maza, FRENTE); delante = M.to_3x3() @ V((0, 0, 1)); nudo = V((0, 0, -tensa))
        P['flecha'] = M @ Matrix.Translation((0, 0, CUERDA - tensa))
        # Las palas se doblan hasta que la cuerda, que no da de si, llega a la mano. Un poco mas, para que se note de lejos.
        def punta(giro, s):
            v = PUNTA - PALA; return V((0, s * (PALA.y + v.y * math.cos(giro) + v.z * math.sin(giro)), PALA.z + v.z * math.cos(giro) - v.y * math.sin(giro)))
        giro_pala = 0
        while giro_pala < 1 and (punta(giro_pala, 1) - nudo).length > PUNTA.y: giro_pala += .01
        for l, s in LADOS.items():
            q = punta(giro_pala * 1.5, s); raiz = V((0, s * PALA.y, PALA.z))
            P['pala_' + l] = marco(M @ raiz, M @ q - M @ raiz, delante); P['cuerda_' + l] = marco(M @ q, M @ nudo - M @ q, delante)
            estira['cuerda_' + l] = (nudo - q).length / PUNTA.y
    if MAGO: P['cristal'] = P['maza'] @ Matrix.Translation((0, 1.02, 0))
    bpy.context.scene.frame_set(k)
    for b in arm.data.bones:   # sin huesos padre, cada uno se coloca directamente
        pb = arm.pose.bones[b.name]; pb.rotation_mode = 'QUATERNION'
        base = b.matrix_local.inverted() @ todo @ P[b.name]
        pb.location, pb.rotation_quaternion = base.to_translation(), base.to_quaternion()
        pb.keyframe_insert('location', frame=k); pb.keyframe_insert('rotation_quaternion', frame=k)
        if b.name in estira: pb.scale = (1, estira[b.name], 1); pb.keyframe_insert('scale', frame=k)
    if VARA:
        pb = arm.pose.bones['flecha' if ARCO else 'cristal' if MAGO else 'maza']; pb.scale = (.001 if lanzada else brillo,) * 3; pb.keyframe_insert('scale', frame=k)

def accion(nombre):
    for pb in arm.pose.bones: pb.matrix_basis = Matrix()
    ad = arm.animation_data_create(); ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; ad.action = ac

QUIETOS = {'d': (-.27, .10, .10, 0), 'i': (.27, -.10, .10, 0)}
# Donde lleva el arma al estar quieto y al andar: la maza, al hombro; las otras armas, de pie a su lado.
MANO, ARMA = ((-.56, -.24, 1.12), (-.04, -.10, 1)) if VARA else ((-.37, -.28, 1.41), (-.12, .93, .38))
accion('reposo')   # lleva la maza apoyada en el hombro derecho
for k, r in enumerate((0, .5, 1, .5)):   # respira
    postura(k, (0, 0, .75 - .015 * r), 0, .15 + .02 * r, .10, cabeza=(0, .02 * r), pies=QUIETOS,
            manos={'d': (MANO[0], MANO[1], MANO[2] - .02 * r), 'i': (.60, -.16, .84 - .035 * r)}, maza=ARMA)
accion('caminar')
def pie(f, s):
    f %= 1
    if f < .5: y = -.38 + 1.52 * f; return (.20 * s, y, .10 + max(0, f - .36) * .9, max(0, f - .34) * 3.6)       # apoyado: retrocede a ritmo fijo
    t = (f - .5) * 2; return (.20 * s, .38 - .76 * (t * t * (3 - 2 * t)), .13 + .17 * math.sin(math.pi * t), .55 * (1 - t) - .35 * t)  # en el aire
for k in range(8):
    f = k / 8; o = math.sin(math.tau * f + math.pi / 2)
    postura(k, (0, 0, .735 + .022 * math.cos(2 * math.tau * f + math.pi)), .16 * o, .24, -.16 * o, .03 * math.sin(math.tau * f), cabeza=(0, .05),
            pies={'d': pie(f + .5, -1), 'i': pie(f, 1)}, manos={'d': (MANO[0], MANO[1], MANO[2] - .01 + .022 * math.cos(2 * math.tau * f + math.pi)), 'i': (.54, .02 + .30 * o, .90 + .06 * abs(o))}, maza=(-.05, (-.18 if MAGO else -.38) + .05 * o, 1) if VARA else (-.12, .93, .38 + .04 * o))
accion('atacar')   # el golpe llega en el fotograma 3, como espera el juego
ANCHO = {'d': (-.28, .22, .10, 0), 'i': (.26, -.30, .10, 0)}
# Tiro largo, con todo el cuerpo: se echa atras apuntando al cielo, da un paso, suelta por encima de la cabeza y saca otra
# jabalina de la espalda. Desde el fotograma 3 la jabalina ya vuela sola.
LANZAR = (
    dict(cadera=(0, .10, .73), inclina=-.10, vuelta=-.55, manos={'d': (-.52, .36, 1.42), 'i': (.26, -.62, 1.46)}, maza=(.05, -1, .32),
         pies={'d': (-.28, .30, .10, 0), 'i': (.24, -.20, .14, .2)}),
    dict(cadera=(0, .24, .67), inclina=-.36, vuelta=-.95, cabeza=(.15, -.15), manos={'d': (-.44, .82, 1.34), 'i': (.16, -.50, 1.74)}, maza=(.06, -1, .62),
         pies={'d': (-.28, .36, .10, 0), 'i': (.24, -.34, .34, -.3)}),
    dict(cadera=(0, -.04, .73), inclina=-.10, vuelta=-.25, manos={'d': (-.32, .16, 1.96), 'i': (.44, -.46, 1.20)}, maza=(.04, -1, .34),
         pies={'d': (-.28, .36, .16, .5), 'i': (.24, -.48, .10, 0)}),
    dict(cadera=(0, -.28, .66), inclina=.48, vuelta=.50, manos={'d': (-.10, -1.04, 1.52), 'i': (.56, .16, 1.02)}, lanzada=True,
         pies={'d': (-.26, .36, .26, 1.0), 'i': (.24, -.50, .10, 0)}),
    dict(cadera=(0, -.32, .60), inclina=.72, vuelta=.72, manos={'d': (.16, -.94, .74), 'i': (.52, .30, 1.10)}, lanzada=True,
         pies={'d': (-.24, .30, .36, 1.2), 'i': (.24, -.50, .10, 0)}),
    dict(cadera=(0, -.08, .72), inclina=.20, vuelta=-.10, manos={'d': (-.44, .10, 1.52), 'i': (.52, -.28, .96)}, maza=(-.10, -.35, 1)))
# De perfil, con el brazo del arco estirado: tira de la cuerda hasta la cara, aguanta un instante y la suelta en el fotograma 3.
# El arco va casi vertical, para que se vea igual de bien hacia el este y hacia el oeste.
TUMBADO = (.08, 0, 1)
DISPARAR = (
    dict(cadera=(0, .02, .75), giro=.30, inclina=.04, vuelta=.78, manos={'d': (-.17, -.82, 1.40)}, maza=TUMBADO, tensa=.62, tira=True),
    dict(cadera=(0, .04, .75), giro=.36, inclina=0, vuelta=.90, manos={'d': (-.16, -.86, 1.44)}, maza=TUMBADO, tensa=.82, tira=True),
    dict(cadera=(0, .08, .74), giro=.40, inclina=-.06, vuelta=1.0, cabeza=(.05, -.05), manos={'d': (-.16, -.88, 1.48)}, maza=TUMBADO, tensa=1.0, tira=True),
    dict(cadera=(0, .02, .75), giro=.40, inclina=.02, vuelta=1.05, manos={'d': (-.16, -.94, 1.46), 'i': (.44, .46, 1.56)}, maza=TUMBADO, tensa=.24, lanzada=True),
    dict(cadera=(0, 0, .75), giro=.34, inclina=.06, vuelta=.95, manos={'d': (-.17, -.90, 1.40), 'i': (.50, .38, 1.44)}, maza=(.08, -.40, 1), tensa=.36, lanzada=True),
    dict(cadera=(0, 0, .75), giro=.20, inclina=.10, vuelta=.60, manos={'d': (-.26, -.68, 1.22), 'i': (.54, .10, 1.20)}, maza=(.10, -.25, 1), lanzada=True))
# Entre dos disparos: la mano va al carcaj, pone la flecha en la cuerda y empieza a tirar.
TENSAR = (
    dict(cadera=(0, 0, .75), giro=.14, inclina=.12, vuelta=.40, cabeza=(0, .08), manos={'d': (-.32, -.56, 1.12), 'i': (.38, .16, 1.80)}, maza=(.10, -.10, 1), lanzada=True),
    dict(cadera=(0, 0, .75), giro=.20, inclina=.12, vuelta=.55, cabeza=(0, .10), manos={'d': (-.22, -.68, 1.24)}, maza=TUMBADO, tensa=.33, tira=True),
    dict(cadera=(0, .01, .75), giro=.26, inclina=.07, vuelta=.68, manos={'d': (-.18, -.78, 1.35)}, maza=TUMBADO, tensa=.46, tira=True))
HECHIZO = (   # alza el baston mientras el cristal crece y lo adelanta: en el fotograma 3 sale el orbe
    dict(cadera=(0, .02, .75), inclina=.08, vuelta=-.10, manos={'d': (-.48, -.28, 1.36), 'i': (.48, -.35, 1.15)}, maza=(-.05, -.05, 1), brillo=1.15),
    dict(cadera=(0, .06, .76), inclina=-.08, vuelta=-.15, manos={'d': (-.38, -.12, 1.66), 'i': (.52, -.30, 1.45)}, maza=(-.05, .15, 1), brillo=1.6),
    dict(cadera=(0, .06, .77), inclina=-.12, vuelta=-.10, manos={'d': (-.34, -.10, 1.76), 'i': (.52, -.20, 1.68)}, maza=(0, .12, 1), brillo=2.1),
    dict(cadera=(0, -.08, .72), inclina=.30, vuelta=.25, manos={'d': (-.22, -.66, 1.40), 'i': (.50, -.40, 1.30)}, maza=(.05, -1, .45), brillo=.6),
    dict(cadera=(0, -.08, .71), inclina=.32, vuelta=.28, manos={'d': (-.22, -.64, 1.32), 'i': (.52, -.30, 1.18)}, maza=(.05, -1, .40), brillo=.7),
    dict(cadera=(0, -.02, .74), inclina=.20, vuelta=.08, manos={'d': (-.50, -.32, 1.18), 'i': (.56, -.16, .92)}, maza=(-.05, -.35, 1), brillo=.9))
for k, q in enumerate(LANZAR if LANCERO else DISPARAR if ARCO else HECHIZO if MAGO else (
    dict(cadera=(0, .06, .74), inclina=.02, vuelta=-.25, manos={'d': (-.50, -.05, 1.38), 'i': (.48, -.32, 1.10)}, maza=(-.35, .55, 1)),
    dict(cadera=(0, .10, .75), inclina=-.18, vuelta=-.35, manos={'d': (-.26, .02, 1.86), 'i': None}, maza=(-.25, .95, .35)),
    dict(cadera=(0, -.02, .76), inclina=.10, vuelta=-.05, manos={'d': (-.16, -.34, 1.88), 'i': None}, maza=(-.10, -.25, 1)),
    dict(cadera=(0, -.16, .66), inclina=.55, vuelta=.18, manos={'d': (-.06, -.82, .92), 'i': None}, maza=(.04, -1, -.42)),
    dict(cadera=(0, -.16, .64), inclina=.60, vuelta=.22, manos={'d': (-.04, -.80, .80), 'i': None}, maza=(.08, -1, -.40)),
    dict(cadera=(0, -.05, .71), inclina=.30, vuelta=.05, manos={'d': (-.42, -.50, .95), 'i': (.50, -.25, .90)}, maza=(-.40, -.55, .75)))):
    postura(k, **{'pies': ANCHO, 'cabeza': (0, .05), **q})
if ARCO:
    accion('tensar')
    for k, q in enumerate(TENSAR): postura(k, **{'pies': ANCHO, 'cabeza': (0, .05), **q})
accion('dano')
for k, a in enumerate((.6, 1, .4)):
    postura(k, (0, .10 * a, .75 - .03 * a), 0, .15 - .38 * a, .10 + .30 * a, cabeza=(.25 * a, -.25 * a), pies=QUIETOS,
            manos={'d': (-.44, -.24 + .10 * a, 1.12 if VARA else 1.38), 'i': (.58, -.40 * a, .90 + .35 * a)}, maza=(-.35 * a, .10, 1) if VARA else (-.30, .90, .38))
accion('morir')   # dobla las rodillas, suelta la fuerza de los brazos y cae de espaldas
RODILLAS = {'d': (-.26, .22, .12, .5), 'i': (.26, .10, .10, .2)}
for k, (cae, z, sube, q) in enumerate((
    (0, .72, 0, dict(inclina=-.15, vuelta=.3, cabeza=(.2, -.35), manos={'d': (-.50, -.20, 1.25), 'i': (.45, -.45, 1.20)}, maza=(-.5, .7, .5))),
    (-.15, .56, 0, dict(inclina=.10, vuelta=.2, cabeza=(.1, .1), manos={'d': (-.55, -.15, .85), 'i': (.50, -.30, .80)}, maza=(-.8, -.3, -.2))),
    (-.60, .50, 0, dict(inclina=-.10, vuelta=.1, cabeza=(0, -.2), manos={'d': (-.66, -.10, .85), 'i': (.62, -.20, .90)}, maza=(-1, -.2, .1))),
    (-1.15, .52, -.12, dict(inclina=-.05, cabeza=(0, -.2), manos={'d': (-.72, .02, .95), 'i': (.72, .02, 1.0)}, maza=(-1, -.1, .35))),
    (-1.45, .55, -.26, dict(inclina=0, cabeza=(.2, 0), manos={'d': (-.74, .06, 1.0), 'i': (.74, .06, 1.1)}, maza=(-1, .02, .30))),
    (-1.50, .55, -.30, dict(inclina=0, cabeza=(.35, 0), manos={'d': (-.74, .08, 1.0), 'i': (.74, .08, 1.1)}, maza=(-1, .04, .30))))):
    postura(k, (0, .05, z), pies=RODILLAS, todo=Matrix.Translation((0, 0, sube)) @ Matrix.Translation((0, .05, z)) @ Matrix.Rotation(cae, 4, 'X') @ Matrix.Translation((0, -.05, -z)), **q)
accion_final = bpy.data.actions['reposo']; arm.animation_data.action = accion_final; arm.animation_data.action_slot = accion_final.slots[0]

destino = os.path.join(os.path.dirname(os.path.abspath(__file__)), ('guardian_hueso' if GUARDIAN else 'lancero' if LANCERO else 'arquero' if ARCO else 'hechicero' if MAGO else 'guerrero_maza') + f'_{RANGO}.blend')
if GUARDIAN:
    cuerpo.name = 'Guardian de Hueso'
    arm.animation_data.action = bpy.data.actions['reposo']
    bpy.context.scene.frame_set(0)
    bpy.context.scene.frame_end = 3
    for nombre, color in zip(('piel','pelo','cuero','manto','pintura','hueso','madera','piedra'),
                             ((.61,.26,.12),(.05,.022,.014),(.22,.072,.022),(.018,.19,.54),(.03,.38,.9),(.94,.77,.48),(.34,.14,.05),(.14,.12,.1))):
        MATS[nombre].diffuse_color = (*color,1)
bpy.ops.wm.save_as_mainfile(filepath=destino, compress=True)
print('HECHO', len(cuerpo.data.polygons), 'caras', [a.name for a in bpy.data.actions])
