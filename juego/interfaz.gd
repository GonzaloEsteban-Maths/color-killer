extends CanvasLayer
## Barra fina arriba y, abajo, un panel como el de los juegos de estrategia clasicos:
## retrato animado, informacion de lo seleccionado y una cuadricula de casillas iguales.

const TIPOS := ["guerrero_maza_1", "lancero_1", "arquero_1", "hechicero_1", "jinete_mamut_1"]
const NOMBRES := ["Guerreros", "Lanceros", "Arqueros", "Hechiceros", "Mamuts"]
const HUESOS_CHOZA := [0, 40, 80, 120, 160]
const HUESOS_OLEADA := 40
const CARNE_OLEADA := 120
const EXTRA_HUESOS := roundi(HUESOS_OLEADA * 0.15)
const EXTRA_CARNE := roundi(CARNE_OLEADA * 0.15)
const CANTIDADES := [5, 3, 2, 2, 1]
const EDIFICIOS := ["guerreros", "lanceros", "lanzapiedras", "hechiceros", "jinetes"]
const PAPELES := [
	"Cada guerrero bloquea a un enemigo",
	"Atacan desde la retaguardia",
	"Flechas de largo alcance",
	"Magia con daño en área",
	"Pocos, pero aguantan muchísimo",
]
const TINTA := Color("211c21")
const ORO := Color("ffd574")
const CREMA := Color("fff1cf")
const VERDE := Color("7fd15a")
const ROJO := Color("ff8f7a")

## Nombre y efecto por nivel de cada mejora, segun el Spec.
const MEJORAS := [["Armas", "+25 % daño"], ["Resistencia", "+30 % vida"], ["Instinto", "+15 % ritmo"]]

## Franja de la ventana donde se ve el mapa.
const MAPA_ARRIBA := 44.0
const MAPA_ABAJO := 584.0
## Casillas de la cuadricula.
const COLUMNAS := 5
const FILAS := 3
const REJILLA := Vector2(482, 590)
const ANCHO := 470
const ALTO := 124
const RETRATO := Rect2(12,604,96,96)
var pista: Label
var vacio: Label

const ICONOS := preload("res://disenos/interfaz/iconos.png")
const RETRATOS := preload("res://disenos/interfaz/retratos.png")
## Primer icono de cada clase en iconos.png. Las tropas empiezan en 0.
const ICONO_CAMPAMENTO := 5
const ICONO_NIVEL := 10
## Filas de retratos.png. Las tropas empiezan en 0 y los campamentos en 5.
const FILA_CAMPAMENTO := 5
const FILA_HOGUERA := 10
const FILA_ENEMIGO := {"velocirraptor": 11, "triceratops": 12}
## Los heroes, en el orden de sus retratos y sus iconos.
const HEROES := ["ruk", "gorak", "zara", "uma", "bruk"]
const FILA_HEROE := 13
## Primer icono de cada grupo de cartas de bendiciones.gd: tribu, poderes y heroes.
const ICONOS_CARTA := [19, 24, 14]
const FILA_MATRIARCA := 18
const FILA_LOBO := 19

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
var saldo: Label
var contador: Label
var aviso: Label
var inicio: Button
var ritmo: Button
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
	for nombre in EDIFICIOS:
		tiendas.append(load("res://disenos/edificios/campamento_%s.png" % nombre))
	_fondo(Rect2(0, 0, 960, MAPA_ARRIBA))
	_fondo(Rect2(0, MAPA_ABAJO, 960, 720 - MAPA_ABAJO))
	_montar_arriba()
	_montar_informacion()
	_montar_rejilla()
	actualizar("Prepara tus defensas")


