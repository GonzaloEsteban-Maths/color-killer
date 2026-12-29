extends Node2D
## Una partida por oleadas: levantar el poblado, desplegar escuadrones y proteger la gran hoguera.

## [velocirraptores, triceratops, entradas]. Provisional: solo usa los dos dinosaurios ya dibujados.
const OLEADAS := [
	[4, 0, [0]], [7, 0, [1]], [10, 0, [0, 1]], [10, 1, [2]], [15, 1, [0, 2]],
	[18, 2, [1, 2]], [24, 2, [0, 1, 2]], [26, 4, [0, 1, 2]], [34, 5, [0, 1, 2]], [45, 8, [0, 1, 2]],
	[48, 9, [0,1,2]], [52, 10, [0,1,2]], [56, 11, [0,1,2]], [60, 12, [0,1,2]], [42, 8, [0,1,2]],
]
var _adelantadas := 0
## Sitio reservado para cada campamento, en el mismo orden que las tarjetas de construccion.
## Se cuenta desde la hoguera.
const SITIOS := [Vector2(-60, -53), Vector2(26, -59), Vector2(79, 3), Vector2(10, 61), Vector2(-70, 26)]

## A esta distancia de un camino, un grupo cuenta como que lo defiende.
const DEFENDIDO := 150.0

## Lo que cambia de un nivel a otro: donde esta la hoguera, el claro y los caminos.
var nivel := Niveles.actual()
var claro: Vector2 = nivel.mapa.centro
var zonas: Array = nivel.mapa.zonas
var rutas: Array = nivel.mapa.rutas
## Los sitios de los campamentos de este mapa, y lo que mide el circulo de su «+».
var sitios: Array = SITIOS
var radio_sitio := 18.0

var cartas := preload("res://juego/bendiciones.gd").new()
var jefa: Unidad
var llamada := 0.0
var hoguera: Edificio
## Combate suelto del modo desarrollador: ni avanza de oleada ni cuenta las bajas.
var ensayo := false
## Escuadron cogido con el raton. Solo se mueve si se arrastra de verdad; si no, es un clic.
var _cogido: Escuadron
var _arrastrando := false
var _inicio_arrastre := Vector2.ZERO
## Del raton al centro del escuadron, para que no salte al cogerlo por un lado.
var _desfase := Vector2.ZERO
## Giro del escuadron que se esta colocando. No es suyo hasta que se despliega.
var _giro := 0.0
## El menu de los «+»: que construir en ese sitio.
var menu := preload("res://juego/menu_mapa.gd").new()
## El «+» en el que se ha abierto, o -1.
var _sitio_menu := -1
## Donde esta el raton en la ventana.
var _raton := Vector2.ZERO
## El final, pintado en la pared de la cueva.
var mural := preload("res://juego/mural.gd").new()

@onready var ui = $Interfaz
@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var suelo: Node2D = $Parcelas
@onready var edificios: Node2D = $Edificios

func _ready() -> void:
	# Al jugar otra vez, que no siga sonando el final de la partida anterior.
	Sonidos.callar_anuncio()
	Relato.borrar()
	$Mapa.texture = nivel.dibujo
	# Hay mapas pintados al doble de detalle: todos ocupan lo mismo. Esos se ven mejor suavizados.
	$Mapa.scale = Vector2.ONE * 960.0 / nivel.dibujo.get_width()
	if nivel.dibujo.get_width() > 960:
		$Mapa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vidas.draw.connect(_dibujar_vidas)
	suelo.draw.connect(_dibujar_zona)
	ui.iniciar.connect(empezar)
	ui.elegido.connect(_elegir)
	ui.escuadron_elegido.connect(_elegir_escuadron)
	ui.escuadron_cogido.connect(func(e: Escuadron) -> void: _coger(e, _raton, Vector2.ZERO))
	menu.preparar(ui)
	ui.menu = menu
	menu.escogido.connect(func(i: int) -> void: _construir(i, _sitio_menu))
	ui.nivel_pedido.connect(_subir_nivel)
	ui.mejora_pedida.connect(_mejorar)
	ui.pestana_elegida.connect(_abrir_pestana)
	ui.salida_pedida.connect(_elegir_nivel)
	add_child(cartas)
	ui.bendiciones = cartas
	cartas.preparar(self)
	ui.rondas = OLEADAS.size()
	ui.add_child(mural)
	mural.preparar(self)
	hoguera = Edificio.levantar("hoguera", claro)
	hoguera.caida.connect(_perder.unbind(1))
	edificios.add_child(hoguera)
	ui.hoguera = hoguera
	ui.actualizar("Construye y prepárate")
	if OS.is_debug_build():
		var panel := preload("res://juego/desarrollador.gd").new()
		add_child(panel)
		panel.preparar(self)

