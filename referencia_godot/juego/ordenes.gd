extends RefCounted
## Como se manda a la tribu. Es igual en la preparacion y en el combate: clic o recuadro para elegir, clic derecho para
## mover o para atacar al enemigo que se pulse, Ctrl + clic derecho para avanzar atacando y una tecla para girar y otra para cambiar de formacion (formaciones.gd). Siempre se manda a escuadrones enteros.

## Lo lejos del clic que se busca un hueco para un escuadron entre oleadas, y lo que se anade por cada uno mas.
const CERCA := 90.0
const POR_CADA_UNO := 30.0
## Si no lo hay, se mira hasta aqui, con menos detalle.
const LEJOS := 400.0
## En combate, la formacion se pone de cara al enemigo mas cercano si esta a menos de esto.
const VE_ENEMIGOS := 360.0

var juego
## Los escuadrones y heroes elegidos. Son los mismos al empezar y al acabar la oleada.
var seleccion: Array[Escuadron] = []
## Esquina del recuadro mientras se arrastra.
var inicio := Vector2.INF
var lanza: ImageTexture
var apuntando := false
## Las ordenes recien dadas, para confirmarlas en el mapa: [donde, si es de ataque, cuando, a quien].
var marcas := []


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
	var estaban := cuales.all(func(e: Escuadron) -> bool: return e in seleccion)
	for e: Escuadron in cuales:
		if estaban:      # sumar a quienes ya estaban es quitarlos
			seleccion.erase(e)
		elif e not in seleccion:
			seleccion.append(e)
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
	_mostrar_lanza(juego.ui.activa and disponible() and not seleccion.is_empty()
		and juego._raton_en_mapa() and not juego.get_viewport().gui_get_hovered_control() is Button
		and (Input.is_key_pressed(KEY_CTRL) or _enemigo_en(juego._punto_raton()) != null))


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
		var p: Vector2 = juego._en_mapa(evento)
		var rival := _enemigo_en(p) if juego.ui.activa else null
		if rival:
			_atacar(rival)
		elif juego.ui.activa:
			_marchar(p, evento.ctrl_pressed)
		else:
			_confirmar(p, false)
			_colocar(p)
	else:
		return false
	return true


# ---- Ordenes ----

## Cada uno a su sitio de la formacion, con el centro en el punto del clic y de cara al enemigo mas cercano.
func _marchar(p: Vector2, atacar: bool) -> void:
	var suyas := tropas()
	if suyas.is_empty():
		return
	if not juego.dentro_del_mapa(p, 3.0):
		p = _suelo_cercano(p)
		if not p.is_finite():
			juego.ui.avisar("Elige un punto transitable")
			return
	_confirmar(p, atacar)
	var sitios := _repartir(suyas, p, _de_cara(p))
	var cogidos := []
	var faltan := []
	for i in suyas.size():
		if juego._misma_altura(p, sitios[i]) and _se_llega(suyas[i], sitios[i]):
			cogidos.append([sitios[i], suyas[i].datos.radio])
		else:
			faltan.append(i)
	# A quien le toca una roca o el borde de una meseta se le busca otro sitio al lado: nadie se queda sin obedecer.
	for i: int in faltan:
		sitios[i] = _otro_sitio(suyas[i], sitios[i], p, cogidos)
		cogidos.append([sitios[i], suyas[i].datos.radio])
	var asignadas := 0
	for i in suyas.size():
		if sitios[i].is_finite():
			suyas[i].ordenar(Unidad.Orden.AVANZAR if atacar else Unidad.Orden.MOVER, sitios[i])
			asignadas += 1
	if asignadas != suyas.size():
		juego.ui.avisar("Llegan %d de %d · Revisa el terreno" % [asignadas, suyas.size()])


## Todos los elegidos a por ese enemigo, hasta que caiga o llegue otra orden.
func _atacar(rival: Unidad) -> void:
	_confirmar(rival.position, true, rival)
	for u in tropas():
		u.ordenar(Unidad.Orden.ATACAR, Vector2.INF, rival)


