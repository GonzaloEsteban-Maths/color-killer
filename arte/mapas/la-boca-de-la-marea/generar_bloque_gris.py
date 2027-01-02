"""Genera la version en bloques grises de «La Boca de la Marea» en Blender 5.3.

Uso (desde la raiz del proyecto o cualquier carpeta):
    blender --background --python arte/mapas/la-boca-de-la-marea/generar_bloque_gris.py

También puede ejecutarse varias veces desde el editor de scripts de Blender:
limpia sus propias colecciones (prefijo LBM_) y regenera todo sin duplicados.

Convencion de coordenadas:
    - 1 unidad = 1 metro (sistema metrico).
    - El SVG usa origen (0,0) en Noroeste, +X Este, +Y Sur, escala 1 m = 5 px.
    - Blender usa origen (0,0) en Suroeste, +X Este, +Y Norte (= ALTO - svg_y), +Z arriba.
      Vista cenital desde +Z coincide exactamente con el SVG (sin efecto espejo).
    - Exportacion FBX para Unity: axis_forward='-Z', axis_up='Y' (igual que animar_*.py).
"""

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

# =============================================================================
# 1. MEDIDAS AJUSTABLES (edita aqui para reajustar el bloque gris)
# =============================================================================
NOMBRE_MAPA = "la-boca-de-la-marea"
PREFIJO = "LBM_"

# Tamano total del mapa (m) — 24 E x 16 E con 1 E = 9 m
MAPA_ANCHO = 216.0
MAPA_ALTO = 144.0
ESCALA_SVG_PX_POR_M = 5.0
ANCHO_ESCUADRON_E = 9.0

# Troceado del terreno y tamano maximo de triangulo (m)
TAMANO_TROZO = 36.0          # 216/36 = 6 trozos en X, 144/36 = 4 trozos en Y (24 trozos)
TAMANO_TRIANGULO = 18.0      # Subdivision interna de planos grandes para triángulos uniformes

# Alturas fijas (m)
Z_MAR = -2.0                 # Mar profundo (-2): nunca transitable
Z_ARENA = 0.0                # Arena baja (-1): transitable en bajamar, inundable
Z_AGUA_PLEAMAR = 1.5         # Guia opcional de nivel de pleamar (oculta al renderizar cenital)
Z_ISLOTE_NIDO = 1.8          # Cresta de arrecife donde se posa cada nido (asoma en pleamar)
Z_BASALTO = 3.0              # Penon, diques, Islote del Muelle y Boca Este (siempre secos)
Z_ATALAYA = 6.0              # Las 3 atalayas (+3 m sobre basaltos, solo tribu)
Z_ACANTILADO = 9.0           # Acantilados de fondo NO/N (decorado bloqueado)

# Anchos y pendientes de rampas (m)
LARGO_RAMPA_ANCHA = 8.0      # Pendiente ~20.6° para 3 m de desnivel (tribu y dinosaurios)
ANCHO_RAMPA_ANCHA = 12.0     # Referencia; cada rampa puede ajustar su ancho abajo
LARGO_RAMPA_ATALAYA = 8.0    # Pendiente ~20.6° para subir de +3 m a +6 m
ANCHO_RAMPA_ATALAYA = 5.5    # Mas estrecha que las rampas anchas (solo tribu)

# Referencias de escala (m) — segun Spec.md y docs/valores-del-juego.md
GUERRERO_ALTO = 1.8
GUERRERO_ANCHO = 0.7
SARKA_LARGO = 12.4
SARKA_ANCHO = 9.33           # radio 56 u Godot / 12 = 4.667 m -> diametro 9.33 m
SARKA_ALTO = 6.33            # alto 76 u Godot / 12 = 6.33 m

# Gran Hoguera y hitos (m)
HOGUERA_RADIO = 4.0          # 8 m de diametro
HOGUERA_ALTO = 1.8
HOGUERA_ALCANCE = 17.0
MONOLITO_ANCHO = 3.0
MONOLITO_ALTO = 7.0
FARO_RADIO = 2.6
FARO_ALTO = 4.8

# Camaras y render
RES_CENITAL = (1440, 960)    # 3:2 exacto (216 x 144 m)
RES_JUEGO = (1280, 720)
RES_DETALLE = (1280, 720)
CAMARA_ANGULO_GRADOS = 45.0  # Spec.md: inclinada 45° fija mirando desde el Sur
CAMARA_SOL_ELEV_GRADOS = 40.0
CAMARA_SOL_AZIMUT_GRADOS = -45.0  # Sol desde NO (arriba-izquierda) -> sombras hacia SE

# Colores planos por tipo (lineales en Blender se convierten desde sRGB)
COLORES_SRGB = {
    "transitable": (0.702, 0.596, 0.439, 1.0),   # #B39870 Arena baja
    "bloqueado":   (0.169, 0.231, 0.251, 1.0),   # #2B3B40 Mar profundo, acantilados y paredes
    "construible": (0.431, 0.400, 0.361, 1.0),   # #6E665C Penon, diques, muelle y atalayas
    "rampa":       (0.847, 0.592, 0.282, 1.0),   # #D89748 Rampas anchas y de atalaya
    "recurso":     (0.910, 0.863, 0.478, 1.0),   # #E8DC7A Arrecifes A1-A4
    # Acentos minimos para hitos y escala (sin texturas ni decoracion)
    "hoguera":     (1.000, 0.580, 0.180, 1.0),   # #FF942E Gran Hoguera
    "nido":        (0.761, 0.251, 0.180, 1.0),   # #C2402E Nidos N1-N3 y bocas enemigas
    "faro":        (0.286, 0.788, 0.682, 1.0),   # #49C9AE Faro del Muelle
    "monolito":    (0.902, 0.871, 0.784, 1.0),   # #E6DEC8 Monolitos M1-M3
    "tribu_ref":   (0.310, 0.573, 0.863, 1.0),   # #4F92DC Solo tribu: guerrero y borde de chozas
    "sarka_ref":   (0.851, 0.282, 0.122, 1.0),   # #D9481F Bloque de referencia de Sarka
    "agua_guia":   (0.200, 0.439, 0.478, 0.55),  # #33707A Guia opcional de pleamar
    "riesgo_baja": (0.200, 0.439, 0.478, 1.0),   # Borde plano zona construible arriesgada
}


# =============================================================================
# 2. DATOS GEOMETRICOS EXTRAIDOS DEL SVG (en coordenadas SVG px -> metros)
# =============================================================================
def svg_a_m(pts_px):
    """Convierte puntos SVG (px, origen NO) a metros Blender (origen SO, +Y Norte)."""
    s = ESCALA_SVG_PX_POR_M
    return [(x / s, MAPA_ALTO - y / s) for (x, y) in pts_px]


def svg_pt_a_m(x_px, y_px):
    s = ESCALA_SVG_PX_POR_M
    return (x_px / s, MAPA_ALTO - y_px / s)


def m_svg_a_blender(x_m, y_svg_m):
    """Convierte metros SVG (origen NO, +Y Sur) a metros Blender (origen SO, +Y Norte)."""
    return (x_m, MAPA_ALTO - y_svg_m)


def rect_m_svg(x0, y0, x1, y1):
    """Rectangulo en metros SVG (y0 < y1) -> poligono CCW en Blender."""
    return [(x0, MAPA_ALTO - y1), (x1, MAPA_ALTO - y1),
            (x1, MAPA_ALTO - y0), (x0, MAPA_ALTO - y0)]


# Poligonos exactos copiados de docs/mapas/la-boca-de-la-marea.svg
POLY_BAHIA_NORTE = svg_a_m([
    (590, 0), (1080, 0), (1080, 120), (930, 130), (820, 105), (700, 102), (620, 92), (590, 60)
])
POLY_MAR_ESTE_NORTE = svg_a_m([
    (1010, 175), (1080, 175), (1080, 325), (990, 325), (985, 265), (995, 205)
])
POLY_MAR_ESTE_SUR = svg_a_m([
    (990, 395), (1080, 395), (1080, 545), (985, 540), (980, 470)
])
POLY_MAR_SUR = svg_a_m([
    (300, 620), (420, 632), (660, 632), (800, 612), (940, 625), (1080, 610),
    (1080, 720), (0, 720), (0, 600), (140, 595), (250, 610)
])
POLYS_MAR_PROFUNDO = [POLY_BAHIA_NORTE, POLY_MAR_ESTE_NORTE, POLY_MAR_ESTE_SUR, POLY_MAR_SUR]

