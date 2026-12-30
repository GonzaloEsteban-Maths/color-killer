extends Panel
## El menu del poblado: sale en el mapa, junto a lo que se pulsa. En un «+» ensena que construir; en una choza, sus
## escuadrones y mejoras. Es el unico sitio donde se compra. Se queda pegado aunque se mueva la camara.

const FILA := Vector2(276, 46)
const MARGEN := 18.0
const MAXIMO := 10
const RAMAS := [["Fuerza", "+20 % de daño"], ["Fortaleza", "+25 % de vida"]]
## Lo que hace cada heroe, en pocas palabras. Lo usa el panel de informacion.
const HEROES := {"ruk": "Invoca a tres lobos", "gorak": "Aturde a su alrededor", "zara": "Incendia a sus víctimas",
	"uma": "Cura y recupera tropas", "bruk": "Embiste y empuja"}

var juego
var ui
## Funcion que dice donde se ve ahora en la ventana lo que se ha pulsado.
var _donde: Callable
## Funcion que dice que poner: {titulo, sub, filas}. Cada fila tiene icono, nombre, detalle, precio y lo que hace. Tambien puede
## llevar "hueso" o "madera" (con lo que se paga, si no es carne), "devuelve" (lo que se recupera), "sin_precio" (no cuesta nada), "atajo" (su tecla: ver controles.gd), "nivel" (0 a 3), "estado" (en vez de precio) y "que" (lo que se explica abajo).
var _contenido: Callable
var _titulo: Label
var _sub: Label
var _filas: Array[Button] = []
var _datos := []


func preparar(partida) -> void:
	juego = partida
	ui = juego.ui
	ui.add_child(self)
	ui.islas.append(self)
	add_theme_stylebox_override("panel", Piezas.estilo("piel"))
	_titulo = Piezas.texto(self, Rect2(MARGEN, 12, FILA.x, 28), 18, ui.ORO, HORIZONTAL_ALIGNMENT_CENTER, Piezas.TITULOS)
	_sub = Piezas.texto(self, Rect2(MARGEN, 38, FILA.x, 20), 13, Piezas.TENUE)
	for i in MAXIMO:
		var b := Piezas.boton(self, Rect2(Vector2.ZERO, FILA), "")
		b.pressed.connect(func() -> void: _datos[i].hacer.call())
		b.draw.connect(_dibujar.bind(b, i))
		_filas.append(b)
	hide()


func construir(donde: Callable, sitio: int) -> void:
	_abrir(donde, _para_construir.bind(sitio))

func choza(donde: Callable, e: Edificio) -> void:
	_abrir(donde, _para_choza.bind(e))

func lena(donde: Callable, e: Edificio) -> void:
	_abrir(donde, _para_lena.bind(e))

func obra(donde: Callable, e: Edificio) -> void:
	_abrir(donde, _para_obra.bind(e))


## Mientras se dibuja el plano de la muralla.
func plano(donde: Callable) -> void:
	_abrir(donde, _para_plano)


func _abrir(donde: Callable, contenido: Callable) -> void:
	_donde = donde
	_contenido = contenido
	show()
	refrescar()
	_process(0)


## Se rehace cada vez que cambia algo de la partida.
func refrescar() -> void:
	if not visible:
		return
	var c: Dictionary = _contenido.call()
	_titulo.text = c.titulo
	_sub.text = c.get("sub", "")
	_datos = c.filas
	var inicio := 64.0 if c.has("sub") else 46.0
	var columnas := 2 if _datos.size() > 8 else 1
	var filas := ceili(float(_datos.size()) / columnas)
	for i in _filas.size():
		var b := _filas[i]
		b.visible = i < _datos.size()
		if not b.visible:
			continue
		var d: Dictionary = _datos[i]
		b.position = Vector2(MARGEN + floori(float(i) / filas) * (FILA.x + 8), inicio + (i % filas) * (FILA.y + 2))
		b.disabled = d.has("estado") or d.precio > _saldo(d) or d.get("coste_madera", 0) > ui.madera
		b.queue_redraw()
	size = Vector2(FILA.x * columnas + 8 * (columnas - 1) + MARGEN * 2, inicio + filas * (FILA.y + 2) + 18)