func _process(delta: float) -> void:
	_vidas.queue_redraw()
	var raton := _punto_raton()
	var cercana: Unidad
	if _raton_en_mapa():
		for u: Unidad in _unidades.get_children():
			if u.vida > 0 and raton.distance_to(u.position) <= u.datos.radio:
				cercana = u
	ui.bajo_raton = cercana
	if not ui.activa:
		suelo.queue_redraw()
		return
	var quedan := get_tree().get_node_count_in_group("enemigos")
	if cartas.apuntando == "":
		ui.aviso.text = "Enemigos restantes   ·   %d" % quedan
	if is_instance_valid(jefa) and jefa.vida > 0 and jefa.hielo <= 0:
		llamada -= delta
		if llamada <= 0:
			llamada += 10.0
			for i in 3:
				_enemigo("velocirraptor", jefa.position + Vector2.from_angle(i * TAU / 3) * 24, jefa.ruta).set_meta("ruta",1)
	if quedan == 0:
		_ganar_oleada()

func _premiar_oleadas() -> String:
	var cantidad := 1 + _adelantadas
	var huesos: int = ui.HUESOS_OLEADA * cantidad + ui.EXTRA_HUESOS * _adelantadas
	var carne: int = ui.CARNE_OLEADA * cantidad + ui.EXTRA_CARNE * _adelantadas
	if cartas.tiene("caza"):
		carne = roundi(carne * 1.15)
	ui.huesos += huesos
	ui.carne += carne
	return "+%d huesos · +%d de carne" % [huesos, carne]


func _ganar_oleada() -> void:
	if ensayo:
		_terminar("Prueba terminada")
	elif ui.ronda == OLEADAS.size():
		_vencer()
	else:
		ui.ronda += 1
		_anunciar("superada")
		_terminar("¡Victoria! " + _premiar_oleadas())
		if ui.ronda in [6, 11]:
			cartas.ofrecer(ui.ronda - 1)

func _anunciar(momento: String) -> void:
	ui.musica.cambiar("oleada" if momento == "inicio" else "gestion", momento)

func _vencer() -> void:
	_anunciar("victoria")
	ui.fin = true
	_terminar("¡Victoria! " + _premiar_oleadas())
	mural.contar(true)

func _perder() -> void:
	_anunciar("derrota")
	ui.fin = true
	Relato.final = _que_falto()
	_terminar("Derrota: se apagó la hoguera")
	mural.contar(false)

## Como estaba todo al apagarse la hoguera.
func _que_falto() -> Dictionary:
	var vida := 0.0
	var enemigos := get_tree().get_nodes_in_group("enemigos")
	for u: Unidad in enemigos:
		vida += u.vida
	var en_reserva := _escuadrones().filter(func(e: Escuadron) -> bool: return not e.caido and not e.desplegado()).size()
	var camino := Relato.brecha()
	return {"quedan": enemigos.size(), "vida": vida, "carne": ui.carne, "reserva": en_reserva,
		"camino": camino, "sin_defensa": camino >= 0 and not _defendido(camino)}

## Si algun grupo tenia su puesto cerca de ese camino.
func _defendido(camino: int) -> bool:
	var puestos := _escuadrones().filter(func(e: Escuadron) -> bool: return e.puesto != Vector2.INF).map(func(e: Escuadron) -> Vector2: return e.puesto)
	puestos.append_array(cartas.heroes.values().map(func(e: Escuadron) -> Vector2: return e.puesto))
	for p: Vector2 in puestos:
		if rutas[camino].any(func(punto: Vector2) -> bool: return punto.distance_to(p) < DEFENDIDO):
			return true
	return false

func _cancelar() -> void:
	if ui.pestana == 3:
		ui.pestana = 0
	menu.hide()
	cartas.apuntando = ""
	ui.escuadron = null
	ui.edificio = null
	ui.mirado = null
	_sitio_menu = -1
	_soltar()
	ui.actualizar("Prepara tus defensas")