# Costa continua de Arena Baja (complemento exacto de las 4 bahias de mar profundo)
POLY_ARENA_BAJA = svg_a_m([
    (0, 0), (590, 0),
    (590, 60), (620, 92), (700, 102), (820, 105), (930, 130), (1080, 120),
    (1080, 175), (1010, 175), (995, 205), (985, 265), (990, 325), (1080, 325),
    (1080, 395), (990, 395), (980, 470), (985, 540), (1080, 545),
    (1080, 610), (940, 625), (800, 612), (660, 632), (420, 632), (300, 620),
    (250, 610), (140, 595), (0, 600)
])

# Nivel +3 m (Basalto siempre seco y construible)
POLY_DIQUE_NORTE = svg_a_m([
    (290, 210), (380, 110), (490, 110), (500, 100), (660, 100), (670, 110),
    (820, 110), (930, 130), (1080, 120), (1080, 175), (930, 180), (820, 170),
    (665, 170), (655, 180), (495, 180), (485, 170), (420, 170), (320, 260)
])
POLY_ESPOLON_OESTE = svg_a_m([
    (325, 315), (480, 315), (490, 330), (490, 390), (480, 405), (325, 405)
])
POLY_ISLOTE_MUELLE = svg_a_m([
    (620, 310), (750, 310), (760, 325), (760, 395), (750, 410), (620, 410)
])
POLY_BOCA_ESTE = svg_a_m([
    (910, 325), (1080, 325), (1080, 395), (910, 395)
])
POLY_DIQUE_SUR = svg_a_m([
    (290, 460), (380, 530), (560, 530), (570, 520), (690, 520), (700, 530),
    (780, 510), (930, 540), (1080, 545), (1080, 610), (930, 605), (780, 590),
    (695, 610), (685, 620), (565, 620), (555, 610), (370, 610), (270, 520)
])
POLY_PENON = svg_a_m([
    (30, 240), (110, 170), (210, 180), (290, 210), (325, 220), (330, 270),
    (360, 310), (360, 410), (330, 450), (320, 510), (240, 540), (110, 550),
    (40, 490), (20, 380)
])

POLYS_BASALTO = [
    ("Penon_Craneo", POLY_PENON),
    ("Dique_Norte", POLY_DIQUE_NORTE),
    ("Espolon_Oeste", POLY_ESPOLON_OESTE),
    ("Islote_Muelle", POLY_ISLOTE_MUELLE),
    ("Boca_Este", POLY_BOCA_ESTE),
    ("Dique_Sur", POLY_DIQUE_SUR),
]

# Nivel +6 m (Atalayas: solo tribu)
POLYS_ATALAYAS = [
    ("Atalaya_Norte", rect_m_svg(96.0, 6.0, 116.0, 20.0)),
    ("Atalaya_Central", rect_m_svg(78.0, 47.0, 94.0, 59.0)),
    ("Atalaya_Sur", rect_m_svg(88.0, 92.0, 104.0, 104.0)),
]

# Nivel +9 m (Acantilados de fondo unidos sin cuñas: solo NO y N, nunca al Sur)
POLY_ACANTILADO_NO = svg_a_m([
    (0, 0), (230, 0), (220, 50), (180, 80), (120, 140), (50, 210), (0, 260)
])
POLY_ACANTILADO_N = svg_a_m([
    (230, 0), (590, 0), (590, 60), (570, 38), (400, 40), (290, 70), (220, 50)
])
POLYS_ACANTILADOS = [
    ("Acantilado_NO", POLY_ACANTILADO_NO),
    ("Acantilado_N", POLY_ACANTILADO_N),
]


def elipse_a_poly(cx_svg_m, cy_svg_m, rx, ry, lados=10):
    pts = []
    for i in range(lados):
        a = 2.0 * math.pi * i / lados
        pts.append((cx_svg_m + math.cos(a) * rx, MAPA_ALTO - (cy_svg_m + math.sin(a) * ry)))
    return pts


# Islotes de nidos (z = Z_ISLOTE_NIDO = 1.8 m, rodeados de agua en pleamar)
NIDOS = [
    {"id": "N1", "nombre": "La Costilla", "svg_m": (148.0, 49.0), "rx": 7.0, "ry": 6.0,
     "vida": 250, "efecto": "+6 raptores/oleada desde oleada 2", "recompensa": "+50 huesos, +60 carne"},
    {"id": "N2", "nombre": "El Espinazo", "svg_m": (168.0, 72.0), "rx": 7.0, "ry": 6.0,
     "vida": 400, "efecto": "+1 triceratops/oleada desde oleada 4", "recompensa": "+70 huesos, +60 carne, +40 madera"},
    {"id": "N3", "nombre": "Bajo Sur", "svg_m": (146.0, 94.0), "rx": 8.0, "ry": 6.0,
     "vida": 300, "efecto": "+6 raptores y +2 gallimimus/oleada desde oleada 3", "recompensa": "+40 huesos, +80 carne"},
]

# Arrecifes de recursos (solo bajamar)
ARRECIFES = [
    {"id": "A1", "nombre": "Vertebra Oeste", "svg_m": (104.0, 46.0), "tam": (5.2, 5.2, 1.8),
     "botin": "+30 madera o +25 huesos"},
    {"id": "A2", "nombre": "Balsa Varada Norte", "svg_m": (128.0, 53.0), "tam": (7.0, 4.0, 1.6),
     "botin": "+50 madera"},
    {"id": "A3", "nombre": "Esqueleto Bajo Sur", "svg_m": (116.0, 92.0), "tam": (5.6, 5.6, 1.8),
     "botin": "+45 huesos"},
    {"id": "A4", "nombre": "Costillar del Este", "svg_m": (168.0, 92.0), "tam": (8.0, 5.5, 2.2),
     "botin": "+60 huesos, +70 carne"},
]

# Monolitos de marea y Faro del Muelle
MONOLITOS = [
    {"id": "M1", "nombre": "Monolito de la Proa", "svg_m": (78.0, 72.0), "z_base": Z_BASALTO},
    {"id": "M2", "nombre": "Monolito Norte", "svg_m": (118.0, 39.0), "z_base": Z_ARENA},
    {"id": "M3", "nombre": "Monolito Sur", "svg_m": (122.0, 101.0), "z_base": Z_ARENA},
]
FARO_SVG_M = (138.0, 72.0)

# Hoguera, punto de reunion y zona de chozas
HOGUERA_SVG_M = (36.0, 72.0)
REUNION_SVG_M = (69.6, 72.0)
ZONA_CHOZAS_SVG = (10.0, 46.0, 62.0, 98.0)   # 52 x 52 m

# Zonas de construccion arriesgada en arena baja (se inundan en pleamar)
ZONAS_ARRIESGADAS_SVG = [
    {"id": "Garganta_Central", "rect": (98.4, 63.6, 123.2, 80.4)},
    {"id": "Cuenca_Norte_Obra", "rect": (87.0, 36.0, 130.0, 54.0)},
    {"id": "Cuenca_Sur_Obra", "rect": (89.0, 84.0, 134.0, 102.0)},
    {"id": "Banco_Inundable_Este", "rect": (152.0, 65.6, 182.0, 78.4)},
]

# Entradas enemigas
ENTRADAS = [
    {"id": "N", "nombre": "Arco Norte", "svg_m": (212.0, 29.0)},
    {"id": "E", "nombre": "Boca Arrecife", "svg_m": (212.0, 72.0)},
    {"id": "S", "nombre": "Pilotes Rotos", "svg_m": (212.0, 115.0)},
]

