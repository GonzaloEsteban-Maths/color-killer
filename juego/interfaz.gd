extends CanvasLayer
## Barra fina arriba y, abajo, un panel como el de los juegos de estrategia clasicos:
## retrato animado, informacion de lo seleccionado y una cuadricula de casillas iguales.

const TIPOS := ["guerrero_maza_1", "lancero_1", "arquero_1", "hechicero_1", "jinete_mamut_1", "guardian_hueso_1"]
const NOMBRES := ["Guerreros", "Lanceros", "Arqueros", "Hechiceros", "Mamuts", "Guardianes"]
const HUESOS_CHOZA := [0, 40, 80, 120, 160, 120]
const HUESOS_OLEADA := 40
const CARNE_OLEADA := 120
const EXTRA_HUESOS := roundi(HUESOS_OLEADA * 0.15)
const EXTRA_CARNE := roundi(CARNE_OLEADA * 0.15)
const CANTIDADES := [5, 3, 2, 2, 1, 3]
const EDIFICIOS := Edificio.CAMPAMENTOS
const PAPELES := [
	"Cada guerrero bloquea a un enemigo",
	"Atacan desde la retaguardia",
	"Flechas de largo alcance",
	"Magia con daño en área",
	"Pocos, pero aguantan muchísimo",
	"Quieto 1 s · Bloquea a 2 · -50 % frontal",
]
const TINTA := Piezas.TINTA
const ORO := Piezas.ORO
const CREMA := Piezas.CREMA
const VERDE := Piezas.VERDE
const ROJO := Piezas.ROJO

## Nombre y efecto por nivel de cada mejora, segun el Spec.
const MEJORAS := [["Armas", "+25 % daño"], ["Resistencia", "+30 % vida"], ["Instinto", "+15 % ritmo"]]

## Lo que tapan del mapa la franja de arriba y la de abajo.
const MAPA_ARRIBA := 48.0
const ALTO_ZOCALO := 156.0
## El panel de abajo mide siempre lo mismo y va centrado, en su propia pagina. Sus medidas se cuentan desde su esquina.
const PANEL := Vector2(1256, 160)
## Casillas de la cuadricula.
const COLUMNAS := 6
const FILAS := 3
const REJILLA := Vector2(624, 14)
const ANCHO := 628
const ALTO := 140
## Los retratos son de 64 x 64 y los iconos, de 32 x 32: siempre al doble, como todo.
const RETRATO := Rect2(8, 20, 128, 128)
## El trozo de un icono que cabe en las casillas pequenas.
const CARA_ICONO := Rect2(6, 4, 20, 20)
var pista: Label
var vacio: Label

## Un hueso y un trozo de carne: van junto al saldo y al precio de cada compra.
const RECURSOS := preload("res://disenos/interfaz/piezas/recursos.png")
const ICONOS := preload("res://disenos/interfaz/iconos.png")
const RETRATOS := preload("res://disenos/interfaz/retratos.png")
## Las seis tropas usan 0 a 5. Las chozas tienen su propia hoja a partir de 30.
const ICONO_CAMPAMENTO := 30
const ICONO_NIVEL := 10
## Filas de retratos.png. Las tropas empiezan en 0 y los campamentos tienen filas propias.
const FILA_CAMPAMENTO := 25
const FILA_HOGUERA := 10
const FILA_ENEMIGO := {"velocirraptor": 11, "triceratops": 12}
## Los heroes, en el orden de sus retratos y sus iconos.
const HEROES := ["ruk", "gorak", "zara", "uma", "bruk"]
const FILA_HEROE := 13
## Primer icono de cada grupo de cartas de bendiciones.gd: tribu, poderes y heroes.
const ICONOS_CARTA := [19, 24, 14]
const FILA_MATRIARCA := 18
const FILA_LOBO := 19
const FILA_HOGUERA_DEBIL := 20
const FILA_HOGUERA_APAGADA := 21
const FILA_PTERODACTILO := 22
const FILA_GALLIMIMUS := 23
const FILA_ANQUILOSAURIO := 24
const FILA_PAQUICEFALOSAURIO := 25

signal elegido(indice: int)
signal escuadron_elegido(escuadron: Escuadron)
signal escuadron_cogido(escuadron: Escuadron)
signal nivel_pedido
signal mejora_pedida(cual: int)
signal pestana_elegida(cual: int)
signal iniciar
## El jugador deja la partida para escoger otro nivel.
signal salida_pedida
var huesos := 0
var carne := 200
var desbloqueadas := [0]
var ronda := 1
var rondas := 10
var fase_extra := false
## La partida ha acabado: el boton de iniciar sirve para jugar otra vez.
var fin := false
var activa := false
var puede_adelantar := false
## Escuadron que se esta desplegando.
var escuadron: Escuadron
## Campamento cuyas mejoras se ven.
var edificio: Edificio
var hoguera: Edificio
## Lo que ensena el panel: un Escuadron, un Edificio, un enemigo o el numero de un campamento sin construir.
var mirado: Variant:
	set(nuevo):
		if nuevo != null and not is_same(nuevo, mirado):
			_habla_hasta = Time.get_ticks_msec() + 1300
		mirado = nuevo
## Tropa o enemigo que hay debajo del raton.
var bajo_raton: Unidad
var escuadrones: Array[Escuadron] = []
var bendiciones
## El menu de construir que se abre en el mapa, junto a un «+».
var menu
## Trozo del mapa que tapa el panel del modo desarrollador.
var tapado := Rect2()
## 0: poblado, 1: unidades, 2: bendiciones.
var pestana := 0
var velocidad := 1
## Tipos de campamento en pie: solo cabe uno de cada, en su sitio.
var construidos: Dictionary[int, Edificio] = {}

