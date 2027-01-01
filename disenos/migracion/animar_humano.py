"""Fase 4 de la migracion a 3D: animaciones con mas poses y los tiempos del juego.

    blender --background --factory-startup --python animar_humano.py -- guerrero_maza_1

Lee <unidad>/<unidad>_esq.blend (fase 2) y crea <unidad>/<unidad>_anim.blend. Las poses originales se quedan en su
instante exacto. Entre ellas no se interpolan los huesos: se mueven la maza, las manos y los pies por su recorrido y
los brazos y las piernas se calculan en cada paso, para que la mano no se suelte ni el pie patine.
Va a 60 pasos por segundo, como la pelea. "paso" es cuantos ocupa cada fotograma del juego e "impacto", cuando pega.
"""
import bpy, json, math, os, sys
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI); sys.dont_write_bytecode = True
from mathutils import Matrix, Quaternion, Vector as V
import cortes
from huesos import giro, en, medio, torsion, doblar, bisagra, agarrar

unidad = sys.argv[sys.argv.index('--') + 1]
ficha = json.load(open(os.path.join(AQUI, '..', 'modelos', unidad + '.json'), encoding='utf8'))['animaciones']
bpy.ops.wm.open_mainfile(filepath=os.path.join(AQUI, unidad, unidad + '_esq.blend')); bpy.context.preferences.filepaths.save_version = 0
e = bpy.context.scene; arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
HUESOS = [b.name for b in arm.data.bones]; PADRE = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
REP = {b.name: b.matrix_local.copy() for b in arm.data.bones}; CAB = {n: m.translation.copy() for n, m in REP.items()}
TRONCO = ('cadera', 'columna', 'pecho', 'cuello', 'cabeza', 'hombro_d', 'hombro_i')
PIERNA = (CAB['pierna_d'] - CAB['muslo_d']).length + (CAB['pie_d'] - CAB['pierna_d']).length
CENTRO = V((0, 0, 1.36)); AGARRE = REP['mano_d'].inverted() @ CAB['arma']
REPITE = {'reposo', 'caminar'}; CADA = {'reposo': 5}         # cada cuantos pasos se guarda una pose; las demas, todos, o los pies resbalan entre pose y pose
SUELTA = math.radians(30); DOBLA, LADO = math.radians(40), math.radians(35); HOLGURA = math.radians(38); SEGUNDA_MANO = -.17          # como en esqueleto_humano.py
FPS = 60; GOLPE = 3
orden = []
def apuntar(n):
    if PADRE[n] and PADRE[n] not in orden: apuntar(PADRE[n])
    if n not in orden: orden.append(n)
for n in HUESOS: apuntar(n)

def leer(accion, k):
    ad = arm.animation_data; ad.action = bpy.data.actions[accion]; ad.action_slot = ad.action.slots[0]; e.frame_set(k)
    return {b.name: b.matrix.copy() for b in arm.pose.bones}, {n: arm.pose.bones[n].matrix_basis.copy() for n in TRONCO}
q4 = lambda m: np.array(m.to_quaternion()); mat = lambda q: Quaternion(q).normalized().to_matrix()

def parametros(M, base):
    """Lo que define una pose: el tronco por sus giros, y maza, manos, codos, pies y rodillas por su sitio."""
    p = {'loc': np.array(base['cadera'].translation)}
    for n in TRONCO: p['q_' + n] = q4(base[n])
    C = M['pecho'] @ REP['pecho'].inverted() @ CENTRO; o = M['arma'].translation - C
    p['radio'], p['dir'], p['q_arma'] = np.array([o.length]), np.array(o.normalized()), q4(M['arma'])
    p['q_puno'] = q4(giro(M['arma']).inverted() @ giro(M['mano_d']))
    i = M['mano_i']; p['i_arma'] = np.array(M['arma'].inverted() @ i.translation); p['q_i_arma'] = q4(giro(M['arma']).inverted() @ giro(i))
    p['i_pecho'] = np.array(M['pecho'].inverted() @ i.translation); p['q_i_pecho'] = q4(giro(M['pecho']).inverted() @ giro(i))
    p['agarra'] = np.array([float((M['arma'].inverted() @ i @ AGARRE - V((0, -.17, 0))).length < .02)])
    for l in 'di':
        p['codo_' + l] = np.array(giro(M['pecho']).inverted() @ (M['antebrazo_' + l].translation - M['brazo_' + l].translation))
        p['rod_' + l] = np.array(M['pierna_' + l].translation - M['muslo_' + l].translation)
        p['pie_' + l] = np.array(M['pie_' + l].translation)
        for n in ('pie_', 'muslo_', 'pierna_'): p['q_' + n + l] = q4(M[n + l])
    return p