## Suelta lo que haya en la mano, pero deja el panel en ese campamento para seguir con sus tropas.
func _cancelar_en(campamento: Edificio) -> void:
	_cancelar()
	ui.edificio = campamento
	ui.actualizar(ui.aviso.text)

func _abrir_pestana(cual: int) -> void:
	_cancelar()
	ui.pestana = cual
	if cual == 2:
		ui.actualizar("Bendiciones de la aldea")
		return
	ui.actualizar("Elige un escuadrón" if cual == 1 else "Construye o mejora un edificio")

## Una casilla de campamento: si ya esta en pie, lo selecciona; si no, lo compra en su sitio.
func _elegir(i: int) -> void:
	for e: Edificio in edificios.get_children():
		if e.indice == i and e.vida > 0:
			_elegir_edificio(e)
			return
	if ui.activa or ui.fin:
		return
	_construir(i)

## Al seleccionar un campamento, el panel de abajo ensena sus tropas.
func _elegir_edificio(e: Edificio) -> void:
	if not ui.activa and not ui.fin:
		_cancelar()
		if e == hoguera:
			ui.pestana = 3
			ui.actualizar("Recluta un héroe con carne · Una sola vida")
		else:
			ui.pestana = 0
			ui.edificio = e
			ui.ver_mejoras = false
			ui.actualizar("Recluta con carne o mejora tus tropas")
	ui.mirado = e

func _elegir_escuadron(e: Escuadron) -> void:
	if ui.activa or ui.fin:
		ui.mirado = _mirable(e)
		return
	# Si se elige con su campamento seleccionado, el panel sigue ensenando el campamento.
	var campamento: Edificio = ui.edificio if ui.edificio and ui.edificio == e.campamento else null
	if e.caido:
		var precio: int = ui.precio_reponer(e.campamento.indice)
		_cancelar_en(campamento)
		ui.mirado = e
		if ui.carne >= precio:
			ui.carne -= precio
			e.caido = false
			Sonidos.sonar(get_tree(), "desplegar")
			_colocar_aliados()
			ui.actualizar("Escuadrón recuperado")
		return
	var quitar: bool = e == ui.escuadron
	_cancelar_en(campamento)
	if not campamento:
		ui.pestana = 1
	ui.mirado = _mirable(e)
	if quitar:
		ui.actualizar("Prepara tus defensas")
	else:
		ui.escuadron = e
		_giro = e.giro
		ui.actualizar("Elige su sitio · %s gira · Esc cancela" % Controles.tecla("girar"))

## El raton ha bajado sobre un escuadron: puede ser un clic o el principio de un arrastre.
func _coger(e: Escuadron, donde: Vector2, desfase: Vector2) -> void:
	if ui.activa or ui.fin or e.caido:
		return
	_cogido = e
	_inicio_arrastre = donde
	_desfase = desfase
	$Camara.quieta = true

func _soltar() -> void:
	_cogido = null
	_arrastrando = false
	_desfase = Vector2.ZERO
	$Camara.quieta = false

## Va en _input para enterarse aunque el arrastre haya empezado en una casilla del panel.
func _input(evento: InputEvent) -> void:
	if evento is InputEventMouse:
		_raton = evento.position
	if not _cogido:
		return
	if evento is InputEventMouseMotion and not _arrastrando:
		if ui.en_mapa(evento.position) and evento.position.distance_to(_inicio_arrastre) > 8:
			_arrastrando = true
			cartas.apuntando = ""
			ui.escuadron = _cogido
			_giro = _cogido.giro
			ui.mirado = _mirable(_cogido)
			ui.actualizar("Suelta para colocarlo · %s gira" % Controles.tecla("girar"))
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		if _arrastrando:
			_acabar_arrastre(evento)
		else:
			_soltar()

