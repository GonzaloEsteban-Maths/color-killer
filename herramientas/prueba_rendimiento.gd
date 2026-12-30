extends SceneTree
## Mide lo que aguanta el juego con muchas unidades a la vez. No forma parte del juego.
## godot --path . --windowed --resolution 1440x810 --disable-vsync --fixed-fps 60 --audio-driver Dummy
##       -s res://herramientas/prueba_rendimiento.gd -- casos=basica,grande veces=3 salida=C:/ruta/resultado.json
## Con --fixed-fps cada fotograma hace siempre un paso de pelea: dos medidas con la misma semilla son la misma batalla.
## "ritmo" son los milisegundos de una cuenta fija: dice lo rapido que va el ordenador en ese momento. Un portatil cambia
## solo de velocidad, asi que solo se comparan medidas con un ritmo parecido, hechas seguidas y alternando antes y despues.
## Sin --fixed-fps se mide a tiempo real. Otras opciones:
##   nivel=nivel_nevado   otro mapa (por defecto nivel_oblicuo, la selva)
##   sin=vidas,figuras,interfaz,minimapa,fisica,agua,humo   apaga partes, para saber cuanto cuesta cada una
##                        (humo: tambien el pterosaurio, que lo dibuja el mismo nodo)
##   efectos=no           sin el gestor de efectos
##   quita=disparo        sin los efectos de ese aviso: golpe, herida, muerte, disparo o llegada
##   quita=golpe/jinete_raptor_1   ese aviso, solo de esa unidad
##   tropas=jinete_raptor_1   que tropas pelean, en vez de las del caso (varias, separadas por comas)
##   sangre=no            sin la sangre de las muertes
##   efectos=relleno      cuadrados blancos inventados en cada golpe, disparo y muerte, para medir el gestor a tope
##   calidad=auto         deja que la calidad baje sola (por defecto, fija al maximo, para comparar lo mismo)
##   sonido=1             deja sonar la pelea (por defecto callada, para que el azar sea siempre el mismo)
##   fotogramas=90       mide menos, para los casos que van muy lentos (90 es una ronda entera de ataques)
##   foto=1               guarda una captura de cada caso junto al resultado

const PASO := 26.0
var calentamiento := 90
var medidos := 300
## Se corta el caso si tarda mas que esto, y ya no se hacen los siguientes, que son mas pesados.
const TOPE_SEGUNDOS := 60.0
const TOPE_MEMORIA := 4_000_000_000
const TODOS := ["guerrero_maza_1", "lancero_1", "guerrero_maza_1", "arquero_1", "guerrero_maza_1",
	"hechicero_1", "guerrero_maza_1", "lancero_1", "jinete_mamut_1"]
const FIERAS := ["velocirraptor", "velocirraptor", "velocirraptor", "velocirraptor", "velocirraptor", "velocirraptor", "triceratops"]
## Unidades, tropas que se usan y cosas especiales. muros: 300 dinosaurios contra los tres senderos de la selva cerrados con murallas; abierto: los mismos, sin murallas.
const CASOS := {
	"vacia": [0, TODOS], "basica": [100, TODOS], "media": [250, TODOS], "grande": [500, TODOS],
	"muertes": [500, TODOS, "muertes"], "magica": [500, ["hechicero_1"]],
	"proyectiles": [1000, ["lancero_1", "arquero_1"]],
	"masiva": [1000, TODOS], "extrema": [2000, TODOS],
	"real": [0, TODOS, "real"], "muros": [300, TODOS, "muros"], "abierto": [300, TODOS, "abierto"], "resistencia": [150, TODOS, "resistencia"],
}

const RELLENO := {
	"golpe": {"cantidad": 6, "prioridad": Efectos.ALTA, "grupo": "impacto", "dura": [0.3, 0.6], "alto": 10.0, "abanico": 1.5, "gravedad": 90.0},
	"muerte": {"cantidad": 12, "prioridad": Efectos.MEDIA, "grupo": "muerte", "dura": [0.4, 0.6], "agrupa": 48.0, "tamano": [3, 1]},
	"mancha": {"cantidad": 1, "prioridad": Efectos.BAJA, "suelo": true, "dura": [3, 10], "velocidad": [0, 0], "tamano": [10, 10]},
}