def mezcla(a, b, t, salvo=()):
    r = {}
    for c in a:
        y = -b[c] if c.startswith('q_') and a[c] @ b[c] < 0 else b[c]; r[c] = a[c] if c in salvo else a[c] + (y - a[c]) * t
    return r

def curva(claves, t, ciclo, prisa, gira=False):
    """Pasa por todas las claves sin pasarse de largo. prisa: {tramo: exponente} para los que aceleran hasta el final."""
    n = len(claves); i = min(int(t), n - 1 if ciclo else n - 2); u = t - i
    K = lambda j: claves[j % n] if ciclo else claves[min(max(j, 0), n - 1)]
    a, b = K(i), K(i + 1)
    if i in prisa:
        u = u ** prisa[i]
        if len(a) == 1 or not gira: return a + (b - a) * u
        x = math.acos(max(-1, min(1, float(a @ b) / float(np.linalg.norm(a) * np.linalg.norm(b))))); return a if x < 1e-4 else (a * math.sin((1 - u) * x) + b * math.sin(u * x)) / math.sin(x)
    d0, d1, d2 = a - K(i - 1), b - a, K(i + 2) - b
    cuesta = lambda x, y: np.where(x * y > 0, 2 * x * y / np.where(x + y == 0, 1, x + y), 0)
    m0, m1 = cuesta(d0, d1), cuesta(d1, d2)
    return (2 * u ** 3 - 3 * u * u + 1) * a + (u ** 3 - 2 * u * u + u) * m0 + (3 * u * u - 2 * u ** 3) * b + (u ** 3 - u * u) * m1

def rodado(s, y, punta):
    """El tobillo de un pie apoyado que rueda: sobre la punta si levanta el talon (punta > 0), sobre el talon si no."""
    fijo = V((.20 * s, y, .10)) + giro_pie(0, s) @ (DEDOS if punta > 0 else TALON)
    return fijo - giro_pie(punta, s) @ (DEDOS if punta > 0 else TALON)

def pie_andando(f, s):
    """El paso de modelar_guerrero.py con el pie entero apoyado: pisa de talon, retrocede a ritmo fijo y despega de punta."""
    f %= 1; PISA, DESPEGA = -.30, .25
    if f < .5: punta = PISA * max(0, 1 - f / .09) + max(0, f - .34) / .16 * DESPEGA; return rodado(s, -.38 + 1.52 * f, punta), punta
    t = (f - .5) * 2; a, b = rodado(s, .38, DESPEGA), rodado(s, -.38, PISA); q = a.lerp(b, t)
    q.y = (2 * t ** 3 - 3 * t * t + 1) * a.y + (t ** 3 - 2 * t * t + t) * .5 + (3 * t * t - 2 * t ** 3) * b.y + (t ** 3 - t * t) * .3
    q.z += .14 * math.sin(math.pi * t); return q, DESPEGA + (PISA - DESPEGA) * t * t * (3 - 2 * t)
def giro_pie(punta, s):
    def marco(d):
        y = d.normalized(); z = V((0, 0, 1)) - y * y.z; z.normalize(); return Matrix((y.cross(z), y, z)).transposed()
    return marco(V((s * .15, -math.cos(punta), -math.sin(punta)))) @ marco(V((0, -1, 0))).inverted()

TALON = V((0, .08, -.10))
DEDOS = V((0, -.23, -.10))               # donde apoya la punta del pie, desde el tobillo
PLANTADO = {'d': (-.28, .22, .10), 'i': (.26, -.30, .10)}
huecos, vuelta, baja, tuerce = [], {}, [], {}
def media_vuelta(q, eje, l):             # la mitad de la torsion de la mano, sin saltar cuando pasa de media vuelta
    a = 2 * math.atan2(V((q.x, q.y, q.z)).dot(eje), q.w)
    if l in vuelta: a += math.tau * round((vuelta[l] - a) / math.tau)
    else: a -= math.tau * round(a / math.tau)
    vuelta[l] = a; return Matrix.Rotation(a / 2, 3, eje)