func _punto_despliegue(pantalla: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * pantalla + _desfase

func _acabar_arrastre(evento: InputEventMouseButton) -> void:
	var e := _cogido
	var pega := "Prepara tus defensas"
	if ui.en_mapa(evento.position):
		var p := _punto_despliegue(evento.position)
		pega = _pega_desplegar(e, p)
		if pega.is_empty():
			_desplegar(p)
			return
	# No cabe: se queda donde estaba.
	_cancelar_en(ui.edificio)
	ui.mirado = _mirable(e)
	ui.actualizar(pega)

func _subir_nivel() -> void:
	var e: Edificio = ui.edificio
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0:
		return
	var precio := e.coste_nivel()
	if precio < 0 or ui.carne < precio:
		return
	ui.carne -= precio
	e.subir_nivel()
	Sonidos.sonar(get_tree(), "construir")
	_actualizar_poblado()
	ui.actualizar("Nuevo escuadrón listo para colocar")

func _mejorar(cual: int) -> void:
	var e: Edificio = ui.edificio
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0:
		return
	var precio: int = ui.precio_mejora(e.mejoras[cual])
	if e.mejoras[cual] >= Edificio.MEJORA_MAX or ui.carne < precio:
		return
	ui.carne -= precio
	e.mejoras[cual] += 1
	Sonidos.sonar(get_tree(), "mejorar")
	_colocar_aliados()
	ui.actualizar("Tropas mejoradas")

func _unhandled_input(evento: InputEvent) -> void:
	if cartas.eleccion.visible:
		return
	if cartas.apuntando != "":
		if evento.is_action_pressed("ui_cancel") or (evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT):
			_cancelar()
			get_viewport().set_input_as_handled()
		elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
			cartas.aplicar(_en_mapa(evento))
		return
	# Si no hay nada que cancelar, Esc abre los ajustes (ajustes.gd).
	if evento.is_action_pressed("ui_cancel") and (ui.escuadron or _cogido or menu.visible or ui.edificio):
		_cancelar()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("girar"):
		if ui.escuadron and not ui.activa and not ui.fin:
			_girar(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_LEFT:
			var p := _en_mapa(evento)
			if ui.escuadron and (not _tropa_en(p) or _girado_encima(p)):
				_desplegar(p)
			else:
				_pinchar(p, evento.position)
		elif evento.button_index == MOUSE_BUTTON_RIGHT and not ui.activa and not ui.fin:
			_cancelar()

## Un octavo de vuelta, a un lado o al otro.
func _girar(lado: int) -> void:
	_giro = wrapf(_giro + lado * PI / 4, -PI, PI)

## Un clic sobre el propio escuadron lo recoloca si antes se ha girado; si no, solo lo suelta.
func _girado_encima(p: Vector2) -> bool:
	return _grupo_de(_tropa_en(p)) == ui.escuadron and not is_equal_approx(_giro, ui.escuadron.giro)

func _giro_de(e: Escuadron) -> float:
	return _giro if e == ui.escuadron else e.giro

func _punto_raton() -> Vector2:
	return get_canvas_transform().affine_inverse() * _raton

func limites() -> Rect2:
	return Rect2(0, 0, 960, 540)

func dentro_del_mapa(p: Vector2, margen := 0.0) -> bool:
	return Rect2(0, 0, 960, 540).grow(-margen).has_point(p)

func _raton_en_mapa() -> bool:
	return ui.en_mapa(_raton)

func _tropa_en(p: Vector2) -> Unidad:
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and u.position.distance_to(p) <= u.datos.radio:
			return u
	return null

func _en_mapa(evento: InputEventMouse) -> Vector2:
	return get_canvas_transform().affine_inverse() * evento.position

## Un clic selecciona lo que haya debajo. En una tropa o un heroe, ademas, lo coge para moverlo.
func _pinchar(p: Vector2, en_pantalla: Vector2) -> void:
	var sitio := _sitio_en(p)
	if sitio >= 0:
		_abrir_menu(sitio)
		return
	var u := _tropa_en(p)
	var e := _grupo_de(u) if u else null
	if e:
		_elegir_escuadron(e)
		_coger(e, en_pantalla, e.puesto - p)
		return
	if u:
		menu.hide()
		ui.mirado = u
		return
	for edificio: Edificio in edificios.get_children():
		if edificio.vida > 0 and (p.distance_to(claro) < edificio.datos.radio if edificio == hoguera else _huella(edificio.position).has_point(p)):
			_elegir_edificio(edificio)
			return
	if ui.activa or ui.fin:
		ui.dejar_de_mirar()
	else:
		_cancelar()

## Lo que ocupa un campamento: 3 x 3 casillas.
func _huella(p: Vector2) -> Rect2:
	return Rect2(p - Vector2(18, 18), Vector2(36, 36))

func _en_claro(p: Vector2, radio: float) -> bool:
	for zona in zonas:
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(zona)):
			return true
		for i in zona.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, zona[i-1], zona[i])) < radio:
				return true
	return false

