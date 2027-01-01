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
## Pixeles que va por encima del suelo quien vuela, y lo mas que sube. Mantiene la altura al atacar.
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

# --- La respuesta a los golpes. Todo es dibujo, y sus numeros estan en efectos_fichas.gd. ---
const Fichas := preload("res://juego/efectos_fichas.gd")
## VIVA copia a su dueno. En las demas va por su cuenta, aunque el dueno ya no exista: espera el proyectil que la mata, cae,
## se queda en el suelo y se deshace.
enum {VIVA, ESPERA, CAE, YACE, SE_VA}
var estado := VIVA
## Vida que ya ha perdido pero que aun no se ha visto bajar, porque lo que le han lanzado va por el aire.
var pendiente := 0.0
## Golpes que vienen por el aire: [lo que falta, hacia donde empuja, fuerza, cuanto quita].
var _vienen: Array[Array] = []
## Si hay algo que mover ademas de copiar al dueno.
var _responde := false
var _luz := 0.0
var _ultima_luz := -1000
var _congela := 0.0
var _queja := 0.0
var _empujon := Vector2.ZERO
var _empuja := 0.0
## Lo que lleva cayendo a su sitio un edificio nuevo. En negativo, lo que le falta para empezar.
var _asienta := INF
var _brilla := 0.0
## Al morir: quien era, de que tamano, si era un jefe y los segundos que lleva o que le quedan en este estado.
var _quien := ""
var _escala_efectos := 1.0
var _es_jefe := false
var _reloj := 0.0
var _golpe_final := []
var _ha_tocado := false
var _derrumba := false
## Desde cuantos pixeles por encima de los pies un dibujo es de los grandes, que apenas retroceden.
const GRANDE := 105.0
## Lo que dura el dibujo de un disparo. El resto de la pausa entre dos, el arquero recarga.
const DISPARO := 0.6
## Fotogramas por segundo de la caida.
const CAIDA := 5.0
var _pisa := ""
var _ultima_pisada := -1
## Los que estan en el suelo, del mas viejo al mas nuevo.
static var _cuerpos: Array[Figura] = []
static var _telas := {}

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
	u.figuras.append(f)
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
	if Efectos.eventos.get("paso", {}).has(dueno._quien()):
		_pisa = dueno._quien()
	_copiar(0.0)


func _process(delta: float) -> void:
	if estado != VIVA:
		_acabar(delta)
	elif dueno.is_node_ready():
		if dueno.rango != _rango:
			_cambiar_rango()
		if _responde and _responder(delta):
			return
		_copiar(delta)
		if _responde:
			_desplazar()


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


## Un edificio recien construido cae a su sitio y se asienta con un rebote.
func asentar(tarda := 0.0) -> void:
	_asienta = -tarda
	_responde = true


## Un repaso de luz de abajo arriba: al mejorar un edificio.
func brillar() -> void:
	_brilla = Fichas.OBRA.brillo
	_responde = true
	material = _tela(3, _apoyo.y)


## Deja de depender de su dueno y se va por su cuenta: "deshacer" (al venderlo) o "derrumbe" (al destruirlo).
func despedir(como: String) -> void:
	for f in dueno.figuras:
		if f.estado == VIVA:
			f._irse(Fichas.OBRA.derrumbe if como == "derrumbe" else Fichas.OBRA.desmonte, como == "derrumbe")


## El dueno se va del mapa. Si ya habia muerto, el dibujo acaba lo que estaba haciendo.
func retirar() -> void:
	if estado == VIVA:
		set_process(false)
		sombra.queue_free()
		queue_free()
	else:
		dueno = null


func _exit_tree() -> void:
	_cuerpos.erase(self)


## Lo que se ve por encima del suelo del mapa el sitio donde le dan.
func alto_golpe() -> float:
	return subida * ESCALA + alto_cuerpo() + Fichas.ALTO_GOLPE


## De eso, lo que es por ir volando o por ser un jefe, que es mucho mas alto.
func alto_cuerpo() -> float:
	return vuelo * ESCALA + Fichas.ALTO_JEFE.get(dueno._quien(), 0.0)


## Un golpe. Si es de algo que va por el aire, no se nota hasta que llega. quita: la vida que baja.
func golpear(hacia: Vector2, fuerza: int, tarda: float, quita: float) -> void:
	_responde = true
	if tarda > 0.0:
		_vienen.append([tarda, hacia, fuerza, quita])
		pendiente += quita
	else:
		_encajar(hacia, fuerza)


func _encajar(hacia: Vector2, fuerza: int) -> void:
	var g := Fichas.GOLPE
	var ahora := Time.get_ticks_msec()
	# Los grandes ocupan mucha pantalla: destellan menos rato y menos veces.
	var grande := _apoyo.y > GRANDE
	if Efectos.sacudidas > (Efectos.QUIETO if fuerza else Efectos.REDUCIDO) and ahora - _ultima_luz >= g.cada[int(grande)] * 1000 and _asienta == INF:
		_ultima_luz = ahora
		_luz = g.destello[fuerza] * (0.6 if grande else 1.0)
		material = _tela(0)
	if hacia != Vector2.ZERO:
		var lejos: float = g.retroceso[fuerza]
		if grande:
			lejos *= 0.5
		_empujon = (hacia * lejos).round()
		_empuja = g.vuelve
	_congela = maxf(_congela, g.pausa[fuerza])
	if _queja <= 0.0:
		_queja = g.queja


