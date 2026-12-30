extends Panel
## El menu del poblado: sale en el mapa, junto a lo que se pulsa. En un «+» ensena que construir; en una choza, sus
## escuadrones y mejoras; en la hoguera, los heroes. Es el unico sitio donde se compra. Se queda pegado aunque se mueva la camara.

const FILA := Vector2(276, 46)
const MARGEN := 18.0
const MAXIMO := 8
const RAMAS := [["Fuerza", "+20 % de daño"], ["Fortaleza", "+25 % de vida"]]
const HEROES := {"ruk": "Invoca a tres lobos", "gorak": "Aturde a su alrededor", "zara": "Incendia a sus víctimas",
	"uma": "Cura y recupera tropas", "bruk": "Embiste y empuja"}

var juego
var ui
## Funcion que dice donde se ve ahora en la ventana lo que se ha pulsado.
var _donde: Callable
## Funcion que dice que poner: {titulo, sub, filas}. Cada fila tiene icono, nombre, detalle, precio y lo que hace. Tambien puede
## llevar "hueso" (se paga con huesos), "nivel" (0 a 3), "estado" (en vez de precio) y "que" (lo que se explica abajo).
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

func hoguera(donde: Callable) -> void:
	_abrir(donde, _para_heroes)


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
	var y := 64.0 if c.has("sub") else 46.0
	for i in _filas.size():
		var b := _filas[i]
		b.visible = i < _datos.size()
		if not b.visible:
			continue
		var d: Dictionary = _datos[i]
		b.position = Vector2(MARGEN, y)
		b.disabled = d.has("estado") or d.precio > _saldo(d)
		b.queue_redraw()
		y += FILA.y + 2
	size = Vector2(FILA.x + MARGEN * 2, y + 18)


func _saldo(d: Dictionary) -> int:
	return ui.huesos if d.get("hueso", false) else ui.carne


# ---- Que ensena ----

func _para_construir(sitio: int) -> Dictionary:
	var filas := []
	for i in ui.TIPOS.size():
		if i not in ui.construidos:
			filas.append({"icono": ui.ICONO_CAMPAMENTO + i, "nombre": ui.NOMBRES[i], "detalle": "%d de carne" % Edificio.CARNE_GRUPO[i],
				"precio": ui.precio_choza(i), "hueso": true, "que": i, "hacer": juego._construir.bind(i, sitio)})
	filas.sort_custom(func(a, b): return a.precio < b.precio if a.precio != b.precio else a.que < b.que)
	return {"titulo": "¿Qué construyes aquí?", "filas": filas}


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
			filas.append({"icono": ui.ICONO_NIVEL + 1 + r, "nombre": RAMAS[r][0], "detalle": RAMAS[r][1] + " · Elige una", "precio": 0,
				"que": "rama%d" % r, "hacer": juego.manadas.elegir_rama.bind(r + 1)})
	for k in ui.MEJORAS.size():
		var fila := {"icono": ui.ICONO_NIVEL + 1 + k, "nombre": ui.MEJORAS[k][0], "nivel": e.mejoras[k], "que": "mejora%d" % k, "hacer": juego._mejorar.bind(k)}
		if e.mejoras[k] < Edificio.MEJORA_MAX:
			fila.merge({"detalle": ui.efecto_mejora(e, k), "precio": ui.precio_mejora(e.mejoras[k])})
		else:
			fila.merge({"detalle": ui.MEJORAS[k][1] + " por nivel", "precio": 0, "estado": "Máximo"})
		filas.append(fila)
	var sub := "Escuadrones %d de %d" % [e.nivel, Edificio.NIVEL_MAX]
	if e.rama:
		sub += " · " + RAMAS[e.rama - 1][0]
	return {"titulo": ui.NOMBRES[i], "sub": sub, "filas": filas}


## En la selva, con los tres escuadrones, la choza se especializa una sola vez.
func _elige_rama(e: Edificio) -> bool:
	return juego.get("manadas") != null and e.nivel == Edificio.NIVEL_MAX and e.rama == 0


func _para_heroes() -> Dictionary:
	var filas := []
	for id: String in HEROES:
		var fila := {"icono": ui.numero_icono(id), "nombre": id.capitalize(), "detalle": HEROES[id], "que": "carta " + id,
			"precio": 0 if juego.cartas.tiene(id) else juego.cartas.PRECIO_HEROE, "hacer": juego.cartas.comprar.bind(id)}
		if id in juego.cartas.agotadas:
			fila.estado = "En pie" if juego.cartas.heroes.has(id) else "Caído"
		filas.append(fila)
	return {"titulo": "Gran hoguera", "sub": "Llama a un héroe · Una sola vida", "filas": filas}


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
	var claro: bool = not b.disabled or d.get("estado", "") in ["En pie", "Máximo"]
	ui._pintar_mini(b, d.icono, Vector2(6, 2), Color.WHITE if claro else Color(1, 1, 1, 0.4))
	var tam := 16
	while tam > 12 and Piezas.TITULOS.get_string_size(d.nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > 140:
		tam -= 1
	ui._letra(b, d.nombre, 54, 21, 140, tam, ui.CREMA if claro else Color("a89f9a"), HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	ui._letra(b, d.detalle, 54, 37, 156, 13, Piezas.TENUE if claro else Color("8f8780"), HORIZONTAL_ALIGNMENT_LEFT)
	var con_nivel := d.has("nivel")
	if d.has("estado"):
		ui._letra(b, d.estado, 160, 22 if con_nivel else 29, 106, 15, ui.VERDE if claro else ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
	elif d.precio == 0:
		ui._letra(b, "Gratis", 160, 30, 106, 17, ui.ORO, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		var y := 22 if con_nivel or falta > 0 else 30
		ui._recurso(b, Vector2(200, y - 18), d.get("hueso", false))
		ui._letra(b, str(d.precio), 200, y, 66, 18, ui.ROJO if falta > 0 else ui.ORO, HORIZONTAL_ALIGNMENT_RIGHT)
		if falta > 0 and not con_nivel:
			ui._letra(b, "Faltan %d" % falta, 160, 38, 106, 13, ui.ROJO, HORIZONTAL_ALIGNMENT_RIGHT)
	if con_nivel:
		for n in Edificio.MEJORA_MAX:
			b.draw_rect(Rect2(208 + n * 20, 30, 18, 8), Piezas.TINTA)
			b.draw_rect(Rect2(210 + n * 20, 32, 14, 4), ui.ORO if n < d.nivel else Color("7a6a58"))