func _montar_arriba() -> void:
	_panel(Rect2(4, 4, 300, 36))
	saldo = _texto(Rect2(36, 4, 112, 36), 13, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
	saldo.draw.connect(func() -> void:
		_recurso(saldo, Vector2(-14, 10), true)
		_recurso(saldo, Vector2(-14, 26), false))
	saldo.add_theme_constant_override("line_spacing", -2)
	contador = _texto(Rect2(150, 4, 150, 36), 15)
	_panel(Rect2(308, 4, 348, 36))
	aviso = _texto(Rect2(308, 4, 348, 36), 15)
	inicio = _boton(Rect2(660,4,144,36),"Iniciar oleada",Color("33664c"))
	inicio.add_theme_font_size_override("font_size",15)
	inicio.pressed.connect(iniciar.emit)
	ritmo = _boton(Rect2(808, 4, 72, 36), "1×  ▶")
	ritmo.pressed.connect(_cambiar_ritmo)
	musica = Musica.new()
	add_child(musica)
	add_child(Ambiente.new())
	var menu := _boton(Rect2(884, 4, 72, 36), "Menú")
	menu.add_theme_font_size_override("font_size", 14)
	menu.pressed.connect(Ajustes.yo.abrir)


func _montar_informacion() -> void:
	_panel(Rect2(116,590,246,ALTO),Color("302529"),Color("856148"))
	_panel(Rect2(6,590,108,ALTO),Color("39261e"),Color("be9059"))
	_panel(RETRATO.grow(2),Color("201b20"),Color("aa8155"))
	titulo = _texto(Rect2(124,592,230,21),14,ORO,HORIZONTAL_ALIGNMENT_LEFT)
	titulo.clip_text = true
	rango = _texto(Rect2(124,613,230,18),12,CREMA,HORIZONTAL_ALIGNMENT_LEFT)
	detalle = _texto(Rect2(124,650,232,60),12,CREMA,HORIZONTAL_ALIGNMENT_LEFT)
	detalle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detalle.clip_text = true
	detalle.max_lines_visible = 4
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.add_theme_constant_override("line_spacing", -3)      # con -2, la cuarta linea no cabe y no se ve
	lienzo = _pagina()
	lienzo.draw.connect(_dibujar_informacion)


func _montar_rejilla() -> void:
	for i in 3:
		var p := _boton(Rect2(369, REJILLA.y + i * 43, 106, 38), "")
		p.add_theme_font_size_override("font_size", 13)
		p.draw.connect(_marca_pestana.bind(p,i))
		p.pressed.connect(pestana_elegida.emit.bind(i))
		pestanas.append(p)
	pagina_poblado = _pagina()
	pagina_unidades = _pagina()
	pista = _texto(Rect2(482,664,470,46),14,CREMA)
	pista.draw.connect(_adornar_pista)
	pista.reparent(pagina_poblado,false)
	vacio = _texto(Rect2(482,590,470,124),15,CREMA)
	vacio.add_theme_stylebox_override("normal",_estilo(Color("302529"),Color("856148")))
	vacio.text = "Aún no tienes tropas.\nElige una choza en Poblado y pulsa Reclutar."
	vacio.reparent(pagina_unidades,false)
	for n in COLUMNAS * FILAS:
		var hueco := Panel.new()
		var rect := _casilla(n % COLUMNAS, n / COLUMNAS)
		hueco.position = rect.position
		hueco.size = rect.size
		hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hueco.add_theme_stylebox_override("panel",_estilo(Color("201a1e"),Color("493832")))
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
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p

func _casilla(columna: int, fila: int) -> Rect2:
	return Rect2(REJILLA + Vector2(columna*95, fila*43), Vector2(90,38))

func _icono(pagina: Control, columna: int, fila: int) -> Button:
	var rect := _casilla(columna, fila)
	if pagina == pagina_poblado:
		if fila == 0:
			rect = Rect2(REJILLA + Vector2(columna*95,0), Vector2(90,65))
		else:
			rect = Rect2(REJILLA + Vector2(columna*158,70),Vector2(154,54))
	var b := _boton(rect, "")
	b.reparent(pagina)
	return b

## Casilla de la fila de un campamento. Son cuatro, mas anchas que las tarjetas, para que quepa el retrato.
func _ficha(columna: int) -> Button:
	var b := _boton(Rect2(REJILLA + Vector2(columna*119,0), Vector2(113,65)), "")
	b.reparent(pagina_poblado)
	return b

func _fondo(rect: Rect2) -> void:
	var f := ColorRect.new()
	f.position = rect.position
	f.size = rect.size
	f.color = Color("21191b")
	f.draw.connect(_tallar.bind(f))
	add_child(f)

## Vetas cortas, costuras y remaches dibujados una vez en cada franja.
func _tallar(f: ColorRect) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 821
	var alto := int(f.size.y)
	for n in alto * 5:
		var p := Vector2(azar.randi_range(0,959), azar.randi_range(0,alto))
		f.draw_line(p,p+Vector2(azar.randi_range(4,42),azar.randi_range(-1,1)), Color("f6ae6410"),1)
	var y := 1 if alto > 50 else alto - 3
	f.draw_rect(Rect2(0,y,960,2),Color("91603e"))
	for x in range(5,960,14):
		f.draw_line(Vector2(x,y+2),Vector2(x+4,y-1),Color("d8aa6a"),1.5)

func _marca_pestana(b: Button, i: int) -> void:
	if i == pestana:
		for x in [5,101]:
			_dibujar_estrellas(b,Vector2(x,19),1,3)

func _adornar_pista() -> void:
	for lado in [-1,1]:
		var borde := Vector2(235 + lado * 220,23)
		var punta := borde - Vector2(lado * 48,0)
		pista.draw_line(borde,punta,Color("be9560"),2)
		for n in 3:
			var base := borde - Vector2(lado * n * 4,0)
			for y in [-4,4]:
				pista.draw_line(base,base + Vector2(lado*4,y),Color("c68a59"),2)
		pista.draw_colored_polygon([punta+Vector2(0,-5),punta+Vector2(-lado*11,0),punta+Vector2(0,5)],Color("cfbd98"))

func _estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(1)
	e.border_width_bottom = 3
	e.set_corner_radius_all(7)
	e.corner_radius_top_right = 4
	e.shadow_color = Color("100c1090")
	e.shadow_size = 2
	e.shadow_offset = Vector2(0,1)
	return e

func _panel(rect: Rect2, fondo := TINTA, borde := Color("ac7851")) -> void:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _estilo(fondo, borde))
	add_child(p)

