extends Node2D
## Una partida por oleadas: construir campamentos, desplegar tropas y proteger la gran hoguera.

## Los dos cruces del rio por donde llegan los enemigos.
const RUTA_NORTE: Array[Vector2] = [Vector2(860, 160), Vector2(758, 150), Vector2(620, 218)]
const RUTA_SUR: Array[Vector2] = [Vector2(860, 405), Vector2(719, 410), Vector2(620, 340)]

const CENTRO := Vector2(430, 276)
## En la estampida llegan por los cinco caminos: [salida, por donde pasan].
const ENTRADAS := [
	[Vector2(990, 130), RUTA_NORTE],
	[Vector2(990, 430), RUTA_SUR],
	[Vector2(-30, 235), [Vector2(120, 275)]],
	[Vector2(365, -30), [Vector2(425, 90)]],
	[Vector2(325, 570), [Vector2(425, 440)]],
]

const ZONAS := preload("res://juego/claros.gd").ZONAS
## [velocirraptores, triceratops, entradas]. Provisional: solo usa los dos dinosaurios ya dibujados.
const OLEADAS := [
	[4, 0, [0]], [7, 0, [1]], [10, 0, [0, 1]], [10, 1, [2]], [15, 1, [0, 3]],
	[18, 2, [1, 4]], [24, 2, [0, 1, 2]], [26, 4, [2, 3, 4]], [34, 5, [0, 1, 3, 4]], [45, 8, [0, 1, 2, 3, 4]],
]
## Provisional: premio por superar una oleada, ademas de lo que da cada dinosaurio.
const PREMIO_OLEADA := 150
const SEGUNDOS_REAPARECER := 10.0

var parcela := Vector2.INF
## Campamento ya construido cuyas tropas se estan cambiando de sitio.
var moviendo: Edificio
var hoguera: Edificio
## Durante la estampida de prueba no se gana dinero ni se atacan los edificios.
var es_estampida := false
## Tropas caidas: [segundos que faltan, id del campamento, hueco dentro del grupo].
## Se guarda el id porque el campamento puede caer antes de que la tropa vuelva.
var por_volver := []

@onready var ui = $Interfaz
@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var suelo: Node2D = $Parcelas
@onready var edificios: Node2D = $Edificios

func _ready() -> void:
	_vidas.draw.connect(_dibujar_vidas)
	suelo.draw.connect(_dibujar_zona)
	ui.iniciar.connect(empezar)
	ui.estampida.pressed.connect(empezar_estampida)
	ui.elegido.connect(_elegir)
	ui.rondas = OLEADAS.size()
	hoguera = Edificio.levantar("hoguera", CENTRO)
	hoguera.caida.connect(_perder.unbind(1))
	edificios.add_child(hoguera)
	ui.actualizar("Construye y prepárate")

func _process(_delta: float) -> void:
	_vidas.queue_redraw()
	var raton := get_global_mouse_position()
	var cercana: Unidad
	if not get_viewport().gui_get_hovered_control():
		for u: Unidad in _unidades.get_children():
			if u.vida > 0 and raton.distance_to(u.position) <= u.datos.radio:
				cercana = u
	ui.inspeccionar(cercana)
	if ui.seleccion >= 0:
		suelo.queue_redraw()
	if not ui.activa:
		return
	var quedan := get_tree().get_node_count_in_group("enemigos")
	ui.aviso.text = "Enemigos restantes   ·   %d" % quedan
	if quedan == 0:
		_ganar_oleada()
	elif es_estampida and not get_tree().has_group("aliados"):
		_terminar("Han caído todas tus tropas")

## A ritmo fijo: las tropas caidas vuelven si su campamento sigue en pie.
func _physics_process(delta: float) -> void:
	if not ui.activa or es_estampida:
		return
	for vuelta: Array in por_volver.duplicate():
		vuelta[0] -= delta
		if vuelta[0] <= 0:
			por_volver.erase(vuelta)
			var campamento := instance_from_id(vuelta[1]) as Edificio
			if campamento and campamento.vida > 0:
				_sacar_tropa(campamento, vuelta[2], true)

func _ganar_oleada() -> void:
	if es_estampida:
		_terminar("¡Estampida superada!")
	elif ui.ronda == OLEADAS.size():
		ui.fin = true
		_terminar("¡Victoria! El poblado se salva")
	else:
		ui.ronda += 1
		ui.dinero += PREMIO_OLEADA
		_terminar("¡Superada! Prepara la siguiente")

func _perder() -> void:
	ui.fin = true
	_terminar("Derrota: se apagó la hoguera")

func _elegir(i: int) -> void:
	if ui.activa or ui.fin:
		return
	parcela = Vector2.INF
	moviendo = null
	ui.seleccion = -1 if i == ui.seleccion else i
	ui.actualizar("Construye en el claro · Esc cancela" if ui.seleccion >= 0 else "Prepara tus defensas")
	suelo.queue_redraw()