## El «+» libre que hay en ese punto, o -1. Durante la oleada no se construye.
func _sitio_en(p: Vector2) -> int:
	if ui.activa or ui.fin:
		return -1
	for n in sitios.size():
		if _sitio_libre(n) and p.distance_to(claro + sitios[n]) <= radio_sitio + 2:
			return n
	return -1

func _sitio_libre(n: int) -> bool:
	return edificios.get_children().all(func(e: Edificio) -> bool: return e.vida <= 0 or e.position != claro + sitios[n])

## Donde va un campamento comprado en el panel: su sitio de siempre o, si esta ocupado, el primero libre.
func _sitio_para(i: int) -> int:
	if i < sitios.size() and _sitio_libre(i):
		return i
	for n in sitios.size():
		if _sitio_libre(n):
			return n
	return -1

func _abrir_menu(sitio: int) -> void:
	var otra_vez: bool = menu.visible and sitio == _sitio_menu
	_cancelar()
	if otra_vez:
		return
	ui.pestana = 0
	ui.actualizar("Elige qué construir · Esc cancela")
	_sitio_menu = sitio
	menu.abrir(func() -> Vector2: return get_canvas_transform() * _visto(claro + sitios[sitio]))

func _construir(i: int, sitio := -1) -> void:
	var precio: int = ui.precio_choza(i)
	if ui.activa or ui.fin or ui.huesos < precio or i in ui.construidos:
		return
	if sitio < 0:
		sitio = _sitio_para(i)
	if sitio < 0 or not _sitio_libre(sitio):
		return
	var nuevo := Edificio.levantar("campamento", claro + sitios[sitio], i)
	edificios.add_child(nuevo)
	ui.huesos -= precio
	if i not in ui.desbloqueadas:
		ui.desbloqueadas.append(i)
	_actualizar_poblado()
	_elegir_edificio(nuevo)
	Sonidos.sonar(get_tree(), "construir")
	ui.actualizar("Choza lista · Recluta con carne")

## Devuelve por que no cabe ahi el escuadron, o "" si cabe.
func _pega_desplegar(e: Escuadron, p: Vector2) -> String:
	var radio := _radio_de(e)
	for punto in _huecos(e, p, _giro_de(e)):
		if _en_claro(punto, radio) or not Rect2(0,0,960,540).grow(-radio).has_point(punto):
			return "Busca espacio fuera del claro"
		for u: Unidad in _unidades.get_children():
			if _grupo_de(u) != e and u.position.distance_to(punto) < radio + u.datos.radio:
				return "Busca espacio libre para el grupo" if e.heroe.is_empty() else "Elige un espacio libre"
	return ""

func _desplegar(p: Vector2) -> void:
	var pega := _pega_desplegar(ui.escuadron, p)
	if pega:
		ui.actualizar(pega)
		return
	var e: Escuadron = ui.escuadron
	e.puesto = p
	e.giro = _giro
	Sonidos.sonar(get_tree(), "desplegar")
	_colocar_aliados()
	_cancelar_en(ui.edificio)
	ui.mirado = _mirable(e)
	ui.actualizar("Escuadrón desplegado" if e.heroe.is_empty() else "Héroe colocado")

## El grupo que se mueve al coger a esta unidad: su escuadron, o el heroe solo. Los animales invocados no tienen.
func _grupo_de(u: Unidad) -> Escuadron:
	if u.has_meta("escuadron"):
		return u.get_meta("escuadron")
	return u.get_meta("heroe") if u.has_meta("heroe") else null

## Lo que ensena el panel de un grupo. De un heroe, su unidad, que es nueva cada vez que se recoloca.
func _mirable(e: Escuadron) -> Variant:
	return e if e.heroe.is_empty() else ui._unidad_heroe(e.heroe)

func _radio_de(e: Escuadron) -> float:
	return Unidad.TIPOS[ui.TIPOS[e.campamento.indice]].radio if e.heroe.is_empty() else 20.0

## Donde pisa cada uno del grupo si su centro esta en p.
func _huecos(e: Escuadron, p: Vector2, giro: float) -> Array[Vector2]:
	var puntos: Array[Vector2] = []
	if not e.heroe.is_empty():
		puntos.append(p)
		return puntos
	for j: int in ui.CANTIDADES[e.campamento.indice]:
		puntos.append(_hueco(p, e.campamento.indice, j, giro))
	return puntos