func _texto(rect: Rect2, tam: int, color := CREMA, lado := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var t := Label.new()
	t.position = rect.position
	t.size = rect.size
	t.horizontal_alignment = lado
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", tam)
	t.add_theme_color_override("font_color", color)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t

func _boton(rect: Rect2, texto: String, fondo := Color("44312b")) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_disabled_color", Color("bdb6b0"))
	b.add_theme_stylebox_override("normal", _estilo(fondo, Color("98684b")))
	b.add_theme_stylebox_override("hover", _estilo(fondo.lightened(0.15), ORO))
	b.add_theme_stylebox_override("pressed", _estilo(Color("755133"), ORO))
	b.add_theme_stylebox_override("disabled", _estilo(Color("353135"), Color("5f5a60")))
	b.pressed.connect(func() -> void: Sonidos.sonar(get_tree(), "clic"))
	add_child(b)
	return b

func _marcar(b: Button, elegida: bool) -> void:
	b.add_theme_stylebox_override("normal", _estilo(Color("78452a") if elegida else Color("42302b"), ORO if elegida else Color("98684b")))


# ---- Dibujo de las casillas ----

func _pintar_icono(donde: CanvasItem, n: int, rect: Rect2, tono := Color.WHITE) -> void:
	if iconos_tropa and n < ICONO_CAMPAMENTO:
		donde.draw_texture_rect_region(iconos_tropa, rect, Rect2(n * 32, 0, 32, 32), tono)
		return
	if iconos_campamento and n >= ICONO_CAMPAMENTO and n < ICONO_NIVEL:
		donde.draw_texture_rect_region(iconos_campamento, rect, Rect2((n - ICONO_CAMPAMENTO) * 32, 0, 32, 32), tono)
		return
	donde.draw_texture_rect_region(ICONOS, rect, Rect2(n * 32, 0, 32, 32), tono)

func pintar_retrato(donde: CanvasItem, fila: int, rect: Rect2) -> void:
	if fila in retratos_propios:
		var propio: Array = retratos_propios[fila]
		# Con 8 fotogramas respira, parpadea y habla; con menos, es una vuelta de un segundo.
		var n: int = propio[2]
		var foto := _fotograma(fila) if n == 8 else Time.get_ticks_msec() * n / 1040 % n
		donde.draw_texture_rect_region(propio[0], rect, Rect2(foto * 64, propio[1] * 64, 64, 64))
		return
	donde.draw_texture_rect_region(RETRATOS, rect, Rect2(_fotograma(fila) * 64, fila * 64, 64, 64))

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
	donde.draw_rect(rect, Color("17131a"))
	_pintar_icono(donde, numero_icono(id), rect.grow(-rect.size.x / 8))

func icono_carta(id: String) -> AtlasTexture:
	var icono := AtlasTexture.new()
	icono.atlas = ICONOS
	icono.region = Rect2(numero_icono(id) * 32, 0, 32, 32)
	return icono

func _letra(b: Button, texto: String, x: int, y: int, ancho: int, tam: int, color: Color) -> void:
	var fuente := b.get_theme_font("font")
	b.draw_string(fuente,Vector2(x,y),texto,HORIZONTAL_ALIGNMENT_CENTER,ancho,tam,color)

## Los mismos dibujos junto al saldo y al precio de cada compra.
func _recurso(b: Control, p: Vector2, hueso: bool) -> void:
	var marfil := Color("ffedc5")
	if hueso:
		b.draw_line(p + Vector2(-5, 3), p + Vector2(5, -3), marfil, 3)
		for lado in [-1, 1]:
			b.draw_circle(p + Vector2(6, -2) * lado, 2.2, marfil)
			b.draw_circle(p + Vector2(4, -5) * lado, 2.2, marfil)
	else:
		b.draw_line(p + Vector2(-6, 5), p, marfil, 3)
		b.draw_circle(p + Vector2(-6, 5), 2, marfil)
		b.draw_circle(p + Vector2(2, -1), 6, Color("a43631"))
		b.draw_circle(p + Vector2(3, -2), 5, Color("f07551"))
		b.draw_circle(p + Vector2(4, -3), 2, marfil)


func _dibujar_tarjeta(b: Button, i: int) -> void:
	var hecho := i in construidos
	var tono := Color("d2c4b8") if b.disabled else CREMA
	_pintar_icono(b, ICONO_CAMPAMENTO+i, Rect2(5,5,36,36), Color(1,1,1,0.5) if b.disabled else Color.WHITE)
	var precio := precio_choza(i)
	var texto := str(precio) if precio else "Gratis"
	if hecho:
		texto = "%d / %d" % [construidos[i].nivel, Edificio.NIVEL_MAX]
	elif precio:
		_recurso(b, Vector2(49, 23), true)
	_letra(b,texto,58 if precio else 39,28,30 if precio else 49,12,VERDE if hecho else ORO if huesos >= precio else ROJO)
	_letra(b,NOMBRES[i],0,55,90,12,tono)

func _dibujar_grupo(b: Button, n: int) -> void:
	if not is_instance_valid(edificio) or n >= edificio.escuadrones.size():
		return
	var e := edificio.escuadrones[n]
	var i := edificio.indice
	var cara := Rect2(4,3,56,56)
	pintar_retrato(b,i,cara)
	if e.caido:
		b.draw_rect(cara,Color("17131ab0"))
	b.draw_rect(cara,ORO if escuadron == e else Color("98684b"),false,2 if escuadron == e else 1)
	_dibujar_estrellas(b,Vector2(10,53),e.rango(),3)
	if e.caido:
		_letra(b,"Reponer",61,26,50,12,ROJO)
		_recurso(b, Vector2(72, 40), false)
		_letra(b,str(precio_reponer(i)),80,45,31,13,ROJO if b.disabled else ORO)
	else:
		_letra(b,"%d %s" % [CANTIDADES[i],"tropa" if CANTIDADES[i] == 1 else "tropas"],61,26,50,11,Color("cdb99c"))
		_letra(b,"Mover" if e.desplegado() else "Colocar",61,44,50,12,CREMA if e.desplegado() else VERDE)

func _dibujar_nivel() -> void:
	var b := boton_nivel
	_pintar_icono(b,edificio.indice,Rect2(9,5,32,32),Color(1,1,1,0.5) if b.disabled else Color.WHITE)
	_recurso(b, Vector2(56, 22), false)
	_letra(b,str(edificio.coste_nivel()),65,28,40,14,ROJO if b.disabled else ORO)
	_letra(b,"Reclutar",0,55,113,12,Color("d2c4b8") if b.disabled else CREMA)

func _dibujar_boton_mejoras() -> void:
	_pintar_icono(boton_mejoras,ICONO_NIVEL+1,Rect2(20,5,32,32))
	var s := -1.0 if ver_mejoras else 1.0
	var c := Vector2(74,22)
	boton_mejoras.draw_colored_polygon([c+Vector2(-7,-4*s),c+Vector2(7,-4*s),c+Vector2(0,5*s)],ORO)
	_letra(boton_mejoras,"Mejoras",0,55,113,12,CREMA)

func _dibujar_mejora(b: Button, k: int) -> void:
	var fuente := b.get_theme_font("font")
	_pintar_icono(b,ICONO_NIVEL+1+k,Rect2(3,9,30,30),Color(1,1,1,0.5) if b.disabled else Color.WHITE)
	b.draw_string(fuente,Vector2(37,18),MEJORAS[k][0],HORIZONTAL_ALIGNMENT_LEFT,76,12,CREMA)
	_recurso(b, Vector2(112, 13), false)
	b.draw_string(fuente,Vector2(121,18),str(_coste_mejora(k)),HORIZONTAL_ALIGNMENT_RIGHT,26,13,ROJO if b.disabled else ORO)
	b.draw_string(fuente,Vector2(37,34),_efecto_mejora(k),HORIZONTAL_ALIGNMENT_LEFT,114,11,Color("cdb99c"))
	for n in Edificio.MEJORA_MAX:
		b.draw_rect(Rect2(37 + n * 37,42,34,3),ORO if n < edificio.mejoras[k] else Color("211a1b"))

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
	_pintar_icono(b,i,Rect2(3,3,30,30), Color("ff9783") if e.caido else Color.WHITE)
	if is_same(e,mirado) or escuadron == e:
		b.draw_rect(Rect2(2,2,86,33),ORO,false,1)
	_dibujar_estrellas(b,Vector2(7,6),e.rango(),2.5)
	if e.caido:
		_letra(b,"Reponer",31,15,58,11,ROJO)
		_recurso(b, Vector2(46, 25), false)
		_letra(b,str(precio_reponer(i)),54,29,34,12,ORO)
	elif e.desplegado():
		var total := 0.0
		var vidas := _vidas_de(e)
		for v in vidas:
			total += v.x / v.y
		_letra(b,"%d / %d" % [vidas.size(),CANTIDADES[i]],32,17,56,12,CREMA)
		_barra(b,Rect2(37,24,44,5),total / CANTIDADES[i])
	else:
		_letra(b,"Colocar",31,22,57,12,VERDE)

func _dibujar_heroe(b: Button, id: String) -> void:
	if id.is_empty():
		return
	var u := _unidad_heroe(id)
	_pintar_icono(b,numero_icono(id),Rect2(3,3,30,30))
	_letra(b,id.capitalize() if u else "Colocar",31,17 if u else 22,57,12,ORO)
	if u:
		if is_same(u,mirado) or escuadron == u.get_meta("heroe"):
			b.draw_rect(Rect2(2,2,86,33),ORO,false,1)
		_dibujar_estrellas(b,Vector2(7,6),u.get_meta("heroe").rango(),2.5)
		_barra(b,Rect2(37,24,44,5),u.vida/u.datos.vida)

func _barra(donde: CanvasItem, rect: Rect2, parte: float) -> void:
	donde.draw_rect(rect.grow(1), Color("0f0c10"))
	var color := VERDE if parte > 0.5 else ORO if parte > 0.25 else Color("e0533d")
	donde.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(parte, 0, 1), rect.size.y)), color)

