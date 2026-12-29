extends CanvasLayer
## Modo desarrollador: un panel para probar tropas, cartas, oleadas y enemigos sin jugar la partida entera.
## Se abre con F1 o con su boton. Solo existe al jugar desde Godot, no en el juego exportado.

const MIDE := Vector2(260, 487)
const ALTO := 27
## Sigue abierto al reiniciar la partida.
static var abierto := false

var zona := Rect2(Vector2.ZERO, MIDE)
var juego
var ui
var cartas
var panel: Control
var abrir: Button
var inmortal: Button
var oleada: Button
## Lo que hace el gestor de efectos.
var efectos: Label
## Botones que recolocan a las tropas: en pleno combate no se pueden usar.
var solo_en_calma: Array[Button] = []
var casillas := {}


func preparar(partida) -> void:
	juego = partida
	ui = juego.ui
	cartas = juego.cartas
	Unidad.inmortales = false
	abrir = _boton(self, Rect2(6, 60, 76, 26), "Dev", _alternar)
	panel = Control.new()
	add_child(panel)
	var fondo := Panel.new()
	fondo.position = zona.position
	fondo.size = zona.size
	fondo.add_theme_stylebox_override("panel", _liso(ui.TINTA, ui.ORO))
	panel.add_child(fondo)
	_titulo(0, "MODO DESARROLLADOR", 14)
	_fila(1, [["+1.000 huesos", _dar_recursos.bind(1000, 0)], ["+1.000 carne", _dar_recursos.bind(0, 1000)]])
	solo_en_calma.append_array(_fila(2, [["Construir todo", construir_todo], ["Todo al máximo", mejorar_todo]]))
	solo_en_calma.append_array(_fila(3, [["Desplegar todo", desplegar_todo], ["Reponer todo", reponer_todo]]))
	inmortal = _fila(4, [["Cambiar rango", cambiar_rango], ["", _cambiar_inmortal]])[1]
	var pasos := _fila(5, [["◀", cambiar_oleada.bind(-1)], ["", juego.empezar], ["▶", cambiar_oleada.bind(1)]])
	oleada = pasos[1]
	solo_en_calma.append_array(pasos)
	_fila(6, [["Matar enemigos", matar_enemigos], ["Reiniciar", _reiniciar]])
	_titulo(7, "Enemigos de prueba (no gastan oleada)", 12)
	_fila(8, [["5 raptores", soltar.bind("velocirraptor", 5)], ["Pteros", soltar.bind("pterodactilo", 3)], ["Gallis", soltar.bind("gallimimus", 3)]])
	_fila(9, [["Anquilo", soltar.bind("anquilosaurio", 1)], ["Paqui", soltar.bind("paquicefalosaurio", 1)], ["Trice", soltar.bind("triceratops", 1)], ["Matriarca", soltar.bind("matriarca", 1)]])
	_titulo(10, "Cartas: clic para dar, recargar o quitar", 12)
	_fila(11, [["Dar todas", _todas.bind(true)], ["Quitar todas", _todas.bind(false)]])
	efectos = ui._texto(Rect2(zona.position + Vector2(0, zona.size.y - 5), Vector2(zona.size.x, 24)), 11, ui.CREMA)
	efectos.add_theme_constant_override("outline_size", 5)
	efectos.add_theme_color_override("font_outline_color", ui.TINTA)
	efectos.reparent(panel, false)
	var n := 0
	for grupo: Array in cartas.GRUPOS:
		for id: String in grupo:
			var b := _boton(panel, Rect2(zona.position + Vector2(20 + n % 5 * 44, 355 + n / 5 * 43), Vector2(42, 41)), "", tocar_carta.bind(id))
			b.draw.connect(_dibujar_carta.bind(b, id))
			casillas[id] = b
			n += 1


func _boton(padre: Node, rect: Rect2, texto: String, accion: Callable) -> Button:
	var b: Button = ui._boton(rect, texto)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", _liso(Color("44312b"), Color("98684b")))
	b.add_theme_stylebox_override("hover", _liso(Color("5c443a"), ui.ORO))
	b.add_theme_stylebox_override("pressed", _liso(Color("755133"), ui.ORO))
	b.add_theme_stylebox_override("disabled", _liso(Color("353135"), Color("5f5a60")))
	b.pressed.connect(accion)
	b.reparent(padre, false)
	return b

