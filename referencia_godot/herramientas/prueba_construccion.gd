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

func area(zona: PackedVector2Array) -> float:
	var suma := 0.0
	for i in zona.size():
		suma += zona[i - 1].cross(zona[i]) / 2.0
	return absf(suma)

func tropas(juego, e: Escuadron) -> Array:
	return juego._unidades.get_children().filter(func(u: Unidad) -> bool: return u.vida > 0 and u.get_meta("escuadron", null) == e)

## La tribu anda y se queda por el poblado. Si se le construye encima, se aparta.
func pasear(juego, choza: Edificio) -> void:
	var c = juego.construccion
	juego.ui.carne = 1000
	choza.subir_nivel()
	var e: Escuadron = choza.escuadrones[0]
	juego._presentar(e)
	var libre := Vector2.INF
	for k in 24:
		var p: Vector2 = juego.claro + Vector2.from_angle(k * TAU / 24) * 115
		if juego._pega_desplegar(e, p).is_empty() and c.obstaculo(p).is_empty():
			libre = p
			break
	ver(libre.is_finite() and juego._en_claro(libre, 0.0), "Cabe un escuadron dentro del claro")
	ver(juego._pega_desplegar(e, juego.claro) == "Deja libre la choza", "Encima de la hoguera, no")
	ver(juego._pega_desplegar(e, choza.position) == "Deja libre la choza", "Encima de una choza, tampoco")
	# Hasta el otro lado de la hoguera, rodeandola.
	var otro: Vector2 = juego._sitio_cercano(e, juego.claro * 2 - libre, 200.0)
	for meta: Vector2 in [libre, otro]:
		juego._mandar_grupo(e, meta)
		var t := 0
		while t < 60 * 20 and tropas(juego, e).any(func(u: Unidad) -> bool: return u.position.distance_to(u.puesto) > Unidad.LLEGADA + Unidad.MARGEN_SITIO):
			await physics_frame
			t += 1
		ver(t < 60 * 20, "Cruza el poblado andando")
	juego._mandar_grupo(e, libre)
	for t in 60 * 12:
		await physics_frame
	juego.ui.huesos = 1000
	c.elegir(1)
	c.colocar(libre)
	ver(1 in juego.ui.construidos and juego.ui.construidos[1].position == libre, "Se construye donde habia tropas")
	for u: Unidad in tropas(juego, e):
		ver(u.puesto.distance_to(libre) >= u.datos.radio + juego.ui.construidos[1].datos.radio, "Las tropas se apartan de la choza nueva")
	juego._cancelar()

func probar() -> void:
	for mapa in ["oblicuo", "selva2", "nevado"]:
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		var c = juego.construccion
		var ui = juego.ui
		var menu = juego.menu
		ver(not c.informe.visible and c.martillo.visible, "Sin aviso inicial")
		ver(juego._sitio_en(juego.claro + juego.sitios[0]) == -1, "Sin solares")
		ver(area(juego.zona_obra) > area(PackedVector2Array(juego.zonas[0])) * 1.9, "La zona es mucho mayor que el claro")
		for p: Vector2 in juego.zonas[0]:
			ver(Geometry2D.is_point_in_polygon(p.lerp(juego.claro, 0.02), juego.zona_obra), "La zona contiene el claro")
		for p: Vector2 in juego.zona_obra:
			ver(juego._se_pisa(p.lerp(juego.claro, 0.05)), "Toda la zona es suelo llano")
		ver(c.martillo.position.y > ui.pantalla().y * 0.8 and c.martillo.position.x > juego._minimapa.position.x + ui.minimapa.x, "El boton, abajo y junto al minimapa")
		c.martillo.pressed.emit()
		ver(menu.get_rect().end.y <= c.martillo.position.y and not menu.get_rect().intersects(ui.panel.get_rect()), "El menu se abre encima del boton")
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
		await pasear(juego, ui.construidos[0])
		await process_frame
		juego.empezar()
		await process_frame
		ver(not c.martillo.visible and not c.informe.visible, "Se ocultan durante la pelea")
		for u: Unidad in get_nodes_in_group("enemigos"):
			ver(u.get_meta("ruta") == ruta, "Se cumple el informe")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
