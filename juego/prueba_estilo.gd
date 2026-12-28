extends Node2D
## Escena suelta para elegir el aspecto nuevo: un guerrero en 8 direcciones sobre el vado de la selva.
## No forma parte de la partida ni toca sus reglas. Los dibujos los crean los programas de disenos/modelos.

const CARPETA := "res://disenos/prueba_estilo/"
const ACABADOS := ["a", "b"]
const NOMBRES := ["A · Píxel art marcado", "B · Prerrenderizado clásico"]
## Como en el juego: 2 casillas por segundo. Aqui una casilla son 24 pixeles.
const VELOCIDAD := 48.0
const TAMANO := Vector2(1480, 960)
## Recorrido de la demostracion: camina en las 8 direcciones y golpea al final de cada tramo.
const PASEO := [Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)]
const INICIO := Vector2(883, 357)

var acabado := 0
var nivel := 1
var demostracion := true
## Direccion del dibujo: 0 es sur y sigue por suroeste, oeste... como las filas de las hojas.
var direccion := 0
var accion := "reposo"
var posicion := INICIO

var _destino := Vector2.INF
var _tramo := 0
var _recorrido := 0.0
var _celda: Vector2i
var _dibujos: Array[SpriteFrames] = []
var _piezas: Array[Sprite2D] = []

@onready var _suelo: Sprite2D = $Suelo
@onready var _sombra: AnimatedSprite2D = $Suelo/Sombra
@onready var _guerrero: AnimatedSprite2D = $Suelo/Mundo/Guerrero
@onready var _camara: Camera2D = $Camara
@onready var _texto: Label = $Rotulo/Texto


func _ready() -> void:
	var datos := _leer("guerrero/datos.json")
	_celda = Vector2i(datos.celda[0], datos.celda[1])
	for carpeta: String in ACABADOS + ["sombra"]:
		_dibujos.append(_montar(carpeta, datos.animaciones))
	_sombra.sprite_frames = _dibujos[2]
	for s: AnimatedSprite2D in [_guerrero, _sombra]:
		s.centered = false
		s.offset = -Vector2(datos.apoyo[0], datos.apoyo[1])
	for pieza: Dictionary in _leer("vado/vado.json").piezas:
		var p := Sprite2D.new()
		p.centered = false
		p.position = Vector2(pieza.x, pieza.y)
		p.offset = (Vector2(-88, -144) if pieza.n.begins_with("arbol") else Vector2(-40, -48)) - Vector2(0, pieza.sube)
		p.set_meta("nombre", pieza.n)
		$Suelo/Mundo.add_child(p)
		_piezas.append(p)
	_guerrero.animation_finished.connect(_al_acabar)
	get_viewport().size_changed.connect(_encuadrar)
	cambiar_acabado(0)


func _leer(ruta: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CARPETA + ruta))


## Una animacion por accion y direccion: "caminar_3" es la fila 3 de caminar.png.
func _montar(carpeta: String, animaciones: Dictionary) -> SpriteFrames:
	var dibujos := SpriteFrames.new()
	for nombre: String in animaciones:
		var hoja: Texture2D = load(CARPETA + "guerrero/%s/%s.png" % [carpeta, nombre])
		for fila in 8:
			var clave := "%s_%d" % [nombre, fila]
			dibujos.add_animation(clave)
			dibujos.set_animation_loop(clave, nombre != "atacar")
			dibujos.set_animation_speed(clave, animaciones[nombre].velocidad)
			for columna in int(animaciones[nombre].fotogramas):
				var trozo := AtlasTexture.new()
				trozo.atlas = hoja
				trozo.region = Rect2(Vector2(columna, fila) * Vector2(_celda), _celda)
				dibujos.add_frame(clave, trozo)
	return dibujos


func cambiar_acabado(cual: int) -> void:
	acabado = cual
	var carpeta: String = CARPETA + "vado/%s/" % ACABADOS[cual]
	_suelo.texture = load(carpeta + "suelo.png")
	for p in _piezas:
		p.texture = load(carpeta + p.get_meta("nombre") + ".png")
	var fotograma := _guerrero.frame
	var progreso := _guerrero.frame_progress
	_guerrero.sprite_frames = _dibujos[cual]
	_poner(accion)
	_guerrero.set_frame_and_progress(fotograma, progreso)
	_encuadrar()


