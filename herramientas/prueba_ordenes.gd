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
	e.ctrl_pressed = Input.is_key_pressed(KEY_CTRL)
	e.position = p
	e.pressed = pulsado
	root.push_input(e, true)


func clic(p: Vector2, indice := MOUSE_BUTTON_LEFT) -> void:
	boton(p, true, indice)
	boton(p, false, indice)


func control(pulsado: bool) -> void:
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_CTRL
	tecla.pressed = pulsado
	tecla.ctrl_pressed = pulsado
	Input.parse_input_event(tecla)
	Input.flush_buffered_events()
	await process_frame
	await process_frame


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
		await control(true)
		comprobar(ordenes.apuntando, "Lanza con Ctrl")
		clic(t * juego._visto(destino), MOUSE_BUTTON_RIGHT)
		comprobar(a.orden_marcha == Unidad.Orden.AVANZAR and b.orden_marcha == a.orden_marcha and a.meta_marcha != b.meta_marcha, "avance en formacion")
		await control(false)
		comprobar(not ordenes.apuntando, "Se retira la lanza al soltar Ctrl")
		var rival: Unidad = juego._enemigo("velocirraptor", p + Vector2(45, 0), [] as Array[Vector2])
		rival.vida = 10
		for i in 420:
			await physics_frame
		comprobar(not is_instance_valid(rival) or rival.vida <= 0, "ataque en el camino")
		comprobar(a.position.distance_to(destino) < 21 and b.position.distance_to(destino) < 21, "retomar avance")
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
		var blanco: Unidad = juego._enemigo("triceratops", fijo + Vector2.LEFT * 45, [] as Array[Vector2])
		clic(t * juego._visto(blanco.position), MOUSE_BUTTON_RIGHT)
		comprobar(a.orden_marcha == Unidad.Orden.MOVER and ordenes.seleccion.has(a), "Clic sobre enemigo solo mueve")
		var vida_blanco := blanco.vida
		var vida_cercano := cercano.vida
		clic(t * juego._visto(p), MOUSE_BUTTON_RIGHT)
		for i in 45:
			await physics_frame
		comprobar(a.position.distance_to(fijo) > 10 and blanco.vida == vida_blanco and cercano.vida == vida_cercano, "Retirada sin combatir")
		await control(true)
		comprobar(ordenes.apuntando, "Lanza con una unidad")
		a.recibir_dano(500)
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion.is_empty(), "retirar una baja de la seleccion")
		comprobar(not ordenes.apuntando, "Sin lanza al perder la seleccion")
		await control(false)
		juego.ui.activa = false
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion.is_empty() and not ordenes.aviso.visible, "fin de oleada")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