## El enemigo que hay en un punto del mapa o casi: no hace falta acertarle justo. Si hay varios, el mas cercano al clic.
func _enemigo_en(p: Vector2) -> Unidad:
	var visto: Vector2 = juego._visto(p)
	var margen: float = Mando.MARGEN_CLIC / juego.get_node("Camara").zoom.x
	var mejor: Unidad = null
	var cerca := INF
	for u: Unidad in juego.get_tree().get_nodes_in_group("enemigos"):
		if u.vida <= 0 or u.demora > 0 or absf(u.position.x - p.x) > 150 or absf(u.position.y - p.y) > 250:
			continue
		var cuerpo: Rect2 = juego._cuerpo(u)
		var lejos := cuerpo.get_center().distance_to(visto)
		if lejos < cerca and (cuerpo.grow(margen).has_point(visto) or u.position.distance_to(p) <= u.datos.radio + margen):
			cerca = lejos
			mejor = u
	return mejor


## Pulsar en una roca o en el agua vale por el suelo que haya al lado.
func _suelo_cercano(p: Vector2) -> Vector2:
	for radio in range(10, 201, 10):
		for k in 16:
			var otro := p + Vector2.from_angle(k * TAU / 16) * radio
			if juego.dentro_del_mapa(otro, 3.0):
				return otro
	return Vector2.INF


func _otro_sitio(u: Unidad, sitio: Vector2, p: Vector2, cogidos: Array) -> Vector2:
	var radio := 10.0
	while radio <= Mando.OTRO_SITIO:
		for k in 12:
			var otro := sitio + Vector2.from_angle(k * TAU / 12) * radio
			if juego.dentro_del_mapa(otro, 3.0) and juego._misma_altura(p, otro) \
					and cogidos.all(func(c: Array) -> bool: return not c[0].is_finite() or otro.distance_to(c[0]) >= c[1] + u.datos.radio) \
					and _se_llega(u, otro):
				return otro
		radio += 10.0
	if _se_llega(u, p):
		return p
	# No hay camino: hasta donde pueda acercarse.
	var puntos: PackedVector2Array = u.terreno._camino(u, p)[2] if u.terreno else PackedVector2Array()
	return puntos[-1] if not puntos.is_empty() and _se_llega(u, puntos[-1]) else Vector2.INF


func _se_llega(u: Unidad, p: Vector2) -> bool:
	return juego.dentro_del_mapa(p, 3.0) and (not u.terreno or u.terreno.alcanzable(u.position, p))


## Hacia donde mira la formacion en combate: al enemigo mas cercano o, si no hay ninguno cerca, hacia fuera del poblado.
func _de_cara(p: Vector2) -> float:
	var frente := INF
	var cerca := VE_ENEMIGOS
	for u: Unidad in juego.get_tree().get_nodes_in_group("enemigos"):
		var lejos := u.position.distance_to(p)
		if u.activa and lejos < cerca:
			cerca = lejos
			frente = p.angle_to_point(u.position)
	return snappedf(frente if is_finite(frente) else juego.claro.angle_to_point(p), PI / 4)


## El sitio de cada tropa en combate. Las bajas no dejan hueco: se reparte entre las que quedan.
func _repartir(suyas: Array[Unidad], p: Vector2, giro: float) -> Array[Vector2]:
	var filas := []
	var radios := []
	var donde: Array[Vector2] = []
	for u in suyas:
		filas.append(Formaciones.fila_de(u))
		radios.append(u.datos.radio)
		donde.append((u.position - p).rotated(-giro))
		u.mira = giro
	var solo: bool = seleccion.size() == 1 and seleccion[0].heroe.is_empty()
	var sitios := Formaciones.solo(_actual(), suyas.size(), radios[0]) if solo and not suyas.is_empty() else Formaciones.juntos(_actual(), filas, radios)
	sitios = Formaciones.sin_cruces(sitios, filas, radios, donde)
	for i in sitios.size():
		sitios[i] = p + sitios[i].rotated(giro)
	return sitios


## Las formaciones que pueden hacer los elegidos.
func _posibles() -> Array:
	if seleccion.size() > 1:
		return Formaciones.VARIOS
	if seleccion.is_empty() or not seleccion[0].heroe.is_empty():
		return []
	return Formaciones.de_uno(juego.ui.CANTIDADES[seleccion[0].campamento.indice])