def resolver(p, donde, bote=0):
    M = {'raiz': REP['raiz'].copy()}
    for n in orden:
        if n in TRONCO:
            b = mat(p['q_' + n]).to_4x4()
            if n == 'cadera': b.translation = V(p['loc'])
            M[n] = M[PADRE[n]] @ REP[PADRE[n]].inverted() @ REP[n] @ b
            if n == 'cuello' and p.get('mira'): M[n] = en(Matrix.Rotation(-p['mira'], 3, 'X'), M[n].translation, M[n].translation) @ M[n]
            if n == 'cadera':
                cae = 0; p = dict(p)
                for l in p.get('apoya', ''):                  # si la pierna no llega: el pie de atras levanta el talon y el de delante, la punta; si no basta, baja la cadera
                    ingle = M[n] @ REP[n].inverted() @ CAB['muslo_' + l]; pie0, R0 = V(p['pie_' + l]), mat(p['q_pie_' + l]); largo = PIERNA * .997
                    atras = pie0.y > ingle.y; signo, tope = (1, 42) if atras else (-1, 28)
                    fijo = pie0 + R0 @ giro(REP['pie_' + l]).inverted() @ (DEDOS if atras else TALON)
                    def rodar(x): return fijo + Matrix.Rotation(x * signo, 3, 'X') @ (pie0 - fijo)
                    if (pie0 - ingle).length > largo:
                        a, b = 0, math.radians(tope)
                        for _ in range(20): x = (a + b) / 2; a, b = (x, b) if (rodar(x) - ingle).length > largo else (a, x)
                        p['pie_' + l] = np.array(rodar(b)); p['q_pie_' + l] = q4(Matrix.Rotation(b * signo, 3, 'X') @ R0)
                        d = rodar(b) - ingle; cae = max(cae, -d.z - math.sqrt(max(0, largo ** 2 - d.x ** 2 - d.y ** 2)))
                M[n].translation.z -= cae; baja.append((cae, donde))
    D = {n: m @ REP[n].inverted() for n, m in M.items()}
    C = D['pecho'] @ CENTRO; P = C + V(p['dir']).normalized() * float(p['radio'][0]) + V((0, -p.get('aparta', 0), .03 * bote))
    Rarma = Matrix.Rotation(-math.radians(9) * bote, 3, 'X') @ mat(p['q_arma']); M['arma'] = Matrix.Translation(P) @ Rarma.to_4x4()
    Rp = giro(M['pecho'])
    for l, s in (('d', -1), ('i', 1)):
        B, A, H = 'brazo_' + l, 'antebrazo_' + l, 'mano_' + l
        l1, l2 = (CAB[A] - CAB[B]).length, (CAB[H] - CAB[A]).length; h = D['hombro_' + l] @ CAB[B]; w = 1; polo = Rp @ V(p['codo_' + l])
        if l == 'i': w = min(1, max(0, float(p['agarra'][0])))
        if w > 0:                                         # la palma, siempre sobre el mango
            mango = Rarma.col[1].normalized(); G = P + mango * (0 if l == 'd' else SEGUNDA_MANO)
            if l == 'i' and 'gira' in p: polo = Matrix.Rotation(p['gira'], 3, (G - h).normalized()) @ polo
            pulgar = (Rarma @ mat(p['q_puno' if l == 'd' else 'q_i_arma'])).col[2]
            for _ in range(6):                            # si no llega, adelanta el hombro girando la clavicula
                Rm, m = agarrar(h, h + polo, G, mango, l1, l2, AGARRE, HOLGURA + p.get('ladea', 0), pulgar)
                if l == 'i' and 'puno' in p:                   # mientras da la vuelta al mango, lo ladea dentro del puno para no doblar tanto la muneca
                    Rm = R0 = Rarma @ p['puno']
                    for _ in range(12):
                        m = G - Rm @ AGARRE; c, real = doblar(h, m, l1, l2, h + polo); f, y = (real - c).normalized(), R0.col[1].normalized(); x = y.angle(f)
                        Rm = Quaternion().slerp(y.rotation_difference(f), min(max(0, x - DOBLA) , LADO) / max(x, 1e-6)).to_matrix() @ R0
                    m = G - Rm @ AGARRE
                lejos = (m - h).length - (l1 + l2) * .985
                if lejos <= 1e-5: break
                k0 = D['hombro_' + l] @ CAB['hombro_' + l]; clav = h - k0; nuevo = k0 + (clav + (m - h).normalized() * lejos * 1.1).normalized() * clav.length
                R = clav.rotation_difference(nuevo - k0).to_matrix(); D['hombro_' + l] = en(R @ giro(D['hombro_' + l]), CAB['hombro_' + l], k0); h = nuevo
        if w < 1:
            m0 = M['pecho'] @ V(p['i_pecho']); R0 = Rp @ mat(p['q_i_pecho'])
            m, Rm = (m0.lerp(m, w), R0.to_quaternion().slerp(Rm.to_quaternion(), w).to_matrix()) if w > 0 else (m0, R0)
        if l == 'i' and 'braceo' in p:                    # el brazo libre se balancea desde el hombro y el codo solo dobla hacia delante
            o = p['braceo']; atras, flexion = math.radians(18 + 24 * o), math.radians(48 - 12 * o); fuera = math.radians(24)
            brazo = lambda x, sale: V((math.sin(sale), math.cos(sale) * math.sin(x), -math.cos(sale) * math.cos(x)))
            polo = brazo(atras, fuera) * l1; m = h + polo + brazo(atras - flexion, fuera * .3) * l2
            y = (m - h - polo).normalized(); Rm = Rm.col[1].normalized().rotation_difference(y).to_matrix() @ Rm
        c, real = doblar(h, m, l1, l2, h + polo); huecos.append(((real - m).length, l, donde))
        Rb, Ra = bisagra(CAB[B], CAB[A], CAB[H], h, c, real); Rmd = Rm @ giro(REP[H]).inverted(); u = (CAB[H] - CAB[A]).normalized()
        if w < 1:                                         # la mano suelta acompana al antebrazo: la muneca no dobla mas de lo natural
            f, y = (real - c).normalized(), Rm.col[1].normalized(); x = y.angle(f)
            if x > SUELTA: Rm = Quaternion().slerp(y.rotation_difference(f), 1 - SUELTA / x).to_matrix() @ Rm; Rmd = Rm @ giro(REP[H]).inverted()
        if l == 'i' and 'tuerce' in p:                    # suelta, gira sobre el antebrazo por el lado corto
            R = Ra.inverted() @ Rmd; Rmd = Ra @ R @ torsion(R, u).to_matrix().inverted() @ Matrix.Rotation(math.radians(float(p['tuerce'][0])), 3, u)
        tuerce[l] = math.degrees((2 * math.atan2(V(torsion(Ra.inverted() @ Rmd, u)[1:]).dot(u), torsion(Ra.inverted() @ Rmd, u).w) + math.pi) % math.tau - math.pi)
        Ra2 = Ra @ media_vuelta(torsion(Ra.inverted() @ Rmd, u), u, l)
        D[B], D[A], D[H], D['codo_' + l] = en(Rb, CAB[B], h), en(Ra2, CAB[A], c), en(Rmd, CAB[H], real), en(medio(Rb, Ra), CAB[A], c)
        U, Q, F = 'muslo_' + l, 'pierna_' + l, 'pie_' + l; i = D['cadera'] @ CAB[U]
        r, t = doblar(i, V(p['pie_' + l]), (CAB[Q] - CAB[U]).length, (CAB[F] - CAB[Q]).length, i + (V((s * .25, -1, .2)) if 'apoya' in p else V(p['rod_' + l])))
        for n, a, b, x0, x1 in ((U, i, r, CAB[U], CAB[Q]), (Q, r, t, CAB[Q], CAB[F])):
            R = mat(p['q_' + n]) @ giro(REP[n]).inverted(); R = (R @ (x1 - x0)).normalized().rotation_difference((b - a).normalized()).to_matrix() @ R; D[n] = en(R, x0, a)
        D['rodilla_' + l] = en(medio(giro(D[U]), giro(D[Q])), CAB[Q], r); D[F] = en(mat(p['q_' + F]) @ giro(REP[F]).inverted(), CAB[F], t)
    for n in HUESOS:
        if n in D: M[n] = D[n] @ REP[n]
    return M

