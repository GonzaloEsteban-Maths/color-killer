"""Plumaje y collar de la Matriarca. Se monta desde modelar_raptor.py."""
import json, math, os
from taller import V, MATS, cuerno, manguera, bola, malla


def pluma(base, punta, ancho, color, hueso):
    # Dos caras abombadas, una franja oscura y una punta clara.
    eje = punta - base
    lateral = eje.cross(V((0, -1, 1))).normalized()
    normal = eje.cross(lateral).normalized()
    perfil = [(0, .24), (.42, 1), (.67, .86), (.79, .69), (1, .025)]
    anillos = []
    for t, radio in perfil:
        centro = base + eje*t + V((0, 0, .055*math.sin(math.pi*t)))
        anillos.append([centro + d*radio*ancho for d in (lateral, normal*.44, -lateral, -normal*.44)])
    for i, mat in enumerate((color, color, 'raya', 'marfil' if color == 'lomo' else 'oro')):
        caras = [(j, (j+1)%4, (j+1)%4+4, j+4) for j in range(4)]
        malla(anillos[i]+anillos[i+1], caras+[(3,2,1,0),(4,5,6,7)], mat, hueso, False)


def modelar(cabeza, cola):
    # La corona se abre hacia los lados para leerse desde la camara alta.
    for k in range(-4, 5):
        t = k/4
        raiz = cabeza + V((.105*t, -.05+.09*abs(t), .16-.10*t*t))
        punta = cabeza + V((.49*t, .46-.13*t*t, .73-.59*t*t))
        pluma(raiz, punta, .092, 'marfil' if k%2 == 0 else 'lomo', 'cabeza')
    for k in range(-2, 3):
        pluma(cola+V((0,.12,0)), cola+V((.15*k,.82-.06*k*k,.13)),
              .098, 'lomo' if k%2 == 0 else 'marfil', 'cola2')
    for s in (-1, 1):
        cuerno([cabeza+V((s*x,y,z)) for x,y,z in
                [(.08,-.035,.13),(.14,-.145,.132),(.075,-.31,.075)]], .049, 'raya','cabeza')
        for i in range(3):
            pluma(V((s*.16,-.44+i*.09,1.2)), V((s*(.39-i*.04),-.07+i*.14,1.27-i*.04)),
                  .064, 'lomo' if i != 1 else 'marfil', 'pecho')
    manguera([(cabeza+V(p), .017) for p in
              [(.06,-.22,.15),(.137,-.18,.10),(.145,-.155,.015),(.115,-.18,-.045)]],
             'marfil', 'cabeza', 6)
    cuentas = []
    for k in range(-6,7):
        a = k*math.pi/6
        radial = V((math.sin(a),-math.cos(a),0))
        p = V((0,-.69,1.36-.055*math.cos(a))) + radial*.155
        cuentas.append((p,.035))
        if abs(k) <= 4:
            bola(p,(.045,)*3,'oro','cuello',detalle=1)
            cuerno([p, p+radial*.07+V((0,0,-.09)), p+radial*.08+V((0,0,-.23+.025*abs(k)))],
                   .05,'marfil','cuello')
    manguera(cuentas,'boca','cuello',8)
    # Mostrar la paleta tambien al abrir el archivo en Blender.
    with open(os.path.join(os.path.dirname(__file__), 'paleta.json'), encoding='utf8') as archivo:
        familias = json.load(archivo)['familias']
    for mat in MATS.values():
        tono = familias[mat['paleta']]['tonos'][round(mat.get('brillo',.5)*2)]
        mat.diffuse_color = [ (v/255)**2.2 for v in bytes.fromhex(tono) ] + [1]
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
        shader.inputs['Base Color'].default_value = mat.diffuse_color
        shader.inputs['Roughness'].default_value = .78
