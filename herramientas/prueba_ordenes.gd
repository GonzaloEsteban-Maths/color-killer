extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_ordenes.gd

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


func boton(p: Vector2, pulsado: bool, indice := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = indice
	e.position = p
	e.pressed = pulsado
	root.push_input(e, true)


func clic(p: Vector2, indice := MOUSE_BUTTON_LEFT) -> void:
	boton(p, true, indice)
	boton(p, false, indice)


func _probar() -> void:
	for mapa in ["oblicuo", "nevado"]:
		if mapa != "oblicuo" and "solo_selva" in OS.get_cmdline_user_args():
			continue
		print(mapa)
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		var camara: Camera2D = juego.get_node("Camara")
		var p := Vector2(820, 520) if mapa == "oblicuo" else Vector2(160, 150)
		# La ventana virtual de Godot no tiene las dimensiones de una pantalla real.
		camara.set_process(false)
		camara.zoom = Vector2.ONE
		camara.offset = Vector2.ZERO
		camara.ir_a(p)
		camara.force_update_scroll()
		await process_frame
		await process_frame
		var a := Unidad.crear("guerrero_maza_1", p - Vector2(12, 0))
		var b := Unidad.crear("guerrero_maza_1", p + Vector2(12, 0))
		for u in [a, b]:
			juego._unidades.add_child(u)
			u.activa = true
		juego._enemigo("velocirraptor", p + Vector2(500, 300), [] as Array[Vector2])
		juego.ui.activa = true
		await process_frame
		var t: Transform2D = juego.get_canvas_transform()
		var centro: Vector2 = t * juego._visto(p)
		var antes := camara.position
		boton(centro - Vector2(36, 36), true)
		var mover := InputEventMouseMotion.new()
		mover.position = centro + Vector2(36, 12)
		mover.relative = Vector2(72, 48)
		mover.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(mover, true)
		await process_frame
		boton(mover.position, false)
		await process_frame
		var ordenes = juego._ordenes
		comprobar(ordenes.seleccion.size() == 2 and camara.position == antes, "cuadro sin arrastrar camara")
		var destino := p + Vector2(85, 0)
		clic(t * juego._visto(destino), MOUSE_BUTTON_RIGHT)
		comprobar(a.orden_marcha == Unidad.Orden.AVANZAR and b.orden_marcha == a.orden_marcha and a.meta_marcha != b.meta_marcha, "avance en formacion")
		var rival: Unidad = juego._enemigo("velocirraptor", p + Vector2(45, 0), [] as Array[Vector2])
		rival.vida = 10
		for i in 420:
			await physics_frame
		comprobar(not is_instance_valid(rival) or rival.vida <= 0, "ataque en el camino")
		comprobar(a.position.distance_to(destino) < 21 and b.position.distance_to(destino) < 21, "retomar avance")
		clic(ordenes.botones[2].get_global_rect().get_center())
		clic(centro)
		clic(t * juego._visto(destino))
		comprobar(a.orden_marcha == Unidad.Orden.PATRULLAR, "patrulla")
		var llego := false
		var volvio := false
		for i in 540:
			await physics_frame
			if a.position.distance_to(p) < 20:
				llego = true
			if llego and a.position.distance_to(destino) < 20:
				volvio = true
		comprobar(volvio, "ida y vuelta")
		clic(ordenes.botones[1].get_global_rect().get_center())
		var fijo := a.position
		var cercano: Unidad = juego._enemigo("velocirraptor", fijo + Vector2.UP * 16, [] as Array[Vector2])
		var vida := cercano.vida
		for i in 50:
			await physics_frame
		comprobar(a.orden_marcha == Unidad.Orden.MANTENER and a.position == fijo, "mantener")
		comprobar(cercano.vida < vida, "defender la posicion")
		clic(t * juego._visto(a.position))
		comprobar(ordenes.seleccion.size() == 1 and ordenes.seleccion.has(a), "clic individual")
		if mapa == "oblicuo":
			clic(t * juego._visto(Vector2(820, 680)), MOUSE_BUTTON_RIGHT)
			comprobar(a.orden_marcha == Unidad.Orden.MANTENER, "no escalar paredes")
			var blanco: Unidad = juego._enemigo("triceratops", fijo + Vector2.LEFT * 100, [] as Array[Vector2])
			var apuntar := InputEventMouseMotion.new()
			apuntar.position = t * juego._cuerpo(blanco).get_center()
			root.push_input(apuntar, true)
			await process_frame
			await process_frame
			comprobar(ordenes.apuntando, "espada roja sobre un enemigo")
			clic(apuntar.position)
			comprobar(a.blanco_marcado == blanco and ordenes.seleccion.has(a), "clic izquierdo mantiene la seleccion y fija blanco")
			for i in 300:
				await physics_frame
			comprobar(blanco.vida < blanco.datos.vida and a.position.distance_to(fijo) > 40, "abandona mantener y persigue al elegido")
			clic(ordenes.botones[3].get_global_rect().get_center())
			clic(t * juego._visto(fijo))
			comprobar(a.blanco_marcado == null and a.orden_marcha == Unidad.Orden.MOVER, "solo mover cancela el ataque")
			for i in 220:
				await physics_frame
			comprobar(a.position.distance_to(fijo) < 10, "retirada sin atacar")
			clic(apuntar.position, MOUSE_BUTTON_RIGHT)
			comprobar(a.blanco_marcado == blanco, "clic derecho tambien elige al enemigo")
			blanco.recibir_dano(5000)
			await physics_frame
			await physics_frame
			comprobar(not is_instance_valid(a.blanco_marcado), "liberar al blanco derrotado")
		a.recibir_dano(500)
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion.is_empty(), "retirar una baja de la seleccion")
		juego.ui.activa = false
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion.is_empty() and not ordenes.botones[0].visible, "fin de oleada")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
