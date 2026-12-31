extends Control
## El final de la partida: alguien la pinta en la pared de la cueva, oleada a oleada, y debajo cuenta que paso.
## Las figuras las hace disenos/pinturas/generar_pinturas.js y lo ocurrido lo apunta relato.gd.

const FIGURAS := preload("res://disenos/pinturas/mural.png")
const CELDA := Vector2(48, 36)
const RAPTOR := 0
const TRICERATOPS := 1
const CUERNO_ROJO := 2
const SARKA := 3
const MAMUT := 8
const TRIBU := [5, 4, 6, 7, MAMUT, 19, 21]      # en el orden de las tarjetas
const LOBO := 14
const FUEGO := 9
const CENIZAS := 10
const MANO := 11
const CAIDO := 12
const SOL := 15
const PTERODACTILO := 16
const GALLIMIMUS := 17
const ANQUILOSAURIO := 18
const PAQUICEFALOSAURIO := 20
## Todo se coloca en este tamano y va en el centro de la pantalla.
const MIDE := Vector2(1240, 700)
const PARED := Rect2(20, 98, 1200, 340)
## Lo que tarda el campo de batalla en dar paso a la pared, y cada oleada en pintarse.
const PAUSA := 2.2
const POR_OLEADA := 0.55
const COMO_SE_LLAMAN := {"hoguera": "La gran hoguera", "torreta": "Las torretas", "lobo": "Los lobos de Ruk", "poderes": "Los poderes ancestrales"}

var _juego
var _ui
var _luz := ShaderMaterial.new()
var _fondo: TextureRect
var _sombra := ColorRect.new()
var _lienzo := Control.new()
var _hoja := Control.new()
var _tiempo := 0.0
var _gana := false


func preparar(juego) -> void:
	_juego = juego
	_ui = juego.ui
	hide()
	set_process(false)


func contar(gana: bool) -> void:
	_gana = gana
	await get_tree().create_timer(PAUSA).timeout
	_montar()
	_recolocar()
	get_viewport().size_changed.connect(_recolocar)
	modulate.a = 0.0
	show()
	set_process(true)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


func _montar() -> void:
	_fondo = Piezas.pared(self)
	_lienzo.size = MIDE
	_lienzo.mouse_filter = MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_pintar)
	add_child(_lienzo)
	_luz.shader = preload("res://juego/antorcha.gdshader")
	_sombra.material = _luz
	_sombra.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_sombra)
	_hoja.size = MIDE
	_hoja.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hoja)
	var superadas := _superadas()
	_escribir(Rect2(0, 0, MIDE.x, 58), "El poblado se salva" if _gana else "Se apagó la hoguera", 44, Piezas.CREMA, Piezas.TITULOS)
	_escribir(Rect2(0, 62, MIDE.x, 28), "Así lo cuenta la cueva: %s" % ("%d oleadas, y la hoguera sigue encendida" % superadas if _gana
		else "ninguna oleada superada" if superadas == 0 else "una oleada superada" if superadas == 1 else "%d oleadas superadas" % superadas), 18, Piezas.TENUE)
	var partes := _partes()
	for i in partes.size():
		_ficha(Rect2(20 + i * 404, 452, 392, 158), partes[i])
	var otra := Piezas.boton(_hoja, Rect2(MIDE.x / 2 - 254, 632, 246, 54), "Jugar otra vez", "ocre")
	otra.pressed.connect(_juego.empezar)
	var nivel := Piezas.boton(_hoja, Rect2(MIDE.x / 2 + 8, 632, 246, 54), "Elegir nivel", "piedra")
	nivel.pressed.connect(_juego._elegir_nivel)
	for b: Button in [otra, nivel]:
		b.add_theme_font_override("font", Piezas.TITULOS)
		b.add_theme_font_size_override("font_size", 22)