# ---- Claves: las poses originales y un final para las que no se repiten ----
claves, originales = {}, {}
LLEVA = V((-.10, -.22, -.20)), math.radians(21), V((-.45, -.10, -1))      # cuanto baja y se adelanta el puno, cuanto se empina la maza y hacia donde cae el codo
def al_hombro(M, cuanto=1):
    """Al estar quieto y al andar. En el sprite el puno iba pegado al hombro: el brazo se plegaba 156 grados, con el codo en alto."""
    M = dict(M); d, x, codo_d = LLEVA; d, x = d * cuanto, x if cuanto == 1 else 0; A = M['arma']
    M['arma'] = Matrix.Translation(A.translation + d) @ Matrix.Rotation(x, 4, 'X') @ giro(A).to_4x4()
    F = M['antebrazo_d'].copy(); F.translation = M['brazo_d'].translation + (F.translation - M['brazo_d'].translation).normalized().lerp(codo_d.normalized(), cuanto).normalized() * .3; M['antebrazo_d'] = F; return M
for a, q in ficha.items():
    parte = 1 if a in REPITE else .19 if a == 'dano' else 0                                  # al recibir dano, solo lo justo para no plegar el brazo de mas
    todo = [leer(a, k) for k in range(q['fotogramas'])]; originales[a] = [x[0] for x in todo]; claves[a] = [parametros(al_hombro(M, parte) if parte else M, b) for M, b in todo]