var tiendas: Array[Texture2D] = []
var pestanas: Array[Button] = []
var pagina_poblado: Control
var pagina_unidades: Control
var tarjetas: Array[Button] = []
## Con un campamento seleccionado, sus escuadrones ocupan el sitio de las tarjetas.
var botones_grupo: Array[Button] = []
var boton_nivel: Button
var boton_mejoras: Button
## Las mejoras solo se ven si se piden. Al seleccionar un campamento estan recogidas.
var ver_mejoras := false
var botones_mejora: Array[Button] = []
## Una casilla por escuadron posible: cada columna es un tipo de tropa.
var casillas: Array[Button] = []
var friso: TextureRect
var zocalo: TextureRect
## Todo lo de abajo cuelga de aqui.
var panel: Control
## Los huesos y, a su lado, la carne.
var saldo: Label
var saldo_carne: Label
var contador: Label
var aviso: Label
var inicio: Button
var ritmo: Button
var _boton_menu: Button
var musica: Musica
var titulo: Label
var rango: Label
var detalle: Label
var lienzo: Control

var _habla_hasta := 0
var _fila_retrato := FILA_HOGUERA
var _vida := Vector2.ONE
var _miembros: Array[Vector2] = []
var _icono_miembro := 0
var _estrellas := 0
## Dibujos propios de una escena, en lugar de los de iconos.png y retratos.png.
var iconos_tropa: Texture2D
var iconos_campamento: Texture2D
## Fila de retratos.png -> [hoja, fila en esa hoja, fotogramas]
var retratos_propios := {}
## Si se ensena una carta, su dibujo ocupa el sitio del retrato.
var _carta := ""


func _ready() -> void:
	for nombre in EDIFICIOS.slice(0, 5):  # Solo las cinco tiendas antiguas tienen un PNG suelto.
		tiendas.append(load("res://disenos/edificios/campamento_%s.png" % nombre))
	friso = _franja(preload("res://disenos/interfaz/piezas/friso.png"))
	zocalo = _franja(preload("res://disenos/interfaz/piezas/zocalo.png"))
	_montar_arriba()
	panel = Control.new()
	panel.size = PANEL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_montar_informacion()
	_montar_rejilla()
	get_viewport().size_changed.connect(_recolocar)
	_recolocar()
	actualizar("Prepara tus defensas")


func _franja(dibujo: Texture2D) -> TextureRect:
	var f := TextureRect.new()
	f.texture = dibujo
	f.stretch_mode = TextureRect.STRETCH_TILE
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	return f


## El tamano de la pantalla, en puntos.
func pantalla() -> Vector2:
	return get_viewport().get_visible_rect().size


## Donde se ve el mapa sin nada encima.
func franja() -> Rect2:
	var mide := pantalla()
	return Rect2(0, MAPA_ARRIBA, mide.x, mide.y - ALTO_ZOCALO - MAPA_ARRIBA)


## Coloca cada cosa segun lo que mida la pantalla.
func _recolocar() -> void:
	var mide := (pantalla() / 2.0).floor() * 2.0
	friso.size = Vector2(mide.x + 2, friso.texture.get_height())
	zocalo.size = Vector2(mide.x + 2, zocalo.texture.get_height())
	zocalo.position.y = mide.y - zocalo.size.y + 2
	panel.position = Vector2(floorf((mide.x - PANEL.x) / 4.0) * 2.0, mide.y - PANEL.y)
	inicio.position.x = mide.x - 442
	ritmo.position.x = mide.x - 240
	_boton_menu.position.x = mide.x - 128
	aviso.size.x = mide.x - 442 - aviso.position.x - 12

