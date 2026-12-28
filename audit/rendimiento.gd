extends SceneTree
## Lo que nota quien juega: N enemigos en manada por los tres senderos contra el ejercito mas grande que se puede tener (39 tropas),
## a tiempo real, con muertes, efectos, sombras, interfaz y sonido. Por cada muerto entra otro, para que sigan siendo N.
## godot --path . --windowed --resolution 1920x1094 --disable-vsync --audio-driver Dummy -s res://audit/rendimiento.gd -- enemigos=50,100 salida=C:/.../x.json
##   nivel=nivel_nevado  velocidad=3  segundos=10  quita=unidades,sombras,vidas,interfaz,minimapa,figuras,efectos  zoom=1
##   mitad=1   prueba: quien camina lejos de las tropas solo calcula uno de cada dos pasos
var o := {"enemigos": "50,100", "salida": "", "nivel": "nivel_oblicuo", "velocidad": "1", "segundos": "10", "quita": "", "zoom": "1", "mitad": "", "foto": "", "nombre": "", "tope": "", "hz": "", "real": ""}
var juego
var principio: Reloj
var final: Reloj
var resultados := []
var turno := 0

class Reloj extends Node:
	var pasos := 0
	var usec := 0
	var proceso := 0
	var socio: Reloj
	var suma_fisica := 0
	func _process(_d: float) -> void:
		proceso = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		usec = Time.get_ticks_usec()
		pasos += 1
		if socio:
			suma_fisica += usec - socio.usec

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Engine.max_fps = 0
	# tope=2: como mucho dos pasos de pelea por fotograma. hz=30: la pelea se calcula 30 veces por segundo.
	if o.tope:
		Engine.max_physics_steps_per_frame = int(o.tope)
	if o.hz:
		Engine.physics_ticks_per_second = int(o.hz)
	_todo.call_deferred()

func _reloj(p: int) -> Reloj:
	var r := Reloj.new()
	r.process_priority = p
	r.process_physics_priority = p
	root.add_child(r)
	return r

func _todo() -> void:
	principio = _reloj(-1000000)
	final = _reloj(1000000)
	final.socio = principio
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for n: String in o.enemigos.split(","):
		await _caso(int(n))
	quit()

## Lleva a un enemigo por su camino, como si ya hubiera andado esa distancia.
func _adelantar(u: Unidad, cuanto: float) -> void:
	while cuanto > 0 and not u.ruta.is_empty():
		var d := u.position.distance_to(u.ruta[0])
		if d > cuanto:
			u.position = u.position.move_toward(u.ruta[0], cuanto)
			return
		u.position = u.ruta.pop_front()
		cuanto -= d

func _enemigo(i: int, adelanto: float) -> void:
	juego._llegar("triceratops" if i % 7 == 6 else "velocirraptor", i, [0, 1, 2])
	var u: Unidad = juego._unidades.get_child(-1)
	_adelantar(u, adelanto)
	u.activa = true

func _ritmo() -> float:
	var t := Time.get_ticks_usec()
	var x := 0.0
	for i in 400000:
		x += sqrt(i)
	return (Time.get_ticks_usec() - t) / 1000.0

