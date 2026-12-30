extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_selva.gd
const Manadas := preload("res://juego/manadas_selva.gd")
var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


func _probar() -> void:
	seed(1)
	var juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	for n in range(1, 11):
		for v in 3:
			var total := Vector2i.ZERO
			var jefes := 0
			var caminos := {}
			for fila in Manadas.plan(n, v):
				total += Vector2i(fila.r, fila.g)
				jefes += int(fila.jefe)
				caminos[fila.camino] = true
			var datos: Array = Manadas.GRUPOS[n - 1]
			comprobar(total == Vector2i(datos[0], datos[1]) and caminos.size() == datos[2], "Plan %d/%d" % [n, v])
			comprobar(jefes == int(n == 5), "Cuerno Rojo solo en la quinta")
	juego._construir(0)
	var tienda: Edificio = juego.ui.edificio
	for i in 3:
		tienda.subir_nivel()
	var reserva := tienda.escuadrones[2]
	reserva.ganar_experiencia(599)
	comprobar(reserva.rango() == 0, "Sin ascenso temprano")
	reserva.ganar_experiencia(1)
	comprobar(reserva.rango() == 1, "Intermedio a los 600")
	reserva.ganar_experiencia(1200)
	comprobar(reserva.rango() == 2, "Avanzado a los 1800")
	for id in ["ruk", "gorak", "uma", "zara", "bruk"]:
		var heroe = juego.cartas.HEROE.new()
		var grupo := Escuadron.new(null)
		grupo.puesto = Vector2(1025, 650)
		heroe.preparar(id, grupo, juego.cartas)
		comprobar(heroe.vida == roundi(heroe.FICHAS[id][1] * 0.6) and heroe.datos.dano == roundi(heroe.FICHAS[id][2] * 0.6) and grupo.umbrales[2] == 1800, "Héroe " + id)
		heroe.free()
	juego.manadas.actualizar()
	juego._elegir_edificio(tienda)
	comprobar(juego.menu._datos[0].nombre == "Fuerza" and juego.menu._datos[1].nombre == "Fortaleza", "Especialidad disponible")
	juego.menu._filas[0].pressed.emit()
	juego.manadas.elegir_rama(2)
	comprobar(tienda.rama == 1 and tienda.mejorar_datos(Unidad.TIPOS.guerrero_maza_1).dano == 18, "Ramas excluyentes")
	comprobar(Unidad.TIPOS.lancero_1.alcance == 8, "Alcance de los lanceros")
	var p := Vector2(1025, 650)
	var guerrero: Unidad = juego._crear_tropa(tienda.escuadrones[0], p)
	var rivales: Array[Unidad] = []
	for i in 4:
		var rival: Unidad = juego._enemigo("velocirraptor", p + Vector2(20, i), [] as Array[Vector2])
		rivales.append(rival)
		rival._rival_mas_cercano()
	comprobar(guerrero.sujetos.size() == 1, "Bloqueo individual")
	guerrero.position = p + Vector2.LEFT * 100
	var choza := Edificio.levantar("campamento", juego.claro, 4)
	juego.edificios.add_child(choza)
	choza.subir_nivel()
	var mamut: Unidad = juego._crear_tropa(choza.escuadrones[0], p)
	for rival in rivales:
		rival._rival_mas_cercano()
	comprobar(mamut.sujetos.size() == 3 and mamut.vida == 800 and mamut.datos.has("area"), "Mamut")
	var cuerno: Unidad = juego._enemigo("triceratops", p + Vector2.UP * 55, [] as Array[Vector2], "cuerno_rojo")
	cuerno.datos.multiplicador_embestida = 3
	cuerno._atacar(mamut)
	cuerno.frame = Unidad.FOTOGRAMA_GOLPE
	comprobar(mamut.vida == 775 and cuerno.recarga_embestida == 8.0, "El mamut absorbe el extra de la embestida")
	var arquero := Unidad.crear("arquero_1", p + Vector2.DOWN * 20)
	var lancero := Unidad.crear("lancero_1", p + Vector2.DOWN * 40)
	juego._unidades.add_child(arquero)
	juego._unidades.add_child(lancero)
	var coraza: Unidad = juego._enemigo("triceratops", p, [] as Array[Vector2])
	juego.manadas._variar(coraza, "acorazado")
	arquero._objetivo = coraza
	lancero._objetivo = coraza
	comprobar(arquero._golpear(coraza, 25) == 13, "Armadura contra flechas")
	comprobar(lancero._golpear(coraza, 20) == 35, "Lanza contra triceratops")
	# El coletazo del anquilosaurio alcanza a los que lo rodean, pero no a los de lejos ni a los de una meseta.
	var anqui: Unidad = juego._enemigo("triceratops", p + Vector2(0, 500), [] as Array[Vector2], "anquilosaurio")
	juego.manadas._variar(anqui, "acorazado")
	comprobar(anqui.vida == 400 and not anqui.datos.embiste and anqui.datos.radio == 32.0, "Datos del anquilosaurio")
	var golpeados: Array[Unidad] = []
	for sitio: Vector2 in [Vector2(40, 0), Vector2(-45, 0), Vector2(0, 50), Vector2(150, 0)]:
		var t := Unidad.crear("lancero_1", anqui.position + sitio)
		juego._unidades.add_child(t)
		golpeados.append(t)
	golpeados[2].en_meseta = true
	var entera := golpeados[0].vida
	anqui._objetivo = golpeados[0]
	anqui._coletazo()
	comprobar(golpeados[0].vida == entera - 20 and golpeados[1].vida == entera - 20, "El coletazo da a los de delante y a los de detrás")
	comprobar(golpeados[2].vida == entera and golpeados[3].vida == entera, "El coletazo no llega a la meseta ni lejos")
	# Con queue_free, su dibujo se va a la vez que ellos.
	for t: Unidad in golpeados + ([anqui] as Array[Unidad]):
		t.remove_from_group("aliados")
		t.remove_from_group("enemigos")
		t.queue_free()
	var ptero: Unidad = juego._enemigo("velocirraptor", p + Vector2.DOWN * 65, [] as Array[Vector2], "pterodactilo")
	juego.manadas._variar(ptero, "cazador")
	comprobar(ptero._rival_mas_cercano() == lancero, "Entre tiradores elige al mas cercano")
	var mago := Unidad.crear("hechicero_1", ptero.position + Vector2(5, 0))
	juego._unidades.add_child(mago)
	comprobar(ptero._rival_mas_cercano() == mago, "Tambien prioriza hechiceros")
	mago.remove_from_group("aliados")
	mago.queue_free()
	comprobar(ptero.vida == 100 and ptero.datos.dano == 15, "Vida y ataque del pterodáctilo")
	ptero.position = p + Vector2.LEFT * 240
	guerrero.position = ptero.position
	ptero.bloqueado_por = guerrero
	comprobar(ptero._rival_mas_cercano() == guerrero and ptero.bloqueado_por == null, "Combate cerca sin desviarse hacia tiradores lejanos")
	comprobar(not guerrero._llego_a(ptero) and not guerrero.puede_atacar_a(ptero) and lancero._llego_a(ptero), "En vuelo solo le dan los que disparan")
	arquero.position = Vector2(1025, 875)
	arquero.en_meseta = true
	arquero.terreno = juego._tribu
	arquero.vida = 100000
	ptero.position = p
	lancero.position = p + Vector2.DOWN * 300
	comprobar(ptero._rival_mas_cercano() == arquero, "Prefiere al arquero en la meseta al mamut cercano")
	ptero.puede_correr = true
	ptero.activa = true
	ptero.vida = 100000
	for i in 600:
		await physics_frame
		if arquero.vida < 100000:
			break
	comprobar(arquero.vida < 100000 and ptero.en_meseta and ptero._peleando, "Vuela por encima de la pared y ataca en lo alto")
	guerrero.en_meseta = true
	comprobar(guerrero._llego_a(ptero), "Al bajar a atacar se le puede golpear")
	arquero.remove_from_group("aliados")
	comprobar(ptero._rival_mas_cercano() == lancero, "Sin arqueros, va a por otro tirador")
	lancero.remove_from_group("aliados")
	comprobar(ptero._rival_mas_cercano() == mamut, "Sin tiradores, combate con las tropas cercanas")
	arquero.add_to_group("aliados")
	lancero.add_to_group("aliados")
	# Despejar la zona de los dinosaurios de las pruebas anteriores.
	for anterior: Unidad in get_nodes_in_group("enemigos"):
		anterior.queue_free()
	await process_frame
	# El gallimimus flanquea al lancero y los guerreros lo sujetan.
	mamut.position = p + Vector2.UP * 300
	lancero.position = p + Vector2.DOWN * 250
	guerrero.en_meseta = false
	guerrero.sujetos.clear()
	guerrero.position = p + Vector2(0, 300)
	var galli: Unidad = juego._enemigo("velocirraptor", p, [] as Array[Vector2], "gallimimus")
	juego.manadas._variar(galli, "veloz")
	comprobar(galli.vida == 45 and galli.datos.velocidad > 4 and galli.datos.carrera > 134, "Velocidad y vida del gallimimus")
	comprobar(galli._rival_mas_cercano() == juego.hoguera, "El gallimimus va a por la hoguera")
	lancero.position = p + Vector2(50, 4)
	comprobar(absf(p.direction_to(galli._esquivar(p + Vector2(200, 0))).angle()) > 0.5, "Rodea al lancero")
	lancero.rotation = PI
	comprobar(galli._rival_mas_cercano() == lancero, "Se aparta del camino para atacar al lancero")
	var vida_lancero := lancero.vida
	galli.activa = true
	var lateral := 0.0
	for i in 330:
		await physics_frame
		lateral = maxf(lateral, absf(galli.position.y - lancero.position.y))
		if lancero.vida < vida_lancero:
			break
	comprobar(lateral > 20 and galli.position.x > lancero.position.x and lancero.vida < vida_lancero, "Rodea y muerde por la espalda")
	galli.activa = false
	galli.position = p
	guerrero.position = p + Vector2(20, 0)
	comprobar(galli._rival_mas_cercano() == guerrero and galli.bloqueado_por == guerrero, "El guerrero lo sujeta")
	comprobar(galli._destino(guerrero) == guerrero.position, "Sujeto, pelea con el guerrero")
	guerrero._presa = galli
	galli.position = p + Vector2(400, 0)
	guerrero._destino(null)
	comprobar(guerrero._presa == null, "Nadie lo persigue por todo el mapa")
	galli.queue_free()
	guerrero.position = p + Vector2.LEFT * 100
	juego.manadas.revisar_jefa(galli)
	var demoledor: Unidad = juego._enemigo("triceratops", juego.claro + Vector2.LEFT * 100, [] as Array[Vector2], "paquicefalosaurio")
	juego.manadas._variar(demoledor, "demoledor")
	arquero.position = demoledor.position
	comprobar(demoledor._rival_mas_cercano() is Edificio, "El demoledor prioriza la aldea")
	comprobar(demoledor.vida == 400 and demoledor.datos.radio == 25.0 and demoledor.has_meta("figura"), "Datos del paquicefalosaurio")
	var danos := {}
	for blanco: Unidad in [choza, juego.hoguera, guerrero]:
		var tenia := blanco.vida
		blanco.vida = 1000
		demoledor._objetivo = blanco
		demoledor._golpear(blanco, 25)
		danos[blanco] = 1000 - blanco.vida
		blanco.vida = tenia
	comprobar(danos[choza] == 50 and danos[juego.hoguera] == 25 and danos[guerrero] == 25, "El cabezazo vale doble solo contra las chozas")
	choza.rama = 2
	comprobar(choza.mejorar_datos(Unidad.TIPOS.jinete_mamut_1).vida == 1000, "Fortaleza sobre la vida del mamut")
	juego._colocar_aliados()
	await process_frame
	for n in range(1, 12):
		juego.ui.ronda = n
		juego.manadas.actualizar()
		juego.empezar()
		var enemigos := get_nodes_in_group("enemigos")
		if n == 11:
			comprobar(enemigos.size() == 1, "Sarka llega sola")
			juego._jefe.vida = 5500
			juego.manadas.revisar_jefa(juego._jefe)
			juego._jefe.vida = 2600
			juego.manadas.revisar_jefa(juego._jefe)
			juego.manadas.revisar_jefa(juego._jefe)
			comprobar(get_node_count_in_group("enemigos") == 1 and juego._jefe.datos.variante == "furia", "La furia no duplica los refuerzos")
			break
		for fila in juego.manadas.planes[n]:
			var veloces := 0
			var voladores := 0
			var cuantos := 0
			var retraso := -1.0
			for u: Unidad in enemigos:
				if u.get_meta("ruta") == fila.camino:
					var inicio: Vector2 = juego.rutas[fila.camino][0]
					var avance := inicio.direction_to(juego.rutas[fila.camino][1])
					var lado := u.position - inicio
					comprobar(absf(lado.dot(avance)) < 0.01 and lado.length() <= 44.01, "Salida a lo ancho del camino")
					comprobar(u.demora > retraso and (cuantos != 0 or u.demora == fila.demora), "Salida de uno en uno")
					retraso = u.demora
					cuantos += 1
					veloces += int(u.datos.get("variante", "") == "veloz")
					voladores += int(u.datos.get("variante", "") == "cazador")
			if n in [6, 7, 10]:
				comprobar(veloces == {6: 15, 7: 30, 10: 27}[n] and voladores == {6: 5, 7: 0, 10: 9}[n], "Composicion de la avalancha")
				comprobar(fila.g == 0 and fila.demora == 0 and retraso < 7.2, "Avalancha simultanea y compacta")
			elif n >= 4:
				comprobar(voladores == ceili(fila.r / 3.0) and fila.texto.contains("%d pterodáctilos" % voladores), "Pterodáctilos anunciados y reales")
			comprobar(cuantos == fila.r + fila.g, "Previsión de oleada %d" % n)
		for u: Unidad in enemigos:
			u.recibir_dano(10000)
		await process_frame
		await process_frame
		if n in [3, 6, 9]:
			comprobar(juego.cartas.eleccion.visible, "Pausa de bendición")
			juego.cartas.eleccion.hide()
	juego.free()
	await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
