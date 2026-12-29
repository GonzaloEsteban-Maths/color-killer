extends RefCounted
## Ordenes individuales y de grupo durante el combate de los dos mapas RTS.

const BOTON := Vector2(196, 40)

var juego
var seleccion := {}
var inicio := Vector2.INF
var modo := Unidad.Orden.AUTOMATICA
var primero := Vector2.INF
var botones: Array[Button] = []
var aviso: Label
var mensaje := ""
var espada: ImageTexture
var apuntando := false
var objetivo: Unidad


func _init(nivel) -> void:
	juego = nivel
	var textos := ["Avanzar y atacar", "Mantener posición", "Patrullar"]
	if juego.numero == 0:
		textos.append("Solo mover")
		espada = _crear_espada()
		juego.tree_exiting.connect(_mostrar_espada.bind(false))
	for i in textos.size():
		var boton: Button = juego.ui._boton(Rect2(Vector2.ZERO, BOTON), textos[i])
		boton.pressed.connect(_elegir.bind(i + 1))
		boton.hide()
		botones.append(boton)
	aviso = juego.ui._texto(Rect2(0, 0, 480, 32), 16)
	aviso.add_theme_stylebox_override("normal", Piezas.estilo("hueco"))
	aviso.hide()


## Cursor de interfaz, con la punta en el pixel del clic.
func _crear_espada() -> ImageTexture:
	var dibujo := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var colores := {"#": Color("32141b"), "r": Color("ec2438"), "b": Color("ffada1"), "o": Color("ffc458")}
	var filas := [
		"####", "#brr#", "#brrr#", "#rbrrr#", " #rbrrr#", "  #rbrrr#",
		"   #rbrrr#  ##", "    #rbrrr##o#", "     #rbrr#o#",
		"      #rr#o#", "       ##o##", "       #o#rr#", "      #o###rr#",
		"      ##   #ro#", "            ##"]
	for y in filas.size():
		for x in filas[y].length():
			var c: String = filas[y][x]
			if colores.has(c):
				dibujo.fill_rect(Rect2i(1 + x * 2, 1 + y * 2, 2, 2), colores[c])
	return ImageTexture.create_from_image(dibujo)


func _mostrar_espada(si: bool) -> void:
	if apuntando == si:
		return
	apuntando = si
	Input.set_custom_mouse_cursor(espada if si else null, Input.CURSOR_ARROW, Vector2(1, 1))


func _enemigo_en(pantalla: Vector2) -> Unidad:
	if not espada or seleccion.is_empty() or inicio.is_finite() or modo not in [Unidad.Orden.AUTOMATICA, Unidad.Orden.AVANZAR]:
		return null
	if not juego._raton_en_mapa() or juego.get_viewport().gui_get_hovered_control() is Button:
		return null
	var p: Vector2 = juego.get_canvas_transform().affine_inverse() * pantalla
	var mejor: Unidad
	for u: Unidad in juego.get_tree().get_nodes_in_group("enemigos"):
		if u.vida > 0 and u.demora <= 0 and juego._cuerpo(u).grow(2).has_point(p):
			if not mejor or u.position.y > mejor.position.y:
				mejor = u
	return mejor


func _atacar(blanco: Unidad) -> void:
	_cancelar()
	var cantidad := 0
	for u in seleccion:
		if is_instance_valid(u) and u.vida > 0 and u.concentrar_ataque(blanco):
			cantidad += 1
	if cantidad == 0:
		mensaje = "Fuera de alcance o en otra altura"
		return
	objetivo = blanco
	var nombre: String = blanco.get_meta("nombre", blanco.get_meta("variedad", blanco.tipo.capitalize()))
	mensaje = "Atacando a " + nombre
	if cantidad < seleccion.size():
		mensaje += " (%d de %d)" % [cantidad, seleccion.size()]


## En el centro, pegados al borde de abajo del mapa.
func _colocar() -> void:
	var libre: Rect2 = juego.ui.franja()
	var ancho := botones.size() * (BOTON.x + 8) - 8
	var esquina := Vector2(floorf((libre.size.x - ancho) / 4) * 2, floorf(libre.end.y / 2) * 2 - BOTON.y - 8)
	for i in botones.size():
		botones[i].position = esquina + Vector2(i * (BOTON.x + 8), 0)
	aviso.position = esquina + Vector2((ancho - aviso.size.x) / 2, -34)


