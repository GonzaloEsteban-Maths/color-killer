extends RefCounted
## Como se manda a la tribu. Es igual en la preparacion y en el combate: clic o recuadro para elegir, clic derecho para
## mover, Ctrl + clic derecho para avanzar atacando y una tecla para girar. Siempre se manda a escuadrones enteros.

## Lo lejos del clic que se busca un hueco para un escuadron entre oleadas, y lo que se anade por cada uno mas.
const CERCA := 90.0
const POR_CADA_UNO := 30.0
## Si no lo hay, se mira hasta aqui, con menos detalle.
const LEJOS := 400.0

var juego
## Los escuadrones y heroes elegidos. Son los mismos al empezar y al acabar la oleada.
var seleccion: Array[Escuadron] = []
## Esquina del recuadro mientras se arrastra.
var inicio := Vector2.INF
var lanza: ImageTexture
var apuntando := false


func _init(nivel) -> void:
	juego = nivel
	lanza = _crear_lanza()
	juego.tree_exiting.connect(_mostrar_lanza.bind(false))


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
	return not juego.ui.fin and juego.cartas.apuntando == "" and not juego.cartas.eleccion.visible


# ---- Seleccion ----

## Las tropas en pie de los elegidos. Con Ruk van sus lobos.
func tropas() -> Array[Unidad]:
	var todas: Array[Unidad] = []
	if seleccion.is_empty():
		return todas
	for u: Unidad in juego._unidades.get_children():
		if u.vida > 0 and u.datos.aliado and juego._grupo_de(u) in seleccion:
			todas.append(u)
	return todas


## Entre oleadas se puede mandar a quien no ha caido, aunque aun no este en el mapa.
func _listo(e: Escuadron) -> bool:
	if e.caido:
		return false
	if not e.heroe.is_empty():
		return juego.cartas.heroes.get(e.heroe) == e
	return is_instance_valid(e.campamento) and e.campamento.vida > 0


func elegir(cuales: Array, sumar := false) -> void:
	if not sumar:
		seleccion.clear()
	for e: Escuadron in cuales:
		if e not in seleccion:
			seleccion.append(e)
		elif cuales.size() == 1:      # sumar a quien ya estaba es quitarlo
			seleccion.erase(e)
	juego.ui.mirado = null
	juego.ui.saludar()


func soltar() -> void:
	seleccion.clear()
	inicio = Vector2.INF


## Su boton de abajo. Pulsar otra vez al que ya estaba elegido lleva la camara hasta el.
func tocar(e: Escuadron, sumar: bool) -> void:
	if not disponible():
		return
	if e.caido:
		if not juego.ui.activa:
			juego._elegir_edificio(e.campamento)
		return
	juego._cerrar_menu()
	if not juego.ui.activa and not e.desplegado():
		juego._presentar(e)      # no cabia fuera: lo intenta otra vez
	if not sumar and seleccion.size() == 1 and seleccion[0] == e:
		var suyas := tropas()
		if not suyas.is_empty():
			juego.get_node("Camara").ir_a(suyas[0].position)
		return
	elegir([e], sumar)


func actualizar() -> void:
	if not disponible():
		inicio = Vector2.INF
	if juego.ui.fin:
		seleccion.clear()
	var suyas := tropas()
	if juego.ui.activa:
		var en_pie := {}
		for u in suyas:
			en_pie[juego._grupo_de(u)] = true
		seleccion.assign(seleccion.filter(func(e: Escuadron) -> bool: return en_pie.has(e)))
	else:
		seleccion.assign(seleccion.filter(_listo))
	_mostrar_lanza(juego.ui.activa and disponible() and not seleccion.is_empty() and Input.is_key_pressed(KEY_CTRL)
		and juego._raton_en_mapa() and not juego.get_viewport().gui_get_hovered_control() is Button)


# ---- Raton ----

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
		if caja.size.length() * juego.get_node("Camara").zoom.x < 6:
			juego._pinchar(juego._en_mapa(evento), evento.shift_pressed)
			return true
		var dentro := {}
		for u: Unidad in juego._unidades.get_children():
			if u.vida > 0 and u.datos.aliado and caja.intersects(juego._cuerpo(u)):
				var e: Escuadron = juego._grupo_de(u)
				if e:
					dentro[e] = true
		juego._cerrar_menu()
		elegir(dentro.keys(), evento.shift_pressed)
		return true
	return false