quieto = claves['reposo'][0]; PIES = [c for c in quieto if c.split('_')[-2:][0] in ('pie', 'rod', 'muslo', 'pierna')]
claves['atacar'].append(mezcla(claves['atacar'][-1], quieto, .35, PIES + ['loc']))         # sigue subiendo la maza hacia el hombro
claves['dano'].append(quieto); claves['morir'].append(claves['morir'][-1])
for q in claves.values():
    for a, b in zip(q, q[1:]):
        for c in b:
            if c.startswith('q_') and a[c] @ b[c] < 0: b[c] = -b[c]

for a in claves:                          # cuanto gira la mano izquierda en cada clave, para pasar de una a otra por el lado corto
    if a != 'atacar':
        for q in claves[a]: vuelta.clear(); resolver(q, 'clave'); q['tuerce'] = np.array([tuerce['i']])
huecos.clear(); baja.clear(); vuelta.clear()
HUNDE = .085                              # cuanto se deja bajo tierra: levantarlo del todo cambia demasiado la silueta
sube = {}; SUBE_LOC = np.array(giro(REP['cadera']).inverted())
codo, puno = [], {}; LADEA, MIRA = 20, 30
APARTA = [(0, 0), (.3, .08), (.7, .08), (1, 0), (1.5, .03), (2, .015), (2.3, .06), (2.7, .06), (3, .035), (4, .02), (4.5, .06), (5, 0), (6, 0)]     # en el ataque, metros que se adelantan los punos para que los brazos no entren en la cara ni en la barriga
def suavizar(q, n=121):                  # la misma lista, sin esquinas
    x = np.linspace(q[0][0], q[-1][0], n); y = np.pad(np.interp(x, *np.array(q).T), 6, 'edge'); k = np.hanning(15)[1:-1]; return list(zip(x, np.convolve(y, k / k.sum(), 'valid')))
SUAVE = suavizar(APARTA)
def pose(a, t, gira=None):
    ciclo = a in REPITE; p = {}
    for c in claves[a][0]:
        prisa = {}
        if a == 'atacar': prisa = {GOLPE - 1: 1.7 if c in ('radio', 'dir', 'q_arma', 'q_puno') else 1.35}    # el cuerpo tira y la maza llega con toda su fuerza
        K = [q[c] for q in claves[a]]
        if ciclo and c.startswith('q_') and K[-1] @ K[0] < 0: raise SystemExit(f'giro sin cerrar en {a} {c}')
        p[c] = curva(K, t, ciclo, prisa, c == 'dir' or c.startswith('q_'))
    if a == 'atacar':                                       # los dos pies clavados, como en modelar_guerrero.py
        for l, sitio in PLANTADO.items(): p['pie_' + l] = np.array(sitio); p['q_pie_' + l] = q4(giro_pie(0, -1 if l == 'd' else 1) @ giro(REP['pie_' + l]))
        p['apoya'] = 'di'
    if a == 'caminar':
        p['apoya'] = ''; p['braceo'] = math.cos(math.tau * t / 8); p['tuerce'] = quieto['tuerce']
        for l, s, f in (('d', -1, t / 8 + .5), ('i', 1, t / 8)):
            sitio, punta = pie_andando(f, s); p['pie_' + l] = np.array(sitio); p['q_pie_' + l] = q4(giro_pie(punta, s) @ giro(REP['pie_' + l]))
            if f % 1 < .5: p['apoya'] = p.get('apoya', '') + l
    if a in sube:                                           # lo que se hundia en el suelo, se levanta
        alza = np.array((0, 0, float(np.interp(t, *sube[a])))); p['loc'] = p['loc'] + SUBE_LOC @ alza
        for l in 'di': p['pie_' + l] = p['pie_' + l] + alza
    if a == 'atacar' and GOLPE - 1 < t < GOLPE:             # al bajar, los punos pasan por delante de la cara sin tocarla
        p['radio'] = p['radio'] + .08 * math.sin(math.pi * (t - GOLPE + 1))
    if a == 'atacar':
        p['aparta'] = float(np.interp(t, *np.array(SUAVE).T))
        p['ladea'] = math.radians(LADEA) * math.sin(math.pi * min(1, max(0, t - GOLPE + 1))) ** .7       # en plena bajada el mango se cruza en la palma
        p['mira'] = math.radians(MIRA) * math.cos(math.pi / 2 * min(1, abs(t - 1.7) / 1.5)) ** 2         # echa la cabeza atras mirando la maza, y deja sitio al brazo
    if a == 'atacar' and (codo or gira is not None): p['gira'] = gira if gira is not None else float(np.interp(t * 6, range(len(codo)), codo))
    if a == 'atacar' and puno and DE <= t * 6 <= HASTA: u = (t * 6 - DE) / (HASTA - DE); p['puno'] = (puno['de'] @ Quaternion(puno['eje'], puno['angulo'] * u * u * (3 - 2 * u))).to_matrix()
    x = t - GOLPE; return resolver(p, f'{a}:{t:.2f}', math.sin(math.pi * x) * math.exp(-1.5 * x) if a == 'atacar' and 0 < x < 1 else 0)

