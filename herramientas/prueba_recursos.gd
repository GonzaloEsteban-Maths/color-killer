extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_recursos.gd

var fallos := 0


func _initialize() -> void:
	_probar.call_deferred()


func comprobar(ok: bool, texto: String) -> void:
	if not ok:
		fallos += 1
		printerr("FALLO: ", texto)


## La fila del menu del poblado que lleva ese nombre, o null.
func fila(juego, nombre: String) -> Button:
	for i in juego.menu._datos.size():
		if juego.menu.visible and juego.menu._datos[i].nombre == nombre:
			return juego.menu._filas[i]
	return null


func probar_cura(juego) -> void:
	var p := Vector2(960, 600)
	var mago := Unidad.crear("hechicero_1", p)
	var herido := Unidad.crear("guerrero_maza_1", p + Vector2(30, 0))
	var grande := Unidad.crear("jinete_mamut_1", p - Vector2(35, 0))
	var rival := Unidad.crear("triceratops", p + Vector2(0, 45))
	for u: Unidad in [mago, herido, grande, rival]:
		juego._unidades.add_child(u)
	mago.vida = 1
	herido.vida = 10
	grande.vida = 20
	var antes := rival.vida
	comprobar(mago._herido() == herido and not mago.puede_atacar_a(rival), "Prioriza la vida restante")
	mago.ordenar(Unidad.Orden.MANTENER)
	mago.activa = true
	for n in 50:
		await process_frame
	comprobar(herido.vida == 25 and grande.vida == 20 and mago.vida == 1 and rival.vida == antes, "Cura individual sin atacar")
	mago.activa = false
	grande.position = p + Vector2(200, 0)
	herido.vida = herido.datos.vida - 1
	mago._curar(herido)
	comprobar(herido.vida == herido.datos.vida and mago._herido() == null, "Respeta alcance y vida maxima")
	for u: Unidad in [mago, herido, grande, rival]:
		u.queue_free()
	await process_frame