func pulsar(evento: InputEvent) -> bool:
	if not disponible() or not evento is InputEventMouseButton or not evento.pressed or not juego._raton_en_mapa():
		return false
	if evento.button_index == MOUSE_BUTTON_LEFT:
		inicio = juego.get_canvas_transform().affine_inverse() * evento.position
	elif evento.button_index == MOUSE_BUTTON_RIGHT and not seleccion.is_empty():
		inicio = Vector2.INF
		juego._cerrar_menu()
		if juego.ui.activa:
			_marchar(juego._en_mapa(evento), evento.ctrl_pressed)
		else:
			_colocar(juego._en_mapa(evento))
	else:
		return false
	return true


# ---- Ordenes ----

## En combate van andando, repartidos en cuadro alrededor del punto.
func _marchar(p: Vector2, atacar: bool) -> void:
	if not juego.dentro_del_mapa(p, 3.0):
		juego.ui.avisar("Elige un punto transitable")
		return
	var suyas := tropas()
	var paso := 22.0
	for u in suyas:
		paso = maxf(paso, u.datos.radio * 2.0 + 2.0)
	var columnas := ceili(sqrt(suyas.size()))
	var filas := ceili(float(suyas.size()) / maxi(columnas, 1))
	var asignadas := 0
	for i in suyas.size():
		var u := suyas[i]
		var fila := i / columnas
		var ancho := mini(columnas, suyas.size() - fila * columnas)
		var ajuste := Vector2(i % columnas - (ancho - 1) * 0.5, fila - (filas - 1) * 0.5) * paso
		var destino := p + ajuste
		if not juego.dentro_del_mapa(destino, 3.0) or u.terreno and not u.terreno.alcanzable(u.position, destino):
			continue
		u.ordenar(Unidad.Orden.AVANZAR if atacar else Unidad.Orden.MOVER, destino)
		asignadas += 1
	if asignadas != suyas.size():
		juego.ui.avisar("Llegan %d de %d · Revisa el terreno" % [asignadas, suyas.size()])


## Entre oleadas cada escuadron va, formado, al hueco libre mas cercano al clic. Alli se queda, mirando hacia fuera del poblado.
func _colocar(p: Vector2) -> void:
	var faltan := seleccion.duplicate()
	var fuera := 0
	for e: Escuadron in seleccion.duplicate():
		var antes := e.giro
		e.giro = snappedf(juego.claro.angle_to_point(p), PI / 4)
		var sitio: Vector2 = juego._sitio_cercano(e, p, CERCA + POR_CADA_UNO * (seleccion.size() - 1), faltan)
		if not sitio.is_finite():
			sitio = juego._sitio_cercano(e, p, LEJOS, faltan)
		faltan.erase(e)
		if not sitio.is_finite():
			fuera += 1
			e.giro = antes
			# Se queda donde estaba, salvo que otro de los elegidos le haya quitado el sitio.
			if not e.desplegado() or juego._pega_desplegar(e, e.puesto, faltan).is_empty():
				continue
			sitio = juego._sitio_cercano(e, e.puesto, 600.0, faltan)
			if not sitio.is_finite():
				continue
		juego._mandar_grupo(e, sitio)
	if fuera == 0:
		Sonidos.sonar(juego.get_tree(), "desplegar")
		juego.ui.actualizar("Prepara tus defensas")
	elif seleccion.size() == 1:
		juego.ui.actualizar(juego._pega_desplegar(seleccion[0], p, seleccion))
	else:
		juego.ui.actualizar("Solo caben %d de %d ahí" % [seleccion.size() - fuera, seleccion.size()])


## Un octavo de vuelta, a un lado o al otro. En combate, quien pelea o anda sigue mirando a lo suyo.
func girar(lado: int) -> void:
	if not disponible() or seleccion.is_empty():
		return
	if juego.ui.activa:
		var suyas := tropas()
		if suyas.is_empty():
			return
		var hacia := snappedf(suyas[0].rotation, PI / 4) + lado * PI / 4
		for u in suyas:
			if not u._peleando:
				u.rotation = wrapf(hacia, -PI, PI)
		return
	for e in seleccion:
		var antes := e.giro
		e.giro = wrapf(e.giro + lado * PI / 4, -PI, PI)
		if not e.desplegado():
			continue
		var sitio: Vector2 = juego._sitio_cercano(e, e.puesto, 40.0)
		if sitio.is_finite():
			juego._mandar_grupo(e, sitio)
		else:
			e.giro = antes
			juego.ui.actualizar("No cabe mirando hacia ahí")


func dibujar(lienzo: Node2D) -> void:
	if inicio.is_finite() and disponible():
		var fin: Vector2 = juego.get_canvas_transform().affine_inverse() * juego._raton
		var caja := Rect2(inicio, fin - inicio).abs()
		lienzo.draw_rect(caja, Color("98ee8428"))
		lienzo.draw_rect(caja, Color("a5ff98"), false, 1.5)