## Un rombo dorado por cada ascenso.
func _dibujar_estrellas(donde: CanvasItem, p: Vector2, cuantas: int, r: float) -> void:
	for n in cuantas:
		var c := p + Vector2(n * r * 2.6, 0)
		for forma: Array in [[r + 1.5, TINTA], [r, ORO]]:
			var g: float = forma[0]
			donde.draw_colored_polygon([c + Vector2(0, -g), c + Vector2(g, 0), c + Vector2(0, g), c + Vector2(-g, 0)], forma[1])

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
	titulo.add_theme_font_size_override("font_size",14)
	if que is int:
		_informar_campamento(que)
	elif que is String and que.begins_with("carta "):
		_informar_carta(que.trim_prefix("carta "))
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
	titulo.text = u.get_meta("nombre", u.tipo.capitalize())
	rango.text = u.get_meta("rango", "Invocado" if u.datos.aliado else "Enemigo")
	_vida = Vector2(u.vida, u.datos.vida)
	detalle.text = _numeros(u.datos)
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
	titulo.add_theme_font_size_override("font_size",12 if titulo.text.length() > 26 else 14)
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
	var ayuda := "Construcción cerrada" if activa else "Te faltan %d huesos" % (precio - huesos) if huesos < precio else "Desbloquear y construir" if precio else "Construir gratis"
	detalle.text = "%d tropas · %d de vida por unidad\n%s\n%s" % [CANTIDADES[i], d.vida, _numeros(d), PAPELES[i]]
	detalle.text += "\n" + ayuda

