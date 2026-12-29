extends RefCounted
## Ordenes individuales y de grupo durante el combate de los dos mapas RTS.

var juego
var seleccion := {}
var inicio := Vector2.INF
var aviso: Label
var mensaje := ""
var lanza: ImageTexture
var apuntando := false


func _init(nivel) -> void:
	juego = nivel
	lanza = _crear_lanza()
	juego.tree_exiting.connect(_mostrar_lanza.bind(false))
	aviso = juego.ui._texto(Rect2(0, 0, 620, 32), 16)
	aviso.add_theme_stylebox_override("normal", Piezas.estilo("hueco"))
	aviso.hide()


## Cursor de interfaz, con la punta en el pixel del clic.
func _crear_lanza() -> ImageTexture:
	var dibujo := Image.create_empty(40, 40, false, Image.FORMAT_RGBA8)
	# Punta de silex, ataduras de cuero y asta de madera.
	var colores := {"#": Color("261710"), "b": Color("fff3ca"), "p": Color("b5ab91"),
		"s": Color("716151"), "r": Color("ed5630"), "m": Color("d89748")}
	var filas := [
		"###", "#bb###", "#bppps#", " #bpps#", " #bpss#", " #pss#r#",
		"  ###rrm#", "     #rm#", "      ##m#", "        #m#",
		"         #m#", "          #m#", "           #m#", "            #m#", "             #m#",
		"              #m#", "               #m#", "                #m#", "                 ##"]
	for y in filas.size():
		for x in filas[y].length():
			var c: String = filas[y][x]
			if colores.has(c):
				dibujo.fill_rect(Rect2i(1 + x * 2, 1 + y * 2, 2, 2), colores[c])
	return ImageTexture.create_from_image(dibujo)


func _mostrar_lanza(si: bool) -> void:
	if apuntando == si:
		return
	apuntando = si
	Input.set_custom_mouse_cursor(lanza if si else null, Input.CURSOR_ARROW, Vector2(1, 1))


func disponible() -> bool:
	return juego.ui.activa and not juego.ui.fin and juego.cartas.apuntando == "" and not juego.cartas.eleccion.visible


func actualizar() -> void:
	if not disponible():
		inicio = Vector2.INF
		mensaje = ""
		if not juego.ui.activa or juego.ui.fin:
			seleccion.clear()
	for u in seleccion.keys():
		if not is_instance_valid(u) or u.vida <= 0:
			seleccion.erase(u)
	if seleccion.is_empty():
		mensaje = ""
	var mostrar := disponible() and not seleccion.is_empty()
	_mostrar_lanza(mostrar and Input.is_key_pressed(KEY_CTRL) and juego._raton_en_mapa()
		and not juego.get_viewport().gui_get_hovered_control() is Button)
	aviso.visible = mostrar
	if mostrar:
		var libre: Rect2 = juego.ui.franja()
		aviso.position = Vector2(floorf((libre.size.x - aviso.size.x) / 4) * 2, libre.end.y - 40)
		var cantidad := "1 unidad" if seleccion.size() == 1 else "%d unidades" % seleccion.size()
		var ayuda := "Mover con clic derecho · Avanzar y atacar con Ctrl + clic derecho"
		aviso.text = "%s · %s" % [cantidad, mensaje if mensaje else ayuda]


## Se recoge la suelta incluso si el cursor ha salido del mapa.
func arrastre(evento: InputEvent) -> bool:
	if not disponible():
		return false
	if evento is InputEventMouseMotion:
		return inicio.is_finite() or (not seleccion.is_empty() and evento.button_mask & MOUSE_BUTTON_MASK_RIGHT != 0)
	if inicio.is_finite() and evento is InputEventMouseButton and not evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		var fin: Vector2 = juego.get_canvas_transform().affine_inverse() * evento.position
		var caja := Rect2(inicio, fin - inicio).abs()
		inicio = Vector2.INF
		seleccion.clear()
		mensaje = ""
		if caja.size.length() * juego.get_node("Camara").zoom.x < 6:
			var punto: Vector2 = juego._en_mapa(evento)
			var u: Unidad = juego._tropa_en(punto)
			if u and u.datos.aliado:
				seleccion[u] = true
			juego._pinchar(punto, evento.position)
		else:
			juego.ui.dejar_de_mirar()
			for u: Unidad in juego._unidades.get_children():
				if u.vida > 0 and u.datos.aliado and caja.intersects(juego._cuerpo(u)):
					seleccion[u] = true
		return true
	return false


func pulsar(evento: InputEvent) -> bool:
	if not disponible():
		return false
	if evento.is_action_pressed("ui_cancel") and (inicio.is_finite() or not seleccion.is_empty()):
		seleccion.clear()
		inicio = Vector2.INF
		mensaje = ""
		return true
	if not evento is InputEventMouseButton or not evento.pressed or not juego._raton_en_mapa():
		return false
	if evento.button_index == MOUSE_BUTTON_LEFT:
		inicio = juego.get_canvas_transform().affine_inverse() * evento.position
	elif evento.button_index == MOUSE_BUTTON_RIGHT and not seleccion.is_empty():
		inicio = Vector2.INF
		_marcar(juego._en_mapa(evento), evento.ctrl_pressed)
	else:
		return false
	return true


func _marcar(p: Vector2, atacar: bool) -> void:
	if not juego.dentro_del_mapa(p, 3.0):
		mensaje = "Elige un punto transitable"
		return
	var tropas: Array[Unidad] = []
	var paso := 22.0
	for u in seleccion:
		if is_instance_valid(u) and u.vida > 0:
			tropas.append(u)
			paso = maxf(paso, u.datos.radio * 2.0 + 2.0)
	var columnas := ceili(sqrt(tropas.size()))
	var filas := ceili(float(tropas.size()) / maxi(columnas, 1))
	var asignadas := 0
	for i in tropas.size():
		var u := tropas[i]
		var fila := i / columnas
		var ancho := mini(columnas, tropas.size() - fila * columnas)
		var ajuste := Vector2(i % columnas - (ancho - 1) * 0.5, fila - (filas - 1) * 0.5) * paso
		var destino := p + ajuste
		if not juego.dentro_del_mapa(destino, 3.0) or not u.terreno.alcanzable(u.position, destino):
			continue
		u.ordenar(Unidad.Orden.AVANZAR if atacar else Unidad.Orden.MOVER, destino)
		asignadas += 1
	mensaje = ""
	if asignadas != tropas.size():
		mensaje = "%d de %d pueden llegar · Revisa el terreno" % [asignadas, tropas.size()]


func dibujar(lienzo: Node2D) -> void:
	if not disponible():
		return
	if inicio.is_finite():
		var fin: Vector2 = juego.get_canvas_transform().affine_inverse() * juego._raton
		var caja := Rect2(inicio, fin - inicio).abs()
		lienzo.draw_rect(caja, Color("98ee8428"))
		lienzo.draw_rect(caja, Color("a5ff98"), false, 1.5)
