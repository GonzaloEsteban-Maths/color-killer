extends SceneTree
## Cuanto cuesta tener un escuadron elegido, con el raton en el mapa, para colocarlo. Escribe el resultado en audit/datos/colocar.json.
var res := {}
func _initialize() -> void:
	Engine.max_fps = 0
	_todo.call_deferred()

func medir(que: String, juego: Node) -> void:
	for i in 5: await process_frame
	var t := Time.get_ticks_usec()
	for i in 20: await process_frame
	res[que] = {"tropas": juego._unidades.get_child_count(), "ms_por_fotograma": (Time.get_ticks_usec() - t) / 20000.0}

func _todo() -> void:
	Sonidos._sonando = 100000
	var juego: Node2D = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	juego.set_process_input(false)
	juego.get_node("Camara").set_process(false)
	var panel: Node = juego.get_children().filter(func(h: Node) -> bool: return h.has_method("desplegar_todo"))[0]
	var robot = load("res://audit/robot.gd").new(juego, [0, 1, 2, 3, 4], "frente")
	for fase: String in ["oleada_1", "todo"]:
		if fase == "oleada_1":
			panel.construir_todo()
		else:
			panel.mejorar_todo()
		for i in 3: await process_frame
		robot.desplegar()
		juego._ordenes.soltar()
		await medir(fase + "_sin_coger", juego)
		juego._raton = Vector2(480, 440)
		juego._ordenes.elegir([juego._escuadrones()[0]])
		await medir(fase + "_cogido", juego)
		juego._ordenes.soltar()
	FileAccess.open("res://audit/datos/colocar.json", FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit()
