extends Node2D
## Primera prueba: unas tropas defienden el claro de un ataque de dinosaurios.

const ALIADOS := [
	["guerrero_maza_1", Vector2(535, 228)],
	["guerrero_maza_1", Vector2(515, 276)],
	["guerrero_maza_1", Vector2(535, 324)],
	["jinete_mamut_1", Vector2(565, 276)],
]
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
var campamentos := {}
var parcela := Vector2.INF
var defensores := ALIADOS.duplicate()

@onready var ui = $Interfaz
@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var suelo: Node2D = $Parcelas

func _ready() -> void:
	_vidas.draw.connect(_dibujar_vidas)
	suelo.draw.connect(_dibujar_zona)
	ui.iniciar.connect(empezar)
	ui.estampida.pressed.connect(empezar_estampida)
	ui.elegido.connect(_elegir)
	_colocar_aliados()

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
		ui.ronda += 1
		_terminar("¡Victoria! Prepara la siguiente")
	elif not get_tree().has_group("aliados"):
		_terminar("Derrota · Vuelve a intentarlo")

func _elegir(i: int) -> void:
	if ui.activa:
		return
	parcela = Vector2.INF
	ui.seleccion = -1 if i == ui.seleccion else i
	ui.actualizar("Construye en el claro · Esc cancela" if ui.seleccion >= 0 else "Prepara tus defensas")
	suelo.queue_redraw()

func _unhandled_input(evento: InputEvent) -> void:
	if ui.seleccion < 0:
		return
	if evento.is_action_pressed("ui_cancel"):
		_elegir(-1)
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			_colocar(get_global_mouse_position())
		elif evento.button_index == MOUSE_BUTTON_RIGHT:
			_elegir(-1)

func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(12, 14), Vector2(24, 25))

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
	for centro in campamentos:
		if espacio.intersects(_huella(centro)):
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
	var grupo := []
	for j in ui.CANTIDADES[i]:
		var punto := p + Vector2(0, (j - (ui.CANTIDADES[i]-1)*0.5)*28)
		var radio: float = Unidad.TIPOS[ui.TIPOS[i]].radio
		if _en_claro(punto, radio) or not Rect2(0,0,960,540).grow(-radio).has_point(punto):
			ui.actualizar("Busca espacio fuera del claro")
			return
		for u: Unidad in _unidades.get_children():
			if u.position.distance_to(punto) < radio + u.datos.radio:
				ui.actualizar("Busca espacio libre para el grupo")
				return
		grupo.append([ui.TIPOS[i],punto])
	campamentos[parcela] = i
	ui.dinero -= ui.COSTES[i]
	defensores.append_array(grupo)
	_colocar_aliados()
	_elegir(-1)
	ui.actualizar("Grupo desplegado")

func _dibujar_zona() -> void:
	if ui.seleccion >= 0:
		for zona in ZONAS:
			var borde := PackedVector2Array(zona)
			suelo.draw_colored_polygon(borde, Color(0.18,0.12,0.08,0.25))
			borde.append(borde[0])
			suelo.draw_polyline(borde, Color("ffdc82"), 1)
		var punto := get_global_mouse_position()
		if parcela != Vector2.INF:
			ui.dibujar_tienda(suelo,parcela,ui.seleccion)
			for j in ui.CANTIDADES[ui.seleccion]:
				var centro := punto + Vector2(0,(j-(ui.CANTIDADES[ui.seleccion]-1)*0.5)*28)
				suelo.draw_circle(centro,11,Color("fff1cf"),false,2)
		elif not get_viewport().gui_get_hovered_control():
			var color := Color("87ff94") if _puede_construir(punto) else Color("ff6060")
			ui.dibujar_tienda(suelo, punto, ui.seleccion)
			suelo.draw_rect(_huella(punto), Color(color, 0.3))
			suelo.draw_rect(_huella(punto), color, false, 2)
	for p in campamentos:
		ui.dibujar_tienda(suelo,p,campamentos[p])

func empezar() -> void:
	if ui.activa or ui.seleccion >= 0:
		return
	for i in 3:
		_enemigo("velocirraptor", Vector2(975 + i * 34, 130 + (i % 2) * 14), RUTA_NORTE)
		_enemigo("velocirraptor", Vector2(975 + i * 34, 430 + (i % 2) * 14), RUTA_SUR)
	_enemigo("triceratops", Vector2(930, 140), RUTA_NORTE)
	_lanzar()

func empezar_estampida() -> void:
	if ui.activa or ui.seleccion >= 0:
		return
	# Los refuerzos solo duran esta prueba. Conservamos las compras del jugador.
	for i in 24:
		_unidades.add_child(Unidad.crear("guerrero_maza_1", _en_corro(i, 24, 120)))
	for i in 8:
		_unidades.add_child(Unidad.crear("jinete_mamut_1", _en_corro(i, 8, 62)))
	for i in 60:
		var entrada: Array = ENTRADAS[i % 5]
		var fuera: Vector2 = CENTRO.direction_to(entrada[0])
		var fila := i / 5
		var donde: Vector2 = entrada[0] + fuera * fila * 22 + fuera.orthogonal() * (fila % 3 - 1) * 26
		_enemigo("triceratops" if i % 15 >= 13 else "velocirraptor", donde, Array(entrada[1], TYPE_VECTOR2, "", null))
	_lanzar()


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
	_colocar_aliados()
	ui.actualizar(texto)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _colocar_aliados() -> void:
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for a in defensores:
		_unidades.add_child(Unidad.crear(a[0], a[1]))


func _enemigo(tipo: String, donde: Vector2, ruta: Array[Vector2]) -> void:
	var u := Unidad.crear(tipo, donde)
	u.ruta = ruta.duplicate()
	u.caida.connect(_cobrar)
	_unidades.add_child(u)


func _cobrar(tipo: String) -> void:
	ui.dinero += 20 if tipo == "triceratops" else 6
	ui.saldo.text = "%d monedas" % ui.dinero

func _dibujar_vidas() -> void:
	for u: Unidad in _unidades.get_children():
		if u.vida <= 0 or u.vida >= u.datos.vida:
			continue
		var ancho: float = u.datos.radio * 1.4
		var esquina := u.position + Vector2(-ancho / 2, -u.datos.radio - 8)
		_vidas.draw_rect(Rect2(esquina - Vector2.ONE, Vector2(ancho + 2, 4)), Color("1d1520"))
		_vidas.draw_rect(Rect2(esquina, Vector2(ancho * u.vida / u.datos.vida, 2)), Color("7fd15a") if u.datos.aliado else Color("e0533d"))