def brazos(M):                           # por lado: palma al eje del mango, dobles y torsion de la muneca, antebrazo a la cara
    D = REP['cabeza'] @ M['cabeza'].inverted(); eje = M['arma'].inverted(); s = {}
    for l in 'di':
        palma = M['mano_' + l] @ AGARRE; q = eje @ palma; H = giro(M['mano_' + l]); F = giro(M['antebrazo_' + l]); u = (M['mano_' + l].translation - M['antebrazo_' + l].translation).normalized()
        R = (F @ giro(REP['antebrazo_' + l]).inverted()).inverted() @ (H @ giro(REP['mano_' + l]).inverted()); t = torsion(R, (CAB['mano_' + l] - CAB['antebrazo_' + l]).normalized()); hueco = 9
        for k in range(0, 21):
            v = D @ M['antebrazo_' + l].translation.lerp(palma, k / 20) - V((0, -.12, 1.62)); n = V((v.x / .152, v.y / .163, v.z / .173)).length; hueco = min(hueco, v.length * (1 - 1 / n) - .08)
        s[l] = (V((q.x, 0, q.z)).length * 100, math.degrees(u.angle(H.col[1])), abs(math.degrees((t.angle + math.pi) % math.tau - math.pi)), hueco * 100)
    return s
def flexion(M): return [math.degrees((M['antebrazo_' + l].translation - M['brazo_' + l].translation).angle(M['mano_' + l].translation - M['antebrazo_' + l].translation)) for l in 'di']

# ---- Guardar ----
def poner(M):
    for n in orden:
        arm.pose.bones[n].matrix_basis = (M[PADRE[n]] @ REP[PADRE[n]].inverted() @ REP[n]).inverted() @ M[n] if PADRE[n] else Matrix.Identity(4)
def mas_hondo():
    o = malla.evaluated_get(bpy.context.evaluated_depsgraph_get()); z = np.empty(len(o.data.vertices) * 3, 'f'); o.data.vertices.foreach_get('co', z)
    return float((z.reshape(-1, 3) @ np.array(o.matrix_world.to_3x3()).T)[:, 2].min() + o.matrix_world.translation.z)
def camino_del_codo():
    """Por donde va el codo izquierdo en el ataque: lo gira alrededor del brazo y se queda con el recorrido que menos dobla la
    muneca, menos entra en la cara y en el tronco (con la malla de verdad) y menos se aparta del original, sin saltos."""
    A = [math.radians(x) for x in range(-105, 106, 7)]; n = GOLPE * 12 + 1; coste, T = np.zeros((n, len(A))), np.zeros((n, len(A))); Q = np.zeros((n, len(A), 4))
    o = bpy.data.objects['guerrero_lod1']; partes = cortes.preparar(o); cuerpo = partes['cara'] + partes['tronco']
    dueno = {g.index: g.name for g in o.vertex_groups}; puntos = {h: [v.co.copy() for v in o.data.vertices if v.groups and dueno[max(v.groups, key=lambda g: g.weight).group] == h] for h in ('antebrazo_i', 'mano_i')}
    for f in range(n):
        vuelta.clear(); poner(pose('atacar', f / 6, 0)); bpy.context.view_layer.update(); arbol = cortes.arbol_de(cortes.puestos(o), cuerpo)
        for k, x in enumerate(A):
            vuelta.clear(); M = pose('atacar', f / 6, x); b = brazos(M)['i']; T[f, k] = tuerce['i']; clave = f % 6 == 0; Q[f, k] = q4(giro(M['arma']).inverted() @ giro(M['mano_i']))
            entra = max((cortes.dentro(arbol, M[h] @ REP[h].inverted() @ v) for h in puntos for v in puntos[h][::2]), default=0) * 100
            coste[f, k] = (b[1] / 25) ** 2 + (max(0, abs(T[f, k]) - 80) / 12) ** 2 + (entra / .5) ** 2 + (math.degrees(x) / (40 if clave else 80)) ** 2
            if not 2 <= f <= 33 and abs(x) > 1e-6: coste[f, k] = 1e6
    G = np.degrees(np.array(A)); total, de = coste[0], []
    for f in range(1, n):
        mano = np.degrees(2 * np.arccos(np.clip(np.abs(Q[f - 1] @ Q[f].T), 0, 1)))          # lo que gira el puno sobre el mango de un paso a otro
        q = total[:, None] + ((G[None] - G[:, None]) / 14) ** 2 + ((T[f][None] - T[f - 1][:, None]) / 28) ** 2 + (mano / 14) ** 2; de.append(q.argmin(0)); total = q.min(0) + coste[f]
    k = int(total.argmin()); r = [k]
    for q in reversed(de): k = int(q[k]); r.append(k)
    r = np.array([A[k] for k in reversed(r)]); r = np.convolve(np.pad(r, 2, 'edge'), (.1, .2, .4, .2, .1), 'valid'); vuelta.clear(); return list(r)