func _informar_edificio(e: Edificio) -> void:
	_vida = Vector2(maxf(0, e.vida), e.datos.vida)
	if e == hoguera:
		_fila_retrato = FILA_HOGUERA
		titulo.text = "Gran hoguera"
		rango.text = "Defensa de la aldea"
		detalle.text = "Flechas · %d daño / %s s · Alcance %d\nAtaca al enemigo más cercano.\nSi se apaga, pierdes." % [e.datos.dano, String.num(e.datos.pausa,1).trim_suffix(".0"), e.datos.alcance]
		return
	_fila_retrato = FILA_CAMPAMENTO + e.indice
	titulo.text = NOMBRES[e.indice]
	rango.text = "Escuadrones %d de %d" % [e.nivel, Edificio.NIVEL_MAX]
	var desplegados := e.escuadrones.filter(func(grupo: Escuadron) -> bool: return grupo.desplegado()).size()
	detalle.text = "Escuadrones desplegados: %d / %d\n%s" % [desplegados, e.escuadrones.size(), PAPELES[e.indice]]
	if e.escuadrones.is_empty():
		detalle.text = "Recluta un grupo por %d de carne.\n%s" % [Edificio.CARNE_GRUPO[e.indice], PAPELES[e.indice]]
	elif not activa and desplegados < e.escuadrones.size():
		detalle.text += "\nArrastra sus tropas al mapa" if e == edificio else "\nPulsa el campamento para colocarlos"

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
		estado = PAPELES[i] if activa else "Arrastra para mover"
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
	_dibujar_estrellas(lienzo, Vector2(60 - max(0, _estrellas - 1)*5, 707), _estrellas, 4)
	if _vida.y > 0:
		_barra(lienzo, Rect2(125, 636, 132, 6), _vida.x / _vida.y)
		lienzo.draw_string(titulo.get_theme_font("font"), Vector2(270, 643), "%d / %d" % [_vida.x, _vida.y], HORIZONTAL_ALIGNMENT_RIGHT, 84, 12, CREMA)
	for n in _miembros.size():
		var r := Rect2(124 + n * 47, 688, 42, 21)
		var v := _miembros[n]
		lienzo.draw_rect(r, Color("44312b") if v.x > 0 else Color("17131a"))
		lienzo.draw_rect(r, Color("98684b") if v.x > 0 else Color("4a382f"), false, 1)
		_pintar_icono(lienzo, _icono_miembro, Rect2(r.position + Vector2(1, 0), Vector2(19, 19)), Color.WHITE if v.x > 0 else Color(1, 1, 1, 0.2))
		_barra(lienzo, Rect2(r.position + Vector2(20, 8), Vector2(19, 4)), v.x / v.y)