## La que llevan. Unos cuantos de los que se mandaron juntos conservan la de todos.
func _actual() -> String:
	var lista := _posibles()
	if lista.is_empty():
		return "muro"
	var cual: String = seleccion[0].formacion
	if seleccion.size() > 1:
		cual = seleccion[0].juntos.get("formacion", "") if _van_juntos() else ""
	return cual if cual in lista else lista[0]


func _van_juntos() -> bool:
	return seleccion.all(func(e: Escuadron) -> bool: return not e.juntos.is_empty() and is_same(e.juntos, seleccion[0].juntos))


func _apuntar(cual: String) -> void:
	if seleccion.size() == 1:
		seleccion[0].formacion = cual
		return
	var juntos := {"formacion": cual}
	for e in seleccion:
		e.juntos = juntos


## Pasa a la formacion siguiente, o a la anterior. Entre oleadas se salta las que no caben.
func formar(lado: int) -> void:
	if not disponible() or seleccion.is_empty():
		return
	var lista := _posibles()
	if lista.is_empty():
		juego.ui.avisar("Una tropa sola no hace formaciones")
		return
	var cual := _actual()
	if juego.ui.activa:
		cual = Formaciones.siguiente(lista, cual, lado)
		_apuntar(cual)
		_recolocar(0)
		juego.ui.avisar("Formación: " + Formaciones.NOMBRES[cual])
		return
	# Varios que aun no estaban juntos hacen primero la que les toca.
	var sueltos := seleccion.size() > 1 and not _en_formacion()
	for k in lista.size():
		if k > 0 or not sueltos:
			cual = Formaciones.siguiente(lista, cual, lado)
		if _formar(cual, _centro(), _giro_comun(), CERCA + POR_CADA_UNO * (seleccion.size() - 1)):
			juego.ui.actualizar("Formación: " + Formaciones.NOMBRES[cual])
			return
	juego.ui.actualizar("Aquí no cabe otra formación")


## En combate: los elegidos se reparten otra vez sin irse de donde estan. Quien pelea acaba primero y luego va a su sitio.
func _recolocar(lado: int) -> void:
	var suyas := tropas()
	if suyas.is_empty():
		return
	var metas: Array[Vector2] = []
	for u in suyas:
		metas.append(u.position if u.orden_marcha in [Unidad.Orden.MANTENER, Unidad.Orden.ATACAR] else u.meta_marcha if u.meta_marcha.is_finite() else u.puesto)
	var giro := suyas[0].mira if is_finite(suyas[0].mira) else seleccion[0].giro
	var sitios := _repartir(suyas, Formaciones.centro(metas), wrapf(giro + lado * PI / 4, -PI, PI))
	for i in suyas.size():
		var u := suyas[i]
		if u.orden_marcha == Unidad.Orden.ATACAR or not _se_llega(u, sitios[i]):
			continue
		if not u._peleando:
			u.ordenar(Unidad.Orden.AVANZAR if u.orden_marcha in [Unidad.Orden.AVANZAR, Unidad.Orden.MANTENER] else Unidad.Orden.MOVER, sitios[i])
		elif u.orden_marcha == Unidad.Orden.AUTOMATICA:
			u.puesto = sitios[i]
		elif u.orden_marcha != Unidad.Orden.MANTENER:
			u.meta_marcha = sitios[i]


# ---- Entre oleadas ----

func _en_formacion() -> bool:
	return _van_juntos() and seleccion.all(func(e: Escuadron) -> bool: return e.desplegado() and not e.forma.is_empty())


## El centro de los puestos de todos los elegidos.
func _centro() -> Vector2:
	var sitios: Array[Vector2] = []
	for e in seleccion:
		if e.desplegado():
			sitios.append_array(juego._huecos(e, e.puesto, e.giro))
	return Formaciones.centro(sitios) if sitios else juego._frente()


