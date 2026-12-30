extends RefCounted
## Juega con las mismas funciones que los botones: mismos precios, mismas reglas y mismos sitios. Solo para la auditoria.
var juego
var orden: Array      # tipos de campamento por orden de compra
var donde := "frente" # frente, lejos, detras, meseta (los que disparan, en alto; los demas, en frente)
var gasto := 0
## Con torretas, si ademas las mejora: antes de poner la cuarta y las siguientes.
var refuerza := false
var torretas := false # si gasta huesos en la choza de madera y pone torretas al borde del poblado, repartidas entre los senderos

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
		if juego.cartas.bloqueada(i):
			continue
		if not _campamento(i):
			if ui.huesos < ui.precio_choza(i):
				break
			juego._construir(i)
	if torretas:
		_madera()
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

## La choza de madera, en cuanto hay una de tropas. La mejora en las rondas 3, 5 y 7.
func _madera() -> void:
	var obras = juego.obras
	if not obras.choza() and juego.edificios.get_child_count() > 1:
		obras.levantar_choza()
	if obras.choza() and juego.ui.ronda >= 3 + obras.choza().mejoras[0] * 2:
		obras.mejorar()
	obras.colocando = "torreta"
	var n: int = juego.edificios.get_children().filter(func(e: Edificio) -> bool: return e.tipo == "torreta").size()
	if refuerza and n >= 3:
		for e: Edificio in juego.edificios.get_children().filter(func(t: Edificio) -> bool: return t.tipo == "torreta" and t.vida > 0):
			while not obras.siguiente(e).is_empty() and juego.ui.madera >= obras.siguiente(e).cuesta:
				obras.reforzar(e)
		if juego.edificios.get_children().any(func(t: Edificio) -> bool: return t.tipo == "torreta" and t.vida > 0 and not obras.siguiente(t).is_empty()):
			n = 60      # guarda la madera para la mejora
	while juego.ui.madera >= obras.PRECIOS.torreta and n < 60:
		var ruta: Array = juego.rutas[n % juego.rutas.size()]
		var sitio: Vector2 = juego.claro
		for p: Vector2 in ruta:
			if absf(p.distance_to(juego.claro) - 200) < absf(sitio.distance_to(juego.claro) - 200):
				sitio = p
		for k in 200:
			if obras.poner(sitio + Vector2.from_angle(k * 0.7) * (30 + k * 0.6)).is_empty():
				break
		n += 1
	obras.dejar()
	juego._cerrar_menu()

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
	for x in range(375, 1500, 20):
		for y in range(250, 1062, 20):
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
		if juego._tribu and juego._en_rampa(punto):
			return false
		if juego._tribu:
			for i in 8:
				var borde := punto + Vector2.RIGHT.rotated(i * TAU / 8) * radio
				if not juego._tribu.se_pisa(borde) or juego._en_cima(borde) != arriba:
					return false
		for u: Unidad in juego._unidades.get_children():
			if u.position.distance_to(punto) < radio + u.datos.radio:
				return false
	return true
