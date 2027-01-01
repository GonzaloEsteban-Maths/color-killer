extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_madera.gd
## La choza de madera, lo que da cada ronda, las murallas con sus puertas y las torretas.

var fallos := 0
var juego


func _initialize() -> void:
	_probar.call_deferred()


func _ver(que: String, bien: bool) -> void:
	if not bien:
		fallos += 1
		printerr("FALLO: ", que)


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


## Un cierre de arriba abajo, con trozos de cuatro sitios. Devuelve cuantos sitios ha tapado.
func _muro(x: float, desde: float, hasta: float) -> int:
	var obras = juego.obras
	var sitios: Array[Vector2] = []
	var y := desde
	while y <= hasta:
		var sitio: Vector2 = (Vector2(x, y) / obras.REJA).round() * obras.REJA
		if obras.pega(sitio).is_empty():
			sitios.append(sitio)
			y += obras.LADO
		else:
			y += obras.REJA
	for t: Dictionary in obras.partir(sitios):
		obras._levantar(t.tipo, t.sitio, t.vertical, t.largo)
	obras.juntar()
	return sitios.size()


func _obras(tipo: String) -> Array:
	return juego.edificios.get_children().filter(func(e: Edificio) -> bool: return e.tipo == tipo and e.vida > 0)


func _quitar_todo() -> void:
	for tipo in ["muralla", "torreta", "puerta"]:
		for e: Edificio in _obras(tipo):
			juego.obras.quitar(e)


func _boton(boton: int, p: Vector2, pulsado := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = boton
	e.pressed = pulsado
	e.position = p
	e.global_position = p
	root.push_input(e, true)


func _probar() -> void:
	root.size = Vector2i(1280, 720)
	juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await _esperar(3)
	var ui = juego.ui
	var obras = juego.obras
	_choza(ui, obras)
	_sitios(ui, obras)
	_trozos_anchos(ui, obras)
	await _con_el_raton(ui, obras)
	await _con_el_teclado(ui, obras)
	await _dinosaurios(ui, obras)
	await _con_puerta(ui, obras)
	await _torreta(ui, obras)
	await _refuerzo(ui, obras)
	await _quitar(ui, obras)
	await _anquilosaurio(ui, obras)
	await _caidas(ui, obras)
	_servicios(ui, obras)
	juego.free()
	await process_frame
	var nieve = load("res://juego/nivel_nevado.tscn").instantiate()
	root.add_child(nieve)
	await _esperar(2)
	_ver("en el valle todavia no hay madera", nieve.obras == null and nieve.sitios.size() == 5 and not nieve.ui.saldo_madera.visible)
	nieve._premiar_oleadas()
	_ver("ni la da al superar una oleada", nieve.ui.madera == 0)
	nieve.free()
	await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))