func _giro_comun() -> float:
	if seleccion.all(func(e: Escuadron) -> bool: return is_equal_approx(e.giro, seleccion[0].giro)):
		return seleccion[0].giro
	return snappedf(juego.claro.angle_to_point(_centro()), PI / 4)


## Manda a los elegidos, formados, al hueco mas cercano a p donde quepan todos. Si no lo hay, no toca nada y devuelve falso.
func _formar(cual: String, p: Vector2, giro: float, lejos: float) -> bool:
	var antes := seleccion.map(func(e: Escuadron) -> Array: return [e.formacion, e.forma, e.giro])
	var centros: Array[Vector2] = []
	if seleccion.size() == 1:
		seleccion[0].formacion = cual
		seleccion[0].forma = []
		centros.append(Vector2.ZERO)
	else:
		centros = _dividir(cual)
	for e in seleccion:
		e.giro = giro
	for i in centros.size():
		centros[i] = centros[i].rotated(giro)
	var sitio := _sitio_de_todos(p, centros, lejos)
	if not sitio.is_finite():
		for i in seleccion.size():
			seleccion[i].formacion = antes[i][0]
			seleccion[i].forma = antes[i][1]
			seleccion[i].giro = antes[i][2]
		return false
	_apuntar(cual)
	for i in seleccion.size():
		juego._mandar_grupo(seleccion[i], sitio + centros[i])
	return true


## Reparte la formacion entre los escuadrones: a cada uno, los sitios de sus tropas. Devuelve donde queda el centro de cada uno.
func _dividir(cual: String) -> Array[Vector2]:
	var filas := []
	var radios := []
	var cuantas := []
	for e in seleccion:
		var ui = juego.ui
		var quien: String = e.heroe if e.heroe else ui.TIPOS[e.campamento.indice]
		cuantas.append(1 if e.heroe else ui.CANTIDADES[e.campamento.indice])
		for j: int in cuantas[-1]:
			filas.append(Formaciones.FILAS.get(quien, Formaciones.PEGA))
			radios.append(juego._radio_de(e))
	var sitios := Formaciones.juntos(cual, filas, radios)
	var centros: Array[Vector2] = []
	var desde := 0
	for i in seleccion.size():
		var suyos: Array[Vector2] = []
		suyos.assign(sitios.slice(desde, desde + cuantas[i]))
		desde += cuantas[i]
		var centro := Formaciones.centro(suyos)
		for k in suyos.size():
			suyos[k] -= centro
		seleccion[i].forma = suyos
		centros.append(centro)
	return centros


## Como _sitio_cercano, pero para todos a la vez.
func _sitio_de_todos(p: Vector2, centros: Array[Vector2], lejos: float) -> Vector2:
	var estorbos := []
	for i in seleccion.size():
		estorbos.append(juego._estorbos(seleccion[i], p + centros[i], lejos, seleccion))
	var paso := 10.0
	var radio := 0.0
	while radio <= lejos:
		var vueltas := maxi(1, ceili(TAU * radio / paso))
		for k in vueltas:
			var otro := p + Vector2.from_angle(k * TAU / vueltas) * radio
			if juego._misma_altura(p, otro) and range(seleccion.size()).all(func(i: int) -> bool:
					return juego._misma_altura(otro, otro + centros[i]) and juego._pega_en(seleccion[i], otro + centros[i], estorbos[i]).is_empty()):
				return otro
		radio += paso
	return Vector2.INF


