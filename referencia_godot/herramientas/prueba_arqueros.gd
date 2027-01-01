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


## Entre disparo y disparo saca otra flecha y tensa el arco. Es solo dibujo: el ritmo de ataque no cambia.
func _tensa(arquero: Unidad, rival: Unidad, sitio: Vector2) -> void:
	arquero.position = sitio
	arquero.puesto = sitio
	arquero.ordenar(Unidad.Orden.AUTOMATICA)
	rival.position = sitio + Vector2(0, -150)
	rival.vida = 99999
	arquero.activa = true
	var dibujos := {}
	var tiros: Array[int] = []
	for i in 60 * 7:
		var antes := rival.vida
		await physics_frame
		if rival.vida < antes:
			tiros.append(i)
		var f: AnimatedSprite2D = arquero.get_meta("figura")
		if f.animation.begins_with("tensar"):
			dibujos[f.frame] = true
	arquero.activa = false
	_comprobar(dibujos.size() == 3, "Tensa el arco con rango %d: %s" % [arquero.rango, dibujos.keys()])
	_comprobar(tiros.size() > 2 and absf((tiros[-1] - tiros[-2]) / 60.0 - arquero.datos.pausa) < 0.05, "Tensar no cambia el ritmo con rango %d: %s" % [arquero.rango, tiros])


## Cada meseta despejada tiene una rampa: la tribu sube y baja andando, y los dinosaurios no.
func _rampas(juego, arquero: Unidad, rival: Unidad) -> void:
	arquero.prisa = 1.0
	for par: Array in [[Vector2(938, 481), Vector2(470, 595)], [Vector2(1612, 412), Vector2(1375, 462)],
			[Vector2(1025, 850), Vector2(812, 830)], [Vector2(1875, 725), Vector2(1470, 875)]]:
		var arriba: Vector2 = par[0]
		var abajo: Vector2 = par[1]
		_comprobar(not juego._en_cima(abajo) and juego._tribu.se_pisa(abajo), "Pie de la rampa " + str(abajo))
		_comprobar(not juego._terreno.alcanzable(abajo, arriba), "Los dinosaurios no suben a " + str(arriba))
		rival.position = abajo
		for i in 100:
			rival._andar(Vector2.RIGHT * 2)
		_comprobar(not juego._en_cima(rival.position), "La rampa frena al dinosaurio " + str(abajo))
		rival.position = Vector2(100, 100)
		arquero.position = abajo
		for meta: Vector2 in [arriba, abajo]:
			arquero.ordenar(Unidad.Orden.MOVER, meta)
			var salto := 0.0
			var pisa := false
			for i in 1200:
				var antes: float = juego._subida(arquero.position)
				await physics_frame
				salto = maxf(salto, absf(juego._subida(arquero.position) - antes))
				pisa = pisa or juego._en_rampa(arquero.position)
				if arquero.position.distance_to(meta) <= 7:
					break
			_comprobar(arquero.position.distance_to(meta) <= 7 and pisa, "Llega andando por la rampa a " + str(meta))
			_comprobar(salto <= 9, "Sin saltos de altura hacia %s: %d" % [meta, salto])
			_comprobar(arquero.en_meseta == (meta == arriba), "Sabe si esta en alto en " + str(meta))