# Rampas anchas (todos: tribu y dinosaurios) -> (nombre, cx_svg_m, y_alto_svg_m, dir_baja, ancho, largo, z_baja, z_alta)
# dir_baja: vector unitario en coordenadas SVG (x hacia Este, y hacia Sur) hacia donde desciende la rampa
# Nota respecto al SVG: Rampa_Espolon_N se omite porque Atalaya Central queda a solo 4 m del Espolon;
# Rampa_DiqueSur_O/E y Rampa_Muelle_S se desplazan ligeramente para evitar solapes con Atalaya Sur y Nido 3.
RAMPAS_ANCHAS = [
    ("Rampa_DiqueNorte_O", 83.0, 34.0, (0.0, 1.0), 12.0, LARGO_RAMPA_ANCHA, Z_ARENA, Z_BASALTO),
    ("Rampa_DiqueNorte_E", 137.0, 34.0, (0.0, 1.0), 11.5, 7.2, Z_ARENA, Z_BASALTO),
    ("Rampa_Espolon_S", 79.5, 81.0, (0.0, 1.0), 10.8, 7.5, Z_ARENA, Z_BASALTO),
    ("Rampa_Espolon_E", 98.0, 72.0, (1.0, 0.0), 12.0, LARGO_RAMPA_ANCHA, Z_ARENA, Z_BASALTO),
    ("Rampa_Muelle_O", 124.0, 72.0, (-1.0, 0.0), 12.0, LARGO_RAMPA_ANCHA, Z_ARENA, Z_BASALTO),
    ("Rampa_Muelle_N", 138.0, 62.0, (0.0, -1.0), 10.0, 7.5, Z_ARENA, Z_BASALTO),
    ("Rampa_Muelle_S", 132.5, 82.0, (0.0, 1.0), 10.0, 6.5, Z_ARENA, Z_BASALTO),
    ("Rampa_Muelle_E", 152.0, 72.0, (1.0, 0.0), 10.0, LARGO_RAMPA_ANCHA, Z_ARENA, Z_BASALTO),
    ("Rampa_BocaEste_O", 182.0, 72.0, (-1.0, 0.0), 12.0, 6.5, Z_ARENA, Z_BASALTO),
    ("Rampa_DiqueSur_O", 109.5, 106.0, (0.0, -1.0), 10.0, 7.5, Z_ARENA, Z_BASALTO),
    ("Rampa_DiqueSur_E", 162.0, 103.2, (0.0, -1.0), 10.5, 7.2, Z_ARENA, Z_BASALTO),
]

# Rampas estrechas de atalayas (solo tribu) — bajan hacia el poblado/dique desde +6 m a +3 m
RAMPAS_ATALAYA = [
    ("Rampa_Atalaya_N", 96.0, 18.0, (-0.707, 0.707), ANCHO_RAMPA_ATALAYA, LARGO_RAMPA_ATALAYA, Z_BASALTO, Z_ATALAYA),
    ("Rampa_Atalaya_C", 78.0, 56.8, (-0.65, 0.76), ANCHO_RAMPA_ATALAYA, LARGO_RAMPA_ATALAYA, Z_BASALTO, Z_ATALAYA),
    ("Rampa_Atalaya_S", 88.0, 101.6, (-0.707, 0.707), ANCHO_RAMPA_ATALAYA, 7.2, Z_BASALTO, Z_ATALAYA),
]

# Rutas enemigas (metros SVG, para JSON y verificacion de anchos)
RUTAS_PRINCIPALES = {
    "norte": [(212.0, 29.0), (186.0, 31.0), (164.0, 28.0), (132.0, 28.0), (84.0, 28.0), (63.0, 46.4), (36.0, 72.0)],
    "este":  [(212.0, 72.0), (184.0, 72.0), (152.0, 72.0), (124.0, 72.0), (98.0, 72.0), (65.0, 72.0), (36.0, 72.0)],
    "sur":   [(212.0, 115.0), (186.0, 114.8), (156.0, 110.4), (132.0, 114.0), (76.0, 114.0), (60.4, 99.2), (36.0, 72.0)],
}
RUTAS_DESVIO_BAJAMAR = {
    "cuenca_norte": [(184.0, 33.0), (169.0, 49.0), (146.0, 49.0), (116.0, 49.0), (96.0, 65.6)],
    "cuenca_sur":   [(184.0, 111.0), (168.0, 94.0), (146.0, 94.0), (118.0, 94.0), (96.0, 78.4)],
    "muelle_norte": [(151.0, 62.4), (132.0, 55.6), (117.0, 63.0)],
    "muelle_sur":   [(151.0, 81.6), (132.0, 88.4), (117.0, 81.0)],
}


# =============================================================================
# 3. UTILIDADES GEOMETRICAS PURAS (Sutherland-Hodgman + area con signo + subdiv)
# =============================================================================
def area_con_signo(poly):
    a = 0.0
    n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % n]
        a += x1 * y2 - x2 * y1
    return 0.5 * a


def asegurar_ccw(poly):
    return list(poly) if area_con_signo(poly) >= 0.0 else list(reversed(poly))


def _clip_edge(poly, inside_fn, intersect_fn):
    if not poly:
        return []
    out = []
    prev = poly[-1]
    prev_in = inside_fn(prev)
    for curr in poly:
        curr_in = inside_fn(curr)
        if curr_in:
            if not prev_in:
                out.append(intersect_fn(prev, curr))
            out.append(curr)
        elif prev_in:
            out.append(intersect_fn(prev, curr))
        prev, prev_in = curr, curr_in
    return out


def _inter_x(a, b, x):
    dx = b[0] - a[0]
    if abs(dx) < 1e-12:
        return (x, a[1])
    t = (x - a[0]) / dx
    return (x, a[1] + t * (b[1] - a[1]))


def _inter_y(a, b, y):
    dy = b[1] - a[1]
    if abs(dy) < 1e-12:
        return (a[0], y)
    t = (y - a[1]) / dy
    return (a[0] + t * (b[0] - a[0]), y)


def limpiar_poly(poly, eps=1e-4):
    if not poly:
        return []
    out = []
    for p in poly:
        if not out or math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > eps:
            out.append((round(p[0], 5), round(p[1], 5)))
    if len(out) > 1 and math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) <= eps:
        out.pop()
    if len(out) < 3 or abs(area_con_signo(out)) < 1e-4:
        return []
    return asegurar_ccw(out)


def clip_rect(poly, x0, y0, x1, y1):
    """Recorta un poligono 2D al rectangulo [x0,x1] x [y0,y1]."""
    p = list(poly)
    p = _clip_edge(p, lambda v: v[0] >= x0 - 1e-9, lambda a, b: _inter_x(a, b, x0))
    p = _clip_edge(p, lambda v: v[0] <= x1 + 1e-9, lambda a, b: _inter_x(a, b, x1))
    p = _clip_edge(p, lambda v: v[1] >= y0 - 1e-9, lambda a, b: _inter_y(a, b, y0))
    p = _clip_edge(p, lambda v: v[1] <= y1 + 1e-9, lambda a, b: _inter_y(a, b, y1))
    return limpiar_poly(p)


def en_borde_poligono(a, b, poly_ccw, eps=1e-2):
    """Verdadero si el segmento (a,b) pertenece a alguna arista real del poligono original."""
    m = (0.5 * (a[0] + b[0]), 0.5 * (a[1] + b[1]))
    n = len(poly_ccw)
    for i in range(n):
        p1 = poly_ccw[i]
        p2 = poly_ccw[(i + 1) % n]
        if distancia_punto_segmento(m, p1, p2) < eps:
            return True
    return False


def subdividir_para_celdas(poly, x0, y0, x1, y1, paso):
    """Corta un poligono en subceldas de tamano `paso` para mantener triangulos grandes uniformes."""
    if paso <= 0 or paso >= max(x1 - x0, y1 - y0) - 1e-6:
        p = clip_rect(poly, x0, y0, x1, y1)
        return [(p, x0, y0, x1, y1)] if p else []
    res = []
    nx = max(1, int(math.ceil((x1 - x0) / paso - 1e-6)))
    ny = max(1, int(math.ceil((y1 - y0) / paso - 1e-6)))
    dx = (x1 - x0) / nx
    dy = (y1 - y0) / ny
    for ix in range(nx):
        for iy in range(ny):
            sx0 = x0 + ix * dx
            sx1 = x0 + (ix + 1) * dx
            sy0 = y0 + iy * dy
            sy1 = y0 + (iy + 1) * dy
            sub = clip_rect(poly, sx0, sy0, sx1, sy1)
            if sub:
                res.append((sub, sx0, sy0, sx1, sy1))
    return res


