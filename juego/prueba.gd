extends Node2D
## Una partida por oleadas: construir campamentos, desplegar tropas y proteger la gran hoguera.

const MAPA := preload("res://juego/claros.gd")
const CENTRO := MAPA.CENTRO
const ZONAS := MAPA.ZONAS
const RUTAS := MAPA.RUTAS

## [velocirraptores, triceratops, entradas]. Provisional: solo usa los dos dinosaurios ya dibujados.
const OLEADAS := [
	[4, 0, [0]], [7, 0, [1]], [10, 0, [0, 1]], [10, 1, [2]], [15, 1, [0, 2]],
	[18, 2, [1, 2]], [24, 2, [0, 1, 2]], [26, 4, [0, 1, 2]], [34, 5, [0, 1, 2]], [45, 8, [0, 1, 2]],
]
## Provisional: premio por superar una oleada, ademas de lo que da cada dinosaurio.
const PREMIO_OLEADA := 150
const SEGUNDOS_REAPARECER := 10.0

# En el mismo orden que las tarjetas de construccion.
const SITIOS := [
	CENTRO + Vector2(-60, -53), CENTRO + Vector2(26, -59),
	CENTRO + Vector2(79, 3), CENTRO + Vector2(10, 61),
	CENTRO + Vector2(-70, 26),
]

# Precios provisionales de los niveles 2 y 3.
const COSTES_NIVEL := [120, 180]
var campamento_abierto: Edificio
var escuadron := -1
var hoguera: Edificio
## Durante la estampida de prueba no se gana dinero ni se atacan los edificios.
var es_estampida := false
## Tropas caidas: [segundos que faltan, id del campamento, escuadron, hueco dentro del grupo].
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
	ui.mejorar.connect(_mejorar)
	ui.desplegar.connect(_preparar_despliegue)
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
				_sacar_tropa(campamento, vuelta[2], vuelta[3], true)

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
	ui.menu.hide()
	campamento_abierto = null
	escuadron = -1
	ui.seleccion = -1 if i == ui.seleccion else i
	ui.actualizar("Pulsa el punto dorado · Esc cancela" if ui.seleccion >= 0 else "Prepara tus defensas")
	suelo.queue_redraw()

func _unhandled_input(evento: InputEvent) -> void:
	if ui.seleccion < 0:
		if evento.is_action_pressed("ui_cancel"):
			ui.menu.hide()
		if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			_abrir_menu(_en_mapa(evento))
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

func _abrir_menu(p: Vector2) -> void:
	if ui.activa or ui.fin:
		return
	ui.menu.hide()
	for e: Edificio in edificios.get_children():
		if e != hoguera and e.vida > 0 and _huella(e.position).has_point(p):
			campamento_abierto = e
			ui.mostrar_campamento(e, _coste_nivel())
			return

func _coste_nivel() -> int:
	var nivel := campamento_abierto.nivel
	return COSTES_NIVEL[nivel-1] if nivel <= COSTES_NIVEL.size() else -1

func _mejorar() -> void:
	if ui.activa or ui.fin or not ui.menu.visible:
		return
	var coste := _coste_nivel()
	if coste < 0 or ui.dinero < coste:
		return
	ui.dinero -= coste
	campamento_abierto.nivel += 1
	ui.actualizar("Puedes desplegar otro escuadrón")
	ui.mostrar_campamento(campamento_abierto, _coste_nivel())

func _preparar_despliegue(numero: int) -> void:
	if ui.activa or ui.fin or not ui.menu.visible:
		return
	if numero < 0 or numero >= campamento_abierto.nivel or numero > campamento_abierto.puestos.size():
		return
	ui.menu.hide()
	escuadron = numero
	ui.seleccion = campamento_abierto.indice
	ui.actualizar("Elige posición · Esc cancela")

## Lo que ocupa un campamento: 3 x 3 casillas.
func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(18, 18), Vector2(36, 36))

func _actualizar_sitios() -> void:
	ui.construidos.clear()
	for e: Edificio in edificios.get_children():
		if e != hoguera and e.vida > 0:
			ui.construidos.append(e.indice)
	suelo.queue_redraw()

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
	if i < 0 or ui.activa or ui.fin:
		return
	if escuadron < 0:
		if ui.tarjetas[i].disabled or not _huella(SITIOS[i]).has_point(p):
			ui.actualizar("Pulsa el punto dorado del campamento")
			return
		edificios.add_child(Edificio.levantar("campamento", SITIOS[i], i))
		ui.dinero -= ui.COSTES[i]
		_actualizar_sitios()
		_elegir(-1)
		ui.actualizar("Pulsa el edificio para desplegar")
		return
	for j in ui.CANTIDADES[i]:
		var punto := _hueco(p, i, j)
		var radio: float = Unidad.TIPOS[ui.TIPOS[i]].radio
		if _en_claro(punto, radio) or not Rect2(0,0,960,540).grow(-radio).has_point(punto):
			ui.actualizar("Busca espacio fuera del claro")
			return
		for u: Unidad in _unidades.get_children():
			if u.get_meta("campamento") == campamento_abierto.get_instance_id() and u.get_meta("escuadron") == escuadron:
				continue
			if u.position.distance_to(punto) < radio + u.datos.radio:
				ui.actualizar("Busca espacio libre para el grupo")
				return
	if escuadron == campamento_abierto.puestos.size():
		campamento_abierto.puestos.append(p)
	else:
		campamento_abierto.puestos[escuadron] = p
	_colocar_aliados()
	_elegir(-1)
	ui.actualizar("Grupo desplegado")

