extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_selva2.gd
## La selva 2: es cuadrada, el rio cierra el oeste, solo se entra por tres pasos y el centro esta despejado.

var fallos := 0
var juego
## Cada paso, de pared a pared: [desde, hasta].
const PASOS := [[Vector2(560, 575), Vector2(830, 575)], [Vector2(1535, 1030), Vector2(1535, 1310)], [Vector2(790, 1825), Vector2(1070, 1825)]]


func _initialize() -> void:
	_probar.call_deferred()


func _ver(que: String, bien: bool) -> void:
	if not bien:
		fallos += 1
		printerr("FALLO: ", que)


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


## Cierra un paso con muralla. Devuelve cuantos sitios ocupa.
func _cerrar(a: Vector2, b: Vector2) -> int:
	var obras = juego.obras
	var sitios: Array[Vector2] = []
	var paso := a.direction_to(b)
	var d := 0.0
	while d <= a.distance_to(b):
		var sitio: Vector2 = ((a + paso * d) / obras.REJA).round() * obras.REJA
		if obras.pega(sitio).is_empty():
			sitios.append(sitio)
			d += obras.LADO
		else:
			d += obras.REJA
	for t: Dictionary in obras.partir(sitios):
		obras._levantar(t.tipo, t.sitio, t.vertical, t.largo)
	obras.juntar()
	return sitios.size()


func _probar() -> void:
	seed(1)
	root.size = Vector2i(1280, 720)
	juego = load("res://juego/nivel_selva2.tscn").instantiate()
	root.add_child(juego)
	await _esperar(3)
	var casa: Vector2 = juego.claro + Vector2(80, 0)
	_ver("es cuadrada", juego._tamano.x == juego._tamano.y)
	_ver("lleva las reglas de la selva", juego.obras != null and juego.manadas != null and juego.sitios.size() == 6)
	_ver("minimapa cuadrado", juego._minimapa.size.x == juego._minimapa.size.y)
	_ver("se llaman norte, este y sur", juego.manadas.caminos == ["Norte", "Este", "Sur"] and juego.manadas.planes[11][0].texto.begins_with(juego.manadas.caminos[juego.sorteos[11][0]]))
	for y in range(20, 2400, 40):
		_ver("el rio no se cruza en %d" % y, not juego._terreno.se_pisa(Vector2(60, y)) and not juego._tribu.se_pisa(Vector2(60, y)))
	for s: Vector2 in juego.sitios:
		_ver("cabe una choza en " + str(s), juego._tribu.se_pisa(juego.claro + s))
	# El centro: sin plantas y a pie llano.
	var plantas := 0
	for p: Dictionary in juego._piezas:
		var donde := Vector2(p.x, p.y) * Figura.ESCALA
		if Rect2(420, 700, 1000, 1000).has_point(donde) and donde.distance_to(juego.claro) > 260:
			plantas += 1
	_ver("nada estorba en el centro: %d" % plantas, plantas == 0)
	for x in range(420, 1160, 40):
		for y in range(700, 1700, 40):
			_ver("se anda en %d, %d" % [x, y], juego._terreno.se_pisa(Vector2(x, y)) or x < 520 or juego.obras.hueco(Vector2(x, y)).get_center().distance_to(juego.claro) < 60)
	# Se sube por las cuatro rampas, y solo la tribu.
	for cima: Vector2 in [Vector2(320, 640), Vector2(1535, 1000), Vector2(1535, 1360), Vector2(300, 1760)]:
		_ver("la tribu sube a " + str(cima), juego._en_cima(cima) and juego._tribu.alcanzable(casa, cima))
		_ver("los dinosaurios no", not juego._terreno.se_pisa(cima))
	# De cada entrada sale un raptor y llega a la hoguera. Se mide cuanto tarda.
	for i in 3:
		var ruta: Array[Vector2] = []
		ruta.assign(juego.rutas[i])
		_ver("hay camino desde la entrada %d" % i, juego._terreno.alcanzable(ruta[5], casa))
		var u: Unidad = juego._formar("velocirraptor", 2, [i], 1, 0, false)
		u.activa = true
		var t := 0
		while t < 60 * 60 and u.position.distance_to(juego.claro) > 150:
			await physics_frame
			t += 1
		print("entrada %d: %.1f s" % [i, t / 60.0])
		_ver("llega desde la entrada %d: %s" % [i, u.position], t < 60 * 30)
		u.free()
	# Con los tres pasos cerrados no queda ningun hueco, tampoco por el rio.
	for k in 3:
		print("paso %d: %d sitios de muralla" % [k, _cerrar(PASOS[k][0], PASOS[k][1])])
		for i in 3:
			_ver("cerrando %d, la entrada %d" % [k, i], juego._terreno.alcanzable(juego.rutas[i][5], casa) == (k < 2))
	juego.free()
	await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