def distancia_punto_segmento(p, a, b):
    abx, aby = b[0] - a[0], b[1] - a[1]
    l2 = abx * abx + aby * aby
    if l2 < 1e-12:
        return math.hypot(p[0] - a[0], p[1] - a[1])
    t = max(0.0, min(1.0, ((p[0] - a[0]) * abx + (p[1] - a[1]) * aby) / l2))
    return math.hypot(p[0] - (a[0] + t * abx), p[1] - (a[1] + t * aby))


def longitud_ruta(pts):
    return sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))


def ancho_minimo_poligono_en_x(poly_svg_m, x_m):
    """Mide el claro vertical minimo dentro de un poligono en la coordenada X dada."""
    ys = []
    n = len(poly_svg_m)
    for i in range(n):
        a = poly_svg_m[i]
        b = poly_svg_m[(i + 1) % n]
        if (a[0] <= x_m < b[0]) or (b[0] <= x_m < a[0]):
            t = (x_m - a[0]) / (b[0] - a[0])
            ys.append(a[1] + t * (b[1] - a[1]))
    ys.sort()
    if len(ys) < 2:
        return 0.0
    return ys[1] - ys[0]


# =============================================================================
# 4. MATERIALES, LIMPIEZA E IDEMPOTENCIA EN BLENDER 5.3
# =============================================================================
def srgb_a_lineal(c):
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def limpiar_escena_propia():
    """Elimina todo objeto, coleccion y bloque de datos creado antes por este script."""
    for col in list(bpy.data.collections):
        if col.name.startswith(PREFIJO):
            for obj in list(col.objects):
                bpy.data.objects.remove(obj, do_unlink=True)
            bpy.data.collections.remove(col)
    for obj in list(bpy.data.objects):
        if obj.name.startswith(PREFIJO):
            bpy.data.objects.remove(obj, do_unlink=True)
    for bloque in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for item in list(bloque):
            if item.name.startswith(PREFIJO) and item.users == 0:
                bloque.remove(item)
    # Limpia tambien restos por defecto si es una escena virgen
    for nombre in ("Cube", "Light", "Camera"):
        if nombre in bpy.data.objects and len(bpy.data.objects) <= 3:
            obj = bpy.data.objects[nombre]
            if obj.name in ("Cube", "Light", "Camera"):
                bpy.data.objects.remove(obj, do_unlink=True)


def crear_coleccion(nombre, padre=None):
    col = bpy.data.collections.new(PREFIJO + nombre)
    if padre is None:
        bpy.context.scene.collection.children.link(col)
    else:
        padre.children.link(col)
    return col


def crear_materiales():
    mats = {}
    for clave, rgba_srgb in COLORES_SRGB.items():
        nombre = f"{PREFIJO}MAT_{clave}"
        mat = bpy.data.materials.new(nombre)
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        rgba_lin = (srgb_a_lineal(rgba_srgb[0]), srgb_a_lineal(rgba_srgb[1]),
                    srgb_a_lineal(rgba_srgb[2]), rgba_srgb[3])
        if bsdf is not None:
            bsdf.inputs["Base Color"].default_value = rgba_lin
            if "Roughness" in bsdf.inputs:
                bsdf.inputs["Roughness"].default_value = 1.0
            if "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.0
            if "Alpha" in bsdf.inputs:
                bsdf.inputs["Alpha"].default_value = rgba_srgb[3]
        mat.diffuse_color = rgba_srgb
        if rgba_srgb[3] < 0.99 and hasattr(mat, "blend_method"):
            try:
                mat.blend_method = "BLEND"
            except Exception:
                pass
        mats[clave] = mat
    return mats


# =============================================================================
# 5. CONSTRUCCION DE MALLAS LOW POLY (CARAS PLANAS, TRIANGULADAS, SIN HUECOS)
# =============================================================================
def agregar_cara_triangulada(bm, verts_3d, mat_idx):
    """Crea una cara plana a partir de vertices 3D CCW y la triangula con caras planas."""
    if len(verts_3d) < 3:
        return
    bverts = [bm.verts.new(v) for v in verts_3d]
    try:
        face = bm.faces.new(bverts)
    except ValueError:
        return
    face.material_index = mat_idx
    face.smooth = False


def agregar_muro_vertical(bm, a, b, z_bajo, z_alto, mat_idx):
    """Crea una pared vertical exterior (normal mirando afuera del poligono CCW)."""
    if z_alto <= z_bajo + 1e-5:
        return
    # Segmento CCW: exterior esta a la derecha de a -> b
    verts = [(a[0], a[1], z_bajo), (b[0], b[1], z_bajo),
             (b[0], b[1], z_alto), (a[0], a[1], z_alto)]
    agregar_cara_triangulada(bm, verts, mat_idx)


def agregar_losa_recortada(bm, poly_ccw, x0, y0, x1, y1, z_top, z_bottom,
                           mat_top_idx, mat_wall_idx, subdiv_paso):
    """Agrega la parte de una losa poligonal dentro del trozo [x0,x1]x[y0,y1].

    Las paredes verticales NO se crean en bordes internos de corte del trozo,
    evitando caras interiores ocultas y asegurando union exacta entre trozos.
    """
    # Asegura orientacion CCW para que caras superiores miren +Z y paredes hacia fuera
    poly_ccw = asegurar_ccw(poly_ccw)
    clip_total = clip_rect(poly_ccw, x0, y0, x1, y1)
    if not clip_total:
        return
    # Caras superiores subdivididas en triangulos grandes uniformes
    for sub, _sx0, _sy0, _sx1, _sy1 in subdividir_para_celdas(clip_total, x0, y0, x1, y1, subdiv_paso):
        agregar_cara_triangulada(bm, [(p[0], p[1], z_top) for p in sub], mat_top_idx)
    # Paredes verticales solo en aristas reales del poligono original (nunca en cortes entre trozos)
    if z_bottom is not None and z_top > z_bottom + 1e-5:
        n = len(clip_total)
        for i in range(n):
            a = clip_total[i]
            b = clip_total[(i + 1) % n]
            if not en_borde_poligono(a, b, poly_ccw):
                continue
            agregar_muro_vertical(bm, a, b, z_bottom, z_top, mat_wall_idx)


def finalizar_bmesh_a_objeto(bm, nombre, col, lista_mats):
    if len(bm.verts) == 0 or len(bm.faces) == 0:
        bm.free()
        return None
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    # Triangula todas las caras (garantiza caras planas low poly y recuento exacto)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    # Evita duplicados en bordes del poligono y corrige el mapa de materiales
    for f in bm.faces:
        f.smooth = False
    print_info = None
    mesh = bpy.data.meshes.new(PREFIJO + nombre)
    bm.to_mesh(mesh)
    bm.free()
    for m in lista_mats:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(PREFIJO + nombre, mesh)
    col.objects.link(obj)
    return obj


