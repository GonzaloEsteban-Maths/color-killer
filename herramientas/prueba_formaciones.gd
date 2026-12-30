extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_formaciones.gd
## Las formaciones de un escuadron y de varios: quien va delante, que nadie se pise, la tecla y que se conserven.

var fallos := 0
var juego


func _initialize() -> void:
	_probar.call_deferred()


func ver(texto: String, ok: bool) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


func tecla(cual: Key, mayus := false) -> void:
	for pulsada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = cual
		e.physical_keycode = cual
		e.shift_pressed = mayus
		e.pressed = pulsada
		root.push_input(e, true)


func escuadron(tipo: int) -> Escuadron:
	var choza := Edificio.levantar("campamento", juego.claro + juego.sitios[juego.edificios.get_child_count() % 5], tipo)
	juego.edificios.add_child(choza)
	choza.subir_nivel()
	return choza.escuadrones[-1]


func tropas(e: Escuadron) -> Array:
	return juego._tropas_de(e)


func en_su_sitio(cuales: Array) -> bool:
	return cuales.all(func(e: Escuadron) -> bool:
		var huecos: Array[Vector2] = juego._huecos(e, e.puesto, e.giro)
		var suyas := tropas(e)
		return suyas.size() == huecos.size() and range(suyas.size()).all(func(k: int) -> bool: return suyas[k].position.distance_to(huecos[k]) < 15))


func llegan(cuales: Array) -> bool:
	for i in 1500:
		if en_su_sitio(cuales):
			return true
		await physics_frame
	return false


## Lo adelantada que esta cada fila, de media.
func adelanto(cuales: Array, giro: float) -> Dictionary:
	var suma := {}
	for u: Unidad in cuales:
		var fila := Formaciones.fila_de(u)
		var x := u.position.rotated(-giro).x
		suma[fila] = suma.get(fila, Vector2.ZERO) + Vector2(x, 1)
	for fila: int in suma:
		suma[fila] = suma[fila].x / suma[fila].y
	return suma


func _geometria() -> void:
	var radio_de := {"guardian_hueso_1": 10.0, "jinete_mamut_1": 22.0, "guerrero_maza_1": 9.0, "jinete_raptor_1": 14.0, "lancero_1": 9.0,
		"hechicero_1": 9.0, "arquero_1": 9.0, "gorak": 20.0, "bruk": 27.0, "ruk": 20.0, "zara": 20.0, "uma": 20.0}
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for vez in 300:
		var filas := []
		var radios := []
		for k in azar.randi_range(2, 40):
			var quien: String = radio_de.keys()[azar.randi() % radio_de.size()]
			filas.append(Formaciones.FILAS[quien])
			radios.append(radio_de[quien])
		for cual: String in Formaciones.VARIOS:
			var sitios := Formaciones.juntos(cual, filas, radios)
			_sin_pisarse(cual, sitios, radios)
			for a in filas.size():
				for b in filas.size():
					if cual in ["muro", "columna"] and filas[a] < filas[b] and Formaciones.LADOS not in [filas[a], filas[b]]:
						ver("%s: %d delante de %d" % [cual, filas[a], filas[b]], sitios[a].x >= sitios[b].x - 14)
					if cual == "cuna" and filas[a] < filas[b] and Formaciones.LADOS not in [filas[a], filas[b]]:
						ver("cuña: los fuertes nunca detras", sitios[a].x >= sitios[b].x - 0.1)
	for cuantas in range(1, 6):
		for radio in [9.0, 14.0, 22.0]:
			for cual: String in Formaciones.de_uno(cuantas):
				var radios := []
				radios.resize(cuantas)
				radios.fill(radio)
				_sin_pisarse(cual, Formaciones.solo(cual, cuantas, radio), radios)
	var ronda := Formaciones.juntos("circulo", [Formaciones.TIRA, Formaciones.DELANTE, Formaciones.DELANTE, Formaciones.PEGA, Formaciones.PEGA, Formaciones.CURA], [9.0, 10.0, 22.0, 9.0, 9.0, 9.0])
	ver("en el circulo, el mamut por delante", ronda.all(func(s: Vector2) -> bool: return s.x <= ronda[2].x))
	ver("una sola no tiene", Formaciones.de_uno(1).is_empty())


