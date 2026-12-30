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
		comprobar(ui.ronda == 3 and not ui.activa and Vector2i(ui.huesos, ui.carne) == saldo + Vector2i(215, 344), "pago de dos premios y un extra")
		# Con una tropa a la vista deja su camino y va a por ella; si esta lejos, sigue.
		for u: Unidad in juego._unidades.get_children():
			juego._unidades.remove_child(u)
			u.queue_free()
		var senda: Array[Vector2] = []
		senda.assign(juego.rutas[1])
		var donde := senda.size() / 2
		var atras := donde
		while senda[atras].distance_to(senda[donde]) < 170:
			atras -= 1
		var dino: Unidad = juego._enemigo("velocirraptor", senda[donde], senda.slice(donde + 1), "")
		var tropa := Unidad.crear("guerrero_maza_1", senda[atras])
		juego._unidades.add_child(tropa)
		comprobar(dino._rival_mas_cercano() == tropa and dino._destino(tropa) == tropa.position, "va a por la tropa que ve")
		tropa.position = senda[0]
		comprobar(dino._destino(dino._rival_mas_cercano()) != tropa.position, "de lejos no la persigue")
		tropa.position = senda[atras]
		dino.activa = true
		tropa.datos = tropa.datos.duplicate()
		tropa.datos.vida = 100000
		tropa.vida = 100000
		for i in 400:
			await physics_frame
			if tropa.vida < 100000:
				break
		comprobar(tropa.vida < 100000, "la alcanza y pelea")
		tropa.recibir_dano(100000)
		var falta: float = dino.position.distance_to(juego.claro)
		for i in 200:
			await physics_frame
		comprobar(dino.position.distance_to(juego.claro) < falta - 20, "al caer la tropa sigue hacia la hoguera")
		var cartas = juego.cartas
		for limite: int in [3, 6, 9]:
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
			comprobar(cartas.opciones == Array(cartas.GRUPOS[{3: 3, 6: 2, 9: 1}[limite]], TYPE_STRING, "", null), "Todas las cartas de su clase, y ninguna de tribu")
			for hijo: Control in cartas.eleccion.get_child(0).get_children():
				comprobar(hijo.position.x >= 0 and hijo.position.x + hijo.size.x <= 1200, "Las plaquetas caben en la mesa")
			cartas.elegir("invierno" if limite == 9 else cartas.opciones[0])
			comprobar(not cartas.eleccion.visible, "Solo se elige una")
		comprobar(not cartas.bloqueada(3) and cartas.bloqueada(4) and cartas.heroes.has("ruk") and cartas.tiene("invierno"), "Tropa, héroe y poder")
		# El poder se usa una vez por oleada.
		ui.ronda = 10
		juego.empezar()
		comprobar(ui.inicio.disabled, "La jefa no se adelanta")
		cartas.usar("invierno")
		comprobar("invierno" in cartas.agotadas and get_nodes_in_group("enemigos")[0].hielo > 0, "Poder usado")
		cartas.usar("invierno")
		comprobar(cartas.apuntando == "", "No se usa dos veces en la misma oleada")
		for u in get_nodes_in_group("enemigos"):
			u.recibir_dano(10000)
		await process_frame
		await process_frame
		comprobar("invierno" not in cartas.agotadas and not cartas.eleccion.visible, "Se recarga al acabar la oleada")
		juego.empezar()
		comprobar(ui.inicio.disabled and get_node_count_in_group("enemigos") == 1, "jefa sola")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
