extends RefCounted
## Construccion libre en el claro de los mapas RTS.
const PRECIO := 80
const MEJORA := 150
var juego
var martillo: Button
var pendiente: Variant = null
var pagado := false
var informe: Label
var _ultimo := -1

func _init(nivel) -> void:
	juego = nivel
	var ui = juego.ui
	martillo = Piezas.boton(ui, Rect2(14, 60, 52, 50), "", "ocre")
	martillo.draw.connect(_dibujar_martillo)
	martillo.pressed.connect(abrir)
	ui.islas.append(martillo)
	informe = Piezas.texto(ui, Rect2(78, 60, 388, 52), 15)
	informe.add_theme_stylebox_override("normal", Piezas.estilo("piedra"))
	informe.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.islas.append(informe)
	informe.hide()


func _dibujar_martillo() -> void:
	# Mango de madera, cabeza de piedra y ataduras de cuero a dos puntos por pixel.
	var colores := {"#": Piezas.TINTA, "p": Color("897569"), "l": Color("ded0b3"), "m": Color("ab6437"), "c": Color("f6c777")}
	var filas := ["      ####", "     #llpp#", "    #llpppp#", "   #llpppppp#", "   #lpppcpppp#", "    #ppcccplpp#", "     #cccppppp#", "     #m#ppppp#", "    #mm##ppp#", "   #mm#  ###", "  #mm#", " #mm#", "#cm#", "#m#", "##"]
	for y in filas.size():
		for x in filas[y].length():
			var c: String = filas[y][x]
			if c in colores:
				martillo.draw_rect(Rect2(10 + 2*x, 10 + 2*y, 2, 2), colores[c])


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
		_fila("Militares", "Recluta escuadrones", "militares", juego.ui.ICONO_CAMPAMENTO, _lista.bind(false)),
		_fila("Civiles", "Servicios del poblado", "civiles", juego.ui.ICONO_MADERA, _lista.bind(true))]}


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
		var fila := _fila("Explorador", "Revela las rutas", "explorador", juego.ui.ICONO_MADERA, elegir.bind("explorador"))
		fila.sin_precio = false
		fila.hueso = true
		fila.precio = 0 if pagado else PRECIO
		filas.append(fila)
	filas.append(_fila("Volver", "Todas construidas" if filas.is_empty() else "Cambiar categoría", "volver", juego.ui.ICONO_CAMPAMENTO, abrir))
	return {"titulo": "Edificios civiles" if civil else "Edificios militares", "filas": filas}


func elegir(tipo: Variant) -> void:
	juego._cerrar_menu()
	pendiente = tipo
	juego.get_node("Camara").ir_a(juego.claro)
	juego.ui.actualizar("Coloca en el claro · Clic derecho cancela")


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


func obstaculo(p: Vector2) -> String:
	var zona := PackedVector2Array(juego.zonas[0])
	if not Geometry2D.is_point_in_polygon(p, zona):
		return "Construye dentro del claro"
	for i in range(1, zona.size()):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, zona[i-1], zona[i])) < 28:
			return "Deja la choza dentro del claro"
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and (e.position.distance_to(p) < e.datos.radio + 28 or juego._huella_de(e).intersects(juego._huella(p))):
			return "Deja espacio entre los edificios"
	for u: Unidad in juego._unidades.get_children():
		if u.vida > 0 and u.position.distance_to(p) < u.datos.radio + 28:
			return "Hay una unidad en ese lugar"
	return ""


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


func dibujar() -> void:
	if pendiente == null:
		return
	var borde := PackedVector2Array()
	for p: Vector2 in juego.zonas[0]:
		borde.append(juego._visto(p))
	juego.suelo.draw_colored_polygon(borde, Color("efbd5622"))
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
	var fila := _fila("Mejorar", "Identifica enemigos", "explorar", juego.ui.ICONO_MADERA, mejorar)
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