## Es una herramienta, no parte del juego: cuadros lisos, para que quepa todo.
func _liso(fondo: Color, borde: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(1)
	return e

func _fila(n: int, partes: Array) -> Array[Button]:
	var botones: Array[Button] = []
	var ancho := (zona.size.x - 12) / partes.size()
	for i in partes.size():
		var rect := Rect2(zona.position + Vector2(7 + i * ancho, 4 + n * (ALTO + 2)), Vector2(ancho - 2, ALTO))
		botones.append(_boton(panel, rect, partes[i][0], partes[i][1]))
	return botones

func _titulo(n: int, texto: String, tam: int) -> void:
	var t: Label = ui._texto(Rect2(zona.position + Vector2(0, 4 + n * (ALTO + 2)), Vector2(zona.size.x, ALTO)), tam, ui.ORO)
	t.text = texto
	t.reparent(panel, false)


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("desarrollador"):
		_alternar()

func _alternar() -> void:
	abierto = not abierto

func _process(_delta: float) -> void:
	# Mientras se elige una bendicion o se cuenta el final, el panel se aparta.
	visible = not cartas.eleccion.visible and not juego.mural.visible
	panel.visible = abierto
	panel.position = Vector2(ui.pantalla().x - MIDE.x - 6, 56)
	abrir.text = "Dev · " + Controles.tecla("desarrollador")
	ui.tapado = Rect2(panel.position, MIDE) if abierto and visible else Rect2()
	if not panel.is_visible_in_tree():
		return
	inmortal.text = "Aldea inmortal: " + ("SÍ" if Unidad.inmortales else "no")
	oleada.text = "Oleada %d" % ui.ronda
	efectos.text = Efectos.actual.resumen() if Efectos.actual else ""
	for b in solo_en_calma:
		b.disabled = ui.activa or ui.fin
	for id: String in casillas:
		casillas[id].disabled = ui.fin or ui.activa and id in cartas.GRUPOS[0]
		casillas[id].queue_redraw()

func _dibujar_carta(b: Button, id: String) -> void:
	var tengo: bool = cartas.tiene(id)
	var gastada := _gastada(id)
	ui._pintar_icono(b, ui.numero_icono(id), Rect2(5, 4, 32, 32), Color(1, 1, 1, 0.3) if not tengo else Color(1, 0.5, 0.45, 0.6) if gastada else Color.WHITE)
	if tengo:
		b.draw_rect(Rect2(1, 1, 40, 39), ui.ROJO if gastada else ui.ORO, false, 2)


# ---- Dinero, poblado y tropas ----

func _dar_recursos(huesos: int, carne: int) -> void:
	ui.huesos += huesos
	ui.carne += carne
	ui.actualizar(ui.aviso.text)

func construir_todo() -> void:
	if ui.activa or ui.fin:
		return
	for i in ui.TIPOS.size():
		if i not in ui.construidos and juego._sitio_para(i) >= 0:
			ui.huesos += ui.precio_choza(i)
			juego._construir(i)
			ui.carne += Edificio.CARNE_GRUPO[i]
			juego._subir_nivel()
	ui.actualizar("Todos los solares ocupados")

func _campamentos() -> Array:
	return juego.edificios.get_children().filter(func(e: Edificio) -> bool: return e != juego.hoguera and e.vida > 0)

func mejorar_todo() -> void:
	if ui.activa or ui.fin:
		return
	for e: Edificio in _campamentos():
		while e.nivel < Edificio.NIVEL_MAX:
			e.subir_nivel()
		e.mejoras.fill(Edificio.MEJORA_MAX)
	_recolocar("Campamentos al máximo")

func reponer_todo() -> void:
	if ui.activa or ui.fin:
		return
	for e: Escuadron in juego._escuadrones():
		e.caido = false
	juego.hoguera.vida = juego.hoguera.datos.vida
	juego.hoguera.play("fuerte")
	_recolocar("Tropas y hoguera como nuevas")

## Coloca los escuadrones en reserva en los huecos libres mas cercanos a la salida del poblado.
func desplegar_todo() -> void:
	if ui.activa or ui.fin:
		return
	juego._cancelar()
	var puntos: Array[Vector2] = []
	for x in range(40, 940, 20):
		for y in range(40, 520, 20):
			puntos.append(Vector2(x, y))
	var salida := Vector2(340, 300)
	puntos.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(salida) < b.distance_squared_to(salida))
	for e: Escuadron in juego._escuadrones():
		if e.caido or e.desplegado():
			continue
		for p in puntos:
			if juego._pega_desplegar(e, p).is_empty():
				e.puesto = p
				for j: int in ui.CANTIDADES[e.campamento.indice]:
					juego._sacar_tropa(e, j)
				break
	ui.actualizar("Escuadrones desplegados")