def construir_trozos_terreno(col, mats):
    """Divide todo el terreno en trozos rectangulares de TAMANO_TROZO x TAMANO_TROZO m."""
    # Orden de materiales en cada malla de trozo
    paleta_trozo = [mats["transitable"], mats["bloqueado"], mats["construible"], mats["rampa"]]
    I_TRANS, I_BLOQ, I_CONST, I_RAMPA = 0, 1, 2, 3

    nx = int(math.ceil(MAPA_ANCHO / TAMANO_TROZO))
    ny = int(math.ceil(MAPA_ALTO / TAMANO_TROZO))
    trozos = []

    for ix in range(nx):
        for iy in range(ny):
            x0 = ix * TAMANO_TROZO
            x1 = min((ix + 1) * TAMANO_TROZO, MAPA_ANCHO)
            y0 = iy * TAMANO_TROZO
            y1 = min((iy + 1) * TAMANO_TROZO, MAPA_ALTO)

            bm = bmesh.new()

            # 1) Arena baja (z = Z_ARENA, transitable en bajamar) + caida a mar profundo
            agregar_losa_recortada(
                bm, POLY_ARENA_BAJA, x0, y0, x1, y1,
                z_top=Z_ARENA, z_bottom=Z_MAR,
                mat_top_idx=I_TRANS, mat_wall_idx=I_BLOQ,
                subdiv_paso=TAMANO_TRIANGULO
            )

            # 2) Mar profundo permanente (z = Z_MAR, bloqueado)
            for p_mar in POLYS_MAR_PROFUNDO:
                agregar_losa_recortada(
                    bm, p_mar, x0, y0, x1, y1,
                    z_top=Z_MAR, z_bottom=None,
                    mat_top_idx=I_BLOQ, mat_wall_idx=I_BLOQ,
                    subdiv_paso=TAMANO_TRIANGULO
                )

            # 3) Basaltos siempre secos (z = Z_BASALTO, construibles arriba y paredes bloqueadas)
            for _nom, p_bas in POLYS_BASALTO:
                agregar_losa_recortada(
                    bm, p_bas, x0, y0, x1, y1,
                    z_top=Z_BASALTO, z_bottom=Z_MAR,
                    mat_top_idx=I_CONST, mat_wall_idx=I_BLOQ,
                    subdiv_paso=TAMANO_TRIANGULO
                )

            # 4) Atalayas (+6 m, solo tribu, construibles arriba)
            for _nom, p_ata in POLYS_ATALAYAS:
                agregar_losa_recortada(
                    bm, p_ata, x0, y0, x1, y1,
                    z_top=Z_ATALAYA, z_bottom=Z_ARENA,
                    mat_top_idx=I_CONST, mat_wall_idx=I_BLOQ,
                    subdiv_paso=TAMANO_TRIANGULO
                )

            # 5) Acantilados de fondo NO/N (+9 m, bloqueados por completo)
            for _nom, p_ac in POLYS_ACANTILADOS:
                agregar_losa_recortada(
                    bm, p_ac, x0, y0, x1, y1,
                    z_top=Z_ACANTILADO, z_bottom=Z_ARENA,
                    mat_top_idx=I_BLOQ, mat_wall_idx=I_BLOQ,
                    subdiv_paso=TAMANO_TRIANGULO
                )

            # 6) Islotes de nidos (z = Z_ISLOTE_NIDO, sobresalen ligeramente en pleamar)
            for nido in NIDOS:
                cx, cy = nido["svg_m"]
                p_islote = elipse_a_poly(cx, cy, nido["rx"], nido["ry"], lados=10)
                agregar_losa_recortada(
                    bm, p_islote, x0, y0, x1, y1,
                    z_top=Z_ISLOTE_NIDO, z_bottom=Z_ARENA,
                    mat_top_idx=I_TRANS, mat_wall_idx=I_BLOQ,
                    subdiv_paso=TAMANO_TRIANGULO
                )

            obj = finalizar_bmesh_a_objeto(bm, f"Terreno_T{ix}_{iy}", col, paleta_trozo)
            if obj is not None:
                trozos.append(obj)
    return trozos


def crear_rampa_bloque(nombre, cx_svg_m, cy_svg_m, dir_svg, ancho, largo, z_baja, z_alta, col, mats):
    """Crea una cuna de rampa plana inclinada desde (z_alta) hasta (z_baja) siguiendo dir_svg."""
    dx, dy_svg = dir_svg
    L = math.hypot(dx, dy_svg)
    dx, dy_svg = dx / L, dy_svg / L
    # En Blender: +Y = -y_svg
    fwd = Vector((dx, -dy_svg, 0.0))
    side = Vector((-fwd.y, fwd.x, 0.0))
    top_center = Vector((cx_svg_m, MAPA_ALTO - cy_svg_m, 0.0))
    bot_center = top_center + fwd * largo
    hw = ancho * 0.5

    t_l = top_center + side * hw
    t_r = top_center - side * hw
    b_l = bot_center + side * hw
    b_r = bot_center - side * hw

    bm = bmesh.new()
    # Superficie inclinada (MAT_Rampa = 0)
    agregar_cara_triangulada(bm, [
        (t_l.x, t_l.y, z_alta), (t_r.x, t_r.y, z_alta),
        (b_r.x, b_r.y, z_baja), (b_l.x, b_l.y, z_baja),
    ], 0)
    # Laterales y respaldo (MAT_Bloqueado = 1)
    agregar_cara_triangulada(bm, [
        (t_r.x, t_r.y, z_baja), (b_r.x, b_r.y, z_baja), (t_r.x, t_r.y, z_alta)
    ], 1)
    agregar_cara_triangulada(bm, [
        (b_l.x, b_l.y, z_baja), (t_l.x, t_l.y, z_baja), (t_l.x, t_l.y, z_alta)
    ], 1)
    agregar_cara_triangulada(bm, [
        (t_l.x, t_l.y, z_baja), (t_r.x, t_r.y, z_baja),
        (t_r.x, t_r.y, z_alta), (t_l.x, t_l.y, z_alta),
    ], 1)
    # Recalcula normales para orientar correctamente todas las caras
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return finalizar_bmesh_a_objeto(bm, nombre, col, [mats["rampa"], mats["bloqueado"]])


def crear_caja(nombre, cx, cy, z_base, sx, sy, sz, col, mat, rot_z=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z = (v.co.z + 0.5) * sz
    obj = finalizar_bmesh_a_objeto(bm, nombre, col, [mat])
    obj.location = (cx, cy, z_base)
    obj.rotation_euler = (0.0, 0.0, rot_z)
    return obj


def crear_cilindro(nombre, cx, cy, z_base, radio, alto, lados, col, mat):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=lados,
                          radius1=radio, radius2=radio * 0.92, depth=alto)
    for v in bm.verts:
        v.co.z += alto * 0.5
    obj = finalizar_bmesh_a_objeto(bm, nombre, col, [mat])
    obj.location = (cx, cy, z_base)
    return obj


def crear_marco_rectangular(nombre, x0_m, y0_svg_m, x1_m, y1_svg_m, z, grosor, alto, col, mat):
    """Marco fino plano que delimita visualmente la zona libre de chozas sin tapar el suelo."""
    bx0, by0 = x0_m, MAPA_ALTO - y1_svg_m
    bx1, by1 = x1_m, MAPA_ALTO - y0_svg_m
    bm = bmesh.new()
    tramos = [
        ((bx0, by0), (bx1, by0)),
        ((bx1, by0), (bx1, by1)),
        ((bx1, by1), (bx0, by1)),
        ((bx0, by1), (bx0, by0)),
    ]
    for a, b in tramos:
        cx = 0.5 * (a[0] + b[0])
        cy = 0.5 * (a[1] + b[1])
        lx = abs(b[0] - a[0]) + grosor
        ly = abs(b[1] - a[1]) + grosor
        sub = bmesh.new()
        bmesh.ops.create_cube(sub, size=1.0)
        for v in sub.verts:
            v.co.x = cx + v.co.x * lx
            v.co.y = cy + v.co.y * ly
            v.co.z = z + (v.co.z + 0.5) * alto
        # Copiar a bm principal
        vmap = {v: bm.verts.new(v.co) for v in sub.verts}
        for f in sub.faces:
            try:
                nf = bm.faces.new([vmap[v] for v in f.verts])
                nf.material_index = 0
                nf.smooth = False
            except ValueError:
                pass
        sub.free()
    return finalizar_bmesh_a_objeto(bm, nombre, col, [mat])