func _poner(nueva: String) -> void:
	var clave := "%s_%d" % [nueva, direccion]
	if _guerrero.animation == clave and _guerrero.is_playing():
		return
	# Al girar sin cambiar de accion, el paso sigue por donde iba.
	var fotograma := _guerrero.frame if nueva == accion else 0
	var progreso := _guerrero.frame_progress if nueva == accion else 0.0
	accion = nueva
	_guerrero.play(clave)
	_guerrero.set_frame_and_progress(fotograma, progreso)


func mirar(hacia: Vector2) -> void:
	var nueva := posmod(roundi(hacia.angle() / (PI / 4)) - 2, 8)
	if nueva != direccion:
		# Asi, en diagonal, los pasos a lo ancho y a lo alto van a la vez y no tiembla.
		posicion = posicion.round()
	direccion = nueva


func atacar() -> void:
	if accion != "atacar":
		_poner("atacar")


func _al_acabar() -> void:
	accion = "reposo"
	_guerrero.play("reposo_%d" % direccion)
	if demostracion:
		_tramo = (_tramo + 1) % PASEO.size()
		_recorrido = 0.0


func _physics_process(delta: float) -> void:
	if accion != "atacar":
		var rumbo := _rumbo()
		if rumbo == Vector2.ZERO:
			# El paseo puede haber empezado un golpe al pedir el rumbo.
			if accion != "atacar":
				_poner("reposo")
		else:
			mirar(rumbo)
			posicion = (posicion + rumbo * VELOCIDAD * delta).clamp(Vector2(20, 50), TAMANO - Vector2(20, 10))
			_poner("caminar")
	_guerrero.position = posicion.round()
	_sombra.position = _guerrero.position
	_colocar_camara()


func _process(_delta: float) -> void:
	_sombra.animation = _guerrero.animation
	_sombra.frame = _guerrero.frame


func _rumbo() -> Vector2:
	var teclas := Vector2(
		float(_tecla(KEY_RIGHT, KEY_D)) - float(_tecla(KEY_LEFT, KEY_A)),
		float(_tecla(KEY_DOWN, KEY_S)) - float(_tecla(KEY_UP, KEY_W)))
	if teclas != Vector2.ZERO:
		demostracion = false
		_destino = Vector2.INF
		return teclas.normalized()
	if demostracion:
		if _recorrido >= 0.8:
			atacar()
			return Vector2.ZERO
		_recorrido += get_physics_process_delta_time()
		return PASEO[_tramo].normalized()
	if _destino != Vector2.INF and posicion.distance_to(_destino) > 2.0:
		return posicion.direction_to(_destino)
	_destino = Vector2.INF
	return Vector2.ZERO


func _tecla(una: Key, otra: Key) -> bool:
	return Input.is_physical_key_pressed(una) or Input.is_physical_key_pressed(otra)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			acercar(nivel + 1)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			acercar(nivel - 1)
		elif evento.button_index == MOUSE_BUTTON_LEFT:
			demostracion = false
			_destino = get_global_mouse_position()
		elif evento.button_index == MOUSE_BUTTON_RIGHT and accion != "atacar":
			demostracion = false
			_destino = Vector2.INF
			mirar(get_global_mouse_position() - posicion)
			atacar()
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.physical_keycode:
			KEY_TAB: cambiar_acabado(1 - acabado)
			KEY_SPACE:
				demostracion = false
				atacar()
			KEY_1: acercar(1)
			KEY_2: acercar(2)
			KEY_3: acercar(3)
			KEY_P:
				demostracion = not demostracion
				_recorrido = 0.0
				posicion = INICIO


func acercar(cual: int) -> void:
	nivel = clampi(cual, 1, 3)
	_encuadrar()


## Cada pixel del dibujo ocupa justo 1, 2 o 3 pixeles de la pantalla, sea cual sea la ventana.
func _encuadrar() -> void:
	_camara.zoom = Vector2.ONE * nivel / _estirado()
	_texto.text = "%s     Zoom %d×\nTab: cambiar A/B  ·  Clic o WASD: andar  ·  Espacio o clic derecho: atacar  ·  1, 2, 3: zoom  ·  P: paseo" % [NOMBRES[acabado], nivel]
	_colocar_camara()


func _estirado() -> float:
	return get_viewport().get_final_transform().get_scale().x


func _colocar_camara() -> void:
	var medio := get_viewport_rect().size * _estirado() / 2.0
	var limite := (medio / nivel).min(TAMANO / 2.0)
	var centro := _guerrero.position.clamp(limite, TAMANO - limite)
	# La esquina de la vista cae en un pixel entero: si no, la imagen temblaria.
	_camara.position = ((centro * nivel - medio).round() + medio) / nivel