func _sin_pisarse(cual: String, sitios: Array[Vector2], radios: Array) -> void:
	ver(cual + " centrada", Formaciones.centro(sitios).length() < 0.01)
	for a in sitios.size():
		for b in a:
			if sitios[a].distance_to(sitios[b]) < radios[a] + radios[b]:
				ver("%s de %d: se pisan" % [cual, sitios.size()], false)
				return


func _probar() -> void:
	_geometria()
	juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	await process_frame
	var ui = juego.ui
	var ordenes = juego._ordenes
	var p := Vector2(1025, 650)
	# Al reves de como tienen que quedar.
	var arqueros := escuadron(2)
	var magos := escuadron(3)
	var lanceros := escuadron(1)
	var guerreros := escuadron(0)
	var jinetes := escuadron(6)
	var guardianes := escuadron(5)
	var todos: Array = [arqueros, magos, lanceros, guerreros, jinetes, guardianes]
	for i in todos.size():
		juego._llevar_grupo(todos[i], juego._sitio_cercano(todos[i], p, 600.0))
	juego._actualizar_poblado()
	await process_frame

	# Uno solo: todas las suyas, hacia delante y hacia atras.
	ordenes.elegir([guerreros])
	var vistas := {}
	for k in 5:
		tecla(KEY_F)
		vistas[guerreros.formacion] = true
		ver("cabe " + guerreros.formacion, juego._pega_desplegar(guerreros, guerreros.puesto).is_empty())
		ver("sale el nombre", Formaciones.NOMBRES[guerreros.formacion] in ui.aviso.text)
		ver("van a su sitio: " + guerreros.formacion, await llegan([guerreros]))
	ver("las cinco", vistas.size() == 5)
	var antes := guerreros.formacion
	tecla(KEY_F)
	tecla(KEY_F, true)
	ver("Mayusculas vuelve", guerreros.formacion == antes)
	guerreros.formacion = "cuna"
	ordenes._colocar(p + Vector2(0, 60))
	ver("la recuerda al moverse", guerreros.formacion == "cuna" and await llegan([guerreros]))

	# Todos juntos.
	ordenes.elegir(todos)
	ordenes._colocar(p)
	ver("van en muro", ordenes._actual() == "muro" and ordenes._en_formacion())
	ver("llegan todos", await llegan(todos))
	var juntas: Array = ordenes.tropas()
	var filas := adelanto(juntas, guerreros.giro)
	ver("los fuertes delante", filas[Formaciones.DELANTE] > filas[Formaciones.PEGA] and filas[Formaciones.PEGA] > filas[Formaciones.LANZA]
		and filas[Formaciones.LANZA] > filas[Formaciones.CURA] and filas[Formaciones.CURA] > filas[Formaciones.TIRA])
	for k in 4:
		var tarda := Time.get_ticks_usec()
		tecla(KEY_F)
		tarda = Time.get_ticks_usec() - tarda
		print("%s: %.1f ms" % [ordenes._actual(), tarda / 1000.0])
		ver("todos en " + ordenes._actual(), ordenes._en_formacion() and await llegan(todos))
		for e: Escuadron in todos:
			ver("cabe cada uno", juego._pega_desplegar(e, e.puesto).is_empty())
	ver("da la vuelta entera", ordenes._actual() == "muro")
	var giro := guerreros.giro
	var medio: Vector2 = ordenes._centro()
	ordenes.girar(1)
	ver("giran a una", todos.all(func(e: Escuadron) -> bool: return is_equal_approx(angle_difference(giro, e.giro), PI / 4)))
	ver("sin irse", ordenes._centro().distance_to(medio) <= 60 and await llegan(todos))
	tecla(KEY_F)
	ordenes.elegir([arqueros])
	ordenes._colocar(p + Vector2(0, 120))
	ver("uno se va solo", arqueros.forma.is_empty() and await llegan([arqueros]))
	ordenes.elegir(todos)
	ver("al juntarse recuerdan", ordenes._actual() == "cuna")
	ordenes._colocar(p)
	ver("y vuelven a ella", ordenes._en_formacion() and await llegan(todos))
	var sitios: Array = todos.map(func(e: Escuadron) -> Vector2: return e.puesto)
	juego._colocar_aliados()
	await process_frame
	ver("tras rehacerse siguen formados", en_su_sitio(todos) and todos.map(func(e: Escuadron) -> Vector2: return e.puesto) == sitios)
	# Donde no cabe la formacion entera, nadie se pierde.
	ordenes._colocar(Vector2(40, 40))
	ver("en un rincon", todos.all(func(e: Escuadron) -> bool: return juego._pega_desplegar(e, e.puesto).is_empty()))
	ordenes._colocar(p)
	ver("y vuelven del rincon", await llegan(todos))

	# La F sin nadie elegido es de la torreta, y con teclas ya guardadas no se pierde.
	ordenes.soltar()
	antes = guerreros.formacion
	tecla(KEY_F)
	ver("sin tropas no cambia nada", guerreros.formacion == antes)
	var guardado := ConfigFile.new()
	for accion: String in Controles.LISTA:
		if accion != "formacion":
			guardado.set_value("controles", accion, [Controles.LISTA[accion][1], Controles.LISTA[accion][2]])
	Controles.leer(guardado)
	ver("quien ya tenia ajustes tambien tiene la F", Controles.puestas.formacion[0] == "t%d" % KEY_F)
	Controles.restablecer()

	# En combate.
	ordenes.elegir(todos)
	for u: Unidad in ordenes.tropas():
		u.activa = true
		u.prisa = 1.0
	var lejano: Unidad = juego._enemigo("triceratops", p + Vector2(300, 0), [] as Array[Vector2])
	lejano.activa = true
	lejano.set_physics_process(false)
	ui.activa = true
	ordenes._apuntar("muro")
	ordenes._marchar(p, false)
	for i in 600:
		await physics_frame
	var suyas: Array[Unidad] = ordenes.tropas()
	ver("en combate, de cara al enemigo", suyas.all(func(u: Unidad) -> bool: return u.mira == 0.0 and (u._peleando or absf(angle_difference(u.rotation, 0.0)) < 0.1)))
	filas = adelanto(suyas, 0.0)
	ver("en combate, los fuertes delante", filas[Formaciones.DELANTE] > filas[Formaciones.PEGA] and filas[Formaciones.PEGA] > filas[Formaciones.LANZA]
		and filas[Formaciones.CURA] > filas[Formaciones.TIRA])
	tecla(KEY_F)
	ver("la F en combate", ordenes._actual() == "cuna" and suyas.any(func(u: Unidad) -> bool: return u.orden_marcha == Unidad.Orden.MOVER))
	for i in 400:
		await physics_frame
	ver("llegan en combate", suyas.all(func(u: Unidad) -> bool: return u.position.distance_to(u.meta_marcha) < 15))
	tecla(KEY_R)
	for i in 400:
		await physics_frame
	ver("la R gira a todos en combate", suyas.all(func(u: Unidad) -> bool: return is_equal_approx(u.mira, PI / 4) and (u._peleando or absf(angle_difference(u.rotation, PI / 4)) < 0.1)))
	suyas[0].recibir_dano(5000)
	await process_frame
	await process_frame
	tecla(KEY_F)
	ver("con una baja tambien", ordenes._actual() == "circulo")
	juego.free()
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
