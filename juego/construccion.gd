extends RefCounted
## Construccion libre alrededor de la hoguera, en los mapas RTS. Hasta donde se puede construir lo calcula _medir_obra, en
## nivel_oblicuo.gd.
const PRECIO := 80
const MEJORA := 150
## Lo que se deja entre el centro de una choza y el borde de la zona, un arbol o una roca.
const ORILLA := 30.0
var juego
var martillo: Button
var pendiente: Variant = null
var pagado := false
var informe: Label
var _ultimo := -1

func _init(nivel) -> void:
	juego = nivel
	var ui = juego.ui
	martillo = Piezas.boton(ui, Rect2(Vector2.ZERO, ui.CONSTRUIR), "", "ocre")
	martillo.draw.connect(_dibujar_martillo)
	martillo.pressed.connect(abrir)
	ui.islas.append(martillo)
	ui.boton_construir = martillo
	ui._recolocar()
	informe = Piezas.texto(ui, Rect2(90, 58, 388, 52), 15)
	informe.add_theme_stylebox_override("normal", Piezas.estilo("losa"))
	informe.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.islas.append(informe)
	informe.hide()


func _dibujar_martillo() -> void:
	var ui = juego.ui
	ui._pintar_icono(martillo, ui.ICONOS.construir, Rect2(22, 5, 44, 44))
	ui._letra(martillo, "Construir", 0, 62, int(martillo.size.x), 14, ui.CREMA)
	ui._letra(martillo, Controles.tecla("abrir_solar"), 12, 24, 20, 14, ui.ORO, HORIZONTAL_ALIGNMENT_LEFT)


func abrir() -> void:
	var ui = juego.ui
	if ui.activa or ui.fin or juego.cartas.eleccion.visible:
		return
	if juego.obras:
		if juego.obras.con_plano() and not juego.obras.plano.is_empty():
			ui.avisar("Termina o cancela la muralla primero")
			return
		juego.obras.dejar()
	juego._cancelar()
	juego.menu._abrir(martillo.get_global_rect, _categorias)
	ui.actualizar("Elige el tipo de edificio")


func _categorias() -> Dictionary:
	return {"titulo": "Construir", "filas": [
		_fila("Militares", "Recluta escuadrones", "militares", juego.ui.ICONOS.militares, _lista.bind(false)),
		_fila("Civiles", "Servicios del poblado", "civiles", juego.ui.ICONOS.civiles, _lista.bind(true))]}


func _fila(nombre: String, detalle: String, que: String, icono: int, accion: Callable) -> Dictionary:
	return {"nombre": nombre, "detalle": detalle, "que": que, "icono": icono, "hacer": accion, "precio": 0, "sin_precio": true}


func _lista(civil: bool) -> void:
	juego.menu._abrir(martillo.get_global_rect, _opciones.bind(civil))


func _opciones(civil: bool) -> Dictionary:
	var filas := []
	for d: Dictionary in juego.menu._para_construir(-1).filas:
		if (d.que is String) == civil:
			d.hacer = elegir.bind(d.que)
			filas.append(d)
	if civil and not explorador():
		var fila := _fila("Explorador", "Revela las rutas", "explorador", juego.ui.ICONOS.explorador, elegir.bind("explorador"))
		fila.sin_precio = false
		fila.hueso = true
		fila.precio = 0 if pagado else PRECIO
		filas.append(fila)
	filas.append(_fila("Volver", "Todas construidas" if filas.is_empty() else "Cambiar categoría", "volver", juego.ui.ICONOS.volver, abrir))
	return {"titulo": "Edificios civiles" if civil else "Edificios militares", "filas": filas}


func elegir(tipo: Variant) -> void:
	juego._cerrar_menu()
	pendiente = tipo
	juego.get_node("Camara").ir_a(juego.claro)
	juego.ui.actualizar("Elige dónde · Clic derecho cancela")


func entrada(evento: InputEvent) -> bool:
	if pendiente == null:
		return false
	if evento.is_action_pressed("ui_cancel") or evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT:
		juego._cancelar()
		return true
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed and juego._raton_en_mapa():
			colocar(juego._en_mapa(evento).round())
		return true
	return false


## Por que no se puede poner ahi una choza, o "" si se puede. Las tropas no estorban: se apartan.
func obstaculo(p: Vector2) -> String:
	var zona: PackedVector2Array = juego.zona_obra
	if not Geometry2D.is_point_in_polygon(p, zona):
		return "Construye dentro de la zona marcada"
	for i in zona.size():
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, zona[i-1], zona[i])) < ORILLA:
			return "Construye dentro de la zona marcada"
	for pie: Vector2 in juego.arboles:
		if p.distance_to(pie) < ORILLA:
			return "Ahí hay un árbol o una roca"
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and (e.position.distance_to(p) < e.datos.radio + 28 or juego._huella_de(e).intersects(juego._huella(p))):
			return "Deja espacio entre los edificios"
	if juego.obras:
		for t in juego.obras.trampas:
			if juego.obras.hueco(t.sitio).intersects(juego._huella(p)):
				return "Ahí hay una trampa"
	return ""


