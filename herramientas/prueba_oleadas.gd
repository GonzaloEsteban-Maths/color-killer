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
				var ruta: Array = juego.rutas[primero.get_meta("ruta")]
				var distancia := INF
				for tramo in 6:
					var pie := Geometry2D.get_closest_point_to_segment(siguiente.position, ruta[tramo], ruta[tramo + 1])
					distancia = minf(distancia, siguiente.position.distance_to(pie))
				comprobar(siguiente.demora <= 0 and distancia < 66, "raptores dentro del sendero")
			comprobar(cola[1].position.distance_to(cola[2].position) > 30, "raptores a ambos lados")
			comprobar(cola[5].position == espera and cola[5].demora > 0, "los ultimos esperan su turno")
		print(mapa, " primer segundo: ", recorrido)
		comprobar(primero.corriendo and recorrido > 60, "carrera inicial")
		var aliado := Unidad.crear("arquero_1", primero.position + Vector2(180, 0))
		juego._unidades.add_child(aliado)
		aliado.vida = 30
		aliado.ordenar(Unidad.Orden.MANTENER)
		primero._rival_mas_cercano()
		comprobar(primero.corriendo, "No frena bajo las flechas")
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
			var clase: Array = cartas.GRUPOS[{3: 3, 6: 2, 9: 1}[limite]]
			var vistas := {}
			for id: String in cartas.opciones:
				vistas[id] = true
			comprobar(vistas.size() == 3 and cartas.opciones.size() == 3 and cartas.opciones.all(func(id: String) -> bool: return id in clase), "Tres cartas distintas de su clase, y ninguna de tribu")
			comprobar(cartas.eleccion.get_child(0).get_children().filter(func(h: Node) -> bool: return h is Button).size() == 3, "Tres tablillas")
			# Para lo que se prueba despues hacen falta unas cartas concretas, aunque no hayan tocado en el sorteo.
			var quiero: String = {3: "hechicero", 6: "ruk", 9: "invierno"}[limite]
			if quiero not in cartas.opciones:
				cartas.opciones[0] = quiero
			for hijo: Control in cartas.eleccion.get_child(0).get_children():
				comprobar(hijo.position.x >= 0 and hijo.position.x + hijo.size.x <= cartas.eleccion.get_child(0).size.x, "Las tablillas caben en la mesa")
			cartas.elegir(quiero)
			comprobar(not cartas.eleccion.visible, "Solo se elige una")
		comprobar(not cartas.bloqueada(3) and cartas.bloqueada(4) and cartas.heroes.has("ruk") and cartas.tiene("invierno"), "Tropa, héroe y poder")
		# El poder se usa una vez por oleada.
		ui.ronda = 10
		juego.empezar()
		comprobar(ui.inicio.disabled, "La jefa no se adelanta")
		var voladores := get_nodes_in_group("enemigos").filter(func(u: Unidad) -> bool: return u.volador)
		var veloces := get_nodes_in_group("enemigos").filter(func(u: Unidad) -> bool: return u.datos.get("variante", "") == "veloz")
		comprobar(voladores.size() == (27 if mapa == "oblicuo" else 15), "Voladores en la horda")
		comprobar(veloces.size() == (81 if mapa == "oblicuo" else 45), "Gallimimus en los tres caminos")
		comprobar(get_node_count_in_group("enemigos") == (216 if mapa == "oblicuo" else 120), "Horda final")
		var arquero := Unidad.crear("arquero_1", juego.claro)
		juego._unidades.add_child(arquero)
		for ave: Unidad in voladores:
			var objetivo := ave._rival_mas_cercano()
			var destino := ave._destino(objetivo)
			comprobar(objetivo != arquero and not ave.ruta.is_empty() and destino == ave.ruta[0], "Sigue el sendero con arqueros lejanos")
			arquero.position = ave.position + Vector2(60, 0)
			comprobar(ave._destino(ave._rival_mas_cercano()) == arquero.position, "Se desvia al entrar en combate")
			arquero.position = juego.claro
			destino = ave._destino(ave._rival_mas_cercano())
			comprobar(not ave.ruta.is_empty() and destino == ave.ruta[0], "Retoma el camino al salir del combate")
		arquero.queue_free()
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
		var jefa: Unidad = juego._jefe
		var figura: Figura = jefa.get_meta("figura")
		var cuadro := figura.sprite_frames.get_frame_texture("caminar_0", 0)
		comprobar(cuadro.get_size() == Vector2(480, 400) and figura.scale == Vector2.ONE * Figura.ESCALA, "Sarka grande a escala normal")
		comprobar(jefa.datos.radio == 56 and juego._alto(jefa) == 76, "Radio y altura de Sarka")
		juego._refuerzos_finales(5.9)
		comprobar(get_node_count_in_group("enemigos") == 1, "Espera antes de la primera tanda")
		juego._refuerzos_finales(0.2)
		for lado in juego.sorteos[11].slice(1):
			var grupo := get_nodes_in_group("enemigos").filter(func(u: Unidad) -> bool: return u.get_meta("ruta") == lado and u.activa)
			comprobar(grupo.size() == 10 and grupo[-1].demora > 2.0, "Diez por lado con salida escalonada")
		juego._refuerzos_finales(11.8)
		comprobar(get_node_count_in_group("enemigos") == 21, "Sin duplicar tandas")
		juego._refuerzos_finales(0.2)
		comprobar(get_node_count_in_group("enemigos") == 41 and Relato.oleadas[-1].raptores == 40, "Dos tandas aunque Sarka siga ilesa")
		jefa.recibir_dano(50000)
		juego._refuerzos_finales(24.0)
		comprobar(get_node_count_in_group("enemigos") == 40 and Relato.oleadas[-1].raptores == 40, "Sin nuevas llamadas tras la muerte de Sarka")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