## Sitio de cada tropa de un grupo: en fila, alrededor del punto elegido.
func _hueco(p: Vector2, i: int, j: int) -> Vector2:
	return p + Vector2(0, (j - (ui.CANTIDADES[i] - 1) * 0.5) * 22)

func _dibujar_zona() -> void:
	if ui.activa or ui.fin:
		return
	var punto := get_global_mouse_position()
	if escuadron >= 0:
		for j in ui.CANTIDADES[ui.seleccion]:
			suelo.draw_circle(_hueco(punto, ui.seleccion, j), Unidad.TIPOS[ui.TIPOS[ui.seleccion]].radio, Color("fff1cf"), false, 2)
		return
	for i in SITIOS.size():
		if i in ui.construidos:
			continue
		var centro: Vector2 = SITIOS[i]
		var elegido: bool = ui.seleccion == i
		var color := Color("ffdb68") if elegido else Color("e4c594a0")
		if elegido:
			suelo.draw_circle(centro, 25, Color("ffbf363d"))
		suelo.draw_circle(centro, 18, Color("382419aa"))
		suelo.draw_circle(centro, 18, color, false, 3 if elegido else 1)
		if elegido:
			ui.dibujar_tienda(suelo, centro, i)
		else:
			suelo.draw_line(centro - Vector2(6,0), centro + Vector2(6,0), color, 3)
			suelo.draw_line(centro - Vector2(0,6), centro + Vector2(0,6), color, 3)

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
		_unidades.add_child(Unidad.crear("guerrero_maza_1", _en_corro(i, 24, 110)))
	for i in 8:
		_unidades.add_child(Unidad.crear("jinete_mamut_1", _en_corro(i, 8, 62)))
	for i in 60:
		_llegar("triceratops" if i % 15 >= 13 else "velocirraptor", i, [0, 1, 2])
	_lanzar()


## El dinosaurio numero i de una oleada, repartido en filas entre los caminos por los que llega.
func _llegar(tipo: String, i: int, caminos: Array) -> void:
	var ruta: Array[Vector2] = []
	ruta.assign(RUTAS[caminos[i % caminos.size()]])
	var salida: Vector2 = ruta.pop_front()
	var fuera := ruta[0].direction_to(salida)
	var fila: int = i / caminos.size()
	var donde := salida + fuera * fila * 28 + fuera.orthogonal() * (fila % 3 - 1) * 10
	_enemigo(tipo, donde, ruta)


func _en_corro(i: int, total: int, radio: float) -> Vector2:
	var u := Vector2.from_angle(TAU * i / total) * radio
	return CENTRO + Vector2(u.x * 1.15, u.y)


func _lanzar() -> void:
	ui.menu.hide()
	campamento_abierto = null
	for u: Unidad in _unidades.get_children():
		u.activa = true
		if u.datos.aliado:
			u.rotation = CENTRO.angle_to_point(u.position)
	ui.activa = true
	suelo.queue_redraw()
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
	_actualizar_sitios()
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
			for numero in e.puestos.size():
				for j: int in ui.CANTIDADES[e.indice]:
					_sacar_tropa(e, numero, j, false)


func _sacar_tropa(campamento: Edificio, numero: int, j: int, en_combate: bool) -> void:
	var id := campamento.get_instance_id()
	var sitio := _hueco(campamento.puestos[numero], campamento.indice, j)
	var u := Unidad.crear(ui.TIPOS[campamento.indice], campamento.position if en_combate else sitio)
	u.puesto = sitio
	u.activa = en_combate
	u.set_meta("campamento", id)
	u.set_meta("escuadron", numero)
	u.caida.connect(func(_tipo: String) -> void: por_volver.append([SEGUNDOS_REAPARECER, id, numero, j]))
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
		var ruta: Array = RUTAS[i]
		var borde: Vector2 = ruta[5]
		var hacia := borde.direction_to(ruta[7])
		var lado := hacia.orthogonal() * 8
		_vidas.draw_colored_polygon([borde + hacia * 32, borde + lado, borde - lado], Color("e0533d"))