func disponible() -> bool:
	return juego.ui.activa and not juego.ui.fin and juego.cartas.apuntando == "" and not juego.cartas.eleccion.visible


func actualizar() -> void:
	if not disponible():
		inicio = Vector2.INF
		_cancelar()
		if not juego.ui.activa or juego.ui.fin:
			seleccion.clear()
	for u in seleccion.keys():
		if not is_instance_valid(u) or u.vida <= 0:
			seleccion.erase(u)
	if seleccion.is_empty():
		_cancelar()
	var mostrar := disponible() and not seleccion.is_empty()
	if espada:
		_mostrar_espada(mostrar and _enemigo_en(juego._raton) != null)
		if objetivo != null and (not is_instance_valid(objetivo) or objetivo.vida <= 0):
			objetivo = null
			mensaje = ""
	if mostrar:
		_colocar()
	for i in botones.size():
		botones[i].visible = mostrar
		if mostrar:
			var marcado := modo == i + 1
			if botones[i].get_meta("marcado", false) != marcado:
				juego.ui._marcar(botones[i], marcado)
				botones[i].set_meta("marcado", marcado)
	aviso.visible = mostrar
	if mostrar:
		var cantidad := "1 unidad" if seleccion.size() == 1 else "%d unidades" % seleccion.size()
		var ayuda := "Clic en enemigo para atacar · Derecho para avanzar" if espada else "Clic derecho para avanzar y atacar"
		aviso.text = "%s · %s" % [cantidad, mensaje if mensaje else ayuda]


func _cancelar() -> void:
	objetivo = null
	modo = Unidad.Orden.AUTOMATICA
	primero = Vector2.INF
	mensaje = ""


func _elegir(orden: int) -> void:
	_cancelar()
	if orden == Unidad.Orden.MANTENER:
		for u in seleccion:
			if is_instance_valid(u) and u.vida > 0:
				u.ordenar(Unidad.Orden.MANTENER)
		mensaje = "Manteniendo posición"
	else:
		modo = orden
		mensaje = "Marca el primer punto" if modo == Unidad.Orden.PATRULLAR else "Marca el destino"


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
		_cancelar()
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
		if modo == Unidad.Orden.AUTOMATICA:
			seleccion.clear()
		inicio = Vector2.INF
		_cancelar()
		return true
	if not evento is InputEventMouseButton or not evento.pressed or not juego._raton_en_mapa():
		return false
	if evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var enemigo := _enemigo_en(evento.position)
		if enemigo:
			_atacar(enemigo)
			return true
	if evento.button_index == MOUSE_BUTTON_RIGHT and not seleccion.is_empty():
		inicio = Vector2.INF
		_elegir(Unidad.Orden.AVANZAR)
	elif evento.button_index != MOUSE_BUTTON_LEFT:
		return false
	if modo == Unidad.Orden.AUTOMATICA:
		inicio = juego.get_canvas_transform().affine_inverse() * evento.position
	else:
		_marcar(juego._en_mapa(evento))
	return true


func _marcar(p: Vector2) -> void:
	if not juego.dentro_del_mapa(p, 3.0):
		mensaje = "Elige un punto transitable"
		return
	if modo == Unidad.Orden.PATRULLAR and not primero.is_finite():
		primero = p
		mensaje = "Marca el segundo punto"
		return
	if primero.is_finite() and primero.distance_to(p) < 24:
		mensaje = "Separa más los puntos de patrulla"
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
		var a := (primero if primero.is_finite() else p) + ajuste
		var b := p + ajuste
		if not juego.dentro_del_mapa(a, 3.0) or not juego.dentro_del_mapa(b, 3.0):
			continue
		if not u.terreno.alcanzable(u.position, a) or not u.terreno.alcanzable(a, b):
			continue
		u.ordenar(modo, a, b)
		asignadas += 1
	var patrulla := primero.is_finite()
	var solo_mover := modo == Unidad.Orden.MOVER
	_cancelar()
	mensaje = "Patrullando" if patrulla else "Avanzando y atacando"
	if solo_mover:
		mensaje = "Moviéndose sin atacar"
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
	if primero.is_finite():
		lienzo.draw_arc(juego._visto(primero), 8, 0, TAU, 24, Color("ffdb86"), 2)
