extends Control
## Los momentos de la partida: empieza una oleada, se supera, llega un jefe o se gana. Pinta un brochazo con el titulo debajo de
## la barra de arriba y avisa a la hoguera y a los efectos. Solo cuenta lo que pasa: no cambia la pelea ni recibe el raton.
## El brochazo lo hace disenos/mapas/generar_vida.js: arriba el de ocre y abajo el de los jefes.

const TRAZO := preload("res://disenos/mapas/anuncio.png")
## Pixeles de cada brochazo. Un pixel de la interfaz son 2 puntos.
const MIDE := Vector2i(280, 44)
const PUNTOS := 2.0
## Segundos de verdad, aunque el juego vaya mas deprisa: lo que tarda en pintarse, lo que se queda y lo que tarda en irse.
const ENTRA := 0.3
const DURA := 1.8
const SALE := 0.25
## A saltos, como los dibujos.
const PASOS := 24.0
## Lo que se adelantan unas cerdas a otras, en pixeles.
const CERDAS := 26.0
const ARRIBA := 10.0

var _juego
var _tiempo := 0.0
var _largo := 0
var _fila := 0
var _hasta := 0.0
var _desde := 0.0
## Recorta el texto por donde va el brochazo.
var _ventana := Control.new()
var _titulo: Label
var _encima: Label
## El ultimo jefe anunciado, y su rotulo si aun espera a que se quite el de la oleada.
var _anunciado := 0
var _pendiente := []


func preparar(juego) -> void:
	_juego = juego
	name = "Anuncio"
	mouse_filter = MOUSE_FILTER_IGNORE
	_ventana.mouse_filter = MOUSE_FILTER_IGNORE
	_ventana.clip_contents = true
	add_child(_ventana)
	_titulo = Piezas.texto(_ventana, Rect2(), 24, Piezas.CREMA, HORIZONTAL_ALIGNMENT_CENTER, Piezas.TITULOS)
	_encima = Piezas.texto(_ventana, Rect2(), 16, Piezas.ORO, HORIZONTAL_ALIGNMENT_CENTER, Piezas.TITULOS)
	_titulo.add_theme_constant_override("outline_size", 6)
	hide()


## cual: inicio, superada, victoria o derrota.
func momento(cual: String) -> void:
	var hoguera: Edificio = _juego.hoguera
	var ronda: int = _juego.ui.ronda
	match cual:
		"inicio":
			# La jefa llega enseguida y trae su propio rotulo.
			if not _juego.ensayo and ronda != _juego.FASE_JEFA:
				_pintar("Oleada %d" % ronda + (" · " + _juego.manadas.NOMBRES[ronda - 1] if _juego.manadas else ""))
			hoguera.get_meta("figura").disparar()
			for i: int in _entradas(ronda):
				Efectos.avisar("momento", "entrada", _asoma(_juego.rutas[i]))
		"superada":
			_pintar("Oleada %d superada" % (ronda - 1))
		"victoria":
			# Una llamarada con cada tanda de ascuas doradas, hasta que sale el mural
			var tandas := create_tween().set_loops(3)
			tandas.tween_callback(hoguera.get_meta("figura").disparar)
			tandas.tween_interval(0.6)
	Efectos.avisar("momento", cual, hoguera.position, Vector2.UP)


## Los caminos por los que llega la oleada, los mismos que senalan las huellas.
func _entradas(ronda: int) -> Array:
	if _juego.manadas:
		return _juego.manadas.entradas(ronda)
	return [_juego.ENTRADA_JEFA, 0, 2] if ronda == _juego.FASE_JEFA else _juego.OLEADAS[ronda - 1][2]


## El primer punto del camino que cae dentro del mapa.
func _asoma(ruta: Array) -> Vector2:
	var dentro: Rect2 = _juego.limites().grow(-16)
	for p: Vector2 in ruta:
		if dentro.has_point(p):
			return p
	return ruta[0]