## La fila n, elegida con el teclado.
func pulsar(n: int) -> void:
	if not visible or n >= _datos.size():
		return
	if not _filas[n].disabled:
		_filas[n].pressed.emit()
	elif _datos[n].get("coste_madera", 0) > ui.madera:
		ui.avisar("Te faltan %d de madera" % (_datos[n].coste_madera - ui.madera))
	elif not _datos[n].has("estado"):
		ui.avisar("Te faltan %d" % (_datos[n].precio - _saldo(_datos[n])))


func _saldo(d: Dictionary) -> int:
	return ui.madera if d.get("madera", false) else ui.huesos if d.get("hueso", false) else ui.carne


# ---- Que ensena ----

func _para_construir(sitio: int) -> Dictionary:
	var filas := []
	var bloqueadas := []
	for i in ui.TIPOS.size():
		if juego.cartas.bloqueada(i):
			# Tras elegir la carta de tropa, las demas ya no se pueden conseguir y no se ensenan.
			if juego.cartas.falta_tropa():
				bloqueadas.append({"icono": ui.ICONO_CAMPAMENTO + i, "nombre": ui.NOMBRES[i], "detalle": "Carta de la oleada 3",
					"precio": ui.precio_choza(i), "estado": "Bloqueada", "que": i, "hacer": juego._construir.bind(i, sitio)})
		elif i not in ui.construidos:
			filas.append({"icono": ui.ICONO_CAMPAMENTO + i, "nombre": ui.NOMBRES[i], "detalle": "%d de carne" % Edificio.CARNE_GRUPO[i],
				"precio": ui.precio_choza(i), "hueso": true, "que": i, "hacer": juego._construir.bind(i, sitio)})
	if juego.obras and not juego.obras.choza():
		filas.append({"icono": ui.ICONO_MADERA, "nombre": "Leñadores", "detalle": "Dan madera por ronda",
			"precio": ui.precio_madera(), "hueso": true, "que": "lena", "hacer": juego.obras.levantar_choza.bind(sitio)})
	if juego.obras:
		for tipo: String in juego.obras.CHOZAS:
			if not juego.obras.choza(tipo):
				var ficha: Dictionary = juego.obras.CHOZAS[tipo]
				filas.append({"icono": ui.ICONO_MADERA, "nombre": ficha.nombre, "detalle": ficha.detalle,
					"precio": juego.obras.precio_servicio(tipo), "hueso": true, "que": tipo, "hacer": juego.obras.levantar_servicio.bind(sitio, tipo)})
	# De mas barata a mas cara. Con el mismo precio, por el orden de las tropas y la de madera al final.
	var turno := func(d: Dictionary) -> int: return ui.TIPOS.size() if d.que is String else d.que
	filas.sort_custom(func(a, b): return a.precio < b.precio if a.precio != b.precio else turno.call(a) < turno.call(b))
	return {"titulo": "¿Qué construyes aquí?", "filas": filas + bloqueadas}


func servicio(donde: Callable, e: Edificio) -> void:
	_abrir(donde, _para_servicio.bind(e))


func _para_servicio(e: Edificio) -> Dictionary:
	var obras = juego.obras
	var filas := []
	if e.tipo == "trueque":
		for id: String in obras.OFERTAS:
			var oferta: Dictionary = obras.OFERTAS[id]
			filas.append({"icono": ui.ICONO_MADERA, "nombre": "+%d de %s" % [oferta.cantidad, oferta.recibe],
				"detalle": "Pagas con " + oferta.paga, "precio": 100, "hueso": oferta.paga == "huesos", "madera": oferta.paga == "madera",
				"que": id, "hacer": obras.intercambiar.bind(id)})
	else:
		for tipo: String in obras.TRAMPAS:
			var ficha: Dictionary = obras.TRAMPAS[tipo]
			filas.append({"icono": ui.ICONO_MADERA + 1, "nombre": ficha.nombre, "detalle": "Un solo uso", "precio": ficha.huesos,
				"hueso": true, "coste_madera": ficha.madera, "que": tipo, "hacer": obras.empezar.bind(tipo)})
	return {"titulo": obras.CHOZAS[e.tipo].nombre, "filas": filas}