## Las personas y los animales respiran, parpadean y hablan un momento al seleccionarlos; el resto se mueve sin parar.
func _fotograma(fila: int) -> int:
	var t := Time.get_ticks_msec()
	if fila >= FILA_CAMPAMENTO and fila <= FILA_HOGUERA:
		return t / 130 % 8
	if t < _habla_hasta:
		return 5 + t / 110 % 3
	return 4 if t % 3300 < 140 else t / 280 % 4


# ---- Estado ----

func en_mapa(p: Vector2) -> bool:
	return p.y >= MAPA_ARRIBA and p.y < MAPA_ABAJO and not tapado.has_point(p) and not (menu and menu.visible and menu.get_rect().has_point(p))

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

## Los heroes ocupan las casillas libres empezando por el final. Si no caben, siguen en Bendiciones.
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
	saldo.text = "Huesos   %d\nCarne   %d" % [huesos, carne]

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
		tarjetas[i].disabled = i not in construidos and (cerrado or huesos < precio_choza(i))
		tarjetas[i].queue_redraw()
		tarjetas[i].visible = edificio == null
	pista.visible = edificio == null or not ver_mejoras
	pista.text = "Recluta con carne · Poblado para volver" if edificio else "Huesos para chozas · Carne para tropas"
	if cerrado:
		pista.text = "Construcción cerrada"
	vacio.visible = escuadrones.is_empty() and _heroe_en(casillas.size()-1).is_empty()
	for n in botones_grupo.size():
		botones_grupo[n].visible = edificio != null and n < edificio.escuadrones.size()
		if botones_grupo[n].visible:
			botones_grupo[n].disabled = edificio.escuadrones[n].caido and carne < precio_reponer(edificio.indice)
	boton_nivel.visible = edificio != null and edificio.coste_nivel() >= 0
	if boton_nivel.visible:
		boton_nivel.position = REJILLA + Vector2(edificio.escuadrones.size() * 119, 0)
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
	inicio.tooltip_text = ""
	if activa and not fin and puede_adelantar:
		inicio.disabled = bendiciones != null and bendiciones.apuntando != ""
		inicio.text = "Adelantar +15 %"
		inicio.tooltip_text = "Llama a la oleada %d sin curar a tus tropas. Al vencer, +%d huesos y +%d de carne." % [ronda + 1, EXTRA_HUESOS, EXTRA_CARNE]