## Un jefe se anuncia cuando pisa el mapa, no cuando empieza su oleada.
func _vigilar_jefe() -> void:
	var jefe = _juego._jefe
	if not is_instance_valid(jefe) or jefe.get_instance_id() == _anunciado or jefe.vida <= 0 or not jefe.activa or jefe.demora > 0:
		return
	if not _juego.limites().grow(-16).has_point(jefe.position):
		return
	_anunciado = jefe.get_instance_id()
	# La jefa final no es una oleada mas: arriba tampoco lleva numero.
	var rango: String = jefe.get_meta("rango", "Jefe")
	_pendiente = [jefe.get_meta("nombre"), rango if _juego.ui.ronda == _juego.FASE_JEFA else "Oleada %d  ·  %s" % [_juego.ui.ronda, rango]]
	Efectos.avisar("momento", jefe._quien(), jefe.position)
	Efectos.temblar("jefe_llega", jefe.position)


## Con algo encima del titulo es el de un jefe: mas grande y en rojo.
func _pintar(titulo: String, encima := "") -> void:
	_pendiente = []
	_fila = 1 if encima else 0
	var letra := 34 if encima else 24
	_titulo.text = titulo
	_titulo.add_theme_font_size_override("font_size", letra)
	_encima.text = encima
	var ancho := Piezas.TITULOS.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, letra).x
	_largo = clampi(ceili(ancho / PUNTOS) + 64, 150, MIDE.x)
	size = Vector2(_largo, MIDE.y) * PUNTOS
	_titulo.position = Vector2(0, 14 if encima else 0)
	_titulo.size = size
	_encima.position = Vector2(0, 11)
	_encima.size = Vector2(size.x, 20)
	_tiempo = 0.0
	_avanzar()
	show()


func _process(delta: float) -> void:
	_vigilar_jefe()
	if not visible:
		if _pendiente:
			_pintar.callv(_pendiente)
		return
	_tiempo += delta / Engine.time_scale
	# La eleccion de las bendiciones ya dice que oleada se ha superado.
	if _tiempo > ENTRA + DURA + SALE or _juego.cartas.eleccion.visible:
		hide()
		return
	_avanzar()


## Por donde va el brochazo al pintarse y al borrarse. Con la vibracion quitada en Ajustes, sale y se va de golpe.
func _avanzar() -> void:
	position = Vector2(Pantalla.centrar(self, size).x, _juego.ui.franja().position.y + ARRIBA)
	var t := floorf(_tiempo * PASOS) / PASOS
	var recorre := _largo + CERDAS
	var hasta := recorre * clampf((t + 1.0 / PASOS) / ENTRA, 0.0, 1.0)
	var desde := recorre * clampf((t - ENTRA - DURA) / SALE, 0.0, 1.0)
	if Efectos.sacudidas == Efectos.QUIETO:
		hasta = recorre
		desde = 0.0
	if hasta == _hasta and desde == _desde and _tiempo > 0:
		return
	_hasta = hasta
	_desde = desde
	var x := floorf(maxf(0.0, desde - CERDAS / 2)) * PUNTOS
	_ventana.position = Vector2(x, 0)
	_ventana.size = Vector2(maxf(0.0, floorf(minf(_largo, hasta - CERDAS / 2 if hasta < recorre else hasta)) * PUNTOS - x), size.y)
	for t2: Label in [_titulo, _encima]:
		t2.position.x = -x
	queue_redraw()


## Renglon a renglon: cada cerda va un poco por delante o por detras. La mitad izquierda sale de la punta por donde empieza el
## brochazo y la derecha, de la punta por donde acaba. Asi vale para cualquier largo sin estirarlo.
func _draw() -> void:
	for y in MIDE.y:
		# Cada cerda cambia de punta por un sitio distinto, para que no se vea la junta.
		var medio := _largo / 2 + roundi(sin((y / 2) * 7.7) * 46.0)
		var atras := fposmod(sin((y / 2) * 12.9898) * 437.58, 1.0) * CERDAS
		var a := maxi(0, floori(_desde - atras))
		var b := mini(_largo, floori(_hasta - atras))
		_tira(y, a, mini(b, medio), 0)
		_tira(y, maxi(a, medio), b, MIDE.x - _largo)


func _tira(y: int, a: int, b: int, corre: int) -> void:
	if b > a:
		draw_texture_rect_region(TRAZO, Rect2(Vector2(a, y) * PUNTOS, Vector2(b - a, 1) * PUNTOS), Rect2(a + corre, _fila * MIDE.y + y, b - a, 1))