## Los grupos grandes se reparten en filas de tres, con la ultima centrada. Todo gira alrededor del centro.
func _hueco(p: Vector2, i: int, j: int, giro: float) -> Vector2:
	var cantidad: int = ui.CANTIDADES[i]
	if cantidad <= 3:
		return p + Vector2(0, (j - (cantidad - 1) * 0.5) * 22).rotated(giro)
	var fila := floori(j / 3.0)
	var filas := ceili(cantidad / 3.0)
	var ancho := mini(3, cantidad - fila * 3)
	return p + (Vector2(j % 3 - (ancho - 1) * 0.5, fila - (filas - 1) * 0.5) * 22).rotated(giro)

## Donde se ve en pantalla un punto del mapa. Cambia en los mapas con sitios altos.
func _visto(p: Vector2) -> Vector2:
	return p

func _dibujar_zona() -> void:
	if ui.activa or ui.fin:
		return
	if ui.escuadron:
		_dibujar_despliegue()
		return
	if ui.edificio:
		suelo.draw_rect(_huella(_visto(ui.edificio.position)).grow(3), Color("ffdc82"), false, 2)
	# El campamento que se senala en el menu o en el panel, y donde se levantaria.
	var senalado: int = menu.senalado()
	var destino := _sitio_menu
	if not menu.visible:
		destino = _sitio_en(_punto_raton()) if _raton_en_mapa() else -1
		for i in ui.tarjetas.size():
			if ui.pestana == 0 and ui.tarjetas[i].is_hovered() and i not in ui.construidos:
				senalado = i
				destino = _sitio_para(i)
	for n in sitios.size():
		if not _sitio_libre(n):
			continue
		var centro := _visto(claro + sitios[n])
		var elegido := n == destino
		var color := Color("ffdb68") if elegido else Color("e4c594a0")
		if elegido:
			suelo.draw_circle(centro, radio_sitio + 7, Color("ffbf363d"))
		suelo.draw_circle(centro, radio_sitio, Color("382419aa"))
		suelo.draw_circle(centro, radio_sitio, color, false, 3 if elegido else 1)
		if elegido and senalado >= 0:
			_dibujar_previa(centro, senalado)
		else:
			suelo.draw_line(centro - Vector2(6,0), centro + Vector2(6,0), color, 3)
			suelo.draw_line(centro - Vector2(0,6), centro + Vector2(0,6), color, 3)

## El campamento que se va a construir, en su sitio.
func _dibujar_previa(centro: Vector2, i: int) -> void:
	ui.dibujar_tienda(suelo, centro, i)

## El claro, donde no se puede desplegar, y el escuadron en verde o rojo segun quepa.
func _dibujar_despliegue() -> void:
	for zona in zonas:
		var borde := PackedVector2Array(zona.map(_visto))
		suelo.draw_colored_polygon(borde, Color(0.18,0.12,0.08,0.25))
		borde.append(borde[0])
		suelo.draw_polyline(borde, Color("ffdc82"), 1)
	if not _raton_en_mapa():
		return
	var punto := _punto_despliegue(_raton)
	var radio := _radio_de(ui.escuadron)
	var tono := Color("ff6060") if _pega_desplegar(ui.escuadron, punto) else Color("87ff94")
	for hueco in _huecos(ui.escuadron, punto, _giro):
		var centro := _visto(hueco)
		suelo.draw_circle(centro, radio, tono, false, 2)
		# Una punta de flecha dice hacia donde mirara.
		var punta := PackedVector2Array([Vector2(radio + 6, 0), Vector2(radio + 1, -4), Vector2(radio + 1, 4)])
		suelo.draw_colored_polygon(Transform2D(_giro, centro) * punta, tono)

func empezar() -> void:
	if cartas.eleccion.visible or cartas.apuntando != "":
		return
	if ui.fin:
		get_tree().reload_current_scene()
		return
	if ui.activa:
		return
	_cancelar()
	_preparar_oleada()
	_apuntar_oleada()
	_lanzar()
	_anunciar("inicio")

func _preparar_oleada() -> void:
	var oleada: Array = OLEADAS[ui.ronda - 1]
	for i: int in oleada[0] + oleada[1]:
		# Los triceratops van detras.
		_llegar("triceratops" if i >= oleada[0] else "velocirraptor", i, oleada[2])
	if ui.ronda == 15:
		_llegar_jefa()

