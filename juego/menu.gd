extends Control
## Menu de inicio: una cueva pintada. El raton es la antorcha y una mano senala la opcion elegida.
## En una pared esta el titulo y en otra, los niveles. De una a otra se va andando por el pasadizo.

const CUEVA := preload("res://disenos/menu/cueva.png")
const MANO := preload("res://disenos/menu/mano.png")
const ARO := preload("res://disenos/menu/aro.png")
const ANTORCHA := preload("res://juego/antorcha.gdshader")
const HUESO := Color("f4e8cc")
const FUEGO := Color("ffc766")
const SOMBRA := Color("221716")
## Cada opcion ocupa un tercio del ancho.
const OPCIONES := Rect2(36, 572, 296, 124)
## Las pinturas ocupan mas que la pared: con cuatro, salen un poco por cada lado.
const CUADROS := Rect2(-112, 142, 296, 420)
## Donde empieza la pared de los niveles.
const PARED_NIVELES := 1500.0
## Cada pared se disena en este tamano y va en el centro de la pantalla. El dibujo de la cueva empieza antes: sobra roca.
const PARED := Vector2(960, 720)
const ESQUINA_CUEVA := Vector2(480, 180)
const SEGUNDOS_ANDANDO := 1.5

var musica: Musica
var _luz := ShaderMaterial.new()
var _centro := Vector2(640, 390)
var _sombra := ColorRect.new()
var _ajustes: Label
var _texto_musica: Label
## La cueva entera, que se mueve al andar, y los botones de cada pared.
var _cueva := Control.new()
var _letreros := Control.new()
var _botones: Array[Array] = [[], []]
var _andando := false
var _pared := 0
## De 0 a 1: cuanto se encoge la luz mientras se anda.
var _penumbra := 0.0
## Por donde se va, de una pared a la otra.
var _x := 0.0


func _ready() -> void:
	# Al volver de una partida, que no siga a doble velocidad ni suene su final.
	Engine.time_scale = 1.0
	Sonidos.callar_anuncio()
	musica = Musica.new("menu")
	add_child(musica)
	var pared := TextureRect.new()
	pared.texture = CUEVA
	pared.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pared.size = CUEVA.get_size() * 2.0
	pared.position = -ESQUINA_CUEVA
	pared.mouse_filter = MOUSE_FILTER_IGNORE
	_cueva.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_cueva)
	_cueva.add_child(pared)
	_sombra.mouse_filter = MOUSE_FILTER_IGNORE
	_luz.shader = ANTORCHA
	_sombra.material = _luz
	add_child(_sombra)
	# Los textos van por encima de la sombra, pero se mueven con la pared.
	_letreros.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_letreros)
	_texto(_letreros, Rect2(0, 44, 960, 36), "Tower defense del Paleolítico", 28, 3)
	_texto(_letreros, Rect2(0, 80, 960, 118), "Primal Defense", 86, 5)
	_opcion(0, "Jugar", _andar.bind(1))
	_opcion(1, "", _alternar_musica)
	_opcion(2, "Salir", get_tree().quit)
	_rotular_musica()
	Ajustes.yo.cerrado.connect(_rotular_musica)
	_x = PARED_NIVELES if Niveles.eligiendo else 0.0
	_ajustes = _texto(self, Rect2(790, 14, 150, 30), "Ajustes · Esc", 18, 2)
	_ajustes.mouse_filter = MOUSE_FILTER_STOP
	_ajustes.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_ajustes.mouse_entered.connect(_ajustes.add_theme_color_override.bind("font_color", FUEGO))
	_ajustes.mouse_exited.connect(_ajustes.add_theme_color_override.bind("font_color", HUESO))
	_ajustes.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Ajustes.yo.abrir())
	_texto(_letreros, Rect2(PARED_NIVELES, 40, 960, 96), "Elige un nivel", 66, 5)
	for i in Niveles.ORDEN.size():
		_cuadro(i)
	_opcion(1, "Volver", _andar.bind(0), 1)
	_pared = 1 if Niveles.eligiendo else 0
	Niveles.eligiendo = false
	get_viewport().size_changed.connect(_recolocar)
	_recolocar()
	_activar_botones()


func _recolocar() -> void:
	var mide := get_viewport_rect().size
	_sombra.size = mide
	_luz.set_shader_parameter("pantalla", mide)
	_ajustes.position.x = mide.x - 170
	_ir_a(_x)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and _pared == 1:
		get_viewport().set_input_as_handled()
		_andar(0)


## Camina por la cueva hasta la otra pared. La antorcha se balancea a cada paso.
func _andar(pared: int) -> void:
	if _andando:
		return
	_andando = true
	_pared = pared
	_activar_botones()
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_method(_ir_a, _x, PARED_NIVELES * pared, SEGUNDOS_ANDANDO)
	await t.finished
	_andando = false
	_activar_botones()


func _ir_a(x: float) -> void:
	_x = x
	var esquina := Pantalla.centrar(self, PARED) - Vector2(roundf(x / 2) * 2, 0)
	_cueva.position = esquina
	_letreros.position = esquina
	_penumbra = sin(x / PARED_NIVELES * PI)

