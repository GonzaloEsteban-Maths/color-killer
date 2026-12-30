class_name Figura
extends AnimatedSprite2D
## El dibujo en 8 direcciones de una unidad o un edificio. La unidad sigue mandando: aqui solo se copia
## donde esta, hacia donde mira y que hace. No cambia ninguna regla.

## Los dibujos llevan 2 pixeles por cada unidad del mapa.
const ESCALA := 0.5

var dueno: Unidad
var direccion := 0
## Pixeles que sube el suelo donde pisa.
var subida := 0.0
## Pixeles que va por encima del suelo quien vuela, y lo mas que sube. Para atacar baja.
var vuelo := 0.0
const VUELO := 60.0
var sombra := AnimatedSprite2D.new()
## Un trozo de muralla lleva un dibujo por cada sitio que ocupa: cual es este, y a cuanto queda del centro.
var pieza := 0
var desvio := Vector2.ZERO

var _terreno: Callable
var _apoyo: Vector2
var _quieto := 0.0
## Segundos desde el ultimo cambio de direccion.
var _sin_girar := 0.0
var _disparando := false
var _carpeta := ""
var _rango := 0

## Los dibujos y sus datos se preparan una sola vez por carpeta.
static var _listos := {}
## Las hojas que se estan cargando en segundo plano.
static var _pedidos := {}


## terreno: funcion que dice cuantos pixeles sube el suelo en un punto del mapa.
static func vestir(u: Unidad, carpeta: String, terreno: Callable) -> Figura:
	var f := Figura.new()
	f.dueno = u
	f._terreno = terreno
	f._carpeta = carpeta
	var listo := _preparar(carpeta)
	f._apoyo = listo.apoyo
	f.sprite_frames = listo.dibujos
	f.sombra.sprite_frames = listo.sombras
	for s: AnimatedSprite2D in [f, f.sombra]:
		s.centered = false
		s.scale = Vector2.ONE * ESCALA
	u.self_modulate.a = 0.0
	if not u is Edificio:
		u.ready.connect(func() -> void: u._sombra.hide())
	u.tree_exiting.connect(f.retirar)
	return f


func _ready() -> void:
	animation_finished.connect(func() -> void: _disparando = false)
	subida = _terreno.call(dueno.position + desvio)
	# La unidad entra en la escena un instante despues que su dibujo.
	if not dueno.is_node_ready():
		await dueno.ready
	direccion = _hacia(dueno.rotation)
	vuelo = VUELO if dueno.volador else 0.0
	_copiar(0.0)


func _process(delta: float) -> void:
	if dueno.is_node_ready():
		if dueno.rango != _rango:
			_cambiar_rango()
		_copiar(delta)


## El aspecto de cada rango esta en su carpeta: lancero_1, lancero_2 y lancero_3. La sombra es siempre la del primero.
func _cambiar_rango() -> void:
	_rango = dueno.rango
	var carpeta := "%s_%d" % [_carpeta.trim_suffix("_1"), _rango + 1]
	if not _carpeta.ends_with("_1") or not FileAccess.file_exists(carpeta + "/datos.json") or not ResourceLoader.exists(carpeta + "/morir.png"):
		return
	var accion := animation
	var antes := frame
	var progreso := frame_progress
	var animando := is_playing()
	sprite_frames = _preparar(carpeta).dibujos
	animation = accion
	if animando:
		play(accion)
	set_frame_and_progress(antes, progreso)


## Otro dibujo entero, con su sombra: una torreta al mejorarla.
func cambiar(carpeta: String) -> void:
	var listo := _preparar(carpeta)
	_carpeta = carpeta
	_apoyo = listo.apoyo
	sprite_frames = listo.dibujos
	sombra.sprite_frames = listo.sombras
	play(&"reposo_0")


func retirar() -> void:
	sombra.queue_free()
	queue_free()


## La llamarada de la hoguera cuando suelta una flecha.
func disparar() -> void:
	_disparando = true
	stop()
	_poner("atacar" if dueno.animation == "fuerte" else "atacar_debil")


func _copiar(delta: float) -> void:
	position = ((dueno.position + desvio) / ESCALA).round() * ESCALA
	subida = move_toward(subida, _terreno.call(dueno.position + desvio), delta * 90.0)
	offset = -_apoyo - Vector2(0, roundf(subida) * ESCALA / scale.y)
	modulate = dueno.modulate
	visible = dueno.visible
	if dueno.has_meta("forma") or dueno.has_meta("formas"):
		# La muralla no se mueve: cada fotograma es una manera de unirse a las de al lado.
		animation = &"reposo_0"
		pause()
		frame = dueno.get_meta("formas")[pieza] if dueno.has_meta("formas") else dueno.get_meta("forma")
	elif dueno is Edificio:
		if dueno.vida <= 0 or not _disparando:
			_poner(dueno.animation if sprite_frames.has_animation(dueno.animation + "_0") else &"reposo")
	else:
		_copiar_postura(delta)
	sombra.position = position
	sombra.offset = offset
	if dueno.volador:
		vuelo = move_toward(vuelo, VUELO if dueno.vida > 0 and not dueno._peleando else 0.0, delta * 150.0)
		var alto := roundf(vuelo)
		# Se ordena como si estuviera mas adelante, para que no lo tapen las tropas por encima de las que pasa.
		position.y += alto * ESCALA
		offset.y -= alto * 2.0
	sombra.visible = visible
	sombra.animation = animation
	sombra.frame = frame