func _choza(ui, obras) -> void:
	_ver("se empieza sin madera", ui.madera == 0 and ui.saldo_madera.visible)
	juego._premiar_oleadas()
	_ver("sin choza no hay madera", ui.madera == 0)
	ui.huesos = 100
	ui.carne = 1000
	for sitio in 6:
		juego._abrir_menu(sitio)
		_ver("el sitio %d ofrece todas" % sitio, juego.menu._datos.size() == 10 and juego.menu._datos.any(func(d: Dictionary) -> bool: return d.nombre == "Leñadores"))
		juego._cancelar()
	# En un sitio cualquiera, y en el del oeste, una de tropas.
	juego._construir(0, 5)
	_ver("en el del oeste cabe otra choza", _obras("campamento").size() == 1 and _obras("campamento")[0].position == juego.claro + juego.sitios[5])
	juego._abrir_menu(2)
	for k in juego.menu._datos.size():
		if juego.menu._datos[k].nombre == "Leñadores":
			juego.menu._filas[k].pressed.emit()
			break
	_ver("la de madera va donde se elige", obras.choza() != null and obras.choza().position == juego.claro + juego.sitios[2])
	juego._abrir_menu(3)
	_ver("solo hay una", juego.menu._datos.size() == 8)
	juego._cancelar()
	juego._elegir_edificio(obras.choza())
	_ver("cuesta 40 huesos y da 40 de madera", ui.huesos == 60 and ui.madera == 40 and obras.choza() != null)
	_ver("se abre su menu: muralla, torreta y mejora", juego.menu._datos.size() == 3 and ui.edificio == obras.choza())
	ui.huesos = 59
	juego.menu.refrescar()
	_ver("la mejora se paga con huesos", juego.menu._filas[2].disabled and juego.menu._datos[2].hueso)
	ui.huesos = 1000
	for n in 4:
		var antes: int = ui.madera
		juego._premiar_oleadas()
		_ver("madera de una ronda en el nivel %d" % n, ui.madera - antes == obras.POR_RONDA[n])
		juego._adelantadas = 1
		juego._premiar_oleadas()
		juego._adelantadas = 0
		_ver("dos rondas a la vez en el nivel %d" % n, ui.madera - antes == obras.POR_RONDA[n] * 3)
		var huesos: int = ui.huesos
		var carne: int = ui.carne
		var precio: int = ui.precio_mejora(n)
		obras.mejorar()
		_ver("precio de la mejora %d" % n, huesos - ui.huesos == (precio if n < 3 else 0) and ui.carne == carne)
	_ver("la muralla es mas barata que la torreta", obras.PRECIOS.muralla < obras.PRECIOS.torreta)
	for que in ["lena", "muralla", "puerta", "torreta", "tala"]:
		ui._informar_madera(que)
		_ver("explicacion de " + que, not ui.titulo.text.is_empty() and not ui.detalle.text.is_empty())


func _sitios(ui, obras) -> void:
	ui.madera = 1000
	obras.colocando = "muralla"
	for caso: Array in [["el claro", juego.claro + Vector2(60, 10)], ["el agua", Vector2(1255, 500)], ["el vado", Vector2(1250, 645)],
			["una rampa", Vector2(535, 595)], ["la entrada", juego.rutas[1][0]], ["fuera del mapa", Vector2(-50, 300)]]:
		_ver("no se construye en " + caso[0], not obras.poner(caso[1]).is_empty())
	_ver("no ha cobrado nada", ui.madera == 1000)
	_ver("en el sendero si", obras.poner(Vector2(1025, 650)).is_empty() and ui.madera == 995)
	_ver("dos en el mismo sitio, no", not obras.poner(Vector2(1020, 648), false).is_empty() and ui.madera == 995)
	_ver("tapa el paso", not juego._terreno.se_pisa(Vector2(1025, 650)) and not juego._tribu.se_pisa(Vector2(1025, 650)))
	obras.poner(Vector2(1050, 650))
	var formas := _obras("muralla").map(func(e: Edificio) -> int: return e.get_meta("formas")[0])
	_ver("se juntan", formas == [1, 2])
	obras.poner(Vector2(1025, 850))
	_ver("en una meseta tambien", _obras("muralla").size() == 3 and _obras("muralla")[2].en_meseta)
	ui.madera = 4
	_ver("sin madera no", not obras.poner(Vector2(1025, 700)).is_empty())
	ui.madera = 1000
	obras.dejar()
	_quitar_todo()
	_ver("al quitarla se vuelve a pasar", juego._terreno.se_pisa(Vector2(1025, 650)) and _obras("muralla").is_empty())
	# Quien ya no cabe entero al lado de una muralla tiene que poder salir andando.
	_ver("y no queda rastro", not juego._terreno.hay_obras())