func _montar_arriba() -> void:
	saldo = _texto(Rect2(44, 2, 60, 42), 21, ORO, HORIZONTAL_ALIGNMENT_LEFT)
	saldo_carne = _texto(Rect2(124, 2, 60, 42), 21, ORO, HORIZONTAL_ALIGNMENT_LEFT)
	saldo.draw.connect(_recurso.bind(saldo, Vector2(-26, 10), true))
	saldo_carne.draw.connect(_recurso.bind(saldo_carne, Vector2(-26, 10), false))
	contador = _texto(Rect2(192, 2, 178, 42), 19, CREMA, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	aviso = _texto(Rect2(376, 2, 400, 42), 18)
	aviso.clip_text = true
	inicio = _boton(Rect2(0, 4, 192, 40), "Iniciar oleada", "ocre")
	inicio.add_theme_font_override("font", Piezas.TITULOS)
	inicio.pressed.connect(iniciar.emit)
	ritmo = _boton(Rect2(0, 4, 102, 40), "1×  ▶")
	ritmo.pressed.connect(_cambiar_ritmo)
	musica = Musica.new()
	add_child(musica)
	add_child(Ambiente.new())
	_boton_menu = _boton(Rect2(0, 4, 118, 40), "Menú")
	_boton_menu.pressed.connect(Ajustes.yo.abrir)

func _montar_informacion() -> void:
	Piezas.panel(panel, Rect2(144, 8, 346, 150), "piel")
	Piezas.panel(panel, RETRATO.grow(8), "piedra")
	titulo = _texto(Rect2(170, 24, 296, 26), 19, ORO, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	titulo.clip_text = true
	rango = _texto(Rect2(170, 47, 296, 18), 14, Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	detalle = _texto(Rect2(170, 80, 300, 62), 14, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
	detalle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detalle.clip_text = true
	detalle.max_lines_visible = 3
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.add_theme_constant_override("line_spacing", -1)
	for t: Label in [titulo, rango, detalle]:
		t.reparent(panel, false)
	lienzo = _pagina()
	lienzo.draw.connect(_dibujar_informacion)

func _montar_rejilla() -> void:
	for i in 3:
		var p := _boton(Rect2(496, REJILLA.y + i * 48, 120, 44), "", "cuero")
		p.add_theme_font_size_override("font_size", 16)
		p.reparent(panel, false)
		p.pressed.connect(pestana_elegida.emit.bind(i))
		pestanas.append(p)
	pagina_poblado = _pagina()
	pagina_unidades = _pagina()
	pista = _texto(Rect2(REJILLA + Vector2(0, 96), Vector2(ANCHO, 44)), 16, CREMA)
	pista.reparent(pagina_poblado,false)
	vacio = _texto(Rect2(REJILLA, Vector2(ANCHO, ALTO)), 17, CREMA)
	vacio.add_theme_stylebox_override("normal", Piezas.estilo("hueco"))
	vacio.text = "Aún no tienes tropas.\nElige una choza en Poblado y pulsa Reclutar."
	vacio.reparent(pagina_unidades,false)
	for n in COLUMNAS * FILAS:
		var hueco := Panel.new()
		var rect := _casilla(n % COLUMNAS, n / COLUMNAS)
		hueco.position = rect.position
		hueco.size = rect.size
		hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hueco.add_theme_stylebox_override("panel", Piezas.estilo("hueco"))
		pagina_unidades.add_child(hueco)
	vacio.move_to_front()
	for i in TIPOS.size():
		var b := _icono(pagina_poblado, i, 0)
		tarjetas.append(b)
		b.pressed.connect(elegido.emit.bind(i))
		b.draw.connect(_dibujar_tarjeta.bind(b, i))
	for n in Edificio.NIVEL_MAX:
		var g := _ficha(n)
		g.pressed.connect(func() -> void: escuadron_elegido.emit(edificio.escuadrones[n]))
		g.button_down.connect(func() -> void: escuadron_cogido.emit(edificio.escuadrones[n]))
		g.draw.connect(_dibujar_grupo.bind(g, n))
		botones_grupo.append(g)
	boton_nivel = _ficha(1)
	boton_nivel.pressed.connect(nivel_pedido.emit)
	boton_nivel.draw.connect(_dibujar_nivel)
	boton_mejoras = _ficha(3)
	boton_mejoras.pressed.connect(func() -> void:
		ver_mejoras = not ver_mejoras
		actualizar(aviso.text))
	boton_mejoras.draw.connect(_dibujar_boton_mejoras)
	for k in MEJORAS.size():
		var m := _icono(pagina_poblado, k, 1)
		m.pressed.connect(mejora_pedida.emit.bind(k))
		m.draw.connect(_dibujar_mejora.bind(m, k))
		botones_mejora.append(m)
	for n in COLUMNAS * FILAS:
		var c := _icono(pagina_unidades, n % COLUMNAS, n / COLUMNAS)
		c.pressed.connect(_pulsar_casilla.bind(n))
		c.button_down.connect(func() -> void:
			var e := _grupo_en(n)
			if e:
				escuadron_cogido.emit(e))
		c.draw.connect(_dibujar_escuadron.bind(c, n))
		casillas.append(c)


# ---- Piezas ----

func _pagina() -> Control:
	var p := Control.new()
	p.size = PANEL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(p)
	return p

func _casilla(columna: int, fila: int) -> Rect2:
	return Rect2(REJILLA + Vector2(columna * 104, fila * 48), Vector2(100, 44))

func _icono(pagina: Control, columna: int, fila: int) -> Button:
	var rect := _casilla(columna, fila)
	if pagina == pagina_poblado:
		if fila == 0:
			rect = Rect2(REJILLA + Vector2(columna * 104, 0), Vector2(100, 92))
		else:
			rect = Rect2(REJILLA + Vector2(columna * 210, 96), Vector2(206, 44))
	var b := _boton(rect, "")
	b.reparent(pagina, false)
	return b

## Casilla de la fila de un campamento. Son cuatro, mas anchas que las tarjetas, para que quepa el retrato.
func _ficha(columna: int) -> Button:
	var b := _boton(Rect2(REJILLA + Vector2(columna * 158, 0), Vector2(152, 92)), "")
	b.reparent(pagina_poblado, false)
	return b

func _texto(rect: Rect2, tam: int, color := CREMA, lado := HORIZONTAL_ALIGNMENT_CENTER, letra: Font = null) -> Label:
	return Piezas.texto(self, rect, tam, color, lado, letra)

func _boton(rect: Rect2, texto: String, material := "piedra") -> Button:
	return Piezas.boton(self, rect, texto, material)

func _marcar(b: Button, elegida: bool) -> void:
	Piezas.marcar(b, elegida)

# ---- Dibujo de las casillas ----

func _pintar_icono(donde: CanvasItem, n: int, rect: Rect2, tono := Color.WHITE, trozo := Rect2(0, 0, 32, 32)) -> void:
	if iconos_tropa and n < TIPOS.size():
		donde.draw_texture_rect_region(iconos_tropa, rect, Rect2(trozo.position + Vector2(n * 32, 0), trozo.size), tono)
		return
	if iconos_campamento and n >= ICONO_CAMPAMENTO and n < ICONO_CAMPAMENTO + TIPOS.size():
		donde.draw_texture_rect_region(iconos_campamento, rect, Rect2(trozo.position + Vector2((n - ICONO_CAMPAMENTO) * 32, 0), trozo.size), tono)
		return
	donde.draw_texture_rect_region(ICONOS, rect, Rect2(trozo.position + Vector2(n * 32, 0), trozo.size), tono)

## Para las casillas pequenas, solo el centro del icono: encogerlo mezclaria tamanos de pixel.
func _pintar_mini(donde: CanvasItem, n: int, p: Vector2, tono := Color.WHITE) -> void:
	_pintar_icono(donde, n, Rect2(p, CARA_ICONO.size * 2), tono, CARA_ICONO)

func pintar_retrato(donde: CanvasItem, fila: int, rect: Rect2, trozo := Rect2(0, 0, 64, 64)) -> void:
	if fila in retratos_propios:
		var propio: Array = retratos_propios[fila]
		# Con 8 fotogramas respira, parpadea y habla; con menos, es una vuelta de un segundo.
		var n: int = propio[2]
		var foto := _fotograma(fila) if n == 8 else Time.get_ticks_msec() * n / 1040 % n
		donde.draw_texture_rect_region(propio[0], rect, Rect2(trozo.position + Vector2(foto * 64, propio[1] * 64), trozo.size))
		return
	donde.draw_texture_rect_region(RETRATOS, rect, Rect2(trozo.position + Vector2(_fotograma(fila) * 64, fila * 64), trozo.size))

func fila_heroe(id: String) -> int:
	return FILA_HEROE + HEROES.find(id)

func numero_icono(id: String) -> int:
	for grupo in ICONOS_CARTA.size():
		if id in bendiciones.GRUPOS[grupo]:
			return ICONOS_CARTA[grupo] + bendiciones.GRUPOS[grupo].find(id)
	return 0

## La cara de un heroe o, en las demas cartas, su icono en grande.
func pintar_carta(donde: CanvasItem, id: String, rect: Rect2) -> void:
	if id in HEROES:
		pintar_retrato(donde, fila_heroe(id), rect)
		return
	donde.draw_texture_rect_region(bendiciones.PINTURAS, rect, Rect2(bendiciones.pintura(id).get_center() - rect.size / 4, rect.size / 2))

func _letra(b: Button, texto: String, x: int, y: int, ancho: int, tam: int, color: Color, lado := HORIZONTAL_ALIGNMENT_CENTER, letra: Font = Piezas.LETRA) -> void:
	b.draw_string_outline(letra, Vector2(x, y), texto, lado, ancho, tam, 4, TINTA)
	b.draw_string(letra, Vector2(x, y), texto, lado, ancho, tam, color)

func _recurso(donde: CanvasItem, esquina: Vector2, hueso: bool) -> void:
	donde.draw_texture_rect_region(RECURSOS, Rect2(esquina, Vector2(22, 22)), Rect2(0 if hueso else 22, 0, 22, 22))

func _dibujar_tarjeta(b: Button, i: int) -> void:
	var hecho := i in construidos
	var tono := Piezas.TENUE if b.disabled else CREMA
	_pintar_icono(b, ICONO_CAMPAMENTO + i, Rect2(0, 4, 64, 64), Color(1, 1, 1, 0.5) if b.disabled else Color.WHITE)
	var precio := precio_choza(i)
	if hecho:
		_letra(b, "%d / %d" % [construidos[i].nivel, Edificio.NIVEL_MAX], 54, 42, 44, 15, VERDE)
	elif precio:
		_recurso(b, Vector2(65, 12), true)
		_letra(b, str(precio), 55, 54, 42, 16, ORO if huesos >= precio else ROJO)
	else:
		_letra(b, "Gratis", 54, 42, 44, 13, ORO)
	_letra(b, NOMBRES[i], 0, 83, 100, 13, tono, HORIZONTAL_ALIGNMENT_CENTER, Piezas.TITULOS)

func _dibujar_grupo(b: Button, n: int) -> void:
	if not is_instance_valid(edificio) or n >= edificio.escuadrones.size():
		return
	var e := edificio.escuadrones[n]
	var i := edificio.indice
	var cara := Rect2(6, 6, 80, 78)
	pintar_retrato(b, i, cara, Rect2(12, 6, 40, 39))
	if e.caido:
		b.draw_rect(cara, Color("17131ab0"))
	b.draw_rect(cara, ORO if escuadron == e else TINTA, false, 2)
	_dibujar_estrellas(b, Vector2(16, 76), e.rango())
	if e.caido:
		_letra(b, "Reponer", 86, 34, 64, 14, ROJO)
		_recurso(b, Vector2(90, 44), false)
		_letra(b, str(precio_reponer(i)), 112, 62, 36, 17, ROJO if b.disabled else ORO)
	else:
		_letra(b, str(CANTIDADES[i]), 86, 34, 64, 20, CREMA)
		_letra(b, "tropa" if CANTIDADES[i] == 1 else "tropas", 86, 50, 64, 13, Piezas.TENUE)
		_letra(b, "Mover" if e.desplegado() else "Colocar", 86, 74, 64, 14, CREMA if e.desplegado() else VERDE)

func _dibujar_nivel() -> void:
	var b := boton_nivel
	_pintar_icono(b, edificio.indice, Rect2(12, 4, 64, 64), Color(1, 1, 1, 0.5) if b.disabled else Color.WHITE)
	_recurso(b, Vector2(102, 12), false)
	_letra(b, str(edificio.coste_nivel()), 80, 54, 64, 20, ROJO if b.disabled else ORO)
	_letra(b, "Reclutar", 0, 82, 152, 15, Piezas.TENUE if b.disabled else CREMA)

func _dibujar_boton_mejoras() -> void:
	_pintar_icono(boton_mejoras, ICONO_NIVEL + 1, Rect2(18, 4, 64, 64))
	var s := -1 if ver_mejoras else 1
	for k in 6:      # una flecha a pixeles, hacia abajo o hacia arriba
		boton_mejoras.draw_rect(Rect2(100 + k * 2, 36 + (k * 2 - 6) * s, 24 - k * 4, 2), ORO)
	_letra(boton_mejoras, "Mejoras", 0, 82, 152, 15, CREMA)

func _dibujar_mejora(b: Button, k: int) -> void:
	_pintar_mini(b, ICONO_NIVEL + 1 + k, Vector2(4, 2), Color(1, 1, 1, 0.5) if b.disabled else Color.WHITE)
	_letra(b, MEJORAS[k][0], 48, 17, 96, 14, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
	_recurso(b, Vector2(144, 0), false)
	_letra(b, str(_coste_mejora(k)), 150, 18, 48, 16, ROJO if b.disabled else ORO, HORIZONTAL_ALIGNMENT_RIGHT)
	_letra(b, _efecto_mejora(k), 48, 32, 152, 12, Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	for n in Edificio.MEJORA_MAX:
		b.draw_rect(Rect2(48 + n * 50, 36, 46, 2), ORO if n < edificio.mejoras[k] else TINTA)

## Lo que cambia en cada tropa al comprar la siguiente: "Daño 15 → 19".
func _efecto_mejora(k: int) -> String:
	var base: Dictionary = Unidad.TIPOS[TIPOS[edificio.indice]]
	var antes := edificio.mejorar_datos(base)
	edificio.mejoras[k] += 1
	var luego := edificio.mejorar_datos(base)
	edificio.mejoras[k] -= 1
	var clave: String = ["dano", "vida", "pausa"][k]
	var numero := func(v: float) -> String: return String.num(v, 2).replace(".", ",").trim_suffix(",0")
	return "%s %s → %s%s" % [["Daño", "Vida", "Ataca"][k], numero.call(antes[clave]), numero.call(luego[clave]), " s" if k == 2 else ""]

func _dibujar_escuadron(b: Button, n: int) -> void:
	var e := _escuadron_en(n)
	if not e:
		_dibujar_heroe(b, _heroe_en(n))
		return
	var i := e.campamento.indice
	_marcar(b, is_same(e, mirado) or escuadron == e)
	_pintar_mini(b, i, Vector2(4, 2), Color("ff9783") if e.caido else Color.WHITE)
	_dibujar_estrellas(b, Vector2(12, 36), e.rango())
	if e.caido:
		_letra(b, "Reponer", 41, 17, 56, 12, ROJO)
		_recurso(b, Vector2(42, 20), false)
		_letra(b, str(precio_reponer(i)), 62, 37, 36, 14, ORO)
	elif e.desplegado():
		var total := 0.0
		var vidas := _vidas_de(e)
		for v in vidas:
			total += v.x / v.y
		_letra(b, "%d / %d" % [vidas.size(), CANTIDADES[i]], 42, 21, 54, 14, CREMA)
		_barra(b, Rect2(46, 28, 46, 6), total / CANTIDADES[i])
	else:
		_letra(b, "Colocar", 42, 28, 54, 13, VERDE)

func _dibujar_heroe(b: Button, id: String) -> void:
	if id.is_empty():
		return
	var u := _unidad_heroe(id)
	_marcar(b, u != null and (is_same(u, mirado) or escuadron == u.get_meta("heroe")))
	_pintar_mini(b, numero_icono(id), Vector2(4, 2))
	_letra(b, id.capitalize() if u else "Colocar", 42, 21 if u else 28, 54, 13, ORO)
	if u:
		_dibujar_estrellas(b, Vector2(12, 36), u.get_meta("heroe").rango())
		_barra(b, Rect2(46, 28, 46, 6), u.vida / u.datos.vida)

## Sin color, va del verde al rojo segun lo que quede.
func _barra(donde: CanvasItem, rect: Rect2, parte: float, color := Color.TRANSPARENT) -> void:
	donde.draw_rect(rect.grow(2), Color("0f0c10"))
	if color.a == 0:
		color = Color("7fae4a") if parte > 0.5 else ORO if parte > 0.25 else Color("e0533d")
	var lleno := Rect2(rect.position, Vector2(roundf(rect.size.x * clampf(parte, 0, 1) / 2) * 2, rect.size.y))
	donde.draw_rect(lleno, color)
	donde.draw_rect(Rect2(lleno.position, Vector2(lleno.size.x, 2)), color.lightened(0.35))

## Un rombo dorado por cada ascenso, dibujado a pixeles. p es el centro del primero.
func _dibujar_estrellas(donde: CanvasItem, p: Vector2, cuantas: int) -> void:
	for n in cuantas:
		var c := p + Vector2(n * 16, 0)
		for forma: Array in [[4, TINTA], [2, ORO]]:
			for k in range(-forma[0], forma[0] + 1):
				var ancho: int = (forma[0] - absi(k)) * 4 + 2
				donde.draw_rect(Rect2(c + Vector2(-ancho / 2.0, k * 2 - 1), Vector2(ancho, 2)), forma[1])

func dibujar_tienda(donde: CanvasItem, centro: Vector2, i: int) -> void:
	donde.draw_texture_rect(tiendas[i], Rect2(centro - Vector2(24, 24), Vector2(48, 48)), false)


# ---- Panel de informacion ----

func _process(_delta: float) -> void:
	if not _se_puede_mirar():
		mirado = null
	_informar(_que_ensenar())
	lienzo.queue_redraw()
	for b: Button in tarjetas + casillas + botones_grupo + botones_mejora + [boton_nivel, boton_mejoras]:
		if b.is_visible_in_tree():
			b.queue_redraw()

## Falso si lo que se miraba ha muerto o si el escuadron se ha perdido con su campamento.
func _se_puede_mirar() -> bool:
	if typeof(mirado) != TYPE_OBJECT:
		return true
	if not is_instance_valid(mirado):
		return false
	if mirado is Escuadron:
		return is_instance_valid(mirado.campamento)
	return mirado == hoguera or mirado.vida > 0

## Manda la casilla que hay bajo el raton; luego lo seleccionado; luego lo que se senala en el mapa.
func _que_ensenar() -> Variant:
	if menu and menu.senalado() >= 0:
		return menu.senalado()
	if activa and puede_adelantar and inicio.is_hovered():
		return "adelantar"
	if pestana == 0:
		for i in tarjetas.size():
			if tarjetas[i].is_hovered():
				return i
		if edificio:
			for n in edificio.escuadrones.size():
				if botones_grupo[n].is_hovered():
					return edificio.escuadrones[n]
			if boton_nivel.is_hovered():
				return "nivel"
			for k in botones_mejora.size():
				if botones_mejora[k].is_hovered():
					return "mejora%d" % k
	elif pestana == 1:
		for n in casillas.size():
			if casillas[n].visible and casillas[n].is_hovered():
				if _escuadron_en(n):
					return _escuadron_en(n)
				var u := _unidad_heroe(_heroe_en(n))
				return u if u else "carta " + _heroe_en(n)
	elif bendiciones and pestana == 3:
		for b: Button in bendiciones.reclutas:
			if b.is_hovered():
				return "carta " + b.get_meta("carta")
	elif bendiciones:
		for b: Button in bendiciones.pagina.find_children("*", "Button", false, false):
			if b.is_hovered():
				return "carta " + b.get_meta("carta")
	if bendiciones and bendiciones.apuntando != "":
		return "carta " + bendiciones.apuntando
	if mirado != null:
		return mirado
	if is_instance_valid(bajo_raton):
		return bajo_raton.get_meta("escuadron", bajo_raton)
	return hoguera

func _informar(que: Variant) -> void:
	_miembros.clear()
	_estrellas = 0
	_carta = ""
	_vida = Vector2.ZERO
	rango.text = ""
	titulo.add_theme_font_size_override("font_size", 18)
	if que is int:
		_informar_campamento(que)
	elif que is String and que.begins_with("carta "):
		_informar_carta(que.trim_prefix("carta "))
	elif que is String and que == "adelantar":
		_informar_adelanto()
	elif que is String:
		_informar_mejora(que)
	elif que is Escuadron:
		_informar_escuadron(que)
	elif que is Edificio:
		_informar_edificio(que)
	elif que is Unidad:
		_informar_suelto(que)

## Un dinosaurio, un heroe o uno de los animales que invoca.
func _informar_suelto(u: Unidad) -> void:
	_fila_retrato = u.get_meta("retrato", FILA_ENEMIGO.get(u.tipo, 0))
	titulo.text = u.get_meta("nombre", u.get_meta("variedad", u.tipo.capitalize()))
	rango.text = u.get_meta("rango", "Invocado" if u.datos.aliado else "Enemigo")
	_vida = Vector2(u.vida, u.datos.vida)
	detalle.text = _numeros(u.datos)
	if u.datos.has("variante"):
		detalle.text += "\n" + str({"cazador": "Vuela sobre todo y va a por los arqueros.\nEn el aire solo le dan los que disparan", "acorazado": "Su cola golpea a todos los que tiene cerca.\nLas flechas rebotan; las lanzas lo atraviesan",
			"veloz": "Pasa de tus tropas y corre a la hoguera.\nGuerreros, mamuts y guardianes lo frenan", "demoledor": "Va a por las chozas cercanas.\nSus cabezazos les hacen el doble de daño", "furia": "Ataca la hoguera más deprisa"}.get(u.datos.variante, ""))
	if u.datos.get("embiste", false):
		var fuerza := "triple" if u.datos.get("multiplicador_embestida", 2) == 3 else "doble"
		detalle.text += "\nSu primer golpe hace el %s de daño" % fuerza
	if u.has_meta("heroe"):
		rango.text = u.get_meta("heroe").progreso()
		_estrellas = u.get_meta("heroe").rango()
		detalle.text += "\n" + bendiciones.CARTAS[u.get_meta("id_heroe")][1]

func _informar_carta(id: String) -> void:
	var clase := 0
	while id not in bendiciones.GRUPOS[clase]:
		clase += 1
	_carta = id
	titulo.text = bendiciones.CARTAS[id][0]
	titulo.add_theme_font_size_override("font_size", 15 if titulo.text.length() > 24 else 18)
	rango.text = ["Toda la partida", "Un solo uso", "Héroe"][clase]
	detalle.text = bendiciones.CARTAS[id][1]
	if clase == 2 and id not in bendiciones.agotadas:
		rango.text = "Héroe · Una sola vida"

func _numeros(d: Dictionary) -> String:
	var alcance := "Alc. %d" % d.alcance if d.has("alcance") else "Cuerpo a cuerpo"
	return "%d daño / %s s · %s" % [d.dano, String.num(d.pausa, 2).replace(".", ",").trim_suffix(",0"), alcance]

func _informar_campamento(i: int) -> void:
	if i in construidos:
		_informar_edificio(construidos[i])
		return
	_fila_retrato = FILA_CAMPAMENTO + i
	titulo.text = NOMBRES[i]
	var precio := precio_choza(i)
	rango.text = "%d huesos · %d de carne por grupo" % [precio, Edificio.CARNE_GRUPO[i]] if precio else "Desbloqueada · %d de carne por grupo" % Edificio.CARNE_GRUPO[i]
	var d: Dictionary = Unidad.TIPOS[TIPOS[i]]
	if hoguera.selva and i == 4:
		d = d.duplicate()
		d.vida = 800
	var ayuda := "Construcción cerrada" if activa else "No quedan solares libres" if construidos.size() >= 5 else "Te faltan %d huesos" % (precio - huesos) if huesos < precio else "Desbloquear y construir" if precio else "Construir gratis"
	detalle.text = "%d tropas · %d de vida por unidad\n%s\n%s" % [CANTIDADES[i], d.vida, _numeros(d), _papel(i)]
	detalle.text += "\n" + ayuda

func _papel(i: int) -> String:
	if not hoguera.selva or TIPOS[i] == "guardian_hueso_1":
		return PAPELES[i]
	return ["Bloquea a un enemigo", "+75 % de daño a triceratops", "+15 % de daño desde la meseta",
		"Magia con daño en área", "Bloquea a tres y frena embestidas"][i]

func _informar_edificio(e: Edificio) -> void:
	_vida = Vector2(maxf(0, e.vida), e.datos.vida)
	if e == hoguera:
		_fila_retrato = FILA_HOGUERA_APAGADA if e.vida <= 0 else FILA_HOGUERA_DEBIL if e.vida < e.datos.vida / 2.0 else FILA_HOGUERA
		titulo.text = "Gran hoguera"
		rango.text = "Se ha apagado" if e.vida <= 0 else "Defensa de la aldea"
		detalle.text = "Flechas · %d daño / %s s · Alcance %d\nPulsa para reclutar héroes entre oleadas.\nSi se apaga, pierdes." % [e.datos.dano, String.num(e.datos.pausa,1).trim_suffix(".0"), e.datos.alcance]
		return
	_fila_retrato = FILA_CAMPAMENTO + e.indice
	titulo.text = NOMBRES[e.indice]
	rango.text = "Escuadrones %d de %d" % [e.nivel, Edificio.NIVEL_MAX]
	if e.selva and e.nivel == 3:
		rango.text += [" · Elige especialidad", " · Fuerza", " · Fortaleza"][e.rama]
	var desplegados := e.escuadrones.filter(func(grupo: Escuadron) -> bool: return grupo.desplegado()).size()
	detalle.text = "Escuadrones desplegados: %d / %d\n%s" % [desplegados, e.escuadrones.size(), _papel(e.indice)]
	if e.escuadrones.is_empty():
		detalle.text = "Recluta un grupo por %d de carne.\n%s" % [Edificio.CARNE_GRUPO[e.indice], _papel(e.indice)]
	elif not activa and desplegados < e.escuadrones.size():
		detalle.text += "\nArrastra sus tropas al mapa" if e == edificio else "\nPulsa el campamento para colocarlos"

func _informar_adelanto() -> void:
	_fila_retrato = FILA_ENEMIGO.velocirraptor
	titulo.text = "Adelantar la oleada %d" % (ronda + 1)
	rango.text = "Al vencer, +%d huesos y +%d de carne" % [EXTRA_HUESOS, EXTRA_CARNE]
	detalle.text = "Llega ya otra manada, sin curar a tus tropas."

func _informar_mejora(que: String) -> void:
	_fila_retrato = FILA_CAMPAMENTO + edificio.indice
	var coste := edificio.coste_nivel() if que == "nivel" else _coste_mejora(int(que))
	rango.text = "Al máximo" if coste < 0 else "%d de carne" % coste
	if que == "nivel":
		titulo.text = "Reclutar " + NOMBRES[edificio.indice].to_lower()
		detalle.text = "Un grupo de %d · %d de %d plazas usadas" % [CANTIDADES[edificio.indice], edificio.nivel, Edificio.NIVEL_MAX]
	else:
		var k := int(que)
		titulo.text = MEJORAS[k][0]
		detalle.text = "Nivel %d de %d\n%s para todos sus escuadrones" % [edificio.mejoras[k], Edificio.MEJORA_MAX, MEJORAS[k][1]]
	if coste > carne:
		detalle.text += "\nTe faltan %d de carne" % (coste - carne)

func _informar_escuadron(e: Escuadron) -> void:
	var i := e.campamento.indice
	_fila_retrato = i
	_icono_miembro = i
	_estrellas = e.rango()
	titulo.text = NOMBRES[i]
	rango.text = e.progreso()
	var d := _datos_de(e)
	var estado := "En reserva · Arrastra al mapa"
	if e.caido:
		estado = "Reponer por %d de carne" % precio_reponer(i)
	elif e.desplegado():
		estado = _papel(i) if activa else "Arrastra para mover"
	if activa and TIPOS[i] == Unidad.GUARDIAN:
		var firmes := 0
		for u: Unidad in get_tree().get_nodes_in_group("aliados"):
			if u.has_meta("escuadron") and u.get_meta("escuadron") == e and u.en_guardia():
				firmes += 1
		estado = "En guardia: %d · -50 %% de daño frontal" % firmes
	detalle.text = _numeros(d) + "\n" + estado
	_miembros = _vidas_de(e)
	for v in _miembros:
		_vida += v
	_vida.y = d.vida * CANTIDADES[i]
	while _miembros.size() < CANTIDADES[i]:
		_miembros.append(Vector2(0, d.vida))

## Los numeros de una tropa del escuadron, con sus mejoras y su rango, aunque no este en el mapa.
func _datos_de(e: Escuadron) -> Dictionary:
	var d := e.campamento.mejorar_datos(Unidad.TIPOS[TIPOS[e.campamento.indice]])
	bendiciones.bonificar_datos(d)
	d.vida = roundi(d.vida * e.factor())
	d.dano = roundi(d.dano * e.factor())
	return d

## Vida y vida maxima de cada tropa que sigue en pie. En reserva estan todas enteras.
func _vidas_de(e: Escuadron) -> Array[Vector2]:
	var vidas: Array[Vector2] = []
	if e.caido:
		return vidas
	if not e.desplegado():
		for n: int in CANTIDADES[e.campamento.indice]:
			vidas.append(Vector2.ONE * _datos_de(e).vida)
		return vidas
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u.vida > 0 and u.has_meta("escuadron") and u.get_meta("escuadron") == e:
			vidas.append(Vector2(u.vida, u.datos.vida))
	return vidas

func _dibujar_informacion() -> void:
	if _carta.is_empty():
		pintar_retrato(lienzo, _fila_retrato, RETRATO)
	else:
		pintar_carta(lienzo, _carta, RETRATO)
	lienzo.draw_rect(RETRATO.grow(1), TINTA, false, 2)
	_dibujar_estrellas(lienzo, Vector2(72 - maxi(0, _estrellas - 1) * 8, 140), _estrellas)
	if _vida.y > 0:
		_barra(lienzo, Rect2(172, 69, 180, 6), _vida.x / _vida.y)
		lienzo.draw_string(Piezas.LETRA, Vector2(362, 77), "%d / %d" % [_vida.x, _vida.y], HORIZONTAL_ALIGNMENT_RIGHT, 100, 14, CREMA)
	for n in _miembros.size():
		var p := Vector2(170 + n * 60, 110)
		var v := _miembros[n]
		_pintar_icono(lienzo, _icono_miembro, Rect2(p, Vector2(28, 28)), Color.WHITE if v.x > 0 else Color(0.3, 0.3, 0.3, 0.6), Rect2(9, 4, 14, 14))
		_barra(lienzo, Rect2(p + Vector2(32, 14), Vector2(20, 4)), v.x / v.y)

## Las personas y los animales respiran, parpadean y hablan un momento al seleccionarlos; el resto se mueve sin parar.
func _fotograma(fila: int) -> int:
	var t := Time.get_ticks_msec()
	if fila >= FILA_CAMPAMENTO or fila == FILA_HOGUERA:
		return t / 130 % 8
	if t < _habla_hasta:
		return 5 + t / 110 % 3
	return 4 if t % 3300 < 140 else t / 280 % 4


# ---- Estado ----

func en_mapa(p: Vector2) -> bool:
	return franja().has_point(p) and not tapado.has_point(p) and not (menu and menu.visible and menu.get_rect().has_point(p))

func dejar_de_mirar() -> void:
	mirado = null

func precio_choza(i: int) -> int:
	return 0 if i in desbloqueadas else HUESOS_CHOZA[i]


func precio_reponer(i: int) -> int:
	return Edificio.CARNE_GRUPO[i] / 2

func precio_mejora(nivel_actual: int) -> int:
	return 60 * (nivel_actual + 1)

func _coste_mejora(k: int) -> int:
	return precio_mejora(edificio.mejoras[k]) if edificio.mejoras[k] < Edificio.MEJORA_MAX else -1

## Cada columna es un tipo de tropa y cada fila, uno de sus escuadrones.
func _escuadron_en(n: int) -> Escuadron:
	var fila := n / COLUMNAS
	for e in escuadrones:
		if e.campamento.indice == n % COLUMNAS:
			if fila == 0:
				return e
			fila -= 1
	return null

## Los heroes ocupan las casillas libres empezando por el final. Si no caben, siguen disponibles en la hoguera.
func _heroe_en(n: int) -> String:
	if not bendiciones or _escuadron_en(n):
		return ""
	var antes := 0
	for otra in range(n + 1, casillas.size()):
		if not _escuadron_en(otra):
			antes += 1
	for id: String in bendiciones.adquiridas:
		if id in bendiciones.GRUPOS[2] and (id not in bendiciones.agotadas or bendiciones.heroes.has(id)):
			if antes == 0:
				return id
			antes -= 1
	return ""

func _unidad_heroe(id: String) -> Unidad:
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u.vida > 0 and u.get_meta("id_heroe", "") == id and not id.is_empty():
			return u
	return null

## Lo que se puede coger y mover desde una casilla: un escuadron o un heroe que ya esta en el mapa.
func _grupo_en(n: int) -> Escuadron:
	var e := _escuadron_en(n)
	return e if e else bendiciones.heroes.get(_heroe_en(n)) if bendiciones else null

func _pulsar_casilla(n: int) -> void:
	var e := _grupo_en(n)
	if e:
		escuadron_elegido.emit(e)
	else:
		bendiciones.usar(_heroe_en(n))

func _cambiar_ritmo() -> void:
	velocidad = velocidad % 3 + 1
	if activa:
		Engine.time_scale = velocidad
	ritmo.text = "%d×  ▶" % velocidad

func contar_recursos() -> void:
	saldo.text = str(huesos)
	saldo_carne.text = str(carne)

func actualizar(mensaje: String) -> void:
	aviso.text = mensaje
	contar_recursos()
	var normales := rondas - 1 if fase_extra else rondas
	contador.text = "Jefe final" if ronda > normales else "Oleada %d de %d" % [ronda, normales]
	if not is_instance_valid(edificio):
		edificio = null
	var cerrado := activa or fin
	var pendientes := escuadrones.filter(func(e: Escuadron) -> bool: return not e.desplegado()).size()
	pestanas[0].text = "Poblado"
	pestanas[1].text = "Unidades (%d)" % pendientes if pendientes else "Unidades"
	pestanas[2].text = "Bendiciones"
	for i in 3:
		_marcar(pestanas[i], i == pestana)
	pagina_poblado.visible = pestana == 0
	pagina_unidades.visible = pestana == 1
	for i in tarjetas.size():
		tarjetas[i].disabled = i not in construidos and (cerrado or construidos.size() >= 5 or huesos < precio_choza(i))
		tarjetas[i].queue_redraw()
		tarjetas[i].visible = edificio == null
	pista.visible = edificio == null or not ver_mejoras
	pista.text = "Recluta con carne · Poblado para volver" if edificio else "Huesos para chozas · Carne para tropas"
	if construidos.size() >= 5 and not edificio:
		pista.text = "Los cinco solares están ocupados"
	if cerrado:
		pista.text = "Construcción cerrada"
	vacio.visible = escuadrones.is_empty() and _heroe_en(casillas.size()-1).is_empty()
	for n in botones_grupo.size():
		botones_grupo[n].visible = edificio != null and n < edificio.escuadrones.size()
		if botones_grupo[n].visible:
			botones_grupo[n].disabled = edificio.escuadrones[n].caido and carne < precio_reponer(edificio.indice)
	boton_nivel.visible = edificio != null and edificio.coste_nivel() >= 0
	if boton_nivel.visible:
		boton_nivel.position = REJILLA + Vector2(edificio.escuadrones.size() * 158, 0)
		boton_nivel.disabled = cerrado or carne < edificio.coste_nivel()
		boton_nivel.queue_redraw()
	boton_mejoras.visible = edificio != null and edificio.mejoras.min() < Edificio.MEJORA_MAX
	for k in MEJORAS.size():
		botones_mejora[k].visible = boton_mejoras.visible and ver_mejoras and _coste_mejora(k) >= 0
		if botones_mejora[k].visible:
			botones_mejora[k].disabled = cerrado or carne < _coste_mejora(k)
	for n in casillas.size():
		casillas[n].visible = _escuadron_en(n) != null or not _heroe_en(n).is_empty()
	if bendiciones:
		bendiciones.refrescar()
	inicio.disabled = activa or bendiciones != null and bendiciones.apuntando != ""
	inicio.text = "Jugar otra vez" if fin else "En combate" if activa else "Iniciar oleada"
	if activa and not fin and puede_adelantar:
		inicio.disabled = bendiciones != null and bendiciones.apuntando != ""
		inicio.text = "Adelantar +15 %"