func _para_choza(e: Edificio) -> Dictionary:
	var i := e.indice
	var filas := []
	var caidos := e.escuadrones.filter(func(g: Escuadron) -> bool: return g.caido)
	if not caidos.is_empty():
		filas.append({"icono": i, "nombre": "Reponer", "detalle": "Escuadrón caído" if caidos.size() == 1 else "%d escuadrones caídos" % caidos.size(),
			"precio": ui.precio_reponer(i), "que": "reponer", "hacer": juego._reponer.bind(caidos[0])})
	if e.coste_nivel() >= 0:
		filas.append({"icono": i, "nombre": "Reclutar", "detalle": "Una tropa" if ui.CANTIDADES[i] == 1 else "Un grupo de %d" % ui.CANTIDADES[i],
			"precio": e.coste_nivel(), "que": "nivel", "hacer": juego._subir_nivel})
	if _elige_rama(e):
		for r in RAMAS.size():
			filas.append({"icono": ui.ICONO_NIVEL + 1 + r, "nombre": RAMAS[r][0], "detalle": RAMAS[r][1].replace("daño", "cura" if i == 3 else "daño") + " · Elige una", "precio": 0,
				"que": "rama%d" % r, "hacer": juego.manadas.elegir_rama.bind(r + 1)})
	for k in ui.MEJORAS.size():
		var fila := {"icono": ui.ICONO_NIVEL + 1 + k, "nombre": "Curación" if i == 3 and k == 0 else ui.MEJORAS[k][0], "nivel": e.mejoras[k], "que": "mejora%d" % k, "hacer": juego._mejorar.bind(k)}
		if e.mejoras[k] < Edificio.MEJORA_MAX:
			fila.merge({"detalle": ui.efecto_mejora(e, k), "precio": ui.precio_mejora(e.mejoras[k])})
		else:
			fila.merge({"detalle": ui.MEJORAS[k][1].replace("daño", "cura" if i == 3 else "daño") + " por nivel", "precio": 0, "estado": "Máximo"})
		filas.append(fila)
	var sub := "Escuadrones %d de %d" % [e.nivel, Edificio.NIVEL_MAX]
	if e.rama:
		sub += " · " + RAMAS[e.rama - 1][0]
	return {"titulo": ui.NOMBRES[i], "sub": sub, "filas": filas}


## La choza de madera: que construir y la mejora que da mas madera.
func _para_lena(e: Edificio) -> Dictionary:
	var filas := []
	for tipo: String in ["muralla", "torreta"]:
		filas.append({"icono": ui.ICONO_MADERA + juego.obras.DIBUJOS[tipo], "nombre": juego.obras.NOMBRES[tipo],
			"detalle": "Dibújala entera" if tipo == "muralla" else "Dispara flechas", "precio": juego.obras.PRECIOS[tipo],
			"madera": true, "que": tipo, "atajo": "obra_" + tipo, "hacer": juego.obras.empezar.bind(tipo)})
	var n: int = e.mejoras[0]
	var fila := {"icono": ui.ICONO_MADERA, "nombre": "Más madera", "nivel": n, "hueso": true, "que": "tala", "hacer": juego.obras.mejorar}
	if n < Edificio.MEJORA_MAX:
		fila.merge({"detalle": "%d → %d por ronda" % [juego.obras.POR_RONDA[n], juego.obras.POR_RONDA[n + 1]], "precio": ui.precio_mejora(n)})
	else:
		fila.merge({"detalle": "%d por ronda" % juego.obras.POR_RONDA[n], "precio": 0, "estado": "Máximo"})
	filas.append(fila)
	return {"titulo": "Leñadores", "sub": "%d de madera por ronda" % juego.obras.POR_RONDA[n], "filas": filas}