func _recolocar() -> void:
	size = get_viewport_rect().size
	_sombra.size = size
	_fondo.position = Pantalla.centrar(self, _fondo.size)
	_lienzo.position = Pantalla.centrar(self, MIDE)
	_hoja.position = _lienzo.position
	_luz.set_shader_parameter("pantalla", size)


func _process(delta: float) -> void:
	_tiempo += delta
	_lienzo.queue_redraw()
	# La antorcha acompana a quien pinta y, al acabar, alumbra la pared entera.
	var ultima := Relato.oleadas.size() - 1
	var hecho := clampf(_tiempo / POR_OLEADA, 0.0, ultima + 1.0)
	var acaba := smoothstep(ultima + 0.5, ultima + 1.0, hecho)
	var donde := _hueco(mini(int(hecho), maxi(0, ultima))).get_center().lerp(Vector2(MIDE.x / 2, 330), acaba) + _lienzo.position
	var antes: Variant = _luz.get_shader_parameter("centro")
	_luz.set_shader_parameter("centro", donde if antes == null or _tiempo < delta * 2 else (antes as Vector2).lerp(donde, 1.0 - exp(-4.0 * delta)))
	_luz.set_shader_parameter("alcance", 1.45 + acaba * 0.35 + sin(Time.get_ticks_msec() / 143.0) * 0.015)


# ---- La pared ----

func _superadas() -> int:
	return Relato.oleadas.filter(func(o: Dictionary) -> bool: return o.superada).size()


## El trozo de pared de cada oleada: dos filas, de izquierda a derecha.
func _hueco(n: int) -> Rect2:
	var columnas := ceili(_ui.rondas / 2.0)
	var mide := Vector2(floorf(PARED.size.x / columnas / 2) * 2, PARED.size.y / 2)
	return Rect2(PARED.position + Vector2(n % columnas, n / columnas) * mide, mide)


func _pintar() -> void:
	for n in Relato.oleadas.size():
		var parte := clampf(_tiempo / POR_OLEADA - n, 0.0, 1.0)
		if parte > 0:
			_pintar_oleada(Relato.oleadas[n], _hueco(n), parte)


## A la izquierda, la tribu; a la derecha, los dinosaurios, y encima, el numero en palotes. Las bajas son rayas rojas.
func _pintar_oleada(o: Dictionary, r: Rect2, parte: float) -> void:
	var tinte := Color(1, 1, 1, parte)
	_palotes(r.position + Vector2(14, 14), o.ronda, Color(PINTURA_BLANCA, parte * 0.9))
	var tribu: Array = o.tribu.duplicate()
	tribu.sort()
	var figuras: Array = tribu.map(func(i: int) -> int: return TRIBU[i])
	for heroe: String in o.heroes:
		figuras.push_front(LOBO if heroe == "ruk" else SOL)
	# Tres arriba y tres abajo. El mamut, que es el mas ancho, siempre abajo y detras de la gente.
	var mamut := figuras.has(MAMUT)
	figuras.erase(MAMUT)
	if mamut:
		_figura(MAMUT, r.position + Vector2(62, 126), tinte)
	for k in range(mini(figuras.size(), 5 if mamut else 6) - 1, -1, -1):
		_figura(figuras[k], r.position + Vector2(38 + k % 3 * 26 - k / 3 * 8, 78 + k / 3 * 48), tinte)
	var bestias: Array = []
	for k in ceili(o.raptores / 7.0):
		bestias.append(RAPTOR)
	for k in ceili(o.pterodactilos / 5.0):
		bestias.append(PTERODACTILO)
	for k in ceili(o.gallimimus / 5.0):
		bestias.append(GALLIMIMUS)
	for k in ceili(o.anquilosaurios / 3.0):
		bestias.append(ANQUILOSAURIO)
	for k in ceili(o.paquicefalosaurios / 3.0):
		bestias.append(PAQUICEFALOSAURIO)
	for k in ceili(o.triceratops / 4.0):
		bestias.append(TRICERATOPS)
	if o.jefe:
		bestias.append(SARKA if o.ronda == _ui.rondas else CUERNO_ROJO)
	var ancho := r.size.x - 150
	for k in bestias.size():
		var fila := k % 3
		_figura(bestias[k], r.position + Vector2(134 + minf(k / 3 * 34 + fila * 12, ancho), 62 + fila * 34), tinte)
	if not o.superada:
		# La ultima: el fuego que se apaga, o el que sigue vivo.
		_figura(CENIZAS, r.position + Vector2(100, 126), tinte)
	elif o.ronda == _ui.rondas:
		_figura(MANO, r.position + Vector2(r.size.x - 34, 42), tinte)
		_figura(FUEGO, r.position + Vector2(100, 126), tinte)
	for k in mini(o.bajas, 12):
		_lienzo.draw_rect(Rect2(r.position + Vector2(20 + k * 8, 152 + k % 2 * 2), Vector2(4, 12)), Color(PINTURA_ROJA, parte))


