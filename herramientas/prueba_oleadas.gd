extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_oleadas.gd

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


func _probar() -> void:
	for mapa in ["oblicuo", "nevado"]:
		if mapa != "oblicuo" and "solo_selva" in OS.get_cmdline_user_args():
			continue
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		var ui = juego.ui
		var saldo := Vector2i(ui.huesos, ui.carne)
		ui.inicio.pressed.emit()
		var primero: Unidad = get_nodes_in_group("enemigos")[0]
		var origen := primero.position
		var espera: Vector2 = get_nodes_in_group("enemigos")[5].position if mapa == "oblicuo" else Vector2.ZERO
		for i in 60:
			await physics_frame
		var recorrido := primero.position.distance_to(origen)
		if mapa == "oblicuo":
			var cola := get_nodes_in_group("enemigos")
			for k in range(1, 4):
				var siguiente: Unidad = cola[k]
				# Tras la entrada el sendero gira hacia la izquierda.
				var ruta: Array = juego.rutas[0]
				var distancia := INF
				for tramo in 6:
					var pie := Geometry2D.get_closest_point_to_segment(siguiente.position, ruta[tramo], ruta[tramo + 1])
					distancia = minf(distancia, siguiente.position.distance_to(pie))
				comprobar(siguiente.demora <= 0 and distancia < 66, "raptores dentro del sendero")
			comprobar(cola[1].position.x < origen.x - 20 and cola[2].position.x > origen.x + 20, "raptores a ambos lados")
			comprobar(cola[5].position == espera and cola[5].demora > 0, "los ultimos esperan su turno")
		print(mapa, " primer segundo: ", recorrido)
		comprobar(primero.corriendo and recorrido > 60, "carrera inicial")
		var aliado := Unidad.crear("arquero_1", primero.position + Vector2(180, 0))
		juego._unidades.add_child(aliado)
		aliado.vida = 30
		aliado.ordenar(Unidad.Orden.MANTENER)
		primero._rival_mas_cercano()
		comprobar(not primero.corriendo, "frenar ante los arqueros")
		aliado.position = juego.claro
		primero._rival_mas_cercano()
		comprobar(primero.corriendo, "reanudar carrera")
		comprobar(not ui.inicio.disabled, "boton de adelanto")
		ui.inicio.pressed.emit()
		comprobar(ui.ronda == 2 and get_node_count_in_group("enemigos") == (22 if mapa == "oblicuo" else 11), "dos oleadas")
		comprobar(aliado.vida == 30 and aliado.orden_marcha == Unidad.Orden.MANTENER, "sin curar ni cambiar ordenes")
		comprobar(Vector2i(ui.huesos, ui.carne) == saldo, "sin cobrar por adelantado")
		for u in get_nodes_in_group("enemigos"):
			comprobar(u.activa, "manada activa")
			u.recibir_dano(10000)
		comprobar(Vector2i(ui.huesos, ui.carne) == saldo, "sin cobrar por bajas")
		await process_frame
		await process_frame
		comprobar(ui.ronda == 3 and not ui.activa and Vector2i(ui.huesos, ui.carne) == saldo + Vector2i(86, 258), "pago de dos premios y un extra")
		for limite in [5, 10]:
			ui.ronda = limite - 1
			juego.empezar()
			juego.empezar()
			juego.empezar()
			comprobar(ui.ronda == limite and ui.inicio.disabled, "respetar pausa de cartas")
			for u in get_nodes_in_group("enemigos"):
				u.recibir_dano(10000)
			await process_frame
			await process_frame
			comprobar(juego.cartas.eleccion.visible and ui.ronda == limite + 1, "ofrecer bendicion")
			var cartas = juego.cartas
			var vistas := {}
			for id in cartas.opciones:
				comprobar(not vistas.has(id) and not cartas.tiene(id) and id not in cartas.GRUPOS[2], "Bendición nueva sin héroes")
				vistas[id] = true
			comprobar(vistas.size() == 6 and cartas.opciones.filter(func(id): return id in cartas.GRUPOS[0]).size() == 3, "Tres de tribu y tres poderes")
			cartas.elegir(cartas.opciones[0])
		juego.empezar()
		comprobar(ui.inicio.disabled and get_node_count_in_group("enemigos") == 1, "jefa sola")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
