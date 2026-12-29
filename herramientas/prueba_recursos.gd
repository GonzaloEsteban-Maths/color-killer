extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_recursos.gd

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


func _probar() -> void:
	for mapa in ["oblicuo", "nevado"]:
		print(mapa)
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		var ui = juego.ui
		comprobar(ui.huesos == 0 and ui.carne == 200 and ui.desbloqueadas == [0], "inicio")
		juego._elegir_edificio(juego.hoguera)
		var cartas = juego.cartas
		comprobar(cartas.tienda.visible and cartas.reclutas.size() == 5, "Tienda de la hoguera")
		cartas.comprar("gorak")
		comprobar(ui.carne == 200 and not cartas.tiene("gorak"), "No compra sin carne")
		ui.carne += cartas.PRECIO_HEROE
		cartas.reclutas[1].pressed.emit()
		comprobar(ui.carne == 200 and cartas.apuntando == "gorak", "Compra del héroe")
		juego._cancelar()
		juego._elegir_edificio(juego.hoguera)
		cartas.comprar("gorak")
		comprobar(ui.carne == 200 and cartas.apuntando == "gorak", "Retomar sin pagar dos veces")
		cartas.aplicar(juego.rutas[1][10])
		comprobar(cartas.heroes.has("gorak"), "Desplegar al héroe")
		juego._abrir_menu(0)
		await process_frame
		comprobar(not juego.menu._filas[0].disabled and juego.menu._filas[1].disabled, "menu del mapa")
		juego._construir(1)
		comprobar(ui.construidos.is_empty(), "no gastar carne en chozas")
		juego.menu._filas[0].pressed.emit()
		await process_frame
		var choza: Edificio = ui.edificio
		comprobar(choza.indice == 0 and choza.escuadrones.is_empty() and ui.carne == 200, "choza inicial sin tropas")
		ui.boton_nivel.pressed.emit()
		await process_frame
		comprobar(ui.carne == 100 and choza.nivel == 1 and not choza.escuadrones[0].desplegado(), "primer grupo")
		ui.boton_nivel.pressed.emit()
		juego._subir_nivel()
		comprobar(choza.nivel == 2 and ui.carne == 0 and ui.boton_nivel.disabled, "sin carne")
		for ronda in [1, 2]:
			juego.empezar()
			juego._construir(1)
			comprobar(1 not in ui.construidos, "no construir en combate")
			for u in get_nodes_in_group("enemigos"):
				u.recibir_dano(10000)
			await process_frame
			await process_frame
			comprobar(ui.huesos == 40 * ronda and ui.carne == 120 * ronda, "premio por victoria")
			if ronda == 1:
				comprobar(not ui.tarjetas[1].disabled and ui.tarjetas[2].disabled, "lanceros o ahorrar")
		ui.tarjetas[2].pressed.emit()
		await process_frame
		comprobar(ui.huesos == 0 and ui.carne == 240 and ui.edificio.nivel == 0, "desbloquear arqueros")
		juego._subir_nivel()
		comprobar(ui.carne == 90 and ui.edificio.nivel == 1, "reclutar arqueros")
		var grupo: Escuadron = ui.edificio.escuadrones[0]
		grupo.caido = true
		juego._elegir_escuadron(grupo)
		comprobar(not grupo.caido and ui.carne == 15, "reponer por la mitad")
		juego._mejorar(0)
		comprobar(ui.carne == 15, "sin carne para mejorar")
		ui.edificio.recibir_dano(10000)
		juego._colocar_aliados()
		await process_frame
		juego._construir(2)
		comprobar(ui.huesos == 0 and ui.edificio.indice == 2 and ui.edificio.nivel == 0, "reconstruir sin desbloquear de nuevo")
		juego.cartas.adquiridas.append("caza")
		juego._premiar_oleadas()
		comprobar(ui.carne == 153 and ui.huesos == 40, "cazadores expertos")
		juego._mejorar(0)
		comprobar(ui.carne == 93 and ui.edificio.mejoras[0] == 1, "mejora con carne")
		juego.empezar()
		juego._perder()
		await process_frame
		comprobar(ui.huesos == 40 and ui.carne == 93, "sin premio al perder")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