## desde: la primera unidad que llega con esta oleada, si se ha adelantado y se junta con la anterior.
func _apuntar_oleada(desde := 0) -> void:
	var datos := {"ronda": ui.ronda, "raptores": 0, "pterodactilos": 0, "gallimimus": 0, "anquilosaurios": 0, "paquicefalosaurios": 0, "triceratops": 0, "caminos": {}, "jefe": "", "tribu": [], "heroes": cartas.heroes.keys(), "bajas": 0, "superada": false}
	for u: Unidad in _unidades.get_children().slice(desde):
		if u.datos.aliado:
			continue
		if u.has_meta("nombre"):
			datos.jefe = u.get_meta("nombre")
		else:
			datos["pterodactilos" if u.volador else "gallimimus" if u.datos.get("variante", "") == "veloz" else "anquilosaurios" if u.datos.get("variante", "") == "acorazado" else "paquicefalosaurios" if u.datos.get("variante", "") == "demoledor" else "triceratops" if u.tipo == "triceratops" else "raptores"] += 1
		datos.caminos[u.get_meta("ruta", -1)] = true
	for e: Escuadron in _escuadrones():
		if e.desplegado():
			datos.tribu.append(e.campamento.indice)
	Relato.empezar_oleada(datos, desde > 0)

func _elegir_nivel() -> void:
	Niveles.eligiendo = true
	Transicion.ir(get_tree(), "res://juego/menu.tscn")

## Donde se abre la luz al entrar: en la gran hoguera.
func foco() -> Vector2:
	return get_canvas_transform() * _visto(claro)

func _llegar_jefa() -> void:
	var ruta: Array[Vector2] = []
	ruta.assign(rutas[1])
	jefa = _enemigo("velocirraptor", ruta[0], ruta)
	jefa.set_meta("ruta",1)
	jefa.datos = jefa.datos.duplicate()
	jefa.datos.vida = roundi(2000 * nivel.vida)
	jefa.vida = jefa.datos.vida
	jefa.datos.radio = 23.0
	jefa.scale = Vector2.ONE * 1.5
	jefa.self_modulate = Color("ff856b")
	jefa.set_meta("nombre","Matriarca raptor")
	jefa.set_meta("retrato",ui.FILA_MATRIARCA)
	llamada = 10.0

## El dinosaurio numero i de una oleada, repartido en filas entre los caminos por los que llega.
func _llegar(tipo: String, i: int, caminos: Array) -> void:
	var ruta: Array[Vector2] = []
	ruta.assign(rutas[caminos[i % caminos.size()]])
	var salida: Vector2 = ruta.pop_front()
	var fuera := ruta[0].direction_to(salida)
	var fila: int = i / caminos.size()
	var donde := salida + fuera * fila * 28 + fuera.orthogonal() * (fila % 3 - 1) * 10
	_enemigo(tipo, donde, ruta).set_meta("ruta", caminos[i % caminos.size()])


func _lanzar() -> void:
	hoguera.activa = true
	hoguera._espera = 0.0
	for u: Unidad in _unidades.get_children():
		u.activa = true
		if u.datos.aliado and u.tipo != Unidad.GUARDIAN:
			u.rotation = claro.angle_to_point(u.position)
	ui.activa = true
	if cartas.adquiridas.any(func(id): return id not in cartas.GRUPOS[2]):
		ui.pestana = 2
	ui.edificio = null
	suelo.queue_redraw()
	Engine.time_scale = ui.velocidad
	ui.actualizar("¡Atacan los dinosaurios!")


func _terminar(texto: String) -> void:
	hoguera.activa = false
	Engine.time_scale = 1.0
	if ui.activa and not ensayo:
		_contar_bajas()
	ensayo = false
	ui.activa = false
	cartas.finalizar()
	if ui.fin:
		# El campo se queda como estaba hasta que lo cuente la pared.
		for u: Unidad in _unidades.get_children():
			u.activa = false
	else:
		_colocar_aliados.call_deferred()
	ui.actualizar.call_deferred(texto)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

