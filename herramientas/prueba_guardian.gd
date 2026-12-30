extends SceneTree
## Comprueba la sexta choza en los cinco solares y la defensa en ambos mapas.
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
		ui.huesos = 120
		juego.cartas.desbloquear(5)
		ui.actualizar("")
		juego._abrir_menu(0)
		for k in juego.menu._datos.size():
			if juego.menu._datos[k].nombre == "Guardianes":
				juego.menu._filas[k].pressed.emit()
				break
		await process_frame
		comprobar(ui.edificio.indice == 5 and ui.huesos == 0, "Compra en el solar pulsado")
		juego.menu._filas[0].pressed.emit()
		var grupo: Escuadron = ui.edificio.escuadrones[0]
		comprobar(ui.carne == 20 and ui.precio_reponer(5) == 90, "Reclutar y reponer")
		var centro := Vector2(1025,650) if mapa == "oblicuo" else Vector2(160,150)
		grupo.puesto = centro
		grupo.giro = 0.0
		juego._colocar_aliados()
		comprobar(juego._unidades.get_child_count() == 3, "Tres guardianes")
		var defensor: Unidad = juego._unidades.get_child(1)
		comprobar(defensor.vida == 240 and defensor.datos.dano == 10, "Valores base")
		defensor.activa = true
		comprobar(ui.grupos() == [grupo], "Boton de los guardianes")
		comprobar(ui.retratos_propios[5][2] == 8 and ui.retratos_propios[ui.FILA_CAMPAMENTO + 5][2] == 4, "Retratos propios")
		comprobar(ui.retratos_propios[ui.FILA_CAMPAMENTO][2] == 4 and ui.retratos_propios[ui.FILA_PAQUICEFALOSAURIO][2] == 8, "Cada choza con su retrato")
		for k in 30:
			await physics_frame
		comprobar(not defensor.en_guardia(), "No se protege antes de un segundo")
		for k in 34:
			await physics_frame
		comprobar(defensor.en_guardia(), "Activa la guardia")
		var origen := defensor.puesto
		var lejano: Unidad = juego._enemigo("velocirraptor", origen + Vector2.RIGHT * 168, [] as Array[Vector2])
		# Comprobar el radio con independencia de las curvas del terreno.
		var suelo := defensor.terreno
		defensor.terreno = null
		lejano.position = origen + Vector2.RIGHT * 168
		comprobar(defensor._destino(lejano) == lejano.position, "Intercepta a 14 casillas desde el puesto inicial")
		defensor.ordenar(Unidad.Orden.DEFENDER, origen)
		comprobar(defensor._destino(lejano) == lejano.position, "Defiende a 14 casillas tras una orden")
		lejano.position = origen + Vector2.RIGHT * 204
		comprobar(defensor._destino(lejano) == Vector2.INF, "No persigue a 17 casillas")
		defensor.terreno = suelo
		defensor.ordenar(Unidad.Orden.AUTOMATICA)
		lejano.position = origen + Vector2.RIGHT * 65
		var vida_inicial := lejano.vida
		for k in 300:
			await physics_frame
			if lejano.vida < vida_inicial:
				break
		comprobar(lejano.vida < vida_inicial, "Sale del puesto y golpea al enemigo")
		lejano.queue_free()
		for k in 350:
			await physics_frame
			if defensor.en_guardia() and defensor.position.distance_to(origen) < 8:
				break
		comprobar(defensor.en_guardia() and defensor.position.distance_to(origen) < 8, "Regresa y recupera la guardia")
		defensor.rotation = 0.0
		for k in 2:
			await physics_frame
		var enemigos: Array[Unidad] = []
		for i in 3:
			var rival: Unidad = juego._enemigo("velocirraptor", centro + Vector2(25, i), [] as Array[Vector2])
			enemigos.append(rival)
			rival._rival_mas_cercano()
			comprobar((rival.bloqueado_por == defensor) == (i < 2), "Solo dos bloqueos")
		var volador := enemigos[2]
		volador.volador = true
		comprobar(not defensor._sujetar(volador), "No bloquea voladores")
		var atacante := enemigos[0]
		atacante._golpear(defensor, 20)
		comprobar(defensor.vida == 230, "Mitad de daño frontal")
		atacante.position = centro - Vector2(25,0)
		atacante._golpear(defensor, 20)
		comprobar(defensor.vida == 210, "Daño completo por la espalda")
		defensor.ordenar(Unidad.Orden.MOVER, centro + Vector2(60,0))
		comprobar(not defensor.en_guardia() and enemigos[1].bloqueado_por == null, "Suelta al moverse")
		atacante.position = centro + Vector2(25,0)
		atacante._golpear(defensor, 20)
		comprobar(defensor.vida == 190, "Sin protección en marcha")
		for rango in [1, 2]:
			grupo.ganar_experiencia(grupo.umbrales[rango])
			await process_frame
			await process_frame
			comprobar(defensor.rango == rango and defensor.get_meta("figura")._rango == rango, "Ascenso")
		juego._colocar_aliados()
		juego.empezar()
		comprobar(5 in Relato.oleadas[-1].tribu, "Guardianes en el relato")
		ui._informar_escuadron(grupo)
		comprobar("En guardia" in ui.detalle.text, "Escudos en el panel")
		for u in get_nodes_in_group("enemigos"):
			u.recibir_dano(10000)
		await process_frame
		await process_frame
		ui.huesos = 1000
		# La selva tiene un solar mas que el valle.
		var solares: int = juego.sitios.size()
		for i in range(3, 7):
			juego.cartas.desbloquear(i)
		for i in solares - 1:
			juego._construir(i)
		var saldo: int = ui.huesos
		juego._construir(6)
		comprobar(ui.construidos.size() == solares and ui.huesos == saldo and juego._sitio_para(6) < 0, "Todos los solares")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