## Se queda clavada un instante, al dar o recibir un golpe fuerte. Solo el dibujo: la unidad sigue a lo suyo.
func congelar(cuanto: float) -> void:
	if cuanto > 0.0:
		_congela = maxf(_congela, cuanto)
		_responde = true


## Lo que ha pasado desde el ultimo fotograma. Devuelve si esta clavada.
func _responder(delta: float) -> bool:
	if not _vienen.is_empty():
		var i := 0
		while i < _vienen.size():
			var golpe := _vienen[i]
			golpe[0] -= delta
			if golpe[0] > 0.0:
				i += 1
				continue
			pendiente -= golpe[3]
			_vienen.remove_at(i)
			_encajar(golpe[1], golpe[2])
		if _vienen.is_empty():
			pendiente = 0.0
	if _luz > 0.0:
		_luz -= delta
		if _luz <= 0.0:
			material = null
	if _congela > 0.0:
		_congela -= delta
		return true
	_queja = maxf(0.0, _queja - delta)
	_empuja = maxf(0.0, _empuja - delta)
	if _brilla > 0.0:
		_brilla -= delta
		self_modulate.a = clampf(_brilla / Fichas.OBRA.brillo, 0.02, 1.0)
		if _brilla <= 0.0:
			material = null
			self_modulate.a = 1.0
	if _asienta < INF:
		var antes := _asienta
		_asienta += delta
		var cae: float = Fichas.OBRA.asienta * 0.5
		if antes < cae and _asienta >= cae and pieza == 0:
			dueno.efecto("levantar")
		if _asienta >= Fichas.OBRA.asienta:
			_asienta = INF
	_responde = _luz > 0.0 or _queja > 0.0 or _empuja > 0.0 or _brilla > 0.0 or _asienta < INF or not _vienen.is_empty()
	return false


## Despues de copiar al dueno, lo que se aparta de el. La sombra no se mueve: esta en el suelo.
func _desplazar() -> void:
	if _empuja > 0.0:
		# Atras de golpe, y vuelve en dos pasos.
		offset += _empujon if _empuja > Fichas.GOLPE.vuelve * 0.5 else (_empujon * 0.5).round()
	if _asienta < INF:
		visible = visible and _asienta >= 0.0
		sombra.visible = visible
		var t := clampf(_asienta / Fichas.OBRA.asienta, 0.0, 1.0)
		var alto: float = Fichas.OBRA.cae_desde * (1.0 - 4.0 * t * t if t < 0.5 else 0.25 * sin((t - 0.5) * TAU))
		offset.y -= roundf(maxf(alto, 0.0))


## Su dueno ha muerto. Cae cuando le llega el golpe.
func morir(tarda: float) -> void:
	_quien = dueno._quien()
	_escala_efectos = dueno.get_meta("tamano_efectos", 1.0)
	_es_jefe = Fichas.FUERZA.get(_quien, 0) > 1
	_golpe_final = [dueno._golpe_hacia, dueno._golpe_fuerza]
	# Los que caen juntos no caen a la vez: cada uno, un poco antes o despues.
	estado = ESPERA
	_reloj = tarda
	if tarda <= 0.0:
		_caer()


func _caer() -> void:
	estado = CAE
	_vienen.clear()
	pendiente = 0.0
	_reloj = 0.0
	_empujon = (_golpe_final[0] * Fichas.GOLPE.retroceso[_golpe_final[1]] * (1.0 if _apoyo.y > GRANDE else 2.0)).round()
	pause()


func _acabar(delta: float) -> void:
	if _responde and _responder(delta):
		return
	match estado:
		ESPERA:
			_reloj -= delta
			if not is_playing():
				_poner("reposo")
			if _reloj <= 0.0:
				_caer()
		CAE:
			_reloj += delta
			var ultimo := sprite_frames.get_frame_count("morir_%d" % direccion) - 1
			animation = "morir_%d" % direccion
			frame = mini(int(_reloj * CAIDA), ultimo)
			offset = -_apoyo - Vector2(0, roundf(subida)) + (_empujon * minf(_reloj * 4.0, 1.0)).round()
			sombra.offset = offset
			if vuelo > 0.0:
				# Quien muere volando cae a plomo.
				var suelo := position.y - roundf(vuelo) * ESCALA
				vuelo = maxf(0.0, vuelo - delta * 190.0)
				position.y = suelo + roundf(vuelo) * ESCALA
				offset.y -= roundf(vuelo) * 2.0
				sombra.position.y = suelo
			if not _ha_tocado and frame >= ultimo - 1 and vuelo <= 0.0:
				_ha_tocado = true
				Efectos.avisar("desplome", _quien, _suelo(), Vector2.ZERO, _escala_efectos)
				if _es_jefe:
					Efectos.temblar("jefe_cae", _suelo())
			if _ha_tocado and _reloj * CAIDA > ultimo + 1:
				_yacer()
			sombra.animation = animation
			sombra.frame = frame
		YACE:
			_reloj -= delta
			if _reloj <= 0.0:
				Efectos.avisar("restos", _quien, _suelo())
				_irse(Fichas.CUERPOS.se_deshace * (2.0 if _es_jefe else 1.0))
		SE_VA:
			_reloj -= delta
			if _reloj <= 0.0:
				set_process(false)
				if dueno:
					dueno.figuras.erase(self)
				sombra.queue_free()
				queue_free()
				return
			var queda := _reloj / _brilla
			self_modulate.a = queda
			sombra.self_modulate.a = queda
			if _derrumba:
				# Tiembla de lado a lado mientras se viene abajo.
				offset.x = -_apoyo.x + (float(int(_reloj * 24.0) % 2) if queda > 0.5 else 0.0)