## Un escuadron que cae entero hay que volver a comprarlo; si queda alguien, se repone gratis.
func _contar_bajas() -> void:
	var vivos := {}
	var bajas := 0
	for u: Unidad in _unidades.get_children():
		if u.vida > 0 and u.has_meta("escuadron"):
			vivos[u.get_meta("escuadron")] = vivos.get(u.get_meta("escuadron"), 0) + 1
	for e: Escuadron in _escuadrones():
		if e.desplegado():
			bajas += maxi(0, ui.CANTIDADES[e.campamento.indice] - vivos.get(e, 0))
	Relato.acabar_oleada(hoguera.vida > 0, bajas)
	for e: Escuadron in _escuadrones():
		if e.desplegado() and not vivos.has(e):
			e.caido = true
			e.experiencia = floori(e.experiencia * 0.25) if cartas.tiene("espiritu") else 0

## Cuenta a la interfaz que campamentos siguen en pie y que escuadrones tienen.
func _actualizar_poblado() -> void:
	ui.escuadrones = _escuadrones()
	ui.construidos.clear()
	for e: Edificio in edificios.get_children():
		if e != hoguera and e.vida > 0:
			ui.construidos[e.indice] = e

## Los escuadrones de todos los campamentos en pie.
func _escuadrones() -> Array[Escuadron]:
	var todos: Array[Escuadron] = []
	for e: Edificio in edificios.get_children():
		if e.vida > 0:
			todos.append_array(e.escuadrones)
	return todos

## Entre oleadas las tropas vuelven a su puesto, curadas, y los campamentos se reparan. La hoguera no.
func _colocar_aliados() -> void:
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for e: Edificio in edificios.get_children():
		if e == hoguera:
			continue
		if e.vida > 0:
			e.vida = e.datos.vida
		else:
			edificios.remove_child(e)
			e.queue_free()
	for e in _escuadrones():
		if e.desplegado():
			for j: int in ui.CANTIDADES[e.campamento.indice]:
				_sacar_tropa(e, j)
	cartas.recrear_heroes()
	_actualizar_poblado()


func _sacar_tropa(e: Escuadron, j: int) -> void:
	var i := e.campamento.indice
	_crear_tropa(e, _hueco(e.puesto, i, j, e.giro))

func _crear_tropa(e: Escuadron, punto: Vector2) -> Unidad:
	var i := e.campamento.indice
	var u := Unidad.crear(ui.TIPOS[i], punto)
	e.campamento.mejorar_tropa(u)
	cartas.bonificar(u)
	u.set_meta("escuadron", e)
	u.datos.vida_base = u.datos.vida
	u.datos.dano_base = u.datos.dano
	e.ascenso.connect(u.aplicar_rango)
	_unidades.add_child(u)
	u.rotation = e.giro      # al entrar en la escena, todas miran a la derecha
	u.aplicar_rango()
	u.ascendida.connect(celebrar.bind(u))      # despues: aparecer ya ascendida no se celebra
	return u

## Tambien lo usan los heroes.
func celebrar(u: Unidad) -> void:
	Ascenso.mostrar(u, _vidas, _pies, _alto(u))

func _pies(u: Unidad) -> Vector2:
	return u.position

func _alto(u: Unidad) -> float:
	return u.datos.radio


func _enemigo(tipo: String, donde: Vector2, ruta: Array[Vector2], aspecto := "") -> Unidad:
	var u := Unidad.crear(tipo, donde)
	# El nivel elige el dibujo al entrar la unidad en la escena.
	if not aspecto.is_empty():
		u.set_meta("aspecto", aspecto)
	u.ruta = ruta.duplicate()
	if nivel.vida != 1.0:
		u.datos = u.datos.duplicate()
		u.datos.vida = roundi(u.datos.vida * nivel.vida)
		u.vida = u.datos.vida
	_unidades.add_child(u)
	return u


func _dibujar_vidas() -> void:
	# Un aro alrededor de lo seleccionado.
	for u: Unidad in _unidades.get_children():
		var grupo: Variant = u.get_meta("escuadron", u)
		if u.vida > 0 and is_same(grupo, ui.mirado):
			_vidas.draw_arc(u.position, u.datos.radio + 2, 0, TAU, 24, Color("9dff8a") if u.datos.aliado else Color("ff7a5c"), 1.5)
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
		var ruta: Array = rutas[i]
		var borde: Vector2 = ruta[5]
		var hacia := borde.direction_to(ruta[7])
		var lado := hacia.orthogonal() * 8
		_vidas.draw_colored_polygon([borde + hacia * 32, borde + lado, borde - lado], Color("e0533d"))