func _probar() -> void:
	for mapa in ["oblicuo", "nevado"]:
		print(mapa)
		var juego = load("res://juego/nivel_" + mapa + ".tscn").instantiate()
		root.add_child(juego)
		await process_frame
		await probar_cura(juego)
		var ui = juego.ui
		comprobar(ui.huesos == 0 and ui.carne == 200 and ui.desbloqueadas == [0], "inicio")
		juego._elegir_edificio(juego.hoguera)
		var cartas = juego.cartas
		comprobar(not juego.menu.visible and ui.mirado == juego.hoguera, "La hoguera solo informa")
		cartas.ofrecer(6)
		cartas.opciones[0] = "gorak"      # salen tres al azar: aqui hace falta este
		cartas.elegir("gorak")
		comprobar(ui.carne == 200 and cartas.heroes.has("gorak"), "El héroe llega gratis con su carta")
		comprobar(juego._pega_desplegar(cartas.heroes.gorak, cartas.heroes.gorak.puesto).is_empty() and juego._ordenes.seleccion.is_empty(), "El héroe tiene sitio y no se elige solo")
		var gorak: Escuadron = cartas.heroes.gorak
		cartas.llamar("gorak")
		comprobar(cartas.heroes.gorak == gorak, "Un héroe solo viene una vez")
		juego._cancelar()
		comprobar(not juego.menu.visible and juego._ordenes.seleccion.is_empty(), "Cancelar cierra y suelta")
		juego._abrir_menu(0)
		await process_frame
		comprobar(not juego.menu._filas[0].disabled and juego.menu._filas[1].disabled, "menu del mapa")
		var libres: Array = juego.menu._datos.filter(func(d: Dictionary) -> bool: return not d.has("estado"))
		comprobar(juego.menu._datos.size() == libres.size() + 4 and fila(juego, "Hechiceros").disabled, "Cuatro tropas bloqueadas, detrás de las demás")
		ui.huesos = 500
		for i in range(3, 7):
			juego._construir(i)
		comprobar(ui.construidos.is_empty() and ui.huesos == 500, "Una tropa bloqueada no se construye")
		ui.huesos = 0
		for i in range(1, libres.size()):
			var opcion: Dictionary = libres[i]
			comprobar(libres[i - 1].precio <= opcion.precio and opcion.hacer.get_bound_arguments()[0] == (0 if opcion.que is String else opcion.que), "Chozas por precio y con su accion correcta")
		juego._construir(1)
		comprobar(ui.construidos.is_empty(), "no gastar carne en chozas")
		juego.menu._filas[0].pressed.emit()
		await process_frame
		var choza: Edificio = ui.edificio
		comprobar(choza.indice == 0 and choza.escuadrones.is_empty() and ui.carne == 200, "choza inicial sin tropas")
		fila(juego, "Reclutar").pressed.emit()
		await process_frame
		comprobar(ui.carne == 100 and choza.nivel == 1 and choza.escuadrones[0].desplegado() and juego.menu.visible, "primer grupo, con su puesto")
		comprobar(ui.botones_tropa[0].visible and juego._ordenes.seleccion.is_empty(), "su boton, sin elegir")
		comprobar(choza.coste_nivel() == 125 and fila(juego, "Reclutar").disabled, "El segundo grupo cuesta 125")
		ui.carne += 25
		juego.menu.refrescar()
		fila(juego, "Reclutar").pressed.emit()
		comprobar(choza.coste_nivel() == 150, "El tercero cuesta 150")
		juego._subir_nivel()
		comprobar(choza.nivel == 2 and ui.carne == 0 and fila(juego, "Reclutar").disabled, "sin carne")
		for ronda in [1, 2]:
			juego.empezar()
			comprobar(not juego.menu.visible, "el menu se cierra al empezar")
			juego._elegir_edificio(choza)
			comprobar(not juego.menu.visible and ui.mirado == choza, "en combate la choza solo informa")
			juego._construir(1)
			comprobar(1 not in ui.construidos, "no construir en combate")
			for u in get_nodes_in_group("enemigos"):
				u.recibir_dano(10000)
			await process_frame
			await process_frame
			comprobar(ui.huesos == 100 * ronda and ui.carne == 160 * ronda, "premio por victoria")
			if ronda == 1:
				juego._abrir_menu(1)
				comprobar(not fila(juego, "Lanceros").disabled and fila(juego, "Mamuts").disabled and not fila(juego, "Guerreros"), "lanceros o ahorrar")
		juego._cancelar()
		juego._abrir_menu(1)
		fila(juego, "Arqueros").pressed.emit()
		await process_frame
		comprobar(ui.huesos == 120 and ui.carne == 320 and ui.edificio.nivel == 0, "desbloquear arqueros")
		juego._subir_nivel()
		comprobar(ui.carne == 170 and ui.edificio.nivel == 1, "reclutar arqueros")
		var grupo: Escuadron = ui.edificio.escuadrones[0]
		grupo.caido = true
		juego._ordenes.tocar(grupo, false)
		comprobar(ui.edificio == grupo.campamento and juego.menu.visible, "un caido abre el menu de su choza")
		fila(juego, "Reponer").pressed.emit()
		comprobar(not grupo.caido and ui.carne == 95, "reponer por la mitad")
		ui.carne = 15
		juego._mejorar(0)
		comprobar(ui.carne == 15, "sin carne para mejorar")
		ui.edificio.recibir_dano(10000)
		juego._colocar_aliados()
		await process_frame
		juego._construir(2)
		comprobar(ui.huesos == 120 and ui.edificio.indice == 2 and ui.edificio.nivel == 0, "reconstruir sin desbloquear de nuevo")
		juego.cartas.adquiridas.append("caza")
		juego._premiar_oleadas()
		comprobar(ui.carne == 199 and ui.huesos == 220, "cazadores expertos")
		juego._mejorar(0)
		comprobar(ui.carne == 139 and ui.edificio.mejoras[0] == 1, "mejora con carne")
		# La pareja montada conserva su velocidad y su lanza en los dos mapas.
		ui.huesos += 60
		ui.carne += 120
		cartas.ofrecer(3)
		cartas.opciones[0] = "jinete"
		cartas.elegir("jinete")
		juego._abrir_menu(juego._sitio_para(ui.TIPOS.find(Unidad.JINETE_RAPTOR)))
		await process_frame
		comprobar(not fila(juego, "Mamuts") and not cartas.bloqueada(6) and cartas.bloqueada(4), "Solo se desbloquea la elegida")
		fila(juego, "Jinetes de raptor").pressed.emit()
		await process_frame
		comprobar(ui.huesos == 220 and ui.edificio.has_meta("figura"), "campamento de raptores")
		fila(juego, "Reclutar").pressed.emit()
		await process_frame
		var pareja: Escuadron = ui.edificio.escuadrones[0]
		var jinetes: Array = juego._tropas_de(pareja)
		comprobar(ui.carne == 139 and jinetes.size() == 2, "dos jinetes por 120 de carne")
		for jinete: Unidad in jinetes:
			comprobar(jinete.tipo == Unidad.JINETE_RAPTOR and jinete.has_meta("figura") and jinete.datos.dano == 20 and jinete.vida == 150, "jinete equipado")
		if not jinetes.is_empty():
			var primero: Unidad = jinetes[0]
			var rival: Unidad = juego._enemigo("velocirraptor", primero.position + Vector2(28, 0), [] as Array[Vector2], "")
			var antes := rival.vida
			primero._atacar(rival)
			primero.frame = Unidad.FOTOGRAMA_GOLPE
			comprobar(rival.vida == antes - 20, "la lanza hace 20 de dano al contacto")
			juego._unidades.remove_child(rival)
			rival.queue_free()
		pareja.ganar_experiencia(1800)
		await process_frame
		for jinete: Unidad in jinetes:
			comprobar(jinete.rango == 2 and jinete.datos.velocidad == 5 and not jinete.datos.has("alcance"), "jinete veterano rapido de cuerpo a cuerpo")
		juego.empezar()
		juego._perder()
		await process_frame
		comprobar(ui.huesos == 220 and ui.carne == 139, "sin premio al perder")
		juego.free()
		await process_frame
	print("FALLOS: ", fallos)
	quit(int(fallos > 0))
