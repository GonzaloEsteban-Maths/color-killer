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
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		var ui = juego.ui
		var saldo := Vector2i(ui.huesos, ui.carne)
		ui.inicio.pressed.emit()
		var primero: Unidad = get_nodes_in_group("enemigos")[0]
		var origen := primero.position
		for i in 60:
			await physics_frame
		var recorrido := primero.position.distance_to(origen)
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
		comprobar(ui.ronda == 2 and get_node_count_in_group("enemigos") == 11, "dos oleadas")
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
			juego.cartas.eleccion.hide()
		juego.empezar()
		comprobar(ui.inicio.disabled and get_node_count_in_group("enemigos") == 1, "jefa sola")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