## Cada trozo ocupa cuatro sitios, cuesta 20 y cae entero. Contra la roca se recorta y se paga lo que queda.
func _trozos_anchos(ui, obras) -> void:
	obras.empezar("muralla")
	obras.marcar(Vector2(960, 650))
	_ver("un clic es un trozo de cuatro", obras.plano.size() == 1 and obras.plano[0].largo == 4 and obras.precio_plano() == 20)
	ui.madera = 100
	obras.construir()
	var e: Edificio = _obras("muralla")[0]
	_ver("cuesta 20 y aguanta por cuatro", ui.madera == 80 and e.vida == 800 and obras.hueco_de(e).size == Vector2(96, 24))
	_ver("poste solo en las puntas", e.get_meta("formas") == [1, 19, 19, 2])
	for sitio: Vector2 in obras.trozos_de(e):
		_ver("tapa " + str(sitio), not juego._terreno.se_pisa(sitio))
	var u := _dino("triceratops")
	u.position = e.position + Vector2(40, -20)
	_ver("se la golpea por donde se llega", u.punto_de(e).distance_to(u.position) < 25)
	_parar()
	e.recibir_dano(799)
	_ver("sigue tapando con un punto de vida", not juego._terreno.se_pisa(e.position + Vector2(40, 0)))
	e.recibir_dano(1)
	for sitio: Vector2 in obras.trozos_de(e):
		_ver("al caer deja libre " + str(sitio), juego._terreno.se_pisa(sitio))
	juego._colocar_aliados()
	# Hacia la pared del sur: se recorta.
	obras.empezar("muralla")
	obras.marcar(Vector2(1000, 640))
	obras.marcar(Vector2(1000, 800))
	var libres := 0
	for t: Dictionary in obras.plano:
		if t.pega.is_empty():
			libres += t.largo
	_ver("acaba en la roca, sin sobras", obras.plano.filter(func(t: Dictionary) -> bool: return t.pega.is_empty()).all(func(t: Dictionary) -> bool: return not juego._en_cima(t.sitio)))
	_ver("solo se paga lo que cabe: %d" % libres, libres > 0 and libres < 8 and obras.precio_plano() == libres * 5)
	obras.dejar()
	_quitar_todo()
	ui.madera = 1000


## Como lo hace una persona: elige en el menu, marca esquinas, pone una puerta en el plano y lo construye todo.
func _con_el_raton(ui, obras) -> void:
	juego._elegir_edificio(obras.choza())
	juego.menu._filas[0].pressed.emit()
	_ver("se abre el plano", obras.colocando == "muralla" and juego.menu.visible and juego.menu._datos.size() == 4 and juego.menu._filas[0].disabled)
	juego.get_node("Camara").ir_a(Vector2(1025, 650))
	await _esperar(4)
	var t: Transform2D = juego.get_canvas_transform()
	var madera: int = ui.madera
	var pantalla := func(p: Vector2) -> Vector2: return t * juego._visto(p)
	for p: Vector2 in [Vector2(960, 600), Vector2(960, 676), Vector2(1150, 676)]:
		_boton(MOUSE_BUTTON_LEFT, pantalla.call(p))
		_boton(MOUSE_BUTTON_LEFT, pantalla.call(p), false)
	_ver("dos tramos: %d trozos" % obras.cuenta("muralla"), obras.cuenta("muralla") == 3 and obras.precio_plano() == 60)
	_ver("nada construido ni cobrado aun", _obras("muralla").is_empty() and ui.madera == madera)
	_boton(MOUSE_BUTTON_RIGHT, pantalla.call(Vector2(1000, 650)))
	_ver("el clic derecho quita un tramo: %d" % obras.cuenta("muralla"), obras.cuenta("muralla") == 1 and obras.colocando == "muralla")
	_boton(MOUSE_BUTTON_LEFT, pantalla.call(Vector2(1150, 676)))
	juego.menu._filas[1].pressed.emit()
	_ver("en una esquina no cabe una puerta", not obras.poner_puerta(Vector2(960, 676)).is_empty())
	_boton(MOUSE_BUTTON_LEFT, pantalla.call(Vector2(1044, 672)))
	_ver("puerta en el plano", obras.cuenta("puerta") == 1 and obras.cuenta("muralla") == 3)
	_ver("precio entero: %d" % obras.precio_plano(), obras.precio_plano() == 10 * 5 + 15)
	ui.madera = 64
	obras.construir()
	_ver("si no llega la madera no construye nada", _obras("muralla").is_empty() and ui.madera == 64)
	ui.madera = madera
	juego.menu.refrescar()
	juego.menu._filas[0].pressed.emit()
	_ver("se construye entera", _obras("muralla").size() == 3 and _obras("puerta").size() == 1 and ui.madera == madera - 65)
	_ver("se cierra el plano", obras.colocando.is_empty() and not juego.menu.visible and obras.plano.is_empty())
	_ver("y todo unido", _obras("muralla").all(func(e: Edificio) -> bool: return e.get_meta("formas").all(func(f: int) -> bool: return f % 16 > 0)))
	# En lo ya construido.
	var alta: Edificio = _obras("muralla").filter(func(e: Edificio) -> bool: return e.position.y < 640)[0]
	madera = ui.madera
	obras.abrir_puerta(alta)
	_ver("una puerta en la muralla hecha paga la diferencia", _obras("puerta").size() == 2 and _obras("muralla").size() == 4 and ui.madera == madera - 5)
	_ver("de canto", _obras("puerta")[1].get_meta("vertical"))
	_ver("la muralla entera son seis piezas", obras.entera(alta if alta.vida > 0 else _obras("muralla")[0]).size() == 6)
	madera = ui.madera
	obras.quitar_entera(_obras("puerta")[0])
	_ver("quitar entera devuelve la mitad", _obras("muralla").is_empty() and _obras("puerta").is_empty() and ui.madera == madera + 2 + 2 + 5 + 10 + 2 * 7)
	_ver("y deja el paso libre", not juego._terreno.hay_obras() and not juego._tribu.hay_obras())
	# Cancelar y empezar la oleada a medias.
	obras.empezar("muralla")
	obras.marcar(Vector2(960, 600))
	_boton(MOUSE_BUTTON_RIGHT, pantalla.call(Vector2(1000, 650)))
	_boton(MOUSE_BUTTON_RIGHT, pantalla.call(Vector2(1000, 650)))
	_ver("el clic derecho sin esquinas termina", obras.colocando.is_empty() and not juego.menu.visible)
	obras.empezar("muralla")
	obras.marcar(Vector2(960, 600))
	juego.empezar()
	_ver("la oleada borra el plano", obras.colocando.is_empty() and obras.plano.is_empty() and _obras("muralla").is_empty())
	obras.empezar("muralla")
	_ver("en plena oleada no se construye", obras.colocando.is_empty())
	_parar()
	_quitar_todo()


