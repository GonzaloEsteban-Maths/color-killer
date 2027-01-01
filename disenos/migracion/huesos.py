"""Cuentas de huesos que comparten esqueleto_humano.py y animar_humano.py."""
import math
from mathutils import Matrix, Quaternion, Vector as V

def giro(T): return T.to_3x3().normalized()
def en(R, antes, ahora):                 # transformacion que gira con R y lleva el punto "antes" a "ahora"
    return Matrix.Translation(ahora) @ R.to_4x4() @ Matrix.Translation(-antes)
def medio(A, B): return A.to_quaternion().slerp(B.to_quaternion(), .5).to_matrix()
def torsion(R, eje):                     # parte de un giro que es alrededor del eje
    q = R.to_quaternion(); d = V((q.x, q.y, q.z)).dot(eje); q = Quaternion((q.w, *(eje * d)))
    return q.normalized() if q.magnitude > 1e-6 else Quaternion()
def doblar(a, b, l1, l2, codo):          # donde quedan el codo y la mano al ir de a hacia b
    d = b - a; largo = min(d.length, (l1 + l2) * .9995); u = d.normalized()
    x = (l1 * l1 - l2 * l2 + largo * largo) / (2 * largo); alto = math.sqrt(max(0, l1 * l1 - x * x))
    p = codo - a; p -= u * p.dot(u)
    return a + u * x + p.normalized() * alto, a + u * largo
def plano(u, n):                          # marco con un eje a lo largo del hueso y otro perpendicular al plano en que dobla
    n = n - u * n.dot(u); assert n.length > 1e-4, 'brazo recto del todo: no se sabe hacia donde dobla el codo'; n.normalize(); return Matrix((u, n, u.cross(n))).transposed()
def bisagra(a, b, c, a1, b1, c1):        # giros de los dos huesos de un brazo cuyo codo solo dobla en un plano
    u, v, u1, v1 = (b - a).normalized(), (c - b).normalized(), (b1 - a1).normalized(), (c1 - b1).normalized(); n, n1 = u.cross(v), u1.cross(v1)
    return plano(u1, n1) @ plano(u, n).inverted(), plano(v1, n1) @ plano(v, n).inverted()
def agarrar(h, c0, G, mango, l1, l2, palma, holgura, pulgar):
    """Coge el mango en G: la mano sigue al antebrazo y solo se ladea lo que el mango no se puede ladear dentro del puno."""
    c, m = doblar(h, G, l1, l2, c0)
    for _ in range(40):
        f = (m - c).normalized(); cruz = mango - f * f.dot(mango); cruz = cruz.normalized() if cruz.length > .05 else pulgar
        falta = cruz.angle(mango); g = mango.slerp(cruz, min(1, holgura / falta)) if falta > 1e-4 else mango
        y = (f - g * g.dot(f)).normalized(); R = Matrix((y.cross(g), y, g)).transposed(); meta = G - R @ palma; c, m = doblar(h, meta, l1, l2, c0)
    return R, meta