func _unhandled_input(evento: InputEvent) -> void:
	if ui.seleccion < 0:
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			_mover_tropas(_en_mapa(evento))
		return
	if evento.is_action_pressed("ui_cancel"):
		_elegir(-1)
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_colocar(_en_mapa(evento))
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			_elegir(-1)

func _en_mapa(evento: InputEventMouse) -> Vector2:
	return get_canvas_transform().affine_inverse() * evento.position

## Un clic en un campamento permite cambiar de sitio a sus tropas.
func _mover_tropas(p: Vector2) -> void:
	if ui.activa or ui.fin:
		return
	for e: Edificio in edificios.get_children():
		if e != hoguera and e.vida > 0 and _huella(e.position).has_point(p):
			_elegir(e.indice)
			moviendo = e
			parcela = e.position
			ui.actualizar("Elige otro sitio · Esc cancela")

## Lo que ocupa un campamento: 3 x 3 casillas.
func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(18, 18), Vector2(36, 36))

func _puede_construir(p: Vector2) -> bool:
	var espacio := _huella(p)
	var cabe := false
	var esquinas := PackedVector2Array([espacio.position, Vector2(espacio.end.x, espacio.position.y), espacio.end, Vector2(espacio.position.x, espacio.end.y)])
	for zona in ZONAS:
		if Geometry2D.clip_polygons(esquinas, PackedVector2Array(zona)).is_empty():
			cabe = true
			break
	if not cabe:
		return false
	for e: Edificio in edificios.get_children():
		if e == hoguera:
			if p.distance_to(CENTRO) < e.datos.radio + 18:
				return false
		elif espacio.intersects(_huella(e.position)):
			return false
	return true

func _en_claro(p: Vector2, radio: float) -> bool:
	for zona in ZONAS:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(zona)):
			return true
		for i in zona.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, zona[i-1], zona[i])) < radio:
				return true
	return false

func _colocar(p: Vector2) -> void:
	var i: int = ui.seleccion
	if i < 0 or ui.activa:
		return
	if parcela == Vector2.INF:
		if not _puede_construir(p):
			ui.actualizar("Busca sitio libre dentro del claro")
			return
		parcela = p
		ui.actualizar("Despliega el grupo · Esc cancela")
		return
	for j in ui.CANTIDADES[i]:
		var punto := _hueco(p, i, j)
		var radio: float = Unidad.TIPOS[ui.TIPOS[i]].radio
		if _en_claro(punto, radio) or not Rect2(0,0,960,540).grow(-radio).has_point(punto):
			ui.actualizar("Busca espacio fuera del claro")
			return
		for u: Unidad in _unidades.get_children():
			if (not moviendo or u.get_meta("campamento") != moviendo.get_instance_id()) and u.position.distance_to(punto) < radio + u.datos.radio:
				ui.actualizar("Busca espacio libre para el grupo")
				return
	if moviendo:
		moviendo.puesto = p
	else:
		var nuevo := Edificio.levantar("campamento", parcela, i)
		nuevo.puesto = p
		edificios.add_child(nuevo)
		ui.dinero -= ui.COSTES[i]
	_colocar_aliados()
	_elegir(-1)
	ui.actualizar("Grupo desplegado")

## Sitio de cada tropa de un grupo: en fila, alrededor del punto elegido.
func _hueco(p: Vector2, i: int, j: int) -> Vector2:
	return p + Vector2(0, (j - (ui.CANTIDADES[i] - 1) * 0.5) * 22)

func _dibujar_zona() -> void:
	if ui.seleccion >= 0:
		for zona in ZONAS:
			var borde := PackedVector2Array(zona)
			suelo.draw_colored_polygon(borde, Color(0.18,0.12,0.08,0.25))
			borde.append(borde[0])
			suelo.draw_polyline(borde, Color("ffdc82"), 1)
		var punto := get_global_mouse_position()
		if parcela != Vector2.INF:
			if not moviendo:
				ui.dibujar_tienda(suelo,parcela,ui.seleccion)
			for j in ui.CANTIDADES[ui.seleccion]:
				suelo.draw_circle(_hueco(punto, ui.seleccion, j),Unidad.TIPOS[ui.TIPOS[ui.seleccion]].radio,Color("fff1cf"),false,2)
		elif not get_viewport().gui_get_hovered_control():
			var color := Color("87ff94") if _puede_construir(punto) else Color("ff6060")
			ui.dibujar_tienda(suelo, punto, ui.seleccion)
			suelo.draw_rect(_huella(punto), Color(color, 0.3))
			suelo.draw_rect(_huella(punto), color, false, 2)

func empezar() -> void:
	if ui.fin:
		get_tree().reload_current_scene()
		return
	if ui.activa or ui.seleccion >= 0:
		return
	es_estampida = false
	var oleada: Array = OLEADAS[ui.ronda - 1]
	for i: int in oleada[0] + oleada[1]:
		# Los triceratops van detras.
		_llegar("triceratops" if i >= oleada[0] else "velocirraptor", i, oleada[2])
	_lanzar()