const PINTURA_BLANCA := Color("efe2c2")
const PINTURA_ROJA := Color("a3341f")


func _figura(cual: int, centro: Vector2, tinte: Color) -> void:
	var lugar := ((centro - CELDA) / 2).round() * 2
	_lienzo.draw_texture_rect_region(FIGURAS, Rect2(lugar, CELDA * 2), Rect2(Vector2(cual % 8, cual / 8) * CELDA, CELDA), tinte)


## Como contaban en las cuevas: cuatro rayas y una que las cruza.
func _palotes(p: Vector2, cuantos: int, color: Color) -> void:
	for k in cuantos:
		var grupo := Vector2(k / 5 * 34, 0)
		if k % 5 < 4:
			_lienzo.draw_rect(Rect2(p + grupo + Vector2(k % 5 * 6, k % 2 * 2), Vector2(2, 16)), color)
		else:
			for q in 14:
				_lienzo.draw_rect(Rect2(p + grupo + Vector2(-4 + q * 2, 14 - floorf(q * 0.5) * 2), Vector2(2, 2)), color)


# ---- Lo que paso ----

func _escribir(rect: Rect2, texto: String, tam: int, color: Color, letra: Font = null, lado := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var t := Piezas.texto(_hoja, rect, tam, color, lado, letra)
	t.text = texto
	return t


## parte: [retrato, titulo, texto]
func _ficha(rect: Rect2, parte: Array) -> void:
	Piezas.panel(_hoja, rect, "losa")
	var cara := Control.new()
	cara.position = rect.position + Vector2(24, 24)
	cara.size = Vector2(108, 108)
	cara.mouse_filter = MOUSE_FILTER_IGNORE
	cara.draw.connect(func() -> void:
		cara.draw_rect(Rect2(-2, -2, 112, 112), Piezas.TINTA)
		_ui.pintar_retrato(cara, parte[0], Rect2(0, 0, 108, 108), Rect2(5, 5, 54, 54)))
	_hoja.add_child(cara)
	_escribir(Rect2(rect.position + Vector2(144, 20), Vector2(226, 30)), parte[1], 18, Piezas.ORO, Piezas.TITULOS, HORIZONTAL_ALIGNMENT_LEFT)
	var t := _escribir(Rect2(rect.position + Vector2(144, 50), Vector2(228, 92)), parte[2], 15, Piezas.CREMA, null, HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	t.add_theme_constant_override("line_spacing", -1)


func _partes() -> Array:
	return [_por_donde(), _quien(), _las_bajas() if _gana else _que_falto()]


func _sendero(camino: int) -> String:
	return _juego.nivel.senderos[camino]


func _por_donde() -> Array:
	var raptor: int = _ui.FILA_ENEMIGO.velocirraptor
	if _gana:
		var veces := {}
		for o in Relato.oleadas:
			for camino: int in o.caminos:
				if camino >= 0:
					veces[camino] = veces.get(camino, 0) + 1
		var mas := -1
		for camino: int in veces:
			if mas < 0 or veces[camino] > veces[mas]:
				mas = camino
		if mas < 0:
			return [raptor, "Por dónde vinieron", "Nadie se acuerda."]
		return [raptor, "Por dónde vinieron", "El camino con más huellas es %s: llegaron por ahí en %d oleadas." % [_sendero(mas), veces[mas]]]
	var camino: int = Relato.final.get("camino", -1)
	if camino < 0:
		return [raptor, "Por dónde entraron", "Por todas partes a la vez."]
	var suma := 0.0
	for otro in Relato.caminos:
		suma += Relato.caminos[otro]
	var texto := "Por %s: de ahí llegó el %d %% del daño a la hoguera." % [_sendero(camino), roundi(100 * Relato.caminos[camino] / suma)]
	if Relato.final.sin_defensa:
		texto += " No había ningún grupo cerca."
	return [raptor, "Por dónde entraron", texto]


func _quien() -> Array:
	var id := Relato.mejor()
	if id.is_empty():
		return [_ui.FILA_HOGUERA_APAGADA, "Quién más peleó", "Nadie llegó a dar un golpe: faltó colocar a las tropas."]
	var texto := "%s: %d %% de todo el daño de la tribu (%d puntos)." % [_nombre(id), roundi(100.0 * Relato.dano[id] / Relato.total()), Relato.dano[id]]
	return [_cara(id), "Quién más peleó", texto]


func _nombre(id: String) -> String:
	if id in _ui.TIPOS:
		return _ui.NOMBRES[_ui.TIPOS.find(id)]
	if id in _ui.HEROES:
		return _juego.cartas.CARTAS[id][0].split(",")[0]
	return COMO_SE_LLAMAN.get(id, id.capitalize())


func _cara(id: String) -> int:
	if id in _ui.TIPOS:
		return _ui.TIPOS.find(id)
	if id in _ui.HEROES:
		return _ui.fila_heroe(id)
	if id == "torreta":
		return _ui.FILA_MADERA + 2
	return _ui.FILA_LOBO if id == "lobo" else _ui.FILA_HOGUERA


func _que_falto() -> Array:
	var f := Relato.final
	var frases: Array[String] = []
	var hecho := Relato.en_esta()
	if f.quedan > 0:
		var quedan := "Quedaba 1 dinosaurio" if f.quedan == 1 else "Quedaban %d dinosaurios" % f.quedan
		var mas := ceili(100 * f.vida / hecho) if hecho > 0 else 1000
		# Con mucha diferencia, el numero no ayuda a nadie.
		frases.append("%s: hacía falta un %d %% más de daño." % [quedan, maxi(1, mas)] if mas <= 150 else quedan + ": hacían falta muchas más tropas.")
	if f.reserva > 0:
		frases.append("Había 1 escuadrón sin colocar." if f.reserva == 1 else "Había %d escuadrones sin colocar." % f.reserva)
	# Lo que cuesta el grupo mas barato.
	if f.carne >= Edificio.CARNE_GRUPO.min():
		frases.append("Sobraban %d de carne." % f.carne)
	return [_ui.FILA_HOGUERA_APAGADA, "Qué faltó", " ".join(frases) if frases else "Un poco de suerte."]


func _las_bajas() -> Array:
	var caidos := 0
	var peor := {}
	for o in Relato.oleadas:
		caidos += o.bajas
		if o.bajas > 0 and (peor.is_empty() or o.bajas > peor.bajas):
			peor = o
	var vida := roundi(100.0 * _juego.hoguera.vida / _juego.hoguera.datos.vida)
	var texto := "No cayó nadie de la tribu." if caidos == 0 else "Cayó 1 de los nuestros." if caidos == 1 else "Cayeron %d de los nuestros. La peor fue la oleada %d." % [caidos, peor.ronda]
	return [_ui.FILA_HOGUERA, "Lo que costó", texto + " La hoguera acabó al %d %%." % vida]
