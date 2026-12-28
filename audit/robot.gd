extends RefCounted
## Juega con las mismas funciones que los botones: mismos precios, mismas reglas y mismos sitios. Solo para la auditoria.
var juego
var orden: Array      # tipos de campamento por orden de compra
var donde := "frente" # frente, lejos, detras, meseta (los que disparan, en alto; los demas, en frente)
var gasto := 0

func _init(partida, tipos: Array, sitio: String) -> void:
	juego = partida
	orden = tipos
	donde = sitio

func _campamento(i: int) -> Edificio:
	for e: Edificio in juego.edificios.get_children():
		if e.indice == i and e.vida > 0:
			return e
	return null

func comprar() -> void:
	var ui = juego.ui
	var antes: int = ui.carne
	# 1. recuperar escuadrones caidos
	for e: Escuadron in juego._escuadrones():
		if e.caido and ui.carne >= ui.precio_reponer(e.campamento.indice):
			ui.carne -= ui.precio_reponer(e.campamento.indice)
			e.caido = false
	# 2. construir en orden, con huesos: si no llega para la siguiente choza, ahorra
	for i: int in orden:
		if not _campamento(i):
			if ui.huesos < ui.precio_choza(i):
				break
			juego._construir(i)
	# 3. con la carne, lo mas barato entre grupos y mejoras; a igual precio, primero un grupo
	while true:
		var mejor := []
		for i: int in orden:
			var e := _campamento(i)
			if not e:
				continue
			if e.coste_nivel() > 0:
				mejor.append([e.coste_nivel() * 0.7, e.coste_nivel(), e, -1])
			for k in 3:
				if e.nivel > 0 and e.mejoras[k] < Edificio.MEJORA_MAX:
					mejor.append([ui.precio_mejora(e.mejoras[k]) + k * 0.1, ui.precio_mejora(e.mejoras[k]), e, k])
		mejor = mejor.filter(func(m: Array) -> bool: return m[1] <= ui.carne)
		if mejor.is_empty():
			break
		mejor.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		ui.carne -= mejor[0][1]
		if mejor[0][3] < 0:
			mejor[0][2].subir_nivel()
		else:
			mejor[0][2].mejoras[mejor[0][3]] += 1
	gasto += antes - ui.carne
	juego._colocar_aliados()

func meta() -> Vector2:
	var suma := Vector2.ZERO
	for ruta: Array in juego.rutas:
		if donde == "lejos":
			suma += ruta[ruta.size() / 2] if ruta == juego.rutas[1] else Vector2.ZERO
			continue
		var mejor: Vector2 = ruta[0]
		for p: Vector2 in ruta:
			if absf(p.distance_to(juego.claro) - 150) < absf(mejor.distance_to(juego.claro) - 150):
				mejor = p
		suma += juego.claro.direction_to(mejor)
	if donde == "lejos":
		return suma
	return juego.claro + suma.normalized() * (150.0 if donde == "frente" else -150.0)

func desplegar() -> void:
	if donde != "meseta":
		_desplegar_en(meta(), func(_e: Escuadron) -> bool: return true)
		return
	var dispara := func(e: Escuadron) -> bool: return Unidad.TIPOS[juego.ui.TIPOS[e.campamento.indice]].has("alcance")
	# El sitio en alto desde el que mas tramo de sendero cerca del poblado queda a tiro.
	var mejor := Vector2.INF
	var nota := -1
	for x in range(300, 1200, 20):
		for y in range(200, 850, 20):
			var p := Vector2(x, y)
			if not juego._en_cima(p):
				continue
			var n := 0
			for ruta: Array in juego.rutas:
				for q: Vector2 in ruta:
					n += int(q.distance_to(p) < 150)
			if n > nota:
				nota = n
				mejor = p
	donde = "frente"
	var abajo := meta()
	donde = "meseta"
	_desplegar_en(mejor, dispara)
	_desplegar_en(abajo, func(e: Escuadron) -> bool: return not dispara.call(e))

func _desplegar_en(t: Vector2, vale: Callable) -> void:
	var puntos: Array[Vector2] = []
	for x in range(-400, 401, 16):
		for y in range(-400, 401, 16):
			puntos.append(t + Vector2(x, y))
	puntos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(t) < b.distance_squared_to(t))
	for e: Escuadron in juego._escuadrones():
		if e.caido or e.desplegado() or not vale.call(e):
			continue
		for p in puntos:
			if cabe(e, p):
				e.puesto = p
				for j: int in juego.ui.CANTIDADES[e.campamento.indice]:
					juego._sacar_tropa(e, j)
				break
	juego._actualizar_poblado()
	juego.ui.actualizar("Prepara tus defensas")

## Lo mismo que _pega_desplegar, sin pasar por _grupo_de, que escribe un error por cada tropa.
func cabe(e: Escuadron, p: Vector2) -> bool:
	var radio: float = juego._radio_de(e)
	var arriba: bool = juego._en_cima(p)
	for punto: Vector2 in juego._huecos(e, p, 0.0):
		if juego._en_claro(punto, radio) or not juego.limites().grow(-radio).has_point(punto) or not juego._se_pisa(punto) or juego._en_cima(punto) != arriba:
			return false
		if juego._cimas:
			for i in 8:
				if not (juego._cimas if arriba else juego._terreno).se_pisa(punto + Vector2.RIGHT.rotated(i * TAU / 8) * radio):
					return false
		for u: Unidad in juego._unidades.get_children():
			if u.position.distance_to(punto) < radio + u.datos.radio:
				return false
	return true