## Solo se pueden elegir los botones de la pared que se tiene delante.
func _activar_botones() -> void:
	for i in 2:
		for boton: Button in _botones[i]:
			var sirve := i == _pared and not _andando
			boton.focus_mode = FOCUS_ALL if sirve else FOCUS_NONE
			boton.mouse_filter = MOUSE_FILTER_STOP if sirve else MOUSE_FILTER_IGNORE
	if not _andando:
		_botones[_pared][Niveles.ORDEN.find(Niveles.elegido) if _pared == 1 else 0].grab_focus()


func _process(delta: float) -> void:
	_centro = _centro.lerp(get_local_mouse_position().clamp(Vector2.ZERO, size), 1.0 - exp(-10.0 * delta))
	var t := Time.get_ticks_msec() / 1000.0
	var paso := Vector2(sin(t * 6.0) * 14.0, absf(sin(t * 6.0)) * 26.0) * _penumbra
	_luz.set_shader_parameter("centro", _centro + paso)
	_luz.set_shader_parameter("alcance", 1.0 - _penumbra * 0.35 + sin(t * 7.0) * 0.012 + sin(t * 11.3) * 0.01)


## Se elige con el raton o con las flechas e Intro.
func _opcion(i: int, rotulo: String, accion: Callable, pared := 0) -> void:
	var boton := _boton(OPCIONES, i, pared)
	var mano := TextureRect.new()
	mano.texture = MANO
	mano.size = Vector2(96, 120)
	mano.position.y = 2
	mano.mouse_filter = MOUSE_FILTER_IGNORE
	mano.hide()
	boton.add_child(mano)
	var texto := _texto(boton, Rect2(100, 0, 196, 124), rotulo, 36, 3)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if i == 1 and pared == 0:
		_texto_musica = texto
	boton.focus_entered.connect(func() -> void:
		mano.show()
		texto.add_theme_color_override("font_color", FUEGO))
	boton.focus_exited.connect(func() -> void:
		mano.hide()
		texto.add_theme_color_override("font_color", HUESO))
	boton.pressed.connect(func() -> void:
		Sonidos.sonar(get_tree(), "clic")
		accion.call())


## La pintura de un nivel. La elegida se ilumina y la rodea un aro.
func _cuadro(i: int) -> void:
	var nivel: Dictionary = Niveles.LISTA[Niveles.ORDEN[i]]
	var boton := _boton(CUADROS, i, 1)
	var dibujo := TextureRect.new()
	dibujo.texture = nivel.pintura
	dibujo.position = Vector2(10, 12)
	dibujo.size = Vector2(276, 276)
	dibujo.modulate = Color(0.6, 0.55, 0.55)
	dibujo.mouse_filter = MOUSE_FILTER_IGNORE
	boton.add_child(dibujo)
	var aro := TextureRect.new()
	aro.texture = ARO
	aro.position = Vector2(-2, 0)
	aro.size = Vector2(300, 300)
	aro.mouse_filter = MOUSE_FILTER_IGNORE
	aro.hide()
	boton.add_child(aro)
	var nombre := _texto(boton, Rect2(0, 306, 296, 50), nivel.nombre, 33, 3)
	_texto(boton, Rect2(0, 356, 296, 34), nivel.dificultad, 21, 2)
	boton.focus_entered.connect(func() -> void:
		aro.show()
		dibujo.modulate = Color.WHITE
		nombre.add_theme_color_override("font_color", FUEGO))
	boton.focus_exited.connect(func() -> void:
		aro.hide()
		dibujo.modulate = Color(0.6, 0.55, 0.55)
		nombre.add_theme_color_override("font_color", HUESO))
	boton.pressed.connect(_jugar.bind(Niveles.ORDEN[i], boton))


## Un boton invisible en su tercio de una de las dos paredes.
func _boton(sitio: Rect2, i: int, pared: int) -> Button:
	var boton := Button.new()
	boton.position = sitio.position + Vector2(PARED_NIVELES * pared + sitio.size.x * i, 0)
	boton.size = sitio.size
	boton.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for estado in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		boton.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	_letreros.add_child(boton)
	_botones[pared].append(boton)
	boton.mouse_entered.connect(func() -> void:
		if boton.focus_mode != FOCUS_NONE:
			boton.grab_focus())
	return boton


func _texto(padre: Control, sitio: Rect2, rotulo: String, tamano: int, sombra: int) -> Label:
	var texto := Label.new()
	texto.text = rotulo
	texto.position = sitio.position
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.add_theme_font_override("font", Piezas.TITULOS)
	texto.add_theme_font_size_override("font_size", tamano)
	texto.add_theme_color_override("font_color", HUESO)
	texto.add_theme_color_override("font_shadow_color", SOMBRA)
	texto.add_theme_constant_override("shadow_offset_x", 0)
	texto.add_theme_constant_override("shadow_offset_y", sombra)
	texto.mouse_filter = MOUSE_FILTER_IGNORE
	padre.add_child(texto)
	texto.size = sitio.size
	return texto


## La luz se cierra sobre la pintura y se abre desde la hoguera del nivel.
func _jugar(i: int, boton: Button) -> void:
	Sonidos.sonar(get_tree(), "desplegar")
	Niveles.elegido = i
	Transicion.ir(get_tree(), Niveles.actual().escena, boton.position + _letreros.position + Vector2(148, 150))


func _alternar_musica() -> void:
	musica.alternar()
	_rotular_musica()


func _rotular_musica() -> void:
	_texto_musica.text = "Música: no" if Musica.callada else "Música: sí"