malla = bpy.data.objects['guerrero_lod1']; malla.hide_set(False); arm.animation_data.action = None
DE, HASTA = 12, 21                        # la mano izquierda da media vuelta al mango cuando la maza baja: se reparte entre estos pasos, que si no es un tiron
def rodear():
    """Por que lado del mango da la vuelta la mano: por el que menos gira en el aire."""
    def mano(f): vuelta.clear(); M = pose('atacar', f / 6); return giro(M['mano_i']).to_quaternion(), (giro(M['arma']).inverted() @ giro(M['mano_i'])).to_quaternion()
    a, b = mano(DE)[1], mano(HASTA)[1]; eje, x = a.rotation_difference(b).to_axis_angle(); x = (x + math.pi) % math.tau - math.pi; r = []
    for y in (x, x - math.copysign(math.tau, x)):
        puno.update(de=a, eje=eje, angulo=y); m = [mano(f)[0] for f in range(DE, HASTA + 1)]; r.append((sum(1 - abs(p.dot(q)) for p, q in zip(m, m[1:])), y))
    puno['angulo'] = min(r)[1]; vuelta.clear()
codo = camino_del_codo(); rodear(); codo = camino_del_codo(); print('CODO grados por paso:', [round(math.degrees(x)) for x in codo])
for a in ('dano', 'morir'):                              # estas dos venian con partes del cuerpo bajo tierra
    T = [f * 2 * ficha[a]['velocidad'] / FPS for f in range(round(FPS / ficha[a]['velocidad'] * ficha[a]['fotogramas'] / 2) + 1)]; Z = []
    for t in T: poner(pose(a, t)); bpy.context.view_layer.update(); Z.append(max(0, -mas_hondo() - HUNDE))
    sube[a] = (T, Z); print(f'LEVANTA {a} hasta {max(Z) * 100:.1f} cm')
    vuelta.clear()
