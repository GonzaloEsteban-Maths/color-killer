class_name Ajustes
extends CanvasLayer
## Menu de ajustes: se abre con Esc desde cualquier sitio y deja la partida en pausa. Va siempre cargado (project.godot).

signal cerrado

const ORO := Piezas.ORO
const CREMA := Piezas.CREMA
const CAJA := Vector2(660, 640)
## En el orden de Efectos.sacudidas.
const SACUDIDAS := ["no", "reducidos", "normales"]
## Canal -> [nombre, volumen inicial, sonido de muestra]. El volumen de la musica lo lleva musica.gd.
const CANALES := {
	"Master": ["Volumen general", 100.0, "construir"],
	"Musica": ["Música", 50.0, ""],
	"Ambiente": ["Sonido ambiente", 50.0, ""],
	"Combate": ["Golpes y combate", 100.0, "maza"],
	"Criaturas": ["Dinosaurios y animales", 100.0, "raptor_ataque"],
	"Avisos": ["Avisos y botones", 100.0, "desplegar"],
}

static var yo: Ajustes
static var archivo := "user://ajustes.cfg"
static var volumenes := {}
static var silencio := false
## Callar el juego al pasar a otra ventana.
static var callar_fuera := false
## Mover la camara llevando el raton al borde de la pantalla.
static var borde := true

var _paginas: Array[Control] = []
var _pestanas: Array[Button] = []
var _caja: Panel
var _barras := {}
var _cifras := {}
var _teclas := {}
var _aviso: Label
var _boton_salir: Button
var _boton_borde: Button
var _boton_silencio: Button
var _boton_fuera: Button
var _boton_calidad: Button
var _boton_sangre: Button
var _boton_sacudidas: Button
## [accion, 0 o 1] mientras se espera la tecla nueva.
var _esperando := []


func _enter_tree() -> void:
	yo = self
	Pantalla.vigilar(get_window())
	for canal: String in CANALES:
		if AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	_leer()


func _ready() -> void:
	layer = 90
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.03, 0.04, 0.72)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var caja := Piezas.panel(self, Rect2(Vector2.ZERO, CAJA), "piel")
	caja.mouse_filter = Control.MOUSE_FILTER_STOP
	_caja = caja
	get_viewport().size_changed.connect(_centrar)
	_centrar()
	_texto(caja, Rect2(0, 14, 660, 42), "Ajustes", 30, ORO).add_theme_font_override("font", Piezas.TITULOS)
	for i in 4:
		var b := _boton(caja, Rect2(24 + i * 154, 58, 150, 38), ["Controles", "Sonido", "Efectos", "Construir"][i], _ver.bind(i), "cuero")
		_pestanas.append(b)
		var p := Control.new()
		p.size = CAJA
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caja.add_child(p)
		_paginas.append(p)
	_montar_controles(_paginas[0])
	_montar_construir(_paginas[3])
	_montar_sonido(_paginas[1])
	_montar_efectos(_paginas[2])
	_aviso = _texto(caja, Rect2(24, 528, 612, 28), "", 14, ORO)
	_boton(caja, Rect2(24, 566, 200, 40), "Continuar", cerrar, "ocre")
	_boton_salir = _boton(caja, Rect2(230, 566, 200, 40), "", _salir)
	_boton(caja, Rect2(436, 566, 200, 40), "Restablecer", _restablecer)
	_ver(0)


func _centrar() -> void:
	_caja.position = Pantalla.centrar(_caja, CAJA)


# ---- Abrir y cerrar ----

func abrir() -> void:
	if visible or Transicion._en_marcha:
		return
	get_tree().paused = true
	_esperando = []
	_aviso.text = ""
	_boton_salir.text = "Cambiar de nivel"
	_boton_salir.visible = _partida() != null
	_rotular()
	show()


func cerrar() -> void:
	if not visible:
		return
	_esperando = []
	hide()
	get_tree().paused = false
	guardar()
	cerrado.emit()