## Donde esta en el mapa, sin lo que sube el suelo.
func _suelo() -> Vector2:
	return position - Vector2(0, vuelo * ESCALA)


func _yacer() -> void:
	estado = YACE
	_reloj = Fichas.CUERPOS.queda_jefe if _es_jefe else Fichas.CUERPOS.queda
	# Algo mas apagado, y por detras de quien pase por encima.
	modulate = Color(0.8, 0.76, 0.78)
	position.y -= 6.0
	offset.y += 12.0
	_cuerpos.append(self)
	var caben: int = Fichas.CUERPOS.tope[Efectos.actual.calidad if Efectos.actual else Efectos.BAJO]
	if _cuerpos.size() > caben:
		_cuerpos[0]._reloj = 0.0
		_cuerpos.pop_front()


func _irse(dura: float, derrumba := false) -> void:
	estado = SE_VA
	_derrumba = derrumba
	_responde = false
	_reloj = dura
	_brilla = dura
	pause()
	material = _tela(2, _apoyo.y) if derrumba else _tela(1)
	sombra.material = _tela(1)
	_cuerpos.erase(self)


## El material de cada cosa, uno para todos los que hacen lo mismo. modo: ver figura.gdshader.
static func _tela(modo: int, alto := 0.0) -> ShaderMaterial:
	var clave := Vector2(modo, alto)
	if not _telas.has(clave):
		var tela := ShaderMaterial.new()
		tela.shader = preload("res://juego/figura.gdshader")
		tela.set_shader_parameter("modo", modo)
		tela.set_shader_parameter("alto", alto)
		_telas[clave] = tela
	return _telas[clave]


## La llamarada de la hoguera cuando suelta una flecha, o el tiron de la torreta.
func disparar() -> void:
	if not sprite_frames.has_animation(&"atacar_0"):
		_empujon = Vector2(0, Fichas.TIRON[0])
		_empuja = Fichas.TIRON[1]
		_responde = true
		return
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
		vuelo = move_toward(vuelo, VUELO if dueno.vida > 0 else 0.0, delta * 150.0)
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
	if _queja > 0.0 and dueno.animation != "atacar":
		_quieto = 0.0
		pause()
		animation = "dano_%d" % direccion
		frame = mini(int((1.0 - _queja / Fichas.GOLPE.queja) * 3.0), 2)
		return
	if dueno.animation == "dano":
		# Ya le han dado, pero lo que le han lanzado aun no ha llegado: sigue como estaba.
		if not is_playing():
			_poner("reposo")
		return
	if dueno.animation != "caminar":
		_quieto = 0.0
		pause()
		animation = "%s_%d" % [dueno.animation, direccion]
		frame = dueno.frame
		return
	_quieto = 0.0 if dueno.is_playing() else _quieto + delta
	# Entre dos disparos, el arquero coge otra flecha, la pone en la cuerda y empieza a tirar.
	if dueno._peleando and _quieto > 0.0 and sprite_frames.has_animation(&"tensar_0"):
		pause()
		animation = "tensar_%d" % direccion
		var recarga: float = maxf(0.1, dueno.datos.pausa - DISPARO)
		frame = clampi(int((1.0 - dueno._espera / recarga) * 3.0), 0, 2)
		return
	speed_scale = dueno.speed_scale * ((1.5 if dueno.volador else 3.0) if dueno.corriendo and dueno.is_playing() else 1.0) * dueno.prisa
	# Un paron de un instante no cuenta: si no, el paso se cortaria a cada momento.
	_poner("caminar" if _quieto < 0.12 and dueno.activa else "reposo")
	# Los animales grandes levantan polvo dos veces en cada vuelta del paso.
	if _pisa and _quieto == 0.0 and frame % 4 == 0 and frame != _ultima_pisada and dueno.activa:
		Efectos.avisar("paso", _pisa, dueno.position, -Vector2.from_angle(dueno.rotation))
	_ultima_pisada = frame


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