def construir_hitos_y_bloques(col_hitos, col_ref, col_guia, mats):
    """Coloca bloques simples para base, recursos, obstaculos, lugar iconico y escala."""
    # Gran Hoguera (lugar iconico del poblado: anillo + llama simple)
    hx, hy = m_svg_a_blender(*HOGUERA_SVG_M)
    crear_cilindro("Base_Hoguera_Anillo", hx, hy, Z_BASALTO, HOGUERA_RADIO, 0.9, 8, col_hitos, mats["bloqueado"])
    crear_cilindro("Base_Hoguera_Fuego", hx, hy, Z_BASALTO + 0.9, HOGUERA_RADIO * 0.55, HOGUERA_ALTO, 6, col_hitos, mats["hoguera"])

    # Delimitacion de zona de chozas (52 x 52 m, azul de tribu sutil)
    crear_marco_rectangular("Zona_Chozas_Borde", *ZONA_CHOZAS_SVG, Z_BASALTO + 0.02, 0.45, 0.25, col_hitos, mats["tribu_ref"])

    # Punto de reunion frente al Peñon (aro bajo)
    rx, ry = m_svg_a_blender(*REUNION_SVG_M)
    crear_cilindro("Base_Plaza_Reunion", rx, ry, Z_BASALTO + 0.02, 3.0, 0.14, 8, col_hitos, mats["tribu_ref"])

    # Zonas de construccion arriesgada en arena baja (marcos turquesa bajos)
    for z in ZONAS_ARRIESGADAS_SVG:
        crear_marco_rectangular(f"Zona_Riesgo_{z['id']}", *z["rect"], Z_ARENA + 0.02, 0.35, 0.12, col_guia, mats["riesgo_baja"])

    # Entradas enemigas (N, E, S)
    for ent in ENTRADAS:
        ex, ey = m_svg_a_blender(*ent["svg_m"])
        crear_cilindro(f"Entrada_{ent['id']}", ex, ey, Z_BASALTO + 0.02, 2.6, 0.35, 8, col_hitos, mats["nido"])

    # Nidos enemigos sobre islotes de arrecife
    for n in NIDOS:
        nx, ny = m_svg_a_blender(*n["svg_m"])
        crear_cilindro(f"Nido_{n['id']}", nx, ny, Z_ISLOTE_NIDO, 3.8, 2.4, 8, col_hitos, mats["nido"])

    # Faro del Muelle (rombo sencillo)
    fx, fy = m_svg_a_blender(*FARO_SVG_M)
    crear_caja("Faro_Muelle", fx, fy, Z_BASALTO, FARO_RADIO * 1.4, FARO_RADIO * 1.4, FARO_ALTO, col_hitos, mats["faro"], rot_z=math.pi * 0.25)

    # Monolitos de marea (M1, M2, M3) — reloj natural con 3 bandas planas de nivel
    for m in MONOLITOS:
        mx, my = m_svg_a_blender(*m["svg_m"])
        crear_caja(f"Monolito_{m['id']}_Cuerpo", mx, my, m["z_base"], MONOLITO_ANCHO, MONOLITO_ANCHO, MONOLITO_ALTO, col_hitos, mats["monolito"])
        crear_caja(f"Monolito_{m['id']}_Banda_Alta", mx, my, m["z_base"] + 4.4, MONOLITO_ANCHO + 0.16, MONOLITO_ANCHO + 0.16, 0.7, col_hitos, mats["rampa"])
        crear_caja(f"Monolito_{m['id']}_Banda_Aviso", mx, my, m["z_base"] + 2.7, MONOLITO_ANCHO + 0.16, MONOLITO_ANCHO + 0.16, 0.7, col_hitos, mats["nido"])
        crear_caja(f"Monolito_{m['id']}_Banda_Agua", mx, my, m["z_base"] + 1.0, MONOLITO_ANCHO + 0.16, MONOLITO_ANCHO + 0.16, 0.7, col_hitos, mats["agua_guia"])

    # Arrecifes de recursos (A1-A4)
    for a in ARRECIFES:
        ax, ay = m_svg_a_blender(*a["svg_m"])
        sx, sy, sz = a["tam"]
        crear_caja(f"Recurso_{a['id']}", ax, ay, Z_ARENA, sx, sy, sz, col_hitos, mats["recurso"])

    # Guia opcional de nivel de agua en pleamar (oculta al renderizar cenital para comparar con SVG)
    bm = bmesh.new()
    agregar_cara_triangulada(bm, [
        (0.0, 0.0, Z_AGUA_PLEAMAR), (MAPA_ANCHO, 0.0, Z_AGUA_PLEAMAR),
        (MAPA_ANCHO, MAPA_ALTO, Z_AGUA_PLEAMAR), (0.0, MAPA_ALTO, Z_AGUA_PLEAMAR)
    ], 0)
    agua = finalizar_bmesh_a_objeto(bm, "Agua_Pleamar_Guia", col_guia, [mats["agua_guia"]])
    agua.hide_render = True
    agua.hide_viewport = True

    # Referencias de escala: colocadas en el cuello mas estrecho del Dique Norte (12 m)
    # para verificar visualmente y matematicamente el paso de Sarka y de una persona.
    sx, sy = m_svg_a_blender(91.0, 28.0)   # Centro exacto del cuello oeste del Dique Norte (y=22..34 -> 12 m)
    bm_s = bmesh.new()
    bmesh.ops.create_cube(bm_s, size=1.0)
    for v in bm_s.verts:
        v.co.x *= SARKA_LARGO
        v.co.y *= SARKA_ANCHO
        v.co.z = (v.co.z + 0.5) * SARKA_ALTO
    sarka = finalizar_bmesh_a_objeto(bm_s, "Ref_Sarka_12_4x9_3m", col_ref, [mats["sarka_ref"]])
    sarka.location = (sx, sy, Z_BASALTO)

    # Guerrero de 1,8 m al lado de Sarka (cuello oeste) y otro en la plaza de la hoguera
    gx, gy = m_svg_a_blender(82.5, 29.0)
    crear_caja("Ref_Guerrero_1_8m_Paso", gx, gy, Z_BASALTO, GUERRERO_ANCHO, GUERRERO_ANCHO, GUERRERO_ALTO, col_ref, mats["tribu_ref"])
    px, py = m_svg_a_blender(44.0, 72.0)
    crear_caja("Ref_Guerrero_1_8m_Base", px, py, Z_BASALTO, GUERRERO_ANCHO, GUERRERO_ANCHO, GUERRERO_ALTO, col_ref, mats["tribu_ref"])


# =============================================================================
# 6. CAMARAS, SOL Y RENDERS (EEVEE, COLORS STANDARD PARA COLORES PLANOS FIELES)
# =============================================================================
def apuntar_camara(cam_obj, destino):
    direccion = Vector(destino) - cam_obj.location
    cam_obj.rotation_euler = direccion.to_track_quat("-Z", "Y").to_euler()


def configurar_escena_y_luces(col_escena):
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    sc.unit_settings.scale_length = 1.0

    # Seleccion segura de motor en Blender 5.3
    prop_eng = sc.render.bl_rna.properties["engine"]
    disponibles = {i.identifier for i in prop_eng.enum_items}
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in disponibles else "BLENDER_EEVEE_NEXT"

    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0
    sc.render.image_settings.file_format = "PNG"

    # Fondo losa oscura sutil
    world = sc.world or bpy.data.worlds.new(PREFIJO + "Mundo")
    sc.world = world
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.08, 0.09, 0.10, 1.0)
        bg.inputs["Strength"].default_value = 0.85

    # Un solo sol arriba-izquierda (NO -> SE), igual que Spec.md
    luz_data = bpy.data.lights.new(PREFIJO + "Sol_NO", type="SUN")
    luz_data.energy = 3.0
    luz_data.color = (1.0, 0.96, 0.86)
    luz_data.angle = math.radians(2.0)
    luz_obj = bpy.data.objects.new(PREFIJO + "Sol_NO", luz_data)
    col_escena.objects.link(luz_obj)
    luz_obj.location = (0.0, MAPA_ALTO, 80.0)
    apuntar_camara(luz_obj, (MAPA_ANCHO * 0.6, MAPA_ALTO * 0.35, 0.0))

    # Luz de relleno suave muy baja para leer caras en sombra sin perder contraste
    rell_data = bpy.data.lights.new(PREFIJO + "Relleno_Ambiente", type="SUN")
    rell_data.energy = 0.55
    rell_data.color = (0.72, 0.85, 0.92)
    rell_data.use_shadow = False
    rell_obj = bpy.data.objects.new(PREFIJO + "Relleno_Ambiente", rell_data)
    col_escena.objects.link(rell_obj)
    rell_obj.location = (MAPA_ANCHO, 0.0, 60.0)
    apuntar_camara(rell_obj, (MAPA_ANCHO * 0.4, MAPA_ALTO * 0.6, 0.0))

    # 1) Camara cenital ortografica (coincide 1:1 con el SVG)
    c1_data = bpy.data.cameras.new(PREFIJO + "Cam_Cenital")
    c1_data.type = "ORTHO"
    c1_data.ortho_scale = MAPA_ANCHO
    c1_data.clip_end = 500.0
    c1 = bpy.data.objects.new(PREFIJO + "Cam_Cenital", c1_data)
    c1.location = (MAPA_ANCHO * 0.5, MAPA_ALTO * 0.5, 160.0)
    c1.rotation_euler = (0.0, 0.0, 0.0)
    col_escena.objects.link(c1)

    # 2) Camara de juego (45° desde el Sur mirando hacia el poblado y la cuenca completa)
    c2_data = bpy.data.cameras.new(PREFIJO + "Cam_Juego_45")
    c2_data.lens = 32.0
    c2_data.clip_end = 600.0
    c2 = bpy.data.objects.new(PREFIJO + "Cam_Juego_45", c2_data)
    objetivo_juego = (106.0, 72.0, 3.0)
    dist_juego = 205.0
    ang = math.radians(CAMARA_ANGULO_GRADOS)
    c2.location = (objetivo_juego[0], objetivo_juego[1] - dist_juego * math.cos(ang),
                   objetivo_juego[2] + dist_juego * math.sin(ang))
    apuntar_camara(c2, objetivo_juego)
    col_escena.objects.link(c2)

    # 3) Camara detalle del paso mas estrecho (Cuello oeste del Dique Norte + Sarka + guerrero)
    c3_data = bpy.data.cameras.new(PREFIJO + "Cam_Detalle_Paso")
    c3_data.lens = 42.0
    c3_data.clip_end = 400.0
    c3 = bpy.data.objects.new(PREFIJO + "Cam_Detalle_Paso", c3_data)
    dest_p = m_svg_a_blender(90.0, 27.5)
    objetivo_paso = (dest_p[0], dest_p[1], Z_BASALTO + 2.0)
    dist_paso = 54.0
    c3.location = (objetivo_paso[0] - 8.0, objetivo_paso[1] - dist_paso * math.cos(ang),
                   objetivo_paso[2] + dist_paso * math.sin(ang))
    apuntar_camara(c3, objetivo_paso)
    col_escena.objects.link(c3)

    return c1, c2, c3


