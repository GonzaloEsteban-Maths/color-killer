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


## Un escuadron de guerreros de verdad, con su choza, sin pagar.
func escuadron(juego, choza: Edificio, p: Vector2) -> Escuadron:
	choza.subir_nivel()
	var e: Escuadron = choza.escuadrones[-1]
	juego._llevar_grupo(e, p)
	juego._actualizar_poblado()
	return e


func tropas(juego, e: Escuadron) -> Array:
	return juego._unidades.get_children().filter(func(u: Unidad) -> bool: return u.vida > 0 and juego._grupo_de(u) == e)


## Espera a que el escuadron llegue a su puesto. Devuelve los segundos que tarda, o -1 si no llega.
## Cada una en su hueco. Al llegar, las companeras la pueden apartar un poco, y ahi se queda: ver _colocada, en unidad.gd.
func llegar(juego, e: Escuadron, tope := 20.0) -> float:
	for i in int(tope * 60):
		var huecos: Array[Vector2] = juego._huecos(e, e.puesto, e.giro)
		var suyas := tropas(juego, e)
		if range(suyas.size()).all(func(k: int) -> bool: return suyas[k].position.distance_to(huecos[k]) <= Unidad.LLEGADA + Unidad.MARGEN_SITIO and absf(angle_difference(suyas[k].rotation, e.giro)) < 0.05):
			return i / 60.0
		await physics_frame
	return -1.0


