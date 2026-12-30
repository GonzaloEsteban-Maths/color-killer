extends SceneTree
## El mismo boton, elecciones y colocacion que se usan en la partida.
var fallos := 0

func _initialize() -> void:
	probar.call_deferred()

func ver(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)

func hueco(juego) -> Vector2:
	for y in range(-120, 130, 9):
		for x in range(-160, 170, 9):
			var p: Vector2 = juego.claro + Vector2(x, y)
			if juego.construccion.obstaculo(p).is_empty() and not juego.sitios.has(p - juego.claro):
				return p
	return Vector2.INF

func probar() -> void:
	for mapa in ["oblicuo", "nevado"]:
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		var c = juego.construccion
		var ui = juego.ui
		var menu = juego.menu
		ver(not c.informe.visible and c.martillo.visible, "Sin aviso inicial")
		ver(juego._sitio_en(juego.claro + juego.sitios[0]) == -1, "Sin solares")
		c.martillo.pressed.emit()
		ver(menu.visible and menu._datos.size() == 2, "Martillo")
		menu.pulsar(0)
		menu.pulsar(0)
		await process_frame
		ver(c.pendiente is int and ui.construidos.is_empty(), "Elegir no construye")
		var p := hueco(juego)
		ver(p.is_finite(), "Hay espacio para la choza")
		c.colocar(p)
		ver(0 in ui.construidos and ui.construidos[0].position == p, "Colocacion libre")
		ui.huesos = 230
		c.abrir()
		menu.pulsar(1)
		ver(menu._titulo.text == "Edificios civiles", "Categoria civil")
		for i in menu._datos.size():
			if menu._datos[i].que == "explorador":
				menu.pulsar(i)
				break
		c.colocar(juego.claro)
		c.colocar(p)
		c.colocar(Vector2.ZERO)
		ver(c.explorador() == null and ui.huesos == 230, "No se cobra en lugares invalidos")
		var sitio := hueco(juego)
		ver(sitio.is_finite(), "Cabe el explorador")
		c.colocar(sitio)
		ver(c.explorador() != null and ui.huesos == 150, "Explorador por 80")
		juego._cancelar()
		await process_frame
		var ruta: int = juego.prevision(1)[0].camino
		ver(c.informe.visible and c.informe.text.contains(juego.nombres_rutas[ruta]) and not c.informe.text.contains("raptores"), "Solo camino")
		juego._elegir_edificio(c.explorador())
		menu.pulsar(0)
		juego._cancelar()
		await process_frame
		ver(c.informe.text.contains("raptores") and ui.huesos == 0, "Mejora por 150")
		for d in c._opciones(true).filas:
			ver(d.que != "explorador", "Sin duplicados")
		juego.empezar()
		await process_frame
		ver(not c.martillo.visible and not c.informe.visible, "Se ocultan durante la pelea")
		for u: Unidad in get_nodes_in_group("enemigos"):
			ver(u.get_meta("ruta") == ruta, "Se cumple el informe")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