var opciones := {"casos": "basica", "veces": "1", "nivel": "nivel_oblicuo", "sin": "", "salida": "", "sonido": "", "foto": "", "efectos": "", "calidad": "", "minutos": "10", "fotogramas": "300"}
var juego: Node2D
var principio: Reloj
var final: Reloj
var resultados: Array[Dictionary] = []
var cortado := false


## Uno va el primero y otro el ultimo: entre los dos esta lo que tarda el codigo del juego.
class Reloj extends Node:
	var pasos := 0
	var proceso := 0
	var fisica := 0
	func _process(_d: float) -> void:
		proceso = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		fisica = Time.get_ticks_usec()
		pasos += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opciones[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Engine.max_fps = 0
	medidos = int(opciones.fotogramas)
	calentamiento = mini(90, medidos)
	_todo.call_deferred()


func _todo() -> void:
	principio = _reloj(-1000000)
	final = _reloj(1000000)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for caso: String in opciones.casos.split(","):
		for vez in int(opciones.veces):
			await _caso(caso, vez)
			if cortado:
				break
		if cortado:
			print("CORTADO en %s: no se hacen los casos siguientes" % caso)
			break
	quit()


func _guardar() -> void:
	if opciones.salida:
		FileAccess.open(opciones.salida, FileAccess.WRITE).store_string(JSON.stringify({
			"opciones": opciones, "godot": Engine.get_version_info().string, "grafica": RenderingServer.get_video_adapter_name(),
			"procesador": OS.get_processor_name(), "ventana": str(root.size), "con_cargador": OS.execute("powershell", ["-NoProfile", "-Command", "Add-Type -AssemblyName System.Windows.Forms; exit [int]([System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus -eq \"Online\")"]) == 1, "resultados": resultados}, "\t"))


func _reloj(turno: int) -> Reloj:
	var r := Reloj.new()
	r.process_priority = turno
	r.process_physics_priority = turno
	root.add_child(r)
	return r


func _abrir(caso: String) -> void:
	seed(7)
	Sonidos._sonando = 0 if opciones.sonido else 100000
	juego = load("res://juego/%s.tscn" % opciones.nivel).instantiate()
	root.add_child(juego)
	Efectos.automatica = opciones.calidad == "auto"
	Efectos.eventos = Efectos.AVISOS.duplicate()
	var quita: String = opciones.get("quita", "")
	if "/" in quita:
		var aviso := quita.get_slice("/", 0)
		Efectos.eventos[aviso] = Efectos.eventos[aviso].duplicate()
		Efectos.eventos[aviso].erase(quita.get_slice("/", 1))
	else:
		Efectos.eventos.erase(quita)
	Efectos.sangre = opciones.get("sangre", "") != "no"
	if opciones.efectos == "no" and Efectos.actual:
		Efectos.actual.free()
	elif opciones.efectos == "relleno":
		Efectos.tipos = RELLENO
		Efectos.eventos = {"golpe": {"todos": ["golpe"]}, "disparo": {"todos": ["golpe"]}, "llegada": {"todos": ["golpe"]}, "muerte": {"todos": ["muerte", "mancha"]}}
	juego.hoguera.datos = juego.hoguera.datos.duplicate()
	if caso != "real":
		juego.hoguera.datos.vida = 1e9
		juego.hoguera.vida = 1e9
	var camara: Camera2D = juego.get_node("Camara")
	camara.set_process(false)
	if "nivel" in camara:
		camara.nivel = camara.NIVEL_INICIAL
		camara._encuadrar()
		camara.ir_a(juego.claro if caso == "real" else _centro())


## Donde se pelea: en medio del mapa, para que quepan todas en la pantalla. Con paredes, junto al poblado.
func _centro() -> Vector2:
	return juego.claro if juego.get("_terreno") else juego.limites().get_center()


func _sitio(i: int, total: int) -> Vector2:
	var columnas := ceili(sqrt(total * 16.0 / 9.0))
	var filas := ceili(total / float(columnas))
	var p := Vector2(i % columnas - (columnas - 1) / 2.0, i / columnas - (filas - 1) / 2.0) * PASO
	return _centro() + p


## Tropas y dinosaurios mezclados, para que pelee el mayor numero posible desde el principio. Nadie muere de un golpe.
func _poner(i: int, total: int, tropas: Array, inmortal := true) -> Unidad:
	var u: Unidad
	if (i + i / ceili(sqrt(total * 16.0 / 9.0))) % 2:
		u = juego._enemigo(FIERAS[i / 2 % FIERAS.size()], _sitio(i, total), [] as Array[Vector2])
	else:
		u = Unidad.crear(tropas[i / 2 % tropas.size()], _sitio(i, total))
		juego._unidades.add_child(u)
	if inmortal:
		u.datos = u.datos.duplicate()
		u.datos.vida = 100000000
		u.vida = u.datos.vida - 1
	return u


func _apagar() -> void:
	for parte: String in opciones.sin.split(",", false):
		match parte:
			"vidas": juego._vidas.hide()
			"interfaz": juego.ui.hide(); juego.ui.process_mode = Node.PROCESS_MODE_DISABLED
			"minimapa": juego.get_node("Mini").hide(); juego.get_node("Mini").process_mode = Node.PROCESS_MODE_DISABLED
			"figuras":
				juego._sombras.hide()
				juego._mundo.hide()
				for f: Node in juego._mundo.get_children() + juego._sombras.get_children():
					f.process_mode = Node.PROCESS_MODE_DISABLED
			"sombras": juego._sombras.hide()
			"agua": juego.get_node("Mapa").material = null
			"humo": juego.get_node("VidaMapa").hide(); juego.get_node("VidaMapa").process_mode = Node.PROCESS_MODE_DISABLED
			"fisica":
				for u: Node in juego._unidades.get_children():
					u.set_physics_process(false)


func _caso(caso: String, vez: int) -> void:
	var especial: String = CASOS[caso][2] if CASOS[caso].size() > 2 else ""
	_abrir(caso)
	await process_frame
	var total: int = CASOS[caso][0]
	if especial == "real":
		total = await _oleada_real()
	elif especial in ["muros", "abierto"]:
		_manada(total, especial == "muros")
		juego._lanzar()
	else:
		for i in total:
			_poner(i, total, opciones.tropas.split(",") if opciones.has("tropas") else CASOS[caso][1], especial != "resistencia")
		# Uno aparte que nunca muere, para que la oleada no se acabe.
		var testigo: Unidad = juego._enemigo("velocirraptor", juego.limites().end + Vector2(900, 900), [] as Array[Vector2])
		testigo.datos = testigo.datos.duplicate()
		testigo.datos.velocidad = 0.01
		testigo.datos.vida = 1000000000
		testigo.vida = 1e9
		juego._lanzar()
	_apagar()
	if especial != "real":
		for i in calentamiento:
			await process_frame
	var tope := medidos
	if especial == "real":
		tope = 60 * 180
	elif especial == "resistencia":
		tope = int(float(opciones.minutos) * 3600)
	var ritmo := _ritmo()
	var m := {"ms": [], "fisica": [], "proceso": [], "pasos": [], "cpu_dibujo": [], "gpu": [], "dibujos": [], "vivos": [], "particulas": [0]}
	var disparos := 0
	var muestras: Array = []
	var empieza := Time.get_ticks_msec()
	var antes := Time.get_ticks_usec()
	var vp := root.get_viewport_rid()
	var n := 0
	while n < tope and juego.ui.activa:
		if especial == "muertes" and n == 60:
			for u: Unidad in get_nodes_in_group("enemigos") + get_nodes_in_group("aliados"):
				if not u is Edificio and u.vida < 5e8:
					u.recibir_dano(u.vida)
		if especial == "resistencia":
			_reponer(total)
		var pasos := principio.pasos
		var t_fisica := 0
		var a_fis := principio.fisica
		await process_frame
		# process_frame suena despues de la fisica y antes de los _process de este fotograma:
		# lo de proceso es del fotograma anterior.
		var ahora := Time.get_ticks_usec()
		if principio.fisica != a_fis:
			t_fisica = final.fisica - principio.fisica
		m.ms.append((ahora - antes) / 1000.0)
		antes = ahora
		m.fisica.append(t_fisica / 1000.0)
		m.pasos.append(principio.pasos - pasos)
		m.proceso.append((final.proceso - principio.proceso) / 1000.0)
		m.cpu_dibujo.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		m.gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		if n % 7 == 0:
			m.dibujos.append(maxf(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)))
			if Efectos.actual:
				m.particulas.append(Efectos.actual.vivas())
			m.vivos.append(get_node_count_in_group("enemigos") + get_node_count_in_group("aliados"))
			disparos = maxi(disparos, juego.get_children().filter(func(h: Node) -> bool: return h is Sprite2D).size() - 1)
			if Time.get_ticks_msec() - empieza > TOPE_SEGUNDOS * 1000 * (15 if tope > medidos else 1) or OS.get_static_memory_usage() > TOPE_MEMORIA:
				cortado = true
				break
		if tope > medidos and n % 1800 == 0:
			muestras.append({"fotograma": n, "ram_mb": OS.get_static_memory_usage() / 1048576.0,
				"objetos": Performance.get_monitor(Performance.OBJECT_COUNT), "nodos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				"huerfanos": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)})
		if especial == "resistencia" and n % 3600 == 3599:
			# Las listas de medidas no deben crecer: pareceria una fuga del juego.
			for clave: String in m:
				m[clave] = m[clave].slice(-1800)
		n += 1
	if opciones.foto and vez == 0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(opciones.salida.get_basename() + "_" + caso + ".png")
	var r := _resumir(caso, vez, total, m)
	r.disparos_max = disparos
	r.particulas_max = m.particulas.max()
	r.efectos_descartados = Efectos.actual.descartados if Efectos.actual else 0
	r.efectos_calidad = Efectos.actual.calidad if Efectos.actual else -1
	r.ritmo = [ritmo, _ritmo()]
	r.ram_mb = OS.get_static_memory_usage() / 1048576.0
	r.vram_mb = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	r.objetos = Performance.get_monitor(Performance.OBJECT_COUNT)
	r.nodos = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	if especial == "muertes":
		r.ms_al_morir = m.ms.slice(58, 66)
		r.antes_de_morir = _media(m.ms.slice(0, 58))
	if total >= 500 and especial == "":
		r.fisica_por_fotograma = m.fisica.slice(0, 36)
	if muestras:
		r.muestras = muestras
	if vez == 0 and total and especial == "":
		r.piezas_ms = _piezas()
	juego.free()
	await process_frame
	await process_frame
	r.nodos_al_cerrar = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	r.huerfanos_al_cerrar = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	resultados.append(r)
	_guardar()
	print("%-12s #%d %5d uds | ms media %7.2f p99 %7.2f max %7.2f | FPS %6.1f 1%%low %6.1f 0,1%%low %6.1f min %6.1f | pelea %7.2f proceso %6.2f dibujo-cpu %5.2f gpu %5.2f | dibujos %5d disparos %4d | RAM %.0f VRAM %.0f objetos %d | particulas %d descartados %d calidad %d | ritmo %.0f-%.0f%s" % [
		caso, vez + 1, total, r.ms, r.ms_p99, r.ms_max, r.fps, r.low1, r.low01, r.fps_min, r.fisica, r.proceso, r.cpu_dibujo, r.gpu, r.dibujos, disparos, r.ram_mb, r.vram_mb, r.objetos, r.particulas_max, r.efectos_descartados, r.efectos_calidad, r.ritmo[0], r.ritmo[1],
		"  " + str(r.piezas_ms) if r.has("piezas_ms") else ""])


## Lo que cuestan por fotograma dos trabajos de la pelea, medidos sueltos.
func _piezas() -> Dictionary:
	var us: Array = juego._unidades.get_children()
	var t := Time.get_ticks_usec()
	for u: Unidad in us:
		u._rival_mas_cercano()
	var rival := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for u: Unidad in us:
		u.mov._buscar_cerca()
	return {"buscar_rival": rival / 1000.0 / (Unidad.REPASO_RIVAL * 60), "buscar_cercanas": (Time.get_ticks_usec() - t) / 1000.0}


## Todo construido, mejorado y desplegado contra la oleada con mas dinosaurios de ese nivel.
func _oleada_real() -> int:
	var panel: Node = juego.get_children().filter(func(h: Node) -> bool: return h.has_method("desplegar_todo"))[0]
	# No hay sitio para todas las chozas: las de las tropas pedidas van primero.
	for tropa: String in opciones.get("tropas", "").split(",", false):
		var i: int = juego.ui.TIPOS.find(tropa)
		juego.cartas.desbloquear(i)
		juego.ui.huesos += juego.ui.precio_choza(i)
		juego._construir(i, juego._sitio_para(i))
		juego.ui.carne += Edificio.CARNE_GRUPO[i]
	panel.construir_todo()
	panel.mejorar_todo()
	for i in 3:
		await process_frame
	# Lo mas cerca posible del poblado, para que peleen todas. El boton del panel las deja lejos en los mapas nuevos.
	var puntos: Array[Vector2] = []
	for x in range(-600, 601, 20):
		for y in range(-600, 601, 20):
			puntos.append(juego.claro + Vector2(x, y))
	puntos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(juego.claro) < b.distance_squared_to(juego.claro))
	for e: Escuadron in juego._escuadrones():
		for p in puntos:
			if juego._pega_desplegar(e, p).is_empty():
				juego._llevar_grupo(e, p)
				break
	juego.ui.ronda = 14 if juego.ui.rondas > 11 else 10
	await process_frame
	juego.empezar()
	return get_node_count_in_group("enemigos") + get_node_count_in_group("aliados")


## Los dinosaurios buscan camino a la vez. Las murallas no caen, para medir siempre lo mismo.
func _manada(total: int, cerrado: bool) -> void:
	if cerrado:
		juego.ui.madera = 100000
		var sitios: Array[Vector2] = []
		var y := 0.0
		while y < juego._tamano.y:
			var cabe: bool = juego.obras.pega(Vector2(996, y)).is_empty()
			if cabe:
				sitios.append(Vector2(996, y))
			y += juego.obras.LADO if cabe else juego.obras.REJA
		for t: Dictionary in juego.obras.partir(sitios):
			juego.obras._levantar(t.tipo, t.sitio, t.vertical, t.largo)
		juego.obras.juntar()
		for e: Edificio in juego.edificios.get_children():
			e.vida = 1e9
	for i in total:
		var ruta: Array[Vector2] = []
		ruta.assign(juego.rutas[i % 3].filter(func(p: Vector2) -> bool: return p.x < 1100))
		var u: Unidad = juego._enemigo(FIERAS[i % FIERAS.size()], juego._terreno.ajustar_salida(ruta[0] + Vector2(i / 3 % 12 * 22, (i / 36 - 4) * 16)), ruta)
		u.activa = true


## En la prueba larga, por cada caida entra otra.
func _reponer(total: int) -> void:
	var faltan: int = total - juego._unidades.get_child_count() + 1
	for k in mini(faltan, 5):
		var u := _poner(randi() % total, total, TODOS, false)
		u.activa = true


## Una cuenta siempre igual, antes y despues de cada caso.
func _ritmo() -> float:
	var t := Time.get_ticks_usec()
	var x := 0.0
	for i in 400000:
		x += sqrt(i)
	return (Time.get_ticks_usec() - t) / 1000.0


func _media(a: Array) -> float:
	return a.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / maxi(1, a.size())


func _resumir(caso: String, vez: int, total: int, m: Dictionary) -> Dictionary:
	var orden: Array = m.ms.duplicate()
	orden.sort()
	orden.reverse()
	var ms := _media(m.ms)
	return {"caso": caso, "vez": vez + 1, "unidades": total, "fotogramas": orden.size(), "ms": ms, "fps": 1000.0 / ms,
		"ms_p99": orden[orden.size() / 100], "ms_max": orden[0], "fps_min": 1000.0 / orden[0],
		"low1": 1000.0 / _media(orden.slice(0, maxi(1, orden.size() / 100))), "low01": 1000.0 / _media(orden.slice(0, maxi(1, orden.size() / 1000))),
		"fisica": _media(m.fisica), "proceso": _media(m.proceso), "cpu_dibujo": _media(m.cpu_dibujo), "gpu": _media(m.gpu),
		"fisica_max": m.fisica.max(), "proceso_max": m.proceso.max(), "pasos_por_fotograma": _media(m.pasos), "dibujos": _media(m.dibujos), "vivos_max": m.vivos.max(), "vivos_min": m.vivos.min(),
		"pasan_de_16_67": m.ms.filter(func(x: float) -> bool: return x > 16.67).size()}
