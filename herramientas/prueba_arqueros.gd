extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_arqueros.gd

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func _comprobar(bien: bool, mensaje: String) -> void:
	if not bien:
		fallos += 1
		printerr("FALLO: ", mensaje)


func _defensa(juego) -> void:
	var fuego: Edificio = juego.hoguera
	var jefe: Unidad = juego._enemigo("triceratops", juego.claro, [] as Array[Vector2], "cuerno_rojo")
	fuego.activa = true
	for sitio: Vector2 in juego.sitios:
		var contacto: float = juego.RADIOS.campamento + jefe.datos.radio + 2 + Unidad.MARGEN_PELEA
		jefe.position = fuego.position + sitio + sitio.normalized() * contacto
		var antes := fuego.get_child_count()
		fuego._espera = 0
		fuego._physics_process(0.0)
		_comprobar(fuego.get_child_count() == antes + 1, "Defensa exterior " + str(sitio))
		if fuego.get_child_count() > antes:
			fuego.get_child(-1).free()
	fuego.activa = false
	fuego._espera = 0
	juego._unidades.remove_child(jefe)
	jefe.queue_free()


func _probar() -> void:
	var juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	var campamento := Edificio.levantar("campamento", juego.claro, 2)
	campamento.subir_nivel()
	juego.edificios.add_child(campamento)
	var grupo: Escuadron = campamento.escuadrones[0]
	_defensa(juego)
	var salida: Vector2 = juego._terreno.ajustar_salida(Vector2(820, 615))
	_comprobar(juego._terreno.se_pisa(salida) and not juego._en_cima(salida), "Salida de manada junto a la pared")
	# Coger por encima de los pies y soltar a ambos lados de la pared.
	grupo.puesto = Vector2(820, 680)
	var t: Transform2D = juego.get_canvas_transform()
	var agarre := Vector2.UP * 18
	juego._coger(grupo, t * (juego._visto(grupo.puesto) + agarre), -agarre)
	for pies in [Vector2(820, 520), Vector2(820, 680)]:
		var destino: Vector2 = juego._punto_despliegue(t * (juego._visto(pies) + agarre))
		_comprobar(destino.distance_to(pies) < 1, "Arrastre entre alturas " + str(pies))
	juego._soltar()
	juego.ui._informar_escuadron(grupo)
	_comprobar(juego.ui.titulo.text == "Arqueros" and juego.ui._fila_retrato == 2, "Panel de arqueros")
	for p: Vector2 in [Vector2(750, 385), Vector2(1290, 330), Vector2(820, 680), Vector2(1500, 580)]:
		_comprobar(juego._en_cima(p), "Meseta en " + str(p))
		_comprobar(juego._pisado(juego._visto(p)).distance_to(p) < 1, "Raton en " + str(p))
		_comprobar(juego._pega_desplegar(grupo, p) == "", "Despliegue en " + str(p))
	_comprobar(juego._pega_desplegar(grupo, Vector2(720, 45)) != "", "Meseta con bosque")
	_comprobar(juego._pega_desplegar(grupo, Vector2(820, 624)) != "", "Grupo sobre el borde")
	_comprobar(juego._pega_desplegar(grupo, Vector2(820, 520)) == "", "Despliegue en camino")
	for indice in juego.ui.TIPOS.size():
		var tienda := Edificio.levantar("campamento", juego.claro, indice)
		tienda.subir_nivel()
		_comprobar(juego._pega_desplegar(tienda.escuadrones[0], Vector2(820, 680)) == "", juego.ui.NOMBRES[indice])
		tienda.free()
	if not OS.get_cmdline_user_args().has("solo_mapa"):
		grupo.puesto = Vector2(820, 700) # El blanco queda a 190 unidades, justo dentro de las 16 casillas.
		var arquero: Unidad = juego._crear_tropa(grupo, grupo.puesto)
		var rival: Unidad = juego._enemigo("triceratops", Vector2(820, 510), [] as Array[Vector2])
		var vecino: Unidad = juego._enemigo("velocirraptor", Vector2(824, 508), [] as Array[Vector2])
		_comprobar(arquero.tipo == "arquero_1" and arquero.en_meseta, "Arquero en alto")
		_comprobar(rival._rival_mas_cercano() != arquero, "El enemigo no persigue al arquero")
		var vida := rival.vida
		var otra_vida := vecino.vida
		arquero.activa = true
		for i in 65:
			await physics_frame
		var impacto := roundi(arquero.datos.dano * 1.15)
		_comprobar(rival.vida == vida - impacto and vecino.vida == otra_vida, "Flecha desde la meseta sin dano de area")
		_comprobar(arquero.position == grupo.puesto, "Dispara sin bajar")
		rival.position.y = 465
		vecino.position.y = 465
		for i in 100:
			await physics_frame
		_comprobar(arquero.position == grupo.puesto and rival.vida == vida - impacto, "No persigue ni dispara fuera de alcance")
		var guerrero := Unidad.crear("guerrero_maza_1", Vector2(820, 636))
		juego._unidades.add_child(guerrero)
		rival.position.y = 616
		_comprobar(guerrero.en_meseta and rival.terreno.se_pisa(rival.position), "A ambos lados del muro")
		_comprobar(guerrero._rival_mas_cercano() == null, "No golpea a traves de la pared")
		for i in 20:
			rival._andar(Vector2.DOWN * 2)
		_comprobar(not juego._en_cima(rival.position), "El dinosaurio no trepa")
		rival.position = Vector2(820, 520)
		rival._andar(Vector2.DOWN * 300)
		# Puede deslizarse hasta la esquina de la meseta y rodearla.
		var rodea := rival.position.x < 724 or rival.position.x >= 896
		_comprobar((rival.position.y < 632 or rodea) and rival.terreno.se_pisa(rival.position), "Un salto largo no atraviesa la meseta")
		for i in 80:
			arquero._andar(Vector2.UP * 2)
		_comprobar(juego._en_cima(arquero.position), "La pared frena al arquero")
		arquero.activa = false
		for xp in grupo.umbrales.slice(1):
			var dibujos: SpriteFrames = arquero.get_meta("figura").sprite_frames
			grupo.experiencia = xp
			var ruta := "res://disenos/unidades/arquero_%d/" % (grupo.rango() + 1)
			if not ResourceLoader.exists(ruta + "morir.png") or not FileAccess.file_exists(ruta + "datos.json"):
				_comprobar(false, "Falta el modelo de " + ruta)
				continue
			arquero.aplicar_rango()
			await process_frame
			await process_frame
			_comprobar(arquero.rango == grupo.rango(), "Ascenso de arquero")
			_comprobar(arquero.get_meta("figura").sprite_frames != dibujos, "Cambio de aspecto al ascender")
	juego.free()
	await process_frame
	if "solo_selva" in OS.get_cmdline_user_args():
		print("FALLOS: ", fallos)
		quit(int(fallos > 0))
		return
	var nieve = load("res://juego/nivel_nevado.tscn").instantiate()
	root.add_child(nieve)
	await process_frame
	_comprobar(nieve._cimas == null and nieve._terreno != null, "El valle conserva sus rampas")
	_defensa(nieve)
	if not OS.get_cmdline_user_args().has("solo_mapa"):
		var tirador := Unidad.crear("arquero_1", nieve.claro)
		nieve._unidades.add_child(tirador)
		_comprobar(tirador.has_meta("figura") and tirador.terreno == nieve._terreno, "Arquero en el valle")
	nieve.free()
	await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