## Basico, intermedio, avanzado y vuelta a empezar, para todas las tropas y los heroes.
func cambiar_rango() -> void:
	for e: Escuadron in juego._escuadrones() + cartas.heroes.values():
		if not e.caido:
			e.experiencia = e.umbrales[(e.rango() + 1) % e.umbrales.size()]
			e.ascenso.emit()

func _cambiar_inmortal() -> void:
	Unidad.inmortales = not Unidad.inmortales

func _recolocar(texto: String) -> void:
	juego._colocar_aliados()
	ui.actualizar(texto)


# ---- Oleadas y enemigos ----

func cambiar_oleada(paso: int) -> void:
	if ui.activa or ui.fin:
		return
	ui.ronda = wrapi(ui.ronda + paso, 1, ui.rondas + 1)
	ui.actualizar("Oleada %d elegida" % ui.ronda)

func matar_enemigos() -> void:
	for u: Unidad in get_tree().get_nodes_in_group("enemigos"):
		u.recibir_dano(u.vida)

func soltar(tipo: String, cuantos: int) -> void:
	# Estos cuatro solo salen en la selva.
	var variante := {"pterodactilo": "cazador", "gallimimus": "veloz", "anquilosaurio": "acorazado", "paquicefalosaurio": "demoledor"}.get(tipo, "") as String
	if ui.fin or variante and not juego.get("manadas"):
		return
	if not ui.activa:
		juego._cancelar()
		juego.ensayo = true
	for i in cuantos:
		if tipo == "matriarca":
			juego._llegar_jefa()
		elif variante:
			var u: Unidad = juego._formar("triceratops" if tipo in ["anquilosaurio", "paquicefalosaurio"] else "velocirraptor", i, [0, 1, 2], cuantos, 0, false, tipo)
			juego.manadas._variar(u, variante)
		else:
			juego._llegar(tipo, i, [0, 1, 2])
	if ui.activa:
		for u: Unidad in get_tree().get_nodes_in_group("enemigos"):
			u.activa = true
	else:
		juego._lanzar()

func _reiniciar() -> void:
	get_tree().reload_current_scene()


# ---- Cartas ----

## Un poder ya usado o un heroe que ha muerto.
func _gastada(id: String) -> bool:
	return id in cartas.agotadas and not cartas.heroes.has(id)

func tocar_carta(id: String) -> void:
	if ui.fin or ui.activa and id in cartas.GRUPOS[0]:
		return
	if not cartas.tiene(id):
		cartas.adquiridas.append(id)
	elif _gastada(id):
		cartas.agotadas.erase(id)
	else:
		_quitar(id)
	_tras_cartas()

func _todas(dar: bool) -> void:
	if ui.fin:
		return
	for id: String in casillas:
		if ui.activa and id in cartas.GRUPOS[0]:
			continue
		if not dar:
			_quitar(id)
		else:
			if not cartas.tiene(id):
				cartas.adquiridas.append(id)
			if _gastada(id):
				cartas.agotadas.erase(id)
	_tras_cartas()

func _quitar(id: String) -> void:
	if cartas.apuntando == id:
		cartas.apuntando = ""
	cartas.adquiridas.erase(id)
	cartas.agotadas.erase(id)
	cartas.heroes.erase(id)
	var u: Unidad = ui._unidad_heroe(id)
	if u:
		u.get_parent().remove_child(u)
		u.queue_free()

func _tras_cartas() -> void:
	if not ui.activa:
		juego._colocar_aliados()
	ui.actualizar("Cartas cambiadas")