func _probar() -> void:
	var juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	var campamento := Edificio.levantar("campamento", juego.claro, 2)
	campamento.subir_nivel()
	juego.edificios.add_child(campamento)
	var grupo: Escuadron = campamento.escuadrones[0]
	_defensa(juego)
	var salida: Vector2 = juego._terreno.ajustar_salida(Vector2(1025, 769))
	_comprobar(juego._terreno.se_pisa(salida) and not juego._en_cima(salida), "Salida de manada junto a la pared")
	# Colocar con el clic derecho a ambos lados de la pared.
	juego._ordenes.elegir([grupo])
	for pies in [Vector2(1025, 650), Vector2(1025, 850)]:
		juego._ordenes._colocar(pies)
		_comprobar(grupo.puesto.distance_to(pies) < 1, "Colocar entre alturas " + str(pies))
	juego._ordenes.soltar()
	for u: Unidad in juego._unidades.get_children():
		juego._unidades.remove_child(u)
		u.queue_free()
	juego.ui._informar_escuadron(grupo)
	_comprobar(juego.ui.titulo.text == "Arqueros" and juego.ui._fila_retrato == 2, "Panel de arqueros")
	for p: Vector2 in [Vector2(938, 481), Vector2(1612, 412), Vector2(1025, 850), Vector2(1875, 725)]:
		_comprobar(juego._en_cima(p), "Meseta en " + str(p))
		_comprobar(juego._pisado(juego._visto(p)).distance_to(p) < 1, "Raton en " + str(p))
		_comprobar(juego._pega_desplegar(grupo, p) == "", "Despliegue en " + str(p))
	_comprobar(juego._pega_desplegar(grupo, Vector2(900, 56)) != "", "Meseta con bosque")
	_comprobar(juego._pega_desplegar(grupo, Vector2(1025, 780)) != "", "Grupo sobre el borde")
	_comprobar(juego._pega_desplegar(grupo, Vector2(1025, 650)) == "", "Despliegue en camino")
	for indice in juego.ui.TIPOS.size():
		var tienda := Edificio.levantar("campamento", juego.claro, indice)
		tienda.subir_nivel()
		_comprobar(juego._pega_desplegar(tienda.escuadrones[0], Vector2(1025, 850)) == "", juego.ui.NOMBRES[indice])
		tienda.free()
	if not OS.get_cmdline_user_args().has("solo_mapa"):
		grupo.puesto = Vector2(1025, 875) # El blanco queda a 190 unidades, justo dentro de las 16 casillas.
		var arquero: Unidad = juego._crear_tropa(grupo, grupo.puesto)
		var rival: Unidad = juego._enemigo("triceratops", Vector2(1025, 685), [] as Array[Vector2])
		var vecino: Unidad = juego._enemigo("velocirraptor", Vector2(1029, 683), [] as Array[Vector2])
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
		rival.position.y = 640
		vecino.position.y = 640
		for i in 100:
			await physics_frame
		_comprobar(arquero.position == grupo.puesto and rival.vida == vida - impacto, "No persigue ni dispara fuera de alcance")
		var guerrero := Unidad.crear("guerrero_maza_1", Vector2(1025, 792))
		juego._unidades.add_child(guerrero)
		rival.position.y = 772
		_comprobar(guerrero.en_meseta and rival.terreno.se_pisa(rival.position), "A ambos lados del muro")
		_comprobar(guerrero._rival_mas_cercano() == null, "No golpea a traves de la pared")
		for i in 20:
			rival._andar(Vector2.DOWN * 2)
		_comprobar(not juego._en_cima(rival.position), "El dinosaurio no trepa")
		rival.position = Vector2(1025, 650)
		rival._andar(Vector2.DOWN * 300)
		# Puede deslizarse hasta la esquina de la meseta y rodearla.
		var rodea := rival.position.x < 905 or rival.position.x >= 1120
		_comprobar((rival.position.y < 788 or rodea) and rival.terreno.se_pisa(rival.position), "Un salto largo no atraviesa la meseta")
		for i in 80:
			arquero._andar(Vector2.UP * 2)
		_comprobar(juego._en_cima(arquero.position), "La pared frena al arquero")
		rival.position = Vector2(100, 100)
		vecino.position = Vector2(100, 160)
		await _rampas(juego, arquero, rival)
		arquero.activa = false
		await _tensa(arquero, rival, grupo.puesto)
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
			await _tensa(arquero, rival, grupo.puesto)
	juego.free()
	await process_frame
	if "solo_selva" in OS.get_cmdline_user_args():
		print("FALLOS: ", fallos)
		quit(int(fallos > 0))
		return
	var nieve = load("res://juego/nivel_nevado.tscn").instantiate()
	root.add_child(nieve)
	await process_frame
	_comprobar(nieve._tribu == null and nieve._terreno != null, "El valle conserva sus rampas")
	_defensa(nieve)
	if not OS.get_cmdline_user_args().has("solo_mapa"):
		var tirador := Unidad.crear("arquero_1", nieve.claro)
		nieve._unidades.add_child(tirador)
		_comprobar(tirador.datos.dano == 22 and tirador.datos.pausa == 1.7, "Dano y pausa base del arquero")
		_comprobar(tirador.has_meta("figura") and tirador.terreno == nieve._terreno, "Arquero en el valle")
	nieve.free()
	await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