## La interfaz de la partida, o null en el menu de inicio.
func _partida() -> Variant:
	var escena := get_tree().current_scene
	var ui: Variant = escena.get("ui") if escena else null
	return ui if ui is CanvasLayer and ui.has_signal("salida_pedida") else null


## Con la partida a medias hay que pulsar dos veces, para no perderla sin querer.
func _salir() -> void:
	var ui: Variant = _partida()
	if ui.fin or _boton_salir.text.begins_with("¿"):
		cerrar()
		ui.salida_pedida.emit()
	else:
		_boton_salir.text = "¿Seguro?"
		_aviso.text = "Si cambias de nivel, pierdes esta partida."


func _input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _esperando.is_empty():
			cerrar()
		else:
			_dejar_de_esperar("No se ha cambiado nada.")
	elif not _esperando.is_empty():
		_escuchar(evento)


## Llega aqui si nadie ha usado antes la tecla para cancelar algo.
func _unhandled_input(evento: InputEvent) -> void:
	if not visible and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		abrir()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, silencio or callar_fuera and que == NOTIFICATION_APPLICATION_FOCUS_OUT)


# ---- Controles ----

func _montar_controles(p: Control) -> void:
	var y := _montar_teclas(p, Controles.LISTA.keys().filter(func(accion: String) -> bool:
		return accion not in Controles.CONSTRUIR and (accion != "desarrollador" or OS.is_debug_build())))
	_boton_borde = _boton(p, Rect2(24, y + 4, 612, 34), "", func() -> void:
		borde = not borde
		_rotular())
	var fijos := _texto(p, Rect2(24, y + 42, 612, 52), "Clic en una tecla para cambiarla · Supr la deja vacía\nFijos: clic izquierdo elige (con Mayús, suma) · clic derecho mueve (con Ctrl, ataca) · Esc suelta o abre este menú", 12, Color("cdb99a"))
	fijos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Las de construir, aparte para que quepan.
func _montar_construir(p: Control) -> void:
	var y := _montar_teclas(p, Controles.CONSTRUIR)
	var fijos := _texto(p, Rect2(24, y + 12, 612, 90), "Clic en una tecla para cambiarla · Supr la deja vacía\nCon un menú del poblado abierto, los números del 1 al 8 eligen su fila.\nMayúsculas + la tecla de quitar se lleva la muralla entera.", 13, Color("cdb99a"))
	fijos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Una fila por accion, con sus dos teclas. Devuelve donde acaba.
