extends SceneTree
## Capturas del juego de verdad, con las tropas que un jugador podria pagar. No cambia nada.
## godot --path . --audio-driver Dummy --fixed-fps 60 --disable-vsync -s res://audit/capturas.gd -- que=menu|partida|nieve|volcan
const Robot := preload("res://audit/robot.gd")
const FUERA := "res://audit/capturas/"
var que := "menu"
var juego

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("que="):
			que = a.get_slice("=", 1)
	_todo.call_deferred()

func foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	i.save_png(ProjectSettings.globalize_path(FUERA + nombre + ".png"))
	print(nombre, " ", i.get_size(), " ventana ", root.size)

func esperar(n: int) -> void:
	for i in n:
		await process_frame

func abrir(escena: String) -> void:
	seed(3)
	juego = load("res://juego/%s.tscn" % escena).instantiate()
	root.add_child(juego)
	await esperar(30)

func _todo() -> void:
	Sonidos._sonando = 100000
	await esperar(5)
	match que:
		"menu":
			var m: Node = load("res://juego/menu.tscn").instantiate()
			root.add_child(m)
			await esperar(60)
			await foto("01_menu")
			m._ir_a(m.PARED_NIVELES)
			await esperar(60)
			await foto("02_niveles")
		"partida": await partida("nivel_oblicuo", "")
		"nieve": await partida("nivel_nevado", "nieve_")
		"volcan":
			await abrir("prueba")
			Niveles.elegido = 2
			juego.free()
			await abrir("prueba")
			await foto("volcan_inicio")
	quit()

func pelea(camara: Camera2D, segundos_tras: float) -> void:
	juego.empezar()
	var t := 0
	while juego.ui.activa and t < 60 * 120:
		await process_frame
		t += 1
		if get_nodes_in_group("enemigos").any(func(u: Unidad) -> bool: return u._peleando):
			break
	await esperar(int(segundos_tras * 60))

func acabar() -> void:
	for u: Unidad in get_nodes_in_group("enemigos"):
		u.recibir_dano(1e6)
	await esperar(80)

func partida(escena: String, pre: String) -> void:
	await abrir(escena)
	var camara: Camera2D = juego.get_node("Camara")
	await foto(pre + "03_inicio")
	juego._abrir_menu(0)
	await esperar(5)
	await foto(pre + "04_menu_construir")
	juego._cancelar()
	var r := Robot.new(juego, [0, 1, 2, 3, 4], "frente")
	r.comprar()
	r.desplegar()
	for e: Edificio in juego.edificios.get_children():
		if e.indice == 0:
			juego._elegir_edificio(e)
	juego.ui.ver_mejoras = true
	juego.ui.carne = 300
	juego.ui.actualizar("Coloca o mejora sus tropas")
	await esperar(5)
	await foto(pre + "05_panel_campamento")
	var centro: Vector2 = r.meta()
	for ronda: int in [1, 5, 10]:
		juego.ui.ronda = ronda
		juego.ui.huesos += {1: 0, 5: 160, 10: 200}[ronda]
		juego.ui.carne += {1: 0, 5: 480, 10: 600}[ronda]
		r.comprar()
		r.desplegar()
		await esperar(3)
		juego.empezar()
		await esperar(60 * 20)
		if ronda == 5:
			await foto(pre + "06_oleada5_espera_20s")
			for u: Unidad in get_nodes_in_group("enemigos"):
				if u.tipo == "velocirraptor":
					camara.ir_a(u.position)
					break
			await esperar(5)
			await foto(pre + "07_oleada5_manada")
			camara.ir_a(centro)
		var t := 0
		while juego.ui.activa and t < 60 * 90 and not get_nodes_in_group("enemigos").any(func(u: Unidad) -> bool: return u._peleando):
			await process_frame
			t += 1
		await esperar(90)
		var foco := Vector2.ZERO
		var n := 0
		for u: Unidad in get_nodes_in_group("enemigos"):
			if u._peleando:
				foco += u.position
				n += 1
		if n:
			camara.ir_a(foco / n)
		await esperar(3)
		if ronda > 1:
			for z: int in ([0, 1, 2] if ronda == 10 else [0, 2]):
				camara.nivel = z
				camara._encuadrar()
				if n:
					camara.ir_a(foco / n)
				await esperar(2)
				await foto(pre + "%s_oleada%d_zoom%d" % ["09" if ronda == 10 else "08", ronda, z])
			camara.nivel = 0
			camara._encuadrar()
			camara.ir_a(centro)
		await acabar()
		if juego.cartas.eleccion.visible:
			if ronda == 5:
				await foto(pre + "10_bendicion")
			juego.cartas.elegir(juego.cartas.opciones[0])
			await esperar(5)
	# Derrota y victoria con las funciones del juego
	juego.ui.ronda = 11
	juego.empezar()
	await esperar(60 * 20)
	for u: Unidad in get_nodes_in_group("enemigos"):
		camara.ir_a(u.position)
	await esperar(3)
	await foto(pre + "11_jefa")
	juego.hoguera.recibir_dano(1e6)
	camara.ir_a(juego.claro)
	await esperar(30)
	await foto(pre + "12_derrota")
	juego.free()
	await abrir(escena)
	juego.ui.ronda = 11
	juego.empezar()
	await esperar(10)
	await acabar()
	await foto(pre + "13_victoria")