func empezar_estampida() -> void:
	if ui.activa or ui.fin or ui.seleccion >= 0:
		return
	# Es solo una prueba: los refuerzos se van al acabar y los edificios no corren peligro.
	es_estampida = true
	for e in edificios.get_children():
		e.remove_from_group("aliados")
	for i in 24:
		_unidades.add_child(Unidad.crear("guerrero_maza_1", _en_corro(i, 24, 120)))
	for i in 8:
		_unidades.add_child(Unidad.crear("jinete_mamut_1", _en_corro(i, 8, 62)))
	for i in 60:
		_llegar("triceratops" if i % 15 >= 13 else "velocirraptor", i, [0, 1, 2, 3, 4])
	_lanzar()


## El dinosaurio numero i de una oleada, repartido en filas entre los caminos por los que llega.
func _llegar(tipo: String, i: int, caminos: Array) -> void:
	var entrada: Array = ENTRADAS[caminos[i % caminos.size()]]
	var fuera: Vector2 = CENTRO.direction_to(entrada[0])
	var fila: int = i / caminos.size()
	var donde: Vector2 = entrada[0] + fuera * fila * 22 + fuera.orthogonal() * (fila % 3 - 1) * 26
	_enemigo(tipo, donde, Array(entrada[1], TYPE_VECTOR2, "", null))


func _en_corro(i: int, total: int, radio: float) -> Vector2:
	var u := Vector2.from_angle(TAU * i / total) * radio
	return CENTRO + Vector2(u.x * 1.15, u.y)


func _lanzar() -> void:
	for u: Unidad in _unidades.get_children():
		u.activa = true
		if u.datos.aliado:
			u.rotation = CENTRO.angle_to_point(u.position)
	ui.activa = true
	Engine.time_scale = ui.velocidad
	ui.actualizar("¡Atacan los dinosaurios!")


func _terminar(texto: String) -> void:
	Engine.time_scale = 1.0
	ui.activa = false
	if hoguera.vida > 0:
		for e in edificios.get_children():
			e.add_to_group("aliados")
	es_estampida = false
	_colocar_aliados.call_deferred()
	ui.actualizar(texto)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

## Entre oleadas las tropas vuelven a su puesto, curadas, y los campamentos se reparan. La hoguera no.
func _colocar_aliados() -> void:
	por_volver.clear()
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for e: Edificio in edificios.get_children():
		if e != hoguera and e.vida > 0:
			e.vida = e.datos.vida
			for j: int in ui.CANTIDADES[e.indice]:
				_sacar_tropa(e, j, false)


func _sacar_tropa(campamento: Edificio, j: int, en_combate: bool) -> void:
	var id := campamento.get_instance_id()
	var sitio := _hueco(campamento.puesto, campamento.indice, j)
	var u := Unidad.crear(ui.TIPOS[campamento.indice], campamento.position if en_combate else sitio)
	u.puesto = sitio
	u.activa = en_combate
	u.set_meta("campamento", id)
	u.caida.connect(func(_tipo: String) -> void: por_volver.append([SEGUNDOS_REAPARECER, id, j]))
	_unidades.add_child(u)


func _enemigo(tipo: String, donde: Vector2, ruta: Array[Vector2]) -> void:
	var u := Unidad.crear(tipo, donde)
	u.ruta = ruta.duplicate()
	if not es_estampida:
		u.caida.connect(_cobrar)
	_unidades.add_child(u)


func _cobrar(tipo: String) -> void:
	ui.dinero += 20 if tipo == "triceratops" else 6
	ui.saldo.text = "%d monedas" % ui.dinero

func _dibujar_vidas() -> void:
	for u: Unidad in _unidades.get_children() + edificios.get_children():
		# La vida de la hoguera se ve siempre: si se apaga, se pierde.
		if u != hoguera and (u.vida <= 0 or u.vida >= u.datos.vida):
			continue
		var ancho: float = u.datos.radio * 1.4
		var esquina := u.position + Vector2(-ancho / 2, -u.datos.radio - 8)
		_vidas.draw_rect(Rect2(esquina - Vector2.ONE, Vector2(ancho + 2, 4)), Color("1d1520"))
		_vidas.draw_rect(Rect2(esquina, Vector2(ancho * maxf(0, u.vida) / u.datos.vida, 2)), Color("7fd15a") if u.datos.aliado else Color("e0533d"))
	if ui.activa or ui.fin:
		return
	# Flechas rojas: por donde llegara la siguiente oleada.
	for i: int in OLEADAS[ui.ronda - 1][2]:
		var borde: Vector2 = ENTRADAS[i][0].clamp(Vector2(24, 24), Vector2(936, 516))
		var hacia: Vector2 = borde.direction_to(ENTRADAS[i][1][0])
		var lado := hacia.orthogonal() * 8
		_vidas.draw_colored_polygon([borde + hacia * 32, borde + lado, borde - lado], Color("e0533d"))