func _para_obra(e: Edificio) -> Dictionary:
	var obras = juego.obras
	var icono: int = ui.ICONO_MADERA + obras.dibujo_de(e)
	var filas := []
	if e.tipo == "muralla":
		filas.append({"icono": ui.ICONO_MADERA + obras.DIBUJOS.puerta, "nombre": "Poner puerta", "detalle": "Solo pasa la tribu",
			"precio": obras.PRECIOS.puerta - obras.POR_SITIO * 2, "madera": true, "que": "puerta", "hacer": obras.abrir_puerta.bind(e)})
	if e.tipo == "torreta":
		var nivel: Dictionary = obras.siguiente(e)
		var fila := {"icono": icono, "nombre": "Mejorar", "que": "refuerzo", "atajo": "obra_mejorar", "madera": true, "hacer": obras.reforzar.bind(e)}
		if nivel.is_empty():
			fila.merge({"detalle": "Nivel 3 de 3", "precio": 0, "estado": "Máximo"})
		else:
			fila.icono = ui.ICONO_MADERA + 4 + e.mejoras[0]
			fila.merge({"detalle": "Daño %d → %d" % [e.datos.dano, nivel.dano], "precio": nivel.cuesta})
		filas.append(fila)
	filas.append({"icono": icono, "nombre": "Quitar", "detalle": "Recuperas la mitad", "precio": 0,
		"devuelve": obras.devuelve(e), "que": e.tipo, "hacer": obras.quitar.bind(e)})
	if e.tipo != "torreta":
		var suyas: Array = obras.entera(e)
		filas.append({"icono": icono, "nombre": "Quitar entera", "detalle": "%d piezas" % suyas.size(), "precio": 0,
			"devuelve": suyas.reduce(func(suma: int, otra: Edificio) -> int: return suma + obras.devuelve(otra), 0), "que": e.tipo, "hacer": obras.quitar_entera.bind(e)})
	var menu := {"titulo": obras.NOMBRES[e.tipo], "filas": filas}
	if e.tipo == "torreta":
		menu.sub = "Nivel %d de 3" % (e.mejoras[0] + 1)
	return menu


## El plano de la muralla: lo que cuesta entero, las puertas y levantarlo.
func _para_plano() -> Dictionary:
	var obras = juego.obras
	var trozos: int = obras.cuenta("muralla")
	var puertas: int = obras.cuenta("puerta")
	var construir := {"icono": ui.ICONO_MADERA + 1, "nombre": "Construir", "precio": obras.precio_plano(), "madera": true, "que": "muralla", "atajo": "obra_construir", "hacer": obras.construir,
		"detalle": "%d %s · %d %s" % [trozos, "trozo" if trozos == 1 else "trozos", puertas, "puerta" if puertas == 1 else "puertas"]}
	if trozos + puertas == 0:
		construir.estado = ""
		construir.detalle = "Marca la primera esquina"
	var modo := {"icono": ui.ICONO_MADERA + 3, "nombre": "Poner puertas", "detalle": "%d de madera cada una" % obras.PRECIOS.puerta, "que": "puerta", "atajo": "obra_puertas", "hacer": obras.cambiar.bind("puerta")}
	if obras.colocando == "puerta":
		modo = {"icono": ui.ICONO_MADERA + 1, "nombre": "Seguir la muralla", "detalle": "Marca más esquinas", "que": "muralla", "atajo": "obra_muralla", "hacer": obras.cambiar.bind("muralla")}
	var filas := [construir, modo,
		{"icono": ui.ICONO_MADERA + 1, "nombre": "Deshacer", "detalle": "La última puerta" if obras.colocando == "puerta" else "El último tramo", "que": "muralla", "atajo": "obra_deshacer", "hacer": obras.deshacer},
		{"icono": ui.ICONO_MADERA, "nombre": "Cancelar", "detalle": "Borra el plano", "que": "muralla", "hacer": obras.dejar}]
	for fila: Dictionary in filas.slice(1):
		fila.merge({"precio": 0, "sin_precio": true})
	return {"titulo": "Plano de la muralla", "sub": "Con lo que señalas: %d de madera" % obras.precio_plano(true), "filas": filas}


## En la selva, con los tres escuadrones, la choza se especializa una sola vez.
func _elige_rama(e: Edificio) -> bool:
	return juego.get("manadas") != null and e.nivel == Edificio.NIVEL_MAX and e.rama == 0


# ---- En pantalla ----

## Lo que explica el panel de abajo de la fila que se senala, o null.
func senalado() -> Variant:
	if visible:
		for i in _filas.size():
			if _filas[i].visible and _filas[i].is_hovered():
				return _datos[i].que
	return null


