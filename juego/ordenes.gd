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


func _init(nivel) -> void:
	juego = nivel
	var textos := ["Avanzar y atacar", "Mantener posición", "Patrullar"]
	for i in textos.size():
		var boton: Button = juego.ui._boton(Rect2(Vector2.ZERO, BOTON), textos[i])
		boton.pressed.connect(_elegir.bind(i + 1))
		boton.hide()
		botones.append(boton)
	aviso = juego.ui._texto(Rect2(0, 0, 480, 32), 16)
	aviso.add_theme_stylebox_override("normal", Piezas.estilo("hueco"))
	aviso.hide()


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
		aviso.text = "%s · %s" % [cantidad, mensaje if mensaje else "Clic derecho para avanzar y atacar"]


func _cancelar() -> void:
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
	_cancelar()
	mensaje = "Patrullando" if patrulla else "Avanzando y atacando"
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