func _caso(n: int) -> void:
	seed(7)
	juego = load("res://juego/%s.tscn" % o.nivel).instantiate()
	root.add_child(juego)
	await process_frame
	# real=1: la oleada 10 tal cual (53 dinosaurios), sin relevos ni tropas inmortales. Solo se adelanta la caminata.
	Unidad.inmortales = o.real == ""
	var panel: Node = juego.get_children().filter(func(h: Node) -> bool: return h.has_method("desplegar_todo"))[0]
	panel.construir_todo()
	panel.mejorar_todo()
	await process_frame
	await process_frame
	var robot = load("res://audit/robot.gd").new(juego, [0, 1, 2, 3, 4], "frente")
	robot.desplegar()
	juego.ui.ronda = 10
	if o.real:
		juego._preparar_oleada()
		for u: Unidad in get_nodes_in_group("enemigos"):
			_adelantar(u, 1500.0)
	else:
		for i in n:
			_enemigo(i, 1500.0)
	juego._lanzar()
	Engine.time_scale = float(o.velocidad)
	var camara = juego.get_node("Camara")
	camara.set_process(false)
	camara.nivel = int(o.zoom)
	camara._encuadrar()
	camara.ir_a(robot.meta())
	for parte: String in o.quita.split(",", false):
		match parte:
			"unidades": juego._unidades.hide()
			"sombras": juego._sombras.hide()
			"vidas": juego._vidas.hide()
			"interfaz": juego.ui.hide(); juego.ui.process_mode = Node.PROCESS_MODE_DISABLED
			"minimapa": juego.get_node("Mini").hide(); juego.get_node("Mini").process_mode = Node.PROCESS_MODE_DISABLED
			"efectos": Efectos.actual.free()
			"figuras":
				juego._sombras.hide(); juego._mundo.hide()
				juego._mundo.process_mode = Node.PROCESS_MODE_DISABLED
				juego._sombras.process_mode = Node.PROCESS_MODE_DISABLED
	var ritmo := _ritmo()
	await _medir(n, 3.0, null)
	var m := {"ms": [], "proceso": [], "cpu": [], "gpu": [], "dibujos": [], "vivos": []}
	var p0 := final.pasos
	var f0 := final.suma_fisica
	var t0 := Time.get_ticks_usec()
	await _medir(n, float(o.segundos), m)
	var t := (Time.get_ticks_usec() - t0) / 1e6
	var pasos := final.pasos - p0
	var orden: Array = m.ms.duplicate()
	orden.sort()
	orden.reverse()
	var peores: Array = orden.slice(0, maxi(1, orden.size() / 100))
	var r := {"nombre": o.nombre, "enemigos": n, "vivos": _media(m.vivos), "nivel": o.nivel, "velocidad": o.velocidad, "quita": o.quita, "mitad": o.mitad,
		"fps": m.ms.size() / t, "ms": _media(m.ms), "peor1_fps": 1000.0 / _media(peores), "peor1_ms": _media(peores), "max_ms": orden[0], "fotogramas": orden.size(),
		"pelea_ms_por_paso": (final.suma_fisica - f0) / 1000.0 / maxi(pasos, 1), "pasos_por_fotograma": pasos / float(m.ms.size()), "pelea_ms": (final.suma_fisica - f0) / 1000.0 / m.ms.size(),
		"proceso_ms": _media(m.proceso), "dibujo_cpu_ms": _media(m.cpu), "gpu_ms": _media(m.gpu), "llamadas": _media(m.dibujos),
		"velocidad_real": pasos / (Engine.physics_ticks_per_second * t), "calidad_efectos": Efectos.actual.calidad if is_instance_valid(Efectos.actual) else -1,
		"ritmo": [ritmo, _ritmo()], "ram_mb": OS.get_static_memory_usage() / 1048576.0, "vram_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"nodos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	resultados.append(r)
	if o.foto:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://audit/capturas/%s_%d.png" % [o.foto, n]))
	print("%-12s %5d enem (%4d vivos) x%s | FPS %6.1f peor1%% %6.1f (%.0f ms) max %.0f ms | pelea %6.2f (%.2f x %.2f pasos) proceso %5.2f dibujo %5.2f gpu %5.2f | llamadas %d | velocidad real %.0f%% | efectos %d | ritmo %.0f-%.0f" % [
		o.nombre if o.nombre else o.quita, n, r.vivos, o.velocidad, r.fps, r.peor1_fps, r.peor1_ms, r.max_ms, r.pelea_ms, r.pelea_ms_por_paso, r.pasos_por_fotograma, r.proceso_ms, r.dibujo_cpu_ms, r.gpu_ms, r.llamadas, r.velocidad_real * 100, r.calidad_efectos, r.ritmo[0], r.ritmo[1]])
	if o.salida:
		FileAccess.open(o.salida, FileAccess.WRITE).store_string(JSON.stringify(resultados, " "))
	Engine.time_scale = 1.0
	juego.free()
	await process_frame
	await process_frame

func _medir(n: int, segundos: float, m: Variant) -> void:
	var fin := Time.get_ticks_msec() + segundos * 1000
	var vp := root.get_viewport_rid()
	var antes := Time.get_ticks_usec()
	while Time.get_ticks_msec() < fin:
		var vivos := get_node_count_in_group("enemigos")
		if o.real and not juego.ui.activa:
			break
		for k in (0 if o.real else mini(n - vivos, 6)):
			_enemigo(k + turno % 3, 1100.0)
			turno += 1
		if o.mitad:
			turno += 1
			var j := 0
			for u: Unidad in get_nodes_in_group("enemigos"):
				j += 1
				u.set_physics_process(not u.ruta.is_empty() and u.position.distance_squared_to(juego.claro) > 90000.0 and (j + turno) % 2 == 0 or u.position.distance_squared_to(juego.claro) <= 90000.0)
		await process_frame
		var ahora := Time.get_ticks_usec()
		if m != null:
			m.ms.append((ahora - antes) / 1000.0)
			m.proceso.append((final.proceso - principio.proceso) / 1000.0)
			m.cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			m.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			m.dibujos.append(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
			m.vivos.append(vivos)
		antes = ahora

func _media(a: Array) -> float:
	return a.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / maxi(1, a.size())