def renderizar(cam, ruta, res):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.resolution_x = res[0]
    sc.render.resolution_y = res[1]
    sc.render.resolution_percentage = 100
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)


# =============================================================================
# 7. VERIFICACIONES AUTOMATICAS, EXPORTACION FBX Y JSON
# =============================================================================
def contar_triangulos(colecciones):
    total = 0
    por_col = {}
    for col in colecciones:
        s = 0
        for obj in col.objects:
            if obj.type == "MESH":
                s += sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
        por_col[col.name] = s
        total += s
    return total, por_col


def verificar_pasos_sarka():
    """Comprueba matematicamente que Sarka (9.33 m choque) cabe en todas las rutas."""
    # Poligonos en metros SVG para medir claro ortogonal
    dique_norte_svg = [(x / ESCALA_SVG_PX_POR_M, y / ESCALA_SVG_PX_POR_M) for x, y in [
        (290, 210), (380, 110), (490, 110), (500, 100), (660, 100), (670, 110),
        (820, 110), (930, 130), (1080, 120), (1080, 175), (930, 180), (820, 170),
        (665, 170), (655, 180), (495, 180), (485, 170), (420, 170), (320, 260)
    ]]
    dique_sur_svg = [(x / ESCALA_SVG_PX_POR_M, y / ESCALA_SVG_PX_POR_M) for x, y in [
        (290, 460), (380, 530), (560, 530), (570, 520), (690, 520), (700, 530),
        (780, 510), (930, 540), (1080, 545), (1080, 610), (930, 605), (780, 590),
        (695, 610), (685, 620), (565, 620), (555, 610), (370, 610), (270, 520)
    ]]
    # Tramos diagonales de entrada a Penon
    diag_norte = distancia_punto_segmento((64.0, 52.0), (58.0, 42.0), (76.0, 22.0))
    diag_sur = distancia_punto_segmento((74.0, 122.0), (58.0, 92.0), (76.0, 106.0))
    # Garganta Central (en bajamar)
    garganta_e = 124.0 - 98.0

    pasos = [
        {"tramo": "Dique Norte — boca entrada (x=214)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_norte_svg, 214.0), 2)},
        {"tramo": "Dique Norte — cuello oeste (x=91)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_norte_svg, 91.0), 2)},
        {"tramo": "Dique Norte — cabeza (x=116)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_norte_svg, 116.0), 2)},
        {"tramo": "Dique Norte — cuello este (x=148)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_norte_svg, 148.0), 2)},
        {"tramo": "Dique Norte — giro diagonal hacia Penon", "ancho_m": round(diag_norte, 2)},
        {"tramo": "Dique Central — Espolon Oeste (y=63..81)", "ancho_m": 18.0},
        {"tramo": "Dique Central — Garganta inundable (bajamar)", "ancho_m": garganta_e},
        {"tramo": "Dique Central — Boca Este (y=65..79)", "ancho_m": 14.0},
        {"tramo": "Dique Sur — boca entrada (x=214)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_sur_svg, 214.0), 2)},
        {"tramo": "Dique Sur — cuerpo oeste (x=96)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_sur_svg, 96.0), 2)},
        {"tramo": "Dique Sur — Vado de los Pilotes (x=125)", "ancho_m": round(ancho_minimo_poligono_en_x(dique_sur_svg, 125.0), 2)},
        {"tramo": "Dique Sur — giro diagonal hacia Penon", "ancho_m": round(diag_sur, 2)},
    ]
    for p in pasos:
        p["margen_sobre_sarka_m"] = round(p["ancho_m"] - SARKA_ANCHO, 2)
        p["cabe_sarka"] = p["ancho_m"] >= SARKA_ANCHO
    # Rampas anchas (todos)
    for nom, _cx, _cy, _dir, ancho, _largo, _zb, _za in RAMPAS_ANCHAS:
        pasos.append({
            "tramo": nom, "ancho_m": ancho,
            "margen_sobre_sarka_m": round(ancho - SARKA_ANCHO, 2),
            "cabe_sarka": ancho >= SARKA_ANCHO,
        })
    return pasos


def exportar_fbx(carpeta, col_terreno, col_rampas, col_hitos):
    bpy.ops.object.select_all(action="DESELECT")
    for col in (col_terreno, col_rampas, col_hitos):
        for obj in col.objects:
            if obj.type == "MESH":
                obj.select_set(True)
    ruta_fbx = os.path.join(carpeta, f"{NOMBRE_MAPA}.fbx")
    bpy.ops.export_scene.fbx(
        filepath=ruta_fbx,
        use_selection=True,
        object_types={"MESH"},
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="FACE",
        use_mesh_modifiers=False,
        embed_textures=False,
    )
    return ruta_fbx


def exportar_json(carpeta, total_tris, tris_por_col, comprobacion_pasos, num_trozos):
    def pts_dual(pts_svg_m):
        return {
            "svg_m": [[round(x, 2), round(y, 2)] for x, y in pts_svg_m],
            "blender_m": [[round(x, 2), round(MAPA_ALTO - y, 2)] for x, y in pts_svg_m],
        }

    def rutas_json(dicc):
        out = {}
        for k, pts in dicc.items():
            L = round(longitud_ruta(pts), 2)
            out[k] = {
                **pts_dual(pts),
                "longitud_m": L,
                "tiempo_carrera_s_11_17": round(L / (134.0 / 12.0), 2),
                "tiempo_gallimimus_s_15": round(L / (180.0 / 12.0), 2),
            }
        return out

    datos = {
        "mapa": NOMBRE_MAPA,
        "unidades": "1 unidad = 1 metro",
        "convencion_coordenadas": {
            "svg_m": "origen Noroeste (0,0), +X Este, +Y Sur",
            "blender_m": "origen Suroeste (0,0), +X Este, +Y Norte, +Z arriba",
            "fbx_unity": "exportado con axis_forward='-Z', axis_up='Y' (igual que animar_*.py)",
        },
        "dimensiones": {
            "ancho_m": MAPA_ANCHO,
            "alto_m": MAPA_ALTO,
            "ancho_escuadron_E_m": ANCHO_ESCUADRON_E,
            "en_E": [round(MAPA_ANCHO / ANCHO_ESCUADRON_E, 2), round(MAPA_ALTO / ANCHO_ESCUADRON_E, 2)],
            "tamano_trozo_m": TAMANO_TROZO,
            "trozos_terreno": num_trozos,
            "tamano_triangulo_m": TAMANO_TRIANGULO,
        },
        "alturas_m": {
            "mar_profundo": Z_MAR,
            "arena_baja": Z_ARENA,
            "agua_pleamar_ref": Z_AGUA_PLEAMAR,
            "islotes_nido": Z_ISLOTE_NIDO,
            "basalto_seco": Z_BASALTO,
            "atalayas": Z_ATALAYA,
            "acantilados_fondo": Z_ACANTILADO,
        },
        "malla_resumen": {
            "triangulos_totales": total_tris,
            "por_coleccion": tris_por_col,
        },
        "bases": {
            "gran_hoguera": {
                "svg_m": list(HOGUERA_SVG_M),
                "blender_m": [*m_svg_a_blender(*HOGUERA_SVG_M), Z_BASALTO],
                "diametro_m": HOGUERA_RADIO * 2.0,
                "alcance_m": HOGUERA_ALCANCE,
                "vida": 1800,
            },
            "punto_reunion": {
                "svg_m": list(REUNION_SVG_M),
                "blender_m": [*m_svg_a_blender(*REUNION_SVG_M), Z_BASALTO],
            },
            "penon_poligono_blender_m": [[round(x, 2), round(y, 2)] for x, y in POLY_PENON],
        },
        "zonas_construibles": {
            "chozas_poblado": {
                "svg_rect_m": list(ZONA_CHOZAS_SVG),
                "blender_rect_m": [ZONA_CHOZAS_SVG[0], MAPA_ALTO - ZONA_CHOZAS_SVG[3],
                                   ZONA_CHOZAS_SVG[2], MAPA_ALTO - ZONA_CHOZAS_SVG[1]],
                "z_m": Z_BASALTO,
                "siempre_seco": True,
            },
            "permanentes_muros_y_torretas": {
                "z_m": [Z_BASALTO, Z_ATALAYA],
                "zonas": [n for n, _ in POLYS_BASALTO] + [n for n, _ in POLYS_ATALAYAS],
            },
            "arriesgadas_inundables": [
                {
                    "id": z["id"],
                    "svg_rect_m": list(z["rect"]),
                    "blender_rect_m": [z["rect"][0], MAPA_ALTO - z["rect"][3],
                                       z["rect"][2], MAPA_ALTO - z["rect"][1]],
                    "z_m": Z_ARENA,
                    "se_inunda_pleamar": True,
                }
                for z in ZONAS_ARRIESGADAS_SVG
            ],
        },
        "entradas_enemigas": [
            {**e, "blender_m": [*m_svg_a_blender(*e["svg_m"]), Z_BASALTO]} for e in ENTRADAS
        ],
        "rutas_enemigas": {
            "principales_siempre_secas": rutas_json(RUTAS_PRINCIPALES),
            "desvios_solo_bajamar": rutas_json(RUTAS_DESVIO_BAJAMAR),
        },
        "recursos_arrecifes": [
            {**a, "blender_m": [*m_svg_a_blender(*a["svg_m"]), Z_ARENA]} for a in ARRECIFES
        ],
        "objetivos": {
            "nidos": [
                {**n, "blender_m": [*m_svg_a_blender(*n["svg_m"]), Z_ISLOTE_NIDO]} for n in NIDOS
            ],
            "faro_del_muelle": {
                "svg_m": list(FARO_SVG_M),
                "blender_m": [*m_svg_a_blender(*FARO_SVG_M), Z_BASALTO],
            },
            "monolitos_marea": [
                {**m, "blender_m": [*m_svg_a_blender(*m["svg_m"]), m["z_base"]]} for m in MONOLITOS
            ],
        },
        "rampas": {
            "anchas_todos": [
                {"nombre": r[0], "svg_m": [r[1], r[2]], "dir_bajada_svg": list(r[3]),
                 "ancho_m": r[4], "largo_m": r[5], "z_baja": r[6], "z_alta": r[7]}
                for r in RAMPAS_ANCHAS
            ],
            "atalayas_solo_tribu": [
                {"nombre": r[0], "svg_m": [r[1], r[2]], "dir_bajada_svg": list(r[3]),
                 "ancho_m": r[4], "largo_m": r[5], "z_baja": r[6], "z_alta": r[7]}
                for r in RAMPAS_ATALAYA
            ],
        },
        "referencias_escala": {
            "guerrero_m": {"alto": GUERRERO_ALTO, "ancho": GUERRERO_ANCHO},
            "sarka_m": {"largo": SARKA_LARGO, "ancho_choque": SARKA_ANCHO, "alto": SARKA_ALTO},
        },
        "comprobacion_pasos_sarka": comprobacion_pasos,
    }
    ruta = os.path.join(carpeta, f"{NOMBRE_MAPA}.json")
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump(datos, f, ensure_ascii=False, indent=2)
    return ruta


# =============================================================================
# 8. EJECUCION PRINCIPAL
# =============================================================================
def main():
    carpeta = os.path.dirname(os.path.abspath(__file__))
    os.makedirs(carpeta, exist_ok=True)

    limpiar_escena_propia()
    mats = crear_materiales()

    col_raiz = crear_coleccion("Mapa")
    col_terreno = crear_coleccion("01_Terreno_Trozos", col_raiz)
    col_rampas = crear_coleccion("02_Rampas", col_raiz)
    col_hitos = crear_coleccion("03_Bases_Recursos_Hitos", col_raiz)
    col_ref = crear_coleccion("04_Referencias_Escala", col_raiz)
    col_guia = crear_coleccion("05_Guias_Marea", col_raiz)
    col_escena = crear_coleccion("06_Camaras_Luces", col_raiz)

    trozos = construir_trozos_terreno(col_terreno, mats)

    for r in RAMPAS_ANCHAS:
        crear_rampa_bloque(*r, col_rampas, mats)
    for r in RAMPAS_ATALAYA:
        crear_rampa_bloque(*r, col_rampas, mats)

    construir_hitos_y_bloques(col_hitos, col_ref, col_guia, mats)
    c_cenital, c_juego, c_detalle = configurar_escena_y_luces(col_escena)

    total_tris, tris_por_col = contar_triangulos([col_terreno, col_rampas, col_hitos, col_ref])
    pasos = verificar_pasos_sarka()

    # Guardar .blend (con camara de juego activa para abrirlo listo)
    bpy.context.scene.camera = c_juego
    ruta_blend = os.path.join(carpeta, f"{NOMBRE_MAPA}.blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta_blend)

    # Exportar FBX (solo geometria del mapa: terreno + rampas + hitos, sin guias ni dummies)
    ruta_fbx = exportar_fbx(carpeta, col_terreno, col_rampas, col_hitos)

    # Exportar JSON separado de la malla
    ruta_json = exportar_json(carpeta, total_tris, tris_por_col, pasos, len(trozos))

    # Renderizar las 3 imagenes solicitadas (si no se paso --sin-render)
    if "--sin-render" not in sys.argv:
        renderizar(c_cenital, os.path.join(carpeta, "cenital.png"), RES_CENITAL)
        renderizar(c_juego, os.path.join(carpeta, "camara_juego.png"), RES_JUEGO)
        renderizar(c_detalle, os.path.join(carpeta, "detalle_paso_estrecho.png"), RES_DETALLE)

    print("=== RESUMEN LA BOCA DE LA MAREA (BLOQUE GRIS) ===")
    print(f"Trozos de terreno: {len(trozos)} ({TAMANO_TROZO} x {TAMANO_TROZO} m)")
    print(f"Triangulos totales: {total_tris}")
    for k, v in tris_por_col.items():
        print(f"  - {k}: {v}")
    fallos = [p for p in pasos if not p["cabe_sarka"]]
    print(f"Pasos comprobados para Sarka ({SARKA_ANCHO} m): {len(pasos)} | Fallos: {len(fallos)}")
    for p in pasos:
        marca = "OK" if p["cabe_sarka"] else "NO CABE"
        print(f"  [{marca}] {p['tramo']}: {p['ancho_m']} m (margen {p['margen_sobre_sarka_m']} m)")
    print(f"Archivos: {ruta_blend}, {ruta_fbx}, {ruta_json}")


if __name__ == "__main__":
    main()