func recuadro(desde: Vector2, hasta: Vector2) -> void:
	boton(desde, true)
	var mover := InputEventMouseMotion.new()
	mover.position = hasta
	mover.relative = hasta - desde
	mover.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mover, true)
	await process_frame
	boton(hasta, false)
	await process_frame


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
		var p := Vector2(1025, 650) if mapa == "oblicuo" else Vector2(160, 150)
		# La ventana virtual de Godot no tiene las dimensiones de una pantalla real.
		camara.set_process(false)
		camara.zoom = Vector2.ONE
		camara.offset = Vector2.ZERO
		camara.ir_a(p)
		camara.force_update_scroll()
		await process_frame
		await process_frame
		var choza := Edificio.levantar("campamento", juego.claro + juego.sitios[0], 0)
		juego.edificios.add_child(choza)
		var uno := escuadron(juego, choza, p - Vector2(45, 0))
		var dos := escuadron(juego, choza, p + Vector2(45, 0))
		await process_frame
		var t: Transform2D = juego.get_canvas_transform()
		var centro: Vector2 = t * juego._visto(p)
		var ordenes = juego._ordenes
		var ui = juego.ui

		# Entre oleadas: se elige y se coloca igual que en combate.
		clic(t * juego._visto(tropas(juego, uno)[0].position))
		await process_frame
		comprobar(ordenes.seleccion == [uno] and ordenes.tropas().size() == 5, "un clic elige el escuadron entero")
		comprobar(ui.panel.visible and ui.titulo.text == "Guerreros", "panel del escuadron")
		var nuevo := p + Vector2(-45, 45)
		var suyas := tropas(juego, uno)
		var salida: Vector2 = suyas[0].position
		clic(t * juego._visto(nuevo), MOUSE_BUTTON_RIGHT)
		comprobar(uno.puesto.distance_to(nuevo) < 40 and suyas[0].position == salida, "entre oleadas no aparecen de golpe")
		for i in 20:
			await physics_frame
		comprobar(suyas[0].position.distance_to(salida) > 5, "van andando")
		var camino: Vector2 = suyas[0].position
		juego._renovar_aliados()
		comprobar(tropas(juego, uno)[0].position == camino and tropas(juego, uno)[0] != suyas[0], "una mejora no las cambia de sitio")
		comprobar(await llegar(juego, uno) >= 0, "llegan a su puesto y miran hacia fuera")
		clic(t * juego._visto(dos.puesto), MOUSE_BUTTON_RIGHT)
		comprobar(uno.puesto != dos.puesto and juego._pega_desplegar(uno, uno.puesto).is_empty(), "no pisa a otro escuadron")
		ordenes._colocar(p - Vector2(45, 0))
		var giro := uno.giro
		ordenes.girar(1)
		comprobar(is_equal_approx(angle_difference(giro, uno.giro), PI / 4), "girar entre oleadas")
		comprobar(await llegar(juego, uno) >= 0, "se giran al llegar")
		ordenes.girar(-1)
		comprobar(await llegar(juego, uno) >= 0 and await llegar(juego, dos) >= 0, "y vuelven a girar")
		var antes := camara.position
		await recuadro(centro - Vector2(100, 60), centro + Vector2(100, 40))
		comprobar(ordenes.seleccion.size() == 2 and camara.position == antes, "recuadro sin arrastrar la camara")
		comprobar(ui.titulo.text == "2 escuadrones" and ui.rango.text == "10 en pie", "panel de varios")
		ordenes._colocar(p)
		comprobar(await llegar(juego, uno) >= 0 and await llegar(juego, dos) >= 0, "llegan los dos")
		comprobar(uno.puesto != dos.puesto and tropas(juego, uno).size() == 5 and tropas(juego, dos).size() == 5
			and juego._pega_desplegar(uno, uno.puesto).is_empty() and juego._pega_desplegar(dos, dos.puesto).is_empty(), "colocar dos a la vez")
		ui.botones_tropa[0].pressed.emit()
		comprobar(ordenes.seleccion == [uno] and ui.botones_tropa[1].visible and not ui.botones_tropa[2].visible, "un boton por escuadron")
		ordenes.tocar(dos, true)
		comprobar(ordenes.seleccion.size() == 2, "Mayusculas suma")
		ordenes.tocar(dos, true)
		comprobar(ordenes.seleccion == [uno], "Mayusculas quita")

		# Los reclutas salen de su choza y van solos al punto de reunion. Nadie los elige por su cuenta.
		ordenes.soltar()
		ui.carne = 1000
		juego._elegir_edificio(choza)
		juego._subir_nivel()
		var tres: Escuadron = choza.escuadrones[2]
		comprobar(ordenes.seleccion.is_empty() and tropas(juego, tres).size() == 5, "un recluta no se elige solo")
		comprobar(tropas(juego, tres).all(func(u: Unidad) -> bool: return u.position.distance_to(choza.position) < 80), "sale de su choza")
		var tarda := await llegar(juego, tres)
		print("del campamento al punto de reunion: %.1f s" % tarda)
		comprobar(tarda >= 0, "llega al punto de reunion")
		await process_frame
		comprobar(ui.botones_tropa[2].material == null, "en el mapa, el boton en color")
		tres.caido = true
		juego._colocar_aliados()
		await process_frame
		await process_frame
		comprobar(ui.botones_tropa[2].material != null and ui.botones_tropa[0].material == null, "caido, en blanco y negro")
		tres.caido = false
		tres.puesto = Vector2.INF
		await process_frame
		comprobar(ui.botones_tropa[2].material != null, "sin salir, en blanco y negro")
		if mapa == "oblicuo":
			# A una meseta se sube andando por su rampa, y se baja igual.
			var cima := Vector2.INF
			for x in range(375, 1500, 20):
				for y in range(250, 1062, 20):
					if juego._en_cima(Vector2(x, y)) and juego._pega_desplegar(uno, Vector2(x, y)).is_empty():
						cima = Vector2(x, y)
			ordenes.elegir([uno])
			ordenes._colocar(cima)
			comprobar(tropas(juego, uno).all(func(u: Unidad) -> bool: return not u.en_meseta), "no aparecen arriba de golpe")
			comprobar(await llegar(juego, uno, 40.0) >= 0, "suben por la rampa")
			comprobar(uno.puesto.distance_to(cima) < 60 and tropas(juego, uno).size() == 5 and tropas(juego, uno).all(func(u: Unidad) -> bool: return u.en_meseta and juego._en_cima(u.position)), "a la meseta")
			ordenes._colocar(p - Vector2(45, 0))
			comprobar(await llegar(juego, uno, 40.0) >= 0, "bajan por la rampa")
			comprobar(tropas(juego, uno).size() == 5 and tropas(juego, uno).all(func(u: Unidad) -> bool: return not u.en_meseta), "y de vuelta")
		choza.escuadrones.pop_back()
		choza.nivel = 2
		juego._colocar_aliados()

		# En combate. Cada escuadron se queda con un guerrero, para seguirlo mejor.
		ordenes.elegir([uno])
		ordenes._colocar(p - Vector2(45, 0))
		ordenes.elegir([dos])
		ordenes._colocar(p + Vector2(45, 0))
		for e: Escuadron in [uno, dos]:
			for u: Unidad in tropas(juego, e).slice(1):
				juego._unidades.remove_child(u)
				u.queue_free()
		var a: Unidad = tropas(juego, uno)[0]
		var b: Unidad = tropas(juego, dos)[0]
		for par: Array in [[a, p - Vector2(12, 0)], [b, p + Vector2(12, 0)]]:
			par[0].position = par[1]
			par[0].puesto = par[1]
			par[0].activa = true
			par[0].prisa = 1.0
		juego._enemigo("velocirraptor", p + Vector2(500, 300), [] as Array[Vector2])
		ui.activa = true
		await process_frame
		comprobar(ordenes.seleccion == [dos], "la seleccion sigue al empezar")
		await recuadro(centro - Vector2(36, 36), centro + Vector2(36, 12))
		comprobar(ordenes.seleccion.size() == 2 and camara.position == antes, "recuadro en combate")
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
		# En la cabeza: en formacion, el otro puede quedar justo delante y taparle los pies.
		var cuerpo: Rect2 = juego._cuerpo(a)
		clic(t * (cuerpo.position + Vector2(cuerpo.size.x / 2, 2)))
		comprobar(ordenes.seleccion == [uno] and ordenes.tropas() == [a], "clic en combate")
		if mapa == "oblicuo":
			clic(t * juego._visto(Vector2(1025, 850)), MOUSE_BUTTON_RIGHT)
			comprobar(a.orden_marcha == Unidad.Orden.MOVER and juego._en_cima(a.meta_marcha), "en combate tambien se sube")
			a.ordenar(Unidad.Orden.MANTENER)
		var blanco: Unidad = juego._enemigo("triceratops", fijo + Vector2.LEFT * 45, [] as Array[Vector2])
		clic(t * juego._visto(blanco.position), MOUSE_BUTTON_RIGHT)
		comprobar(a.orden_marcha == Unidad.Orden.ATACAR and a.senalado in [blanco, cercano] and ordenes.seleccion == [uno], "Clic sobre enemigo ataca")
		var vida_blanco := blanco.vida
		var vida_cercano := cercano.vida
		# En suelo despejado: encima o al lado del triceratops seria atacarlo.
		var retiro := p + Vector2.LEFT * 45
		clic(t * juego._visto(retiro), MOUSE_BUTTON_RIGHT)
		for i in 45:
			await physics_frame
		comprobar(a.position.distance_to(fijo) > 10 and blanco.vida == vida_blanco and cercano.vida == vida_cercano, "Retirada sin combatir")
		blanco.set_physics_process(false)
		blanco.position = retiro + Vector2.LEFT * 60
		cercano.position = p + Vector2.RIGHT * 350
		for i in 420:
			await physics_frame
			if blanco.vida < vida_blanco:
				break
		comprobar(a.orden_marcha == Unidad.Orden.DEFENDER and blanco.vida < vida_blanco, "Tras el clic derecho se acerca y golpea al enemigo cercano")
		blanco.position = p + Vector2.LEFT * 350
		for i in 180:
			await physics_frame
		comprobar(a.position.distance_to(retiro) <= 8, "Vuelve al punto del clic sin perseguir al enemigo lejano")
		await control(true)
		comprobar(ordenes.apuntando, "Lanza con un escuadron")
		a.recibir_dano(500)
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion.is_empty(), "retirar una baja de la seleccion")
		comprobar(not ordenes.apuntando, "Sin lanza al perder la seleccion")
		await control(false)
		ordenes.elegir([dos])
		ui.activa = false
		juego._colocar_aliados()
		await process_frame
		await process_frame
		comprobar(ordenes.seleccion == [dos] and tropas(juego, dos).size() == 5 and tropas(juego, dos)[0].orden_marcha == Unidad.Orden.AUTOMATICA, "tras la oleada sigue elegido y vuelve a su puesto")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