## Van al hueco libre mas cercano al clic y se quedan alli, mirando hacia fuera del poblado. Varios van en una sola
## formacion; si ahi no cabe entera, cada escuadron busca su sitio.
func _colocar(p: Vector2) -> void:
	var varios := seleccion.size() > 1
	if varios and _formar(_actual(), p, snappedf(juego.claro.angle_to_point(p), PI / 4), CERCA + POR_CADA_UNO * (seleccion.size() - 1)):
		Sonidos.sonar(juego.get_tree(), "desplegar")
		juego.ui.actualizar("Prepara tus defensas")
		return
	var faltan := seleccion.duplicate()
	var fuera := 0
	for e: Escuadron in seleccion.duplicate():
		var antes := e.giro
		var forma := e.forma
		e.giro = snappedf(juego.claro.angle_to_point(p), PI / 4)
		e.forma = []
		var sitio: Vector2 = juego._sitio_cercano(e, p, CERCA + POR_CADA_UNO * (seleccion.size() - 1), faltan)
		if not sitio.is_finite():
			sitio = juego._sitio_cercano(e, p, LEJOS, faltan)
		faltan.erase(e)
		if not sitio.is_finite():
			fuera += 1
			e.giro = antes
			e.forma = forma
			# Se queda donde estaba, salvo que otro de los elegidos le haya quitado el sitio.
			if not e.desplegado() or juego._pega_desplegar(e, e.puesto, faltan).is_empty():
				continue
			sitio = juego._sitio_cercano(e, e.puesto, 600.0, faltan)
			if not sitio.is_finite():
				continue
		juego._mandar_grupo(e, sitio)
	if fuera == 0:
		Sonidos.sonar(juego.get_tree(), "desplegar")
		juego.ui.actualizar("Ahí no cabe la formación: cada escuadrón busca su sitio" if varios else "Prepara tus defensas")
	elif seleccion.size() == 1:
		juego.ui.actualizar(juego._pega_desplegar(seleccion[0], p, seleccion))
	else:
		juego.ui.actualizar("Solo caben %d de %d ahí" % [seleccion.size() - fuera, seleccion.size()])


## Un octavo de vuelta, a un lado o al otro. Varios en formacion giran todos a una. En combate, quien pelea sigue a lo suyo.
func girar(lado: int) -> void:
	if not disponible() or seleccion.is_empty():
		return
	if juego.ui.activa:
		_recolocar(lado)
		return
	if seleccion.size() > 1 and _en_formacion():
		if not _formar(_actual(), _centro(), wrapf(_giro_comun() + lado * PI / 4, -PI, PI), 60.0):
			juego.ui.actualizar("No cabe mirando hacia ahí")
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


func _confirmar(p: Vector2, ataca: bool, a_quien: Unidad = null) -> void:
	marcas = [[p, ataca, Time.get_ticks_msec(), a_quien]]      # solo la ultima, que es la que vale


## Mover: cuatro esquinas ocres que se cierran sobre el sitio. Atacar: un aspa roja, que sigue al enemigo.
func _dibujar_marcas(lienzo: Node2D) -> void:
	marcas = marcas.filter(func(m: Array) -> bool: return Time.get_ticks_msec() - m[2] < Mando.CONFIRMA * 1000)
	for m: Array in marcas:
		var cuadro := mini(3, int((Time.get_ticks_msec() - m[2]) / (Mando.CONFIRMA * 250)))
		var lejos: float = [14.0, 10.0, 6.0, 6.0][cuadro]
		var centro: Vector2 = m[0]
		if is_instance_valid(m[3]):
			centro = m[3].position
			lejos += m[3].datos.radio
		centro = juego._visto(centro).round()
		var color := Color("ff5a3c") if m[1] else Piezas.ORO
		for x: int in [-1, 1]:
			for y: int in [-1, 1]:
				var esquina := (centro + Vector2(x * lejos, y * lejos * 0.7)).round()
				var trazos: Array[Rect2] = []
				if m[1]:
					for k in 4:
						trazos.append(Rect2(esquina + Vector2(x, y) * k * 2, Vector2(3, 3)))
				else:
					trazos = [Rect2(esquina, Vector2(-x * 7, y * 2)).abs(), Rect2(esquina, Vector2(x * 2, -y * 6)).abs()]
				for t in trazos:
					lienzo.draw_rect(t.grow(1), Piezas.TINTA)
				for t in trazos:
					lienzo.draw_rect(t, color)


func dibujar(lienzo: Node2D) -> void:
	_dibujar_marcas(lienzo)
	if inicio.is_finite() and disponible():
		var fin: Vector2 = juego.get_canvas_transform().affine_inverse() * juego._raton
		var caja := Rect2(inicio, fin - inicio).abs()
		lienzo.draw_rect(caja, Color("98ee8428"))
		lienzo.draw_rect(caja, Color("a5ff98"), false, 1.5)