## Los escuadrones y los heroes que pisan una choza recien puesta se van al hueco libre mas cercano.
func _hacer_sitio(p: Vector2) -> void:
	if not juego.edificios.get_children().any(func(e: Edificio) -> bool: return e.vida > 0 and e.position == p):
		return
	for e: Escuadron in juego.ui.grupos():
		if not e.desplegado():
			continue
		for u: Unidad in juego._unidades.get_children():
			if u.vida > 0 and juego._grupo_de(u) == e and minf(u.puesto.distance_to(p), u.position.distance_to(p)) < u.datos.radio + 28:
				var sitio: Vector2 = juego._sitio_cercano(e, e.puesto, 240.0)
				if sitio.is_finite():
					juego._mandar_grupo(e, sitio)
				break


func colocar(p: Vector2) -> void:
	var ui = juego.ui
	if pendiente == null or ui.activa or ui.fin:
		return
	var mal := obstaculo(p)
	if mal:
		ui.avisar(mal)
		return
	if pendiente is int:
		juego._construir(pendiente, -1, p)
	elif pendiente == "explorador":
		if explorador() or not pagado and ui.huesos < PRECIO:
			return
		var e := Edificio.levantar("explorador", p)
		juego.edificios.add_child(e)
		if not pagado:
			ui.huesos -= PRECIO
		pagado = true
		juego._actualizar_poblado()
		juego._elegir_edificio(e)
		Sonidos.sonar(juego.get_tree(), "construir")
	elif pendiente == "lena":
		juego.obras.levantar_choza(-1, p)
	else:
		juego.obras.levantar_servicio(-1, pendiente, p)
	_hacer_sitio(p)


func dibujar() -> void:
	if pendiente == null:
		return
	var borde := PackedVector2Array()
	for p: Vector2 in juego.zona_obra:
		borde.append(juego._visto(p))
	juego.suelo.draw_colored_polygon(borde, Color("efbd561c"))
	borde.append(borde[0])
	juego.suelo.draw_polyline(borde, Piezas.ORO, 2.0)
	if not juego._raton_en_mapa():
		return
	var sitio: Vector2 = juego._punto_raton().round()
	var centro: Vector2 = juego._visto(sitio)
	var color := Color("97dc70") if obstaculo(sitio).is_empty() else Color("ee654a")
	juego._dibujar_previa(centro, pendiente)
	juego.suelo.draw_rect(juego._huella(centro), color, false, 2.0)


func explorador() -> Edificio:
	for e: Edificio in juego.edificios.get_children():
		if e.tipo == "explorador" and e.vida > 0:
			return e
	return null


func opciones_explorador(e: Edificio) -> Dictionary:
	var fila := _fila("Mejorar", "Identifica enemigos", "explorar", juego.ui.ICONOS.explorar, mejorar)
	fila.precio = MEJORA
	fila.hueso = true
	fila.sin_precio = false
	if e.mejoras[0]:
		fila.estado = "Máximo"
	return {"titulo": "Explorador", "sub": "Informe automático entre oleadas", "filas": [fila]}


func mejorar() -> void:
	var e := explorador()
	if not e or e.mejoras[0] or juego.ui.activa or juego.ui.fin or juego.ui.huesos < MEJORA:
		return
	juego.ui.huesos -= MEJORA
	e.mejoras[0] = 1
	juego.ui.actualizar("El explorador identifica a cada manada")
	Sonidos.sonar(juego.get_tree(), "mejorar")


func actualizar() -> void:
	var ui = juego.ui
	martillo.visible = not ui.activa and not ui.fin and not juego.cartas.eleccion.visible
	var e := explorador() if martillo.visible and pagado else null
	informe.visible = e != null and not juego.menu.visible and pendiente == null and juego.cartas.apuntando == ""
	if not informe.visible:
		return
	var clave: int = ui.ronda * 2 + e.mejoras[0]
	if clave == _ultimo:
		return
	_ultimo = clave
	var lineas := PackedStringArray(["Explorador · Oleada %d" % ui.ronda])
	for fila: Dictionary in juego.prevision(ui.ronda):
		lineas.append(fila.texto if e.mejoras[0] else juego.nombres_rutas[fila.camino])
	informe.text = "\n".join(lineas)
	informe.size = Vector2(388, 22 + 24 * (informe.text.count("\n") + 1))