func _process(_delta: float) -> void:
	if not visible:
		return
	# A la derecha de lo que se ha pulsado, o a la izquierda si no cabe. Nunca encima de lo de abajo.
	var cosa: Rect2 = _donde.call()
	var cabe: Rect2 = ui.despejado().grow(-8)
	var x := cosa.end.x + 10 if cosa.end.x + 10 + size.x < cabe.end.x else cosa.position.x - 10 - size.x
	position = (Vector2(x, cosa.get_center().y - size.y / 2).clamp(cabe.position, cabe.end - size) / 2).round() * 2


func _dibujar(b: Button, i: int) -> void:
	if i >= _datos.size():
		return
	var d: Dictionary = _datos[i]
	var falta: int = d.precio - _saldo(d)
	var claro: bool = not b.disabled or d.get("estado", "") == "Máximo"
	var tono := Color.WHITE if claro else Color(1, 1, 1, 0.4)
	if d.get("que") is String and juego.obras and d.que in juego.obras.OFERTAS:
		ui._recurso(b, Vector2(22, 10), false, juego.obras.OFERTAS[d.que].recibe == "madera")
	elif d.get("que") is String and juego.obras and d.que in juego.obras.TRAMPAS:
		juego.obras.dibujar_trampa(b, d.que, Vector2(30, 22), ui.ORO if claro else Piezas.TENUE)
	else:
		if d.get("que") is String and d.que in ["trueque", "trampero"]:
			tono *= Color("ffcb86") if d.que == "trueque" else Color("a6cd91")
		ui._pintar_mini(b, d.icono, Vector2(6, 2), tono)
	var tam := 16
	while tam > 12 and Piezas.TITULOS.get_string_size(d.nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 140:
		tam -= 1
	ui._letra(b, d.nombre, 54, 21, 140, tam, ui.CREMA if claro else Color("a89f9a"), HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	if d.has("atajo"):
		var ancho := Piezas.TITULOS.get_string_size(d.nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		ui._letra(b, "[%s]" % Controles.tecla(d.atajo), 60 + ancho, 20, 90, 13, Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	# El numero que la elige con el teclado.
	b.draw_rect(Rect2(2, 28, 14, 16), Piezas.TINTA)
	ui._letra(b, str((i + 1) % 10), 2, 41, 14, 13, ui.ORO if claro else Piezas.TENUE, HORIZONTAL_ALIGNMENT_CENTER)
	ui._letra(b, d.detalle, 54, 37, 156, 13, Piezas.TENUE if claro else Color("8f8780"), HORIZONTAL_ALIGNMENT_LEFT)
	var con_nivel := d.has("nivel")
	if d.has("coste_madera"):
		for k in 2:
			var precio: int = d.precio if k == 0 else d.coste_madera
			var saldo: int = ui.huesos if k == 0 else ui.madera
			ui._recurso(b, Vector2(198, k * 20), k == 0, k == 1)
			ui._letra(b, str(precio), 222, 17 + k * 20, 44, 16, ui.ORO if saldo >= precio else ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
	elif d.has("estado"):
		ui._letra(b, d.estado, 160, 22 if con_nivel else 29, 106, 15, ui.VERDE if claro else ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
	elif d.has("devuelve"):
		ui._recurso(b, Vector2(194, 12), false, true)
		ui._letra(b, "+%d" % d.devuelve, 200, 30, 66, 18, ui.VERDE, HORIZONTAL_ALIGNMENT_RIGHT)
	elif d.get("sin_precio", false):
		return
	elif d.precio == 0:
		ui._letra(b, "Gratis", 160, 30, 106, 17, ui.ORO, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		var y := 22 if con_nivel or falta > 0 else 30
		ui._recurso(b, Vector2(200, y - 18), d.get("hueso", false), d.get("madera", false))
		ui._letra(b, str(d.precio), 200, y, 66, 18, ui.ROJO if falta > 0 else ui.ORO, HORIZONTAL_ALIGNMENT_RIGHT)
		if falta > 0 and not con_nivel:
			ui._letra(b, "Faltan %d" % falta, 160, 38, 106, 13, ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
	if con_nivel:
		for n in Edificio.MEJORA_MAX:
			b.draw_rect(Rect2(208 + n * 20, 30, 18, 8), Piezas.TINTA)
			b.draw_rect(Rect2(210 + n * 20, 32, 14, 4), ui.ORO if n < d.nivel else Color("7a6a58"))