func _tecla(cual: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = cual
	e.pressed = true
	root.push_input(e, true)


## Todo sin tocar los menus con el raton.
func _con_el_teclado(ui, obras) -> void:
	juego._cancelar()
	_tecla(KEY_B)
	_ver("B abre el martillo", juego.menu.visible and juego.menu._datos.size() == 2)
	_tecla(KEY_1)
	_ver("Abre militares", juego.menu._titulo.text == "Edificios militares")
	ui.huesos = 0
	juego.menu.refrescar()
	_tecla(KEY_1)
	_ver("Sin huesos no se compra otra choza", _obras("campamento").size() == 1 and juego.menu.visible)
	_tecla(KEY_9)
	_ver("un numero sin fila no hace nada", juego.menu.visible)
	juego._cancelar()
	juego.get_node("Camara").ir_a(Vector2(1025, 650))
	await _esperar(4)
	var t: Transform2D = juego.get_canvas_transform()
	ui.madera = 1000
	_tecla(KEY_Q)
	_ver("Q abre el plano", obras.colocando == "muralla" and juego.menu.visible)
	for p: Vector2 in [Vector2(960, 600), Vector2(960, 676), Vector2(1150, 676)]:
		_boton(MOUSE_BUTTON_LEFT, t * juego._visto(p))
		_boton(MOUSE_BUTTON_LEFT, t * juego._visto(p), false)
	var antes: int = obras.cuenta("muralla")
	_tecla(KEY_Z)
	_ver("Z deshace", obras.cuenta("muralla") == 1 and antes == 3)
	_tecla(KEY_T)
	_ver("T no borra un plano a medias", obras.colocando == "muralla" and not obras.plano.is_empty())
	_tecla(KEY_B)
	_ver("B tampoco", obras.colocando == "muralla" and not obras.plano.is_empty())
	_tecla(KEY_E)
	_ver("E pasa a las puertas", obras.colocando == "puerta")
	_boton(MOUSE_BUTTON_LEFT, t * juego._visto(Vector2(960, 636)))
	_tecla(KEY_SPACE)
	_ver("Espacio construye", _obras("muralla").size() == 2 and _obras("puerta").size() == 1 and ui.madera == 1000 - 25)
	_tecla(KEY_T)
	_ver("T coloca torretas", obras.colocando == "torreta")
	_boton(MOUSE_BUTTON_LEFT, t * juego._visto(Vector2(1050, 650)))
	_ver("torreta puesta y sigue colocando", _obras("torreta").size() == 1 and obras.colocando == "torreta")
	obras.dejar()
	var mueve := InputEventMouseMotion.new()
	mueve.position = t * juego._visto(Vector2(1050, 650))
	root.push_input(mueve, true)
	_tecla(KEY_X)
	_ver("X quita lo que senala el raton", _obras("torreta").is_empty() and _obras("muralla").size() == 2)
	juego.empezar()
	_tecla(KEY_Q)
	_tecla(KEY_B)
	_ver("en la oleada no abren nada", obras.colocando.is_empty() and not juego.menu.visible)
	_parar()
	_quitar_todo()
	for e: Edificio in _obras("campamento"):
		juego.edificios.remove_child(e)
		e.queue_free()
	juego._actualizar_poblado()
	# Quien ya habia cambiado sus teclas no las pierde.
	var guardado := ConfigFile.new()
	guardado.set_value("controles", "girar", ["t%d" % KEY_Q, ""])
	Controles.leer(guardado)
	_ver("una accion nueva no roba la tecla", Controles.puestas.girar[0] == "t%d" % KEY_Q and Controles.puestas.obra_muralla[0] == "")
	Controles.restablecer()
	var usadas := []
	for accion: String in Controles.LISTA:
		for codigo: String in Controles.puestas[accion]:
			_ver("tecla repetida " + accion, codigo == "" or codigo not in usadas or accion in Controles.COMPARTEN)
			usadas.append(codigo)


## Un muro con puerta que lo cierra todo: la tribu pasa y los dinosaurios la tienen que romper.
func _con_puerta(ui, obras) -> void:
	ui.madera = 5000
	_muro(1000, 0, 1349)
	var este := Vector2(1100, 645)
	var oeste := Vector2(900, 645)
	_ver("sin puerta la tribu no pasa", not juego._tribu.alcanzable(oeste, este))
	obras.abrir_puerta(_obras("muralla").filter(func(e: Edificio) -> bool: return obras.hueco_de(e).has_point(Vector2(1000, 645)))[0])
	var puerta: Edificio = _obras("puerta")[0]
	_ver("con puerta si", juego._tribu.alcanzable(oeste, este))
	_ver("los dinosaurios siguen sin paso", not juego._terreno.alcanzable(este, oeste))
	for tipo: String in ["guerrero_maza_1", "jinete_mamut_1"]:
		var u := Unidad.crear(tipo, oeste)
		juego._unidades.add_child(u)
		u.activa = true
		u.ordenar(Unidad.Orden.MOVER, este)
		var abierta := false
		for i in 900:
			await physics_frame
			abierta = abierta or puerta.get_meta("forma") == 5
			if u.position.distance_to(este) < 12:
				break
		_ver("%s cruza la puerta: %s" % [tipo, u.position], u.position.distance_to(este) < 12)
		_ver("y se le abre", abierta)
		juego._unidades.remove_child(u)
		u.queue_free()
	await _esperar(40)
	_ver("luego se cierra", puerta.get_meta("forma") == 3)
	_ver("nadie se queda parado en la puerta", obras.en_puerta(puerta.position, 5))
	var cuantas := _obras("puerta").size() + _obras("muralla").size()
	var u := _dino("triceratops")
	u.position = Vector2(1060, puerta.position.y)
	await _esperar(30)
	_ver("a un dinosaurio no se le abre", puerta.get_meta("forma") == 3)
	for i in 3000:
		await physics_frame
		if u.position.x < 940:
			break
	_ver("tiene que romper: " + str(u.position), u.position.x < 940 and _obras("puerta").size() + _obras("muralla").size() < cuantas)
	_parar()
	juego._colocar_aliados()
	_quitar_todo()


func _parar() -> void:
	juego.ui.activa = false
	juego.hoguera.activa = false
	for u: Unidad in juego._unidades.get_children():
		juego._unidades.remove_child(u)
		u.queue_free()


func _dino(tipo := "velocirraptor") -> Unidad:
	var ruta: Array[Vector2] = []
	ruta.assign(juego.rutas[1].filter(func(p: Vector2) -> bool: return p.x < 1130))
	var u: Unidad = juego._enemigo(tipo, Vector2(1130, 645), ruta)
	u.activa = true
	return u


func _dinosaurios(ui, obras) -> void:
	ui.madera = 5000
	# Media muralla: hay hueco y la rodean sin tocarla.
	var puestos := _muro(1000, 580, 660)
	_ver("media muralla", puestos >= 3)
	var u := _dino()
	for i in 1500:
		await physics_frame
		if u.position.x < 960:
			break
	_ver("rodea la media muralla: " + str(u.position), u.position.x < 960)
	_ver("sin romperla", _obras("muralla").all(func(e: Edificio) -> bool: return e.vida == e.datos.vida))
	_parar()
	# El sendero del centro cerrado de pared a pared: se va por otro.
	puestos = _muro(1000, 520, 780)
	print("Cerrar el sendero del centro: %d sitios mas, %d de madera" % [puestos, puestos * obras.POR_SITIO])
	u = _dino()
	_ver("hay otro sendero", juego._terreno.alcanzable(u.position, juego.claro + Vector2(80, 0)))
	await _esperar(900)
	_ver("no rompe mientras quede otro sendero", _obras("muralla").all(func(e: Edificio) -> bool: return e.vida == e.datos.vida))
	_ver("se marcha hacia el otro: " + str(u.position), u.position.distance_to(Vector2(1000, 645)) > 100)
	_parar()
	# Los tres cerrados: a romper.
	await _manada()
	_muro(1000, 0, 1349)
	u = _dino("triceratops")
	_ver("no queda ningun hueco", not juego._terreno.alcanzable(Vector2(1130, 645), juego.claro + Vector2(80, 0)))
	_ver("la tribu tampoco pasa", not juego._tribu.alcanzable(Vector2(1130, 645), juego.claro + Vector2(80, 0)))
	var cuantas := _obras("muralla").size()
	for i in 6000:
		await physics_frame
		if u.position.x < 940:
			break
	_ver("rompe y pasa: " + str(u.position), u.position.x < 940)
	_ver("rompe lo justo: %d" % (cuantas - _obras("muralla").size()), cuantas - _obras("muralla").size() == 1)
	_parar()
	juego._colocar_aliados()
	_quitar_todo()


## Todo cerrado: al caer un trozo pasan todos por ahi, sin romper mas.
func _manada() -> void:
	_quitar_todo()
	_muro(1000, 0, 1349)
	var cuantas := _obras("muralla").size()
	var manada := []
	for k in 8:
		var u := _dino("triceratops" if k == 7 else "velocirraptor")
		u.position = Vector2(1080 + k / 4 * 40, 610 + k % 4 * 22)
		manada.append(u)
	for i in 4000:
		await physics_frame
		if manada.all(func(u: Unidad) -> bool: return u.position.x < 960):
			break
	_ver("pasan todos por el hueco", manada.all(func(u: Unidad) -> bool: return u.position.x < 960))
	_ver("y no rompen mas: %d" % (cuantas - _obras("muralla").size()), cuantas - _obras("muralla").size() == 1)
	_parar()
	juego._colocar_aliados()
	_quitar_todo()


func _torreta(ui, obras) -> void:
	obras.colocando = "torreta"
	_ver("se pone la torreta", obras.poner(Vector2(960, 600)).is_empty())
	obras.dejar()
	var t: Edificio = _obras("torreta")[0]
	var u := _dino("triceratops")
	u.activa = false
	u.position = Vector2(1060, 645)
	var vida := u.vida
	await _esperar(90)
	_ver("en calma no dispara", u.vida == vida)
	juego._armar_torretas(true)
	await _esperar(120)
	_ver("en la oleada si: %d" % (vida - u.vida), u.vida < vida and int(vida - u.vida) % 18 == 0 and t.datos.pausa == 1.5)
	_ver("su dano cuenta en el mural", Relato.dano.get("torreta", 0) > 0)
	u.activa = true
	_ver("un dinosaurio la ataca", u._rival_mas_cercano() == t)
	juego._armar_torretas(false)
	_parar()


## Los dos niveles que se le pueden subir: con el menu y con su tecla.
func _refuerzo(ui, obras) -> void:
	var t: Edificio = _obras("torreta")[0]
	var otra: Dictionary = Edificio.EDIFICIOS.torreta
	juego._elegir_edificio(t)
	ui.madera = 34
	juego.menu.refrescar()
	_ver("sin madera no se mejora", juego.menu._filas[0].disabled)
	ui.madera = 100
	juego.menu.refrescar()
	juego.menu._filas[0].pressed.emit()
	_ver("nivel 2: %s" % t.datos, ui.madera == 65 and t.datos.dano == 28 and t.datos.alcance == 15 and t.vida == 450)
	_ver("el menu sigue abierto", juego.menu.visible and juego.menu._datos[0].precio == 50)
	_tecla(KEY_F)
	_ver("nivel 3 con la tecla", ui.madera == 15 and t.datos.dano == 44 and t.datos.pausa == 1.5 and t.datos.alcance == 16 and t.vida == 650)
	_tecla(KEY_F)
	_ver("no hay nivel 4", ui.madera == 15 and juego.menu._filas[0].disabled)
	_ver("las demas torretas no cambian", otra.dano == 18 and otra.vida == 300 and otra.alcance == 14)
	_ver("cambia de dibujo", t.get_meta("figura").sprite_frames == Figura._preparar(obras.NIVELES[2].dibujos).dibujos)
	juego._cancelar()
	t.recibir_dano(100)
	juego._colocar_aliados()
	_ver("se arregla entera y conserva el nivel", t.vida == 650 and t.mejoras[0] == 2)
	var u := _dino("triceratops")
	u.activa = false
	u.position = Vector2(1060, 645)
	var vida := u.vida
	juego._armar_torretas(true)
	await _esperar(90)
	_ver("pega 44: %d" % (vida - u.vida), u.vida < vida and int(vida - u.vida) % 44 == 0)
	juego.ui.activa = true
	obras.reforzar(t)
	juego._armar_torretas(false)
	_parar()


## Va a por la torreta aunque tenga una tropa mas cerca, y pega el triple a lo construido.
func _anquilosaurio(ui, obras) -> void:
	juego._colocar_aliados()
	_quitar_todo()
	ui.madera = 1000
	obras.colocando = "torreta"
	_ver("torreta lejos del camino", obras.poner(Vector2(900, 700)).is_empty())
	obras.dejar()
	_muro(1140, 640, 650)
	var torreta: Edificio = _obras("torreta")[0]
	var muralla: Edificio = _obras("muralla")[0]
	var ruta: Array[Vector2] = []
	ruta.assign(juego.rutas[1].filter(func(p: Vector2) -> bool: return p.x < 1130))
	var u: Unidad = juego._enemigo("triceratops", Vector2(1100, 645), ruta, "anquilosaurio")
	juego.manadas._variar(u, "acorazado")
	var tropa := Unidad.crear("guerrero_maza_1", Vector2(1040, 700))
	juego._unidades.add_child(tropa)
	_ver("prefiere la torreta a la tropa", u._rival_mas_cercano() == torreta)
	for caso: Array in [[torreta, 60], [muralla, 60], [obras.choza(), 60], [juego.hoguera, 20], [tropa, 20]]:
		var vida: float = caso[0].vida
		u._golpear(caso[0], 20)
		_ver("a %s le quita %d" % [caso[0].tipo, vida - caso[0].vida], vida - caso[0].vida == caso[1])
		caso[0].vida = vida
	juego._unidades.remove_child(tropa)
	tropa.queue_free()
	u.activa = true
	for i in 2400:
		await physics_frame
		if torreta.vida <= 0:
			break
	_ver("llega y la derriba", torreta.vida <= 0)
	await _esperar(20)
	_ver("y sigue hacia el poblado: %s" % [u.ruta.slice(0, 1)], u.ruta.is_empty() or u.ruta[0].x < u.position.x + 40)
	_parar()
	juego._colocar_aliados()
	_quitar_todo()


func _quitar(ui, obras) -> void:
	var t: Edificio = _obras("torreta")[0]
	juego._elegir_edificio(t)
	await _esperar(2)
	_ver("menu de la torreta", juego.menu._datos.size() == 2 and ui.titulo.text == "Torreta")
	var madera: int = ui.madera
	juego.menu._filas[1].pressed.emit()
	_ver("quitarla devuelve la mitad de todo", ui.madera == madera + 82 and _obras("torreta").is_empty())


func _servicios(ui, obras) -> void:
	_quitar_todo()
	_parar()
	ui.huesos = 400
	ui.madera = 100
	ui.carne = 0
	for tipo: String in ["trueque", "trampero"]:
		juego._abrir_menu(juego._sitio_para(0))
		for i in juego.menu._datos.size():
			if juego.menu._datos[i].que is String and juego.menu._datos[i].que == tipo:
				juego.menu.pulsar(i)
				break
		_ver("choza " + tipo, obras.choza(tipo) != null)
	_ver("dos chozas independientes", ui.huesos == 320)
	juego._elegir_edificio(obras.choza("trueque"))
	for n in 3:
		juego.menu.pulsar(n)
	_ver("tres intercambios", ui.huesos == 120 and ui.madera == 60 and ui.carne == 90)
	obras.intercambiar("carne_madera")
	_ver("sin saldo no cambia", ui.madera == 60 and ui.carne == 90)
	juego._elegir_edificio(obras.choza("trampero"))
	juego.menu.pulsar(0)
	var p := Vector2(960, 600)
	_ver("estacas", obras.poner(p).is_empty() and ui.madera == 30 and ui.huesos == 110)
	_ver("no se solapan", not obras.poner(p).is_empty() and ui.madera == 30 and ui.huesos == 110)
	obras.empezar("foso")
	_ver("exige madera", not obras.poner(Vector2(1020, 648)).is_empty() and ui.huesos == 110)
	ui.madera = 40
	_ver("foso", obras.poner(Vector2(1020, 648)).is_empty() and ui.huesos == 80 and ui.madera == 0)
	obras.dejar()
	var a := _dino("triceratops")
	var b := _dino("triceratops")
	a.position = p
	b.position = Vector2(1020, 648)
	var antes := a.vida
	obras._activar_trampas()
	obras._activar_trampas()
	_ver("solo una vez", a.vida == antes - 60 and b.hielo == 4 and obras.trampas.is_empty())
	_parar()


func _caidas(ui, obras) -> void:
	var e: Edificio = obras.choza()
	e.recibir_dano(9999)
	var antes: int = ui.madera
	juego._premiar_oleadas()
	_ver("si cae la choza, esa ronda no hay madera", ui.madera == antes)
	juego._colocar_aliados()
	await _esperar(3)
	var huesos: int = ui.huesos
	obras.levantar_choza()
	_ver("reconstruirla es gratis y no regala madera", obras.choza() != null and ui.huesos == huesos and ui.madera == antes)
	# Las obras golpeadas se arreglan solas al acabar la oleada.
	_muro(1000, 640, 650)
	var m: Edificio = _obras("muralla")[0]
	m.recibir_dano(50)
	juego._colocar_aliados()
	_ver("la muralla se arregla entre oleadas", m.vida == m.datos.vida)