func _montar_teclas(p: Control, acciones: Array) -> float:
	var y := 108.0
	for accion: String in acciones:
		_texto(p, Rect2(28, y, 290, 34), Controles.LISTA[accion][0], 15, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
		_teclas[accion] = []
		for n in 2:
			var b := _boton(p, Rect2(326 + n * 157, y, 153, 34), "", _esperar.bind(accion, n))
			b.add_theme_font_size_override("font_size", 14)
			b.clip_text = true
			_teclas[accion].append(b)
		y += 40
	return y


func _esperar(accion: String, cual: int) -> void:
	_esperando = [accion, cual]
	_rotular()
	_teclas[accion][cual].text = "Pulsa…"
	_aviso.text = "%s: pulsa la tecla nueva, o Esc para dejarla como está." % Controles.LISTA[accion][0]


func _escuchar(evento: InputEvent) -> void:
	if not (evento is InputEventKey or evento is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if evento is InputEventMouseButton and evento.pressed and evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dejar_de_esperar("Los clics izquierdo y derecho están reservados. No se ha cambiado nada.")
		return
	var codigo := Controles.codigo_de(evento)
	if codigo.is_empty():
		return
	if codigo == "t%d" % KEY_DELETE:
		codigo = ""
	var accion: String = _esperando[0]
	var otra := Controles.poner(accion, _esperando[1], codigo)
	var mensaje := "%s: %s" % [Controles.LISTA[accion][0], Controles.rotulo(codigo) if codigo else "sin tecla"]
	_dejar_de_esperar(mensaje + (". Era de «%s»: se han intercambiado." % otra if otra else "."))


func _dejar_de_esperar(mensaje: String) -> void:
	_esperando = []
	_aviso.text = mensaje
	_rotular()


# ---- Sonido ----

func _montar_sonido(p: Control) -> void:
	var y := 112.0
	for canal: String in CANALES:
		_texto(p, Rect2(28, y, 210, 40), CANALES[canal][0], 15, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
		var barra := HSlider.new()
		barra.position = Vector2(244, y + 8)
		barra.size = Vector2(320, 24)
		barra.step = 5
		barra.modulate = Color(1.3, 1.0, 0.62)
		barra.focus_mode = Control.FOCUS_NONE
		barra.value_changed.connect(_cambiar.bind(canal))
		barra.drag_ended.connect(_probar.bind(canal).unbind(1))
		p.add_child(barra)
		_barras[canal] = barra
		_cifras[canal] = _texto(p, Rect2(570, y, 66, 40), "", 15, ORO, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 46
	_boton_silencio = _boton(p, Rect2(24, y + 6, 304, 36), "", func() -> void:
		silencio = not silencio
		_aplicar_volumen("Master")
		_rotular())
	_boton_fuera = _boton(p, Rect2(332, y + 6, 304, 36), "", func() -> void:
		callar_fuera = not callar_fuera
		_rotular())
	for b: Button in [_boton_silencio, _boton_fuera]:
		b.add_theme_font_size_override("font_size", 14)
	# La licencia de la musica pide nombrar a su autor.
	_texto(p, Rect2(24, y + 52, 612, 40), "Música: «Tribal Music», de Alexandr Zhelanov\nLicencia CC-BY 4.0", 12, Color("cdb99a"))


func _cambiar(cuanto: float, canal: String) -> void:
	if canal == "Musica":
		for m: Musica in get_tree().get_nodes_in_group("musica"):
			m.poner_volumen(cuanto)
		Musica.volumen = cuanto
	else:
		volumenes[canal] = cuanto
		_aplicar_volumen(canal)
	_rotular()


## Al soltar la barra se oye un ejemplo. La musica y el ambiente ya estan sonando.
func _probar(canal: String) -> void:
	if CANALES[canal][2]:
		Sonidos.sonar(get_tree(), CANALES[canal][2])


## Al cuadrado, para que el oido note la barra pareja.
static func _aplicar_volumen(canal: String) -> void:
	var n := AudioServer.get_bus_index(canal)
	AudioServer.set_bus_volume_linear(n, pow(volumenes[canal] / 100.0, 2))
	AudioServer.set_bus_mute(n, volumenes[canal] <= 0 or canal == "Master" and silencio)


# ---- Efectos ----

func _montar_efectos(p: Control) -> void:
	_boton_calidad = _boton(p, Rect2(24, 118, 612, 40), "", func() -> void:
		Efectos.calidad_maxima = posmod(Efectos.calidad_maxima - 1, Efectos.NOMBRES.size())
		_rotular())
	_boton_sangre = _boton(p, Rect2(24, 164, 612, 40), "", func() -> void:
		Efectos.sangre = not Efectos.sangre
		_rotular())
	_boton_sacudidas = _boton(p, Rect2(24, 210, 612, 40), "", func() -> void:
		Efectos.sacudidas = posmod(Efectos.sacudidas - 1, SACUDIDAS.size())
		_rotular())
	var nota := _texto(p, Rect2(24, 260, 612, 60), "Si el juego va lento, los efectos bajan solos hasta que vuelve a ir bien.\nNada de esto cambia el daño ni el resultado de los combates.", 14, Color("cdb99a"))
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# ---- Comun ----

func _ver(cual: int) -> void:
	_esperando = []
	if _aviso:
		_aviso.text = ""
	for i in _paginas.size():
		_paginas[i].visible = i == cual
		Piezas.marcar(_pestanas[i], i == cual)
	_rotular()


func _restablecer() -> void:
	_esperando = []
	if _paginas[0].visible or _paginas[3].visible:
		Controles.restablecer()
		borde = true
		_aviso.text = "Los controles vuelven a ser los de siempre."
	elif _paginas[2].visible:
		Efectos.calidad_maxima = Efectos.ULTRA
		Efectos.sangre = true
		Efectos.sacudidas = Efectos.NORMAL
		_aviso.text = "Los efectos vuelven a estar como al principio."
	else:
		silencio = false
		callar_fuera = false
		for canal: String in CANALES:
			_cambiar(CANALES[canal][1], canal)
		_aviso.text = "El sonido vuelve a estar como al principio."
	_rotular()


func _rotular() -> void:
	for accion: String in _teclas:
		for n in 2:
			_teclas[accion][n].text = Controles.rotulo(Controles.puestas[accion][n])
	for canal: String in _barras:
		var cuanto: float = Musica.volumen if canal == "Musica" else volumenes[canal]
		_barras[canal].set_value_no_signal(cuanto)
		_cifras[canal].text = "No" if canal == "Musica" and Musica.callada else "%d %%" % cuanto
	if _boton_borde:
		_boton_borde.text = "Mover la cámara con el ratón en el borde: " + ("sí" if borde else "no")
	if _boton_calidad:
		_boton_calidad.text = "Calidad máxima de los efectos: " + Efectos.NOMBRES[Efectos.calidad_maxima].to_lower()
		_boton_sangre.text = "Sangre: " + ("sí" if Efectos.sangre else "no")
		_boton_sacudidas.text = "Vibración de la cámara y destellos: " + SACUDIDAS[Efectos.sacudidas]
	if _boton_silencio:
		_boton_silencio.text = "Silenciar todo: " + ("sí" if silencio else "no")
		_boton_fuera.text = "Callar en segundo plano: " + ("sí" if callar_fuera else "no")


static func _leer() -> void:
	var guardado := ConfigFile.new()
	guardado.load(archivo)
	Controles.leer(guardado)
	borde = bool(guardado.get_value("controles", "raton_borde", true))
	Efectos.calidad_maxima = clampi(int(guardado.get_value("efectos", "calidad", Efectos.ULTRA)), 0, Efectos.ULTRA)
	Efectos.sangre = bool(guardado.get_value("efectos", "sangre", true))
	Efectos.sacudidas = clampi(int(guardado.get_value("efectos", "sacudidas", Efectos.NORMAL)), 0, Efectos.NORMAL)
	silencio = bool(guardado.get_value("sonido", "silencio", false))
	callar_fuera = bool(guardado.get_value("sonido", "callar_fuera", false))
	for canal: String in CANALES:
		if canal != "Musica":
			volumenes[canal] = clampf(float(guardado.get_value("sonido", canal, CANALES[canal][1])), 0, 100)
			_aplicar_volumen(canal)


func guardar() -> void:
	var guardado := ConfigFile.new()
	Controles.escribir(guardado)
	guardado.set_value("controles", "raton_borde", borde)
	guardado.set_value("efectos", "calidad", Efectos.calidad_maxima)
	guardado.set_value("efectos", "sangre", Efectos.sangre)
	guardado.set_value("efectos", "sacudidas", Efectos.sacudidas)
	guardado.set_value("sonido", "silencio", silencio)
	guardado.set_value("sonido", "callar_fuera", callar_fuera)
	for canal: String in volumenes:
		guardado.set_value("sonido", canal, volumenes[canal])
	guardado.save(archivo)
	for m: Musica in get_tree().get_nodes_in_group("musica"):
		m.guardar()


func _boton(padre: Control, rect: Rect2, texto: String, accion: Callable, material := "piedra") -> Button:
	var b := Piezas.boton(padre, rect, texto, material)
	b.pressed.connect(accion)
	return b

func _texto(padre: Control, rect: Rect2, texto: String, tam: int, color: Color, lado := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var t := Piezas.texto(padre, rect, tam, color, lado)
	t.text = texto
	return t