func _copiar_postura(delta: float) -> void:
	if dueno.vida > 0:
		_sin_girar += delta
		var pasado := absf(angle_difference(dueno.rotation, (direccion + 2) * Movimiento.SECTOR))
		# Hay que pasarse un poco del limite entre dos direcciones, para que el dibujo no parpadee.
		if pasado > Movimiento.SECTOR / 2 + Movimiento.HISTERESIS and _sin_girar >= Movimiento.PAUSA_GIRO:
			direccion = _hacia(dueno.rotation)
			_sin_girar = 0.0
	if dueno.animation != "caminar":
		_quieto = 0.0
		pause()
		animation = "%s_%d" % [dueno.animation, direccion]
		frame = dueno.frame
		return
	_quieto = 0.0 if dueno.is_playing() else _quieto + delta
	speed_scale = dueno.speed_scale * ((1.5 if dueno.volador else 3.0) if dueno.corriendo and dueno.is_playing() else 1.0) * dueno.prisa
	# Un paron de un instante no cuenta: si no, el paso se cortaria a cada momento.
	_poner("caminar" if _quieto < 0.12 and dueno.activa else "reposo")


func _poner(accion: String) -> void:
	var clave := "%s_%d" % [accion, direccion]
	if animation == clave and is_playing():
		return
	# Al girar sin cambiar de accion, el paso sigue por donde iba.
	var sigue := animation.begins_with(accion + "_") and is_playing()
	var antes := frame
	var progreso := frame_progress
	play(clave)
	if sigue:
		set_frame_and_progress(antes, progreso)


## 0 es sur y sigue por suroeste, oeste... como las filas de las hojas.
func _hacia(angulo: float) -> int:
	return 0 if dueno is Edificio else posmod(roundi(angulo / (PI / 4)) - 2, 8)


## Empieza a cargar una figura en segundo plano, para que cuando salga ya este lista y el juego no de un tiron.
static func adelantar(carpeta: String) -> void:
	if _listos.has(carpeta):
		return
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + "/datos.json"))
	for nombre: String in datos.animaciones:
		for hoja: String in ["%s/%s.png" % [carpeta, nombre], "%s/sombra_%s.png" % [carpeta, nombre]]:
			if hoja not in _pedidos and ResourceLoader.exists(hoja):
				ResourceLoader.load_threaded_request(hoja)
				_pedidos[hoja] = true


## La hoja que ya se pidio, o la que toque cargar ahora.
static func _hoja(ruta: String) -> Texture2D:
	return ResourceLoader.load_threaded_get(ruta) if _pedidos.erase(ruta) else load(ruta)


static func _preparar(carpeta: String) -> Dictionary:
	if not _listos.has(carpeta):
		_listos[carpeta] = _cargar(carpeta)
	return _listos[carpeta]


static func _cargar(carpeta: String) -> Dictionary:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + "/datos.json"))
	return {
		"apoyo": Vector2(datos.apoyo[0], datos.apoyo[1]),
		"dibujos": _montar(carpeta + "/", datos),
		"sombras": _montar(carpeta + "/sombra_", datos) if ResourceLoader.exists("%s/sombra_%s.png" % [carpeta, datos.animaciones.keys()[0]]) else null,
	}


## Una animacion por accion y direccion: "caminar_3" es la fila 3 de caminar.png.
static func _montar(prefijo: String, datos: Dictionary) -> SpriteFrames:
	var celda := Vector2(datos.celda[0], datos.celda[1])
	var dibujos := SpriteFrames.new()
	for nombre: String in datos.animaciones:
		var hoja: Texture2D = _hoja(prefijo + nombre + ".png")
		for fila in int(hoja.get_height() / celda.y):
			var clave := "%s_%d" % [nombre, fila]
			dibujos.add_animation(clave)
			dibujos.set_animation_loop(clave, not nombre.begins_with("atacar"))
			dibujos.set_animation_speed(clave, datos.animaciones[nombre].velocidad)
			for columna in int(datos.animaciones[nombre].fotogramas):
				var trozo := AtlasTexture.new()
				trozo.atlas = hoja
				trozo.region = Rect2(Vector2(columna, fila) * celda, celda)
				dibujos.add_frame(clave, trozo)
	return dibujos