huecos.clear(); baja.clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
e.render.fps = FPS; error = (0, ''); brusco = []
for a, q in ficha.items():
    paso = FPS / q['velocidad']; assert paso == int(paso), a; paso = int(paso); total = paso * q['fotogramas']
    ac = bpy.data.actions.new(a); ac.use_fake_user = True; arm.animation_data.action = ac; ac['paso'] = paso; antes = {}; vuelta.clear()
    if a == 'atacar': ac['impacto'] = GOLPE * paso
    if a == 'caminar': ac['metros_por_ciclo'] = 1.52
    cada = CADA.get(a, 1)
    for f in range(0, total + 1, cada):
        M = pose(a, f / paso)
        if f % paso == 0 and f // paso < q['fotogramas']:
            O = originales[a][f // paso]; error = max(error, *(((M[n].translation - O[n].translation).length, f'{n} {a}:{f // paso}') for n in HUESOS if a not in REPITE or n.split('_')[0] not in ('brazo', 'codo', 'antebrazo', 'mano', 'arma')))   # al andar y en reposo los brazos cambian a proposito
        for n in orden:
            pb = arm.pose.bones[n]; base = (M[PADRE[n]] @ REP[PADRE[n]].inverted() @ REP[n]).inverted() @ M[n] if PADRE[n] else Matrix.Identity(4)
            g = base.to_quaternion(); g = -g if n in antes and g.dot(antes[n]) < 0 else g
            if n in antes: brusco.append((round(math.degrees(2 * math.acos(min(1, g.dot(antes[n])))) / cada), n, a, f))
            antes[n] = g; pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = g; pb.keyframe_insert('rotation_quaternion', frame=f)
            if n == 'cadera': pb.location = base.translation; pb.keyframe_insert('location', frame=f)
    print(f'ANIMACION {a}: {total / FPS:.2f} s, {total // cada + 1} poses (antes {q["fotogramas"]})')
print(f'ORIGINALES error maximo {error[0] * 100:.2f} cm ({error[1]})')
print('MANOS hueco maximo', [(round(x * 100, 2), l, d) for x, l, d in sorted(huecos, reverse=True)[:4]], 'cm')
x = max(baja); print(f'CADERA baja como mucho {x[0] * 100:.2f} cm para que llegue la pierna ({x[1]})')
print('BRUSCO grados por paso', sorted(brusco, reverse=True)[:8])

# ---- Comprobaciones sobre lo guardado ----
def ver(a, f):
    ad = arm.animation_data; ad.action = bpy.data.actions[a]; ad.action_slot = ad.action.slots[0]; e.frame_set(int(f), subframe=f - int(f)); return {n: arm.pose.bones[n].matrix.copy() for n in HUESOS}
punta = [ver('atacar', f)['arma'] @ V((0, .98, 0)) for f in range(37)]; rapidez = [(punta[f + 1] - punta[f]).length * FPS for f in range(36)]
print('MAZA altura de la cabeza (cm) en 12..24:', [round(p.z * 100) for p in punta[12:25]]); print('MAZA rapidez (m/s) por paso:', [round(v) for v in rapidez]); print('MAZA mas rapida en el paso', rapidez.index(max(rapidez)) + 1)
B = {a: [brazos(ver(a, f)) for f in range(int(bpy.data.actions[a]['paso'] * q['fotogramas']) + 1)] for a, q in ficha.items()}
for a in B:
    for l in 'di': print('BRAZO', a, l, *(f'{n} {max((round(x[l][k] * g, 1), f) for f, x in enumerate(B[a]))}' for n, k, g in (('palma-mango', 0, 1), ('dobla', 1, 1), ('tuerce', 2, 1), ('dentro de la cara', 3, -1))))
for l in 'di': print('ATAQUE', l, [tuple(round(v, 1 if k in (0, 3) else None) for k, v in enumerate(x[l])) for x in B['atacar']])
palma = max(max(x['d'][0] for q in B.values() for x in q), max(x['i'][0] for x in B['atacar'][GOLPE * 2:GOLPE * 8 + 1]))
plegado = 0
for a, q in ficha.items():
    x = [flexion(ver(a, f)) for f in range(int(bpy.data.actions[a]['paso'] * q['fotogramas']) + 1)]; print('CODOS', a, *(f'{l}: de {min(y[k] for y in x):.0f} a {max(y[k] for y in x):.0f} grados' for k, l in enumerate('di'))); plegado = max(plegado, *map(max, x))
dobla = max(x[l][1] for q in B.values() for x in q for l in 'di'); gira = max(x[l][2] for q in B.values() for x in q for l in 'di'); cara = min(x[l][3] for q in B.values() for x in q for l in 'di')
print(f'BRAZOS palma al mango {palma:.2f} cm; muneca dobla {dobla:.0f} y tuerce {gira:.0f} grados; antebrazo a la cara {cara:.1f} cm')
# Un pie apoyado puede rodar del talon a la punta: patina si se mueven las dos cosas a la vez
def apoyos(a, f): M = ver(a, f); return {(l, n): M['pie_' + l].translation + giro(M['pie_' + l]) @ (giro(REP['pie_' + l]).inverted() @ x) for l in 'di' for n, x in (('t', TALON), ('p', DEDOS))}
def patina(a, l, pasos, avance):
    A = [apoyos(a, f % 48 if a == 'caminar' else f) for f in pasos]
    tramos = [min((r[l, n] - q[l, n] - V((0, avance, 0))).xy.length for n in 'tp') for q, r in zip(A, A[1:])]
    print('PIES', a, l, 'mm por paso:', [round(x * 1000) for x in tramos]); return sum(tramos)
andar = max(patina('caminar', l, range(f0, f0 + 23), 1.52 / 48) for l, f0 in (('d', 24), ('i', 0))); pega = max(patina('atacar', l, range(37), 0) for l in 'di')
print(f'PIES patinan en total {andar * 100:.2f} cm por paso al andar y {pega * 100:.2f} cm en todo el ataque')
hondo = {}
for a, q in ficha.items():
    z = []
    for f in range(0, int(bpy.data.actions[a]['paso'] * q['fotogramas']) + 1): ver(a, f); z.append((round(mas_hondo() * 100, 1), f))
    hondo[a] = min(z)
if '--prueba' in sys.argv: bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[sys.argv.index('--prueba') + 1]), compress=True); raise SystemExit   # para mirar una version que aun no cumple
assert palma < .1 and dobla < 60 and gira < 95 and plegado < 143 and cara > 1, 'los brazos no cumplen'
assert error[0] < .25 and max(huecos)[0] < .01 and andar < .01 and pega < .01 and min(hondo.values())[0] > -9, 'la animacion no cumple'
malla.hide_set(True); print('SUELO lo mas hondo (cm, paso):', hondo)
ad = arm.animation_data; ad.action = bpy.data.actions['reposo']; ad.action_slot = ad.action.slots[0]
e.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, unidad, unidad + '_anim.blend'), compress=True); print('HECHO')
