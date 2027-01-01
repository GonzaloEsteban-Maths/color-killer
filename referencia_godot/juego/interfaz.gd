extends CanvasLayer
## Lo que se ve encima del mapa. Arriba, una franja con los recursos y la oleada. Abajo no hay franja, solo piezas sueltas:
## el minimapa, un boton por escuadron y, si hay algo elegido o senalado, su retrato y sus datos. Lo del poblado se
## compra en el mapa, con menu_mapa.gd.

const TIPOS := ["guerrero_maza_1", "lancero_1", "arquero_1", "hechicero_1", "jinete_mamut_1", "guardian_hueso_1", "jinete_raptor_1"]
const NOMBRES := ["Guerreros", "Lanceros", "Arqueros", "Hechiceros", "Mamuts", "Guardianes", "Jinetes de raptor"]
const HUESOS_CHOZA := [0, 40, 80, 120, 160, 120, 60]
const HUESOS_OLEADA := 100
const CARNE_OLEADA := 160
## Lo que cuesta la choza de madera, en huesos. Lo que da y lo que se construye con ella esta en obras.gd.
const HUESOS_MADERA := 40
const EXTRA_HUESOS := roundi(HUESOS_OLEADA * 0.15)
const EXTRA_CARNE := roundi(CARNE_OLEADA * 0.15)
const CANTIDADES := [5, 3, 2, 2, 1, 3, 2]
const EDIFICIOS := Edificio.CAMPAMENTOS
const PAPELES := [
	"Cada guerrero bloquea a un enemigo",
	"Jabalinas a media distancia",
	"Flechas de largo alcance",
	"Curan al aliado con menos vida",
	"Pocos, pero aguantan muchísimo",
	"Quieto 1 s · Bloquea a 2 · -50 % frontal",
	"Velocidad 5 · Lanza cuerpo a cuerpo",
]
const TINTA := Piezas.TINTA
const ORO := Piezas.ORO
const CREMA := Piezas.CREMA
const VERDE := Piezas.VERDE
const ROJO := Piezas.ROJO

## Nombre y efecto por nivel de cada mejora, segun el Spec.
const MEJORAS := [["Armas", "+25 % daño"], ["Resistencia", "+30 % vida"], ["Instinto", "+15 % ritmo"]]

## Lo que tapa del mapa la franja de arriba.
const MAPA_ARRIBA := 48.0
## Hueco entre las piezas de abajo y el borde, y sitio del minimapa.
const BORDE := 6.0
## Lo que mide el minimapa. Lo cambia el nivel si su mapa es cuadrado.
var minimapa := Vector2(224, 126)
const MARCO := 10.0
## El retrato y la informacion, abajo a la derecha. Sus medidas se cuentan desde su esquina: arriba, el retrato y, a su lado, el
## nombre, la vida y las cifras; debajo, a todo lo ancho, lo que hace.
const PANEL := Vector2(396, 200)
## Los retratos son de 64 x 64 y salen siempre al doble.
const RETRATO := Rect2(18, 18, 96, 96)
const TEXTO := Vector2(126, 252)      # donde empieza y lo que mide de ancho
const DEBAJO := Rect2(18, 127, 360, 58)
## El boton de construir, abajo, junto al minimapa.
const CONSTRUIR := Vector2(88, 72)
## El boton de cada escuadron, y cuantos puede haber: tres por choza y cinco heroes.
const TROPA := Vector2(58, 72)
const MAXIMO_TROPAS := 20
## Si no caben en dos filas, se estrechan: con tres taparian las chozas.
const TROPA_ESTRECHA := Vector2(40, 72)

const RETRATOS := preload("res://disenos/interfaz/retratos.png")
## Los iconos van numerados en disenos/pinturas/generar_iconos.js. Las siete tropas usan 0 a 6 y sus chozas, de 30 en adelante.
const ICONO_CAMPAMENTO := 30
const ICONO_NIVEL := 10
const ICONOS := {"militares": 46, "civiles": 47, "volver": 48, "trueque": 49, "trampero": 50, "explorador": 51, "estacas": 52, "foso": 53,
	"quitar": 54, "deshacer": 55, "cancelar": 56, "construir": 57, "hueso": 58, "carne": 59, "madera": 60, "explorar": 61, "estrella": 62}
## La choza de madera, la muralla y la torreta. Los retratos estan en retratos_madera.png.
const ICONO_MADERA := 40
const FILA_MADERA := 33
## Filas de retratos.png. Las tropas empiezan en 0 y los campamentos tienen filas propias.
const FILA_CAMPAMENTO := 25
const FILA_HOGUERA := 10
const FILA_ENEMIGO := {"dilofosaurio": 44, "velocirraptor": 11, "triceratops": 12}
## Los heroes, en el orden de sus retratos y sus iconos.
const HEROES := ["ruk", "gorak", "zara", "uma", "bruk"]
const FILA_HEROE := 13
## Primer icono de cada grupo de cartas de bendiciones.gd: tribu, poderes, heroes y tropas.
const ICONOS_CARTA := [19, 24, 14, 3]
const FILA_MATRIARCA := 18
const FILA_LOBO := 19
const FILA_HOGUERA_DEBIL := 20
const FILA_HOGUERA_APAGADA := 21
const FILA_PTERODACTILO := 22
const FILA_GALLIMIMUS := 23
const FILA_ANQUILOSAURIO := 24
const FILA_PAQUICEFALOSAURIO := 32

signal iniciar
## El jugador deja la partida para escoger otro nivel.
signal salida_pedida
var huesos := 0
var carne := 200
var madera := 0
## La choza de madera ya se pago una vez: reconstruirla es gratis.
var madera_desbloqueada := false
var desbloqueadas := [0]
var ronda := 1
var rondas := 10
var fase_extra := false
## La partida ha acabado: el boton de iniciar sirve para jugar otra vez.
var fin := false
var activa := false
var puede_adelantar := false
## Choza cuyo menu esta abierto.
var edificio: Edificio
var hoguera: Edificio
## Lo que ensena el panel si no hay escuadrones elegidos: un Edificio o un enemigo.
var mirado: Variant:
	set(nuevo):
		if nuevo != null and not is_same(nuevo, mirado):
			saludar()
		mirado = nuevo
## Tropa o enemigo que hay debajo del raton.
var bajo_raton: Unidad
var escuadrones: Array[Escuadron] = []
var bendiciones
## Quien sabe que escuadrones estan elegidos: ordenes.gd.
var ordenes
## El menu del poblado, que se abre en el mapa.
var menu
## Trozo del mapa que tapa el panel del modo desarrollador.
var tapado := Rect2()
## Todo lo que flota sobre el mapa. Con el raton encima no se toca el mapa de debajo.
var islas: Array[Control] = []
var _gris := ShaderMaterial.new()
var velocidad := 1
## Tipos de campamento en pie: solo cabe uno de cada, en su sitio.
var construidos: Dictionary[int, Edificio] = {}

var tiendas: Array[Texture2D] = []
## Un boton por escuadron o heroe, abajo en el centro.
var botones_tropa: Array[Button] = []
var friso: TextureRect
## El retrato y la informacion. Solo se ve si hay algo que contar.
var panel: Control
## Los huesos y, a su lado, la carne.
var saldo: Label
var saldo_carne: Label
## La madera solo se ve en los mapas donde la hay.
var saldo_madera: Label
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
var ayuda: Label

var _habla_hasta := 0
var _avisado_hasta := 0
var _fila_retrato := FILA_HOGUERA
var _vida := Vector2.ONE
var _miembros: Array[Vector2] = []
var _icono_miembro := 0
## Con varios escuadrones elegidos: [icono, cuantos] de cada clase.
var _montones := []
var _estrellas := 0
## Escuadron -> la vida y la vida maxima de cada tropa en pie. Se cuenta una vez por fotograma.
var _vidas := {}
## Las cifras de lo que se ensena, una por columna: [cuanto, que es].
var _cifras := []
## Lo pone construccion.gd en los mapas donde se construye.
var boton_construir: Button
## Fila de retratos.png -> [hoja, fila en esa hoja, fotogramas]
var retratos_propios := {}
## Si se ensena una carta, su dibujo ocupa el sitio del retrato.
var _carta := ""


func _ready() -> void:
	for nombre in EDIFICIOS.slice(0, 5):  # Solo las cinco tiendas antiguas tienen un PNG suelto.
		tiendas.append(load("res://disenos/edificios/campamento_%s.png" % nombre))
	friso = _franja(preload("res://disenos/interfaz/piezas/friso.png"))
	_gris.shader = preload("res://juego/gris.gdshader")
	_montar_arriba()
	_montar_informacion()
	_montar_tropas()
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


## Donde se ve el mapa. Las piezas de abajo flotan sobre el.
func franja() -> Rect2:
	var mide := pantalla()
	return Rect2(0, MAPA_ARRIBA, mide.x, mide.y - MAPA_ARRIBA)


## Donde caben los menus sin tapar lo de abajo ni la bolita de las bendiciones. Uno mas alto que el hueco que queda encima del
## panel de informacion se pone a su izquierda.
func despejado(alto := 0.0) -> Rect2:
	var mide := pantalla()
	var abajo := mide.y - BORDE
	for b: Button in botones_tropa + [boton_construir]:
		if b and b.visible:
			abajo = minf(abajo, b.position.y)
	var libre := Rect2(72, MAPA_ARRIBA, mide.x - 72, minf(abajo, panel.position.y) - MAPA_ARRIBA)
	if alto > libre.size.y:
		libre = Rect2(72, MAPA_ARRIBA, panel.position.x - 72, abajo - MAPA_ARRIBA)
	return libre


## Abajo a la izquierda, con sitio para su marco.
func sitio_minimapa() -> Vector2:
	return _par(Vector2(BORDE + MARCO + 6, pantalla().y - BORDE - MARCO - minimapa.y))


func _par(p: Vector2) -> Vector2:
	return (p / 2.0).floor() * 2.0


## Coloca cada cosa segun lo que mida la pantalla.
func _recolocar() -> void:
	var mide := _par(pantalla())
	friso.size = Vector2(mide.x + 2, friso.texture.get_height())
	panel.position = mide - PANEL - Vector2.ONE * BORDE
	inicio.position.x = mide.x - 442
	ritmo.position.x = mide.x - 240
	_boton_menu.position.x = mide.x - 128
	aviso.size.x = mide.x - 442 - aviso.position.x - 12
	if boton_construir:
		boton_construir.position = Vector2(_tras_minimapa(), mide.y - BORDE - CONSTRUIR.y)
	_repartir_tropas()


## Donde empieza lo que va a la derecha del minimapa.
func _tras_minimapa() -> float:
	return sitio_minimapa().x + minimapa.x + MARCO + 10

func _montar_arriba() -> void:
	saldo = _texto(Rect2(44, 2, 60, 42), 21, ORO, HORIZONTAL_ALIGNMENT_LEFT)
	saldo_carne = _texto(Rect2(124, 2, 60, 42), 21, ORO, HORIZONTAL_ALIGNMENT_LEFT)
	saldo.draw.connect(_recurso.bind(saldo, Vector2(-26, 10), true))
	saldo_carne.draw.connect(_recurso.bind(saldo_carne, Vector2(-26, 10), false))
	saldo_madera = _texto(Rect2(204, 2, 60, 42), 21, ORO, HORIZONTAL_ALIGNMENT_LEFT)
	saldo_madera.draw.connect(_recurso.bind(saldo_madera, Vector2(-26, 10), false, true))
	saldo_madera.hide()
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

## Hace sitio a la madera arriba, junto a la carne.
func ensenar_madera() -> void:
	saldo_madera.show()
	contador.position.x = 272
	aviso.position.x = 456
	_recolocar()

func _montar_informacion() -> void:
	panel = Control.new()
	panel.size = PANEL
	add_child(panel)
	islas.append(panel)
	Piezas.panel(panel, Rect2(Vector2.ZERO, PANEL))
	titulo = Piezas.texto(panel, Rect2(TEXTO.x, 12, TEXTO.y, 28), 20, ORO, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	titulo.clip_text = true
	rango = Piezas.texto(panel, Rect2(TEXTO.x, 38, TEXTO.y, 20), 14, Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	rango.clip_text = true
	detalle = Piezas.texto(panel, DEBAJO, 14, CREMA, HORIZONTAL_ALIGNMENT_LEFT)
	detalle.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detalle.clip_text = true
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.add_theme_constant_override("line_spacing", -1)
	ayuda = Piezas.texto(panel, Rect2(DEBAJO.position.x, 165, DEBAJO.size.x, 18), 13, Piezas.TENUE, HORIZONTAL_ALIGNMENT_LEFT)
	lienzo = Control.new()
	lienzo.size = PANEL
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lienzo)
	lienzo.draw.connect(_dibujar_informacion)

func _montar_tropas() -> void:
	for n in MAXIMO_TROPAS:
		var b := _boton(Rect2(Vector2.ZERO, TROPA), "")
		b.pressed.connect(func() -> void: ordenes.tocar(grupos()[n], Input.is_key_pressed(KEY_SHIFT)))
		b.draw.connect(_dibujar_tropa.bind(b, n))
		b.hide()
		botones_tropa.append(b)
		islas.append(b)

## Los escuadrones y, detras, los heroes en pie.
func grupos() -> Array:
	return escuadrones + bendiciones.heroes.values() if bendiciones else escuadrones

## En filas centradas entre el minimapa y el retrato, de abajo arriba.
func _repartir_tropas() -> void:
	# El sitio del boton de construir se guarda tambien en la pelea: si no, los escuadrones cambiarian de sitio.
	var izquierda := _tras_minimapa() + (CONSTRUIR.x + 8 if boton_construir else 0.0)
	var ancho := panel.position.x - 10 - izquierda
	var total := mini(grupos().size(), MAXIMO_TROPAS)
	var mide := TROPA if total <= 2 * int(ancho / (TROPA.x + 2)) else TROPA_ESTRECHA
	var caben := maxi(1, int(ancho / (mide.x + 2)))
	var filas := ceili(total / float(caben))
	# Repartidos por igual: nueve son cinco y cuatro, no ocho y uno.
	caben = ceili(total / float(maxi(filas, 1)))
	for n in MAXIMO_TROPAS:
		var b := botones_tropa[n]
		b.visible = n < total
		if b.visible:
			var fila := n / caben
			var en_fila := mini(caben, total - fila * caben)
			b.size = mide
			b.position = _par(Vector2(izquierda + (ancho - en_fila * (mide.x + 2)) / 2 + n % caben * (mide.x + 2),
				pantalla().y - BORDE - (filas - fila) * (mide.y + 2) + 2))


# ---- Piezas ----

func _texto(rect: Rect2, tam: int, color := CREMA, lado := HORIZONTAL_ALIGNMENT_CENTER, letra: Font = null) -> Label:
	return Piezas.texto(self, rect, tam, color, lado, letra)

func _boton(rect: Rect2, texto: String, material := "piedra") -> Button:
	return Piezas.boton(self, rect, texto, material)

func _marcar(b: Button, elegida: bool) -> void:
	Piezas.marcar(b, elegida)

# ---- Dibujo de las casillas ----

## Una pintura rupestre sobre su lasca de piedra, del tamano que haga falta: no es pixel art. Queda por encima de lo que
## dibuje su dueno.
func _pintar_icono(donde: CanvasItem, n: int, rect: Rect2, tono := Color.WHITE) -> void:
	CapaPinturas.en(donde).poner(n, rect, tono)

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
		pintar_retrato(donde, fila_heroe(id), rect, Rect2(8, 8, 48, 48))
		return
	_pintar_icono(donde, numero_icono(id), rect)

func _letra(b: Button, texto: String, x: int, y: int, ancho: int, tam: int, color: Color, lado := HORIZONTAL_ALIGNMENT_CENTER, letra: Font = Piezas.LETRA) -> void:
	b.draw_string_outline(letra, Vector2(x, y), texto, lado, ancho, tam, Piezas.contorno(tam), TINTA)
	b.draw_string(letra, Vector2(x, y), texto, lado, ancho, tam, color)

## Un hueso o, si no, un trozo de carne. Con tronco, madera.
func _recurso(donde: CanvasItem, esquina: Vector2, hueso: bool, tronco := false) -> void:
	_pintar_icono(donde, ICONOS.madera if tronco else ICONOS.hueso if hueso else ICONOS.carne, Rect2(esquina, Vector2(22, 22)))

## Lo que cambia en cada tropa al comprar la siguiente: "Daño 15 → 19".
func efecto_mejora(e: Edificio, k: int) -> String:
	var base: Dictionary = Unidad.TIPOS[TIPOS[e.indice]]
	var antes := e.mejorar_datos(base)
	e.mejoras[k] += 1
	var luego := e.mejorar_datos(base)
	e.mejoras[k] -= 1
	var clave: String = ["dano", "vida", "pausa"][k]
	var numero := func(v: float) -> String: return String.num(v, 2).replace(".", ",").trim_suffix(",0")
	return "%s %s → %s%s" % [["Cura" if e.indice == 3 else "Daño", "Vida", "Ritmo"][k], numero.call(antes[clave]), numero.call(luego[clave]), " s" if k == 2 else ""]

## El arma del escuadron, sus ascensos y la vida que le queda.
func _dibujar_tropa(b: Button, n: int) -> void:
	if n >= grupos().size():
		return
	var e: Escuadron = grupos()[n]
	var icono := numero_icono(e.heroe) if e.heroe else e.campamento.indice
	var ancho := int(b.size.x)
	var lado := minf(50, ancho - 8)
	_pintar_icono(b, icono, Rect2((ancho - lado) / 2, 5, lado, lado))
	if e.rango():
		CapaPinturas.en(b).encima(_dibujar_estrellas.bind(Vector2(14, 48), e.rango()))
	if _en_el_mapa(e):
		_barra(b, Rect2(8, 58, ancho - 16, 6), _parte(e))

## Si le queda alguien en el mapa. A quien no, el boton se le pone en blanco y negro.
func _en_el_mapa(e: Escuadron) -> bool:
	return e.desplegado() and _parte(e) > 0

## Sin color, va del verde al rojo segun lo que quede.
func _barra(donde: CanvasItem, rect: Rect2, parte: float, color := Color.TRANSPARENT) -> void:
	donde.draw_rect(rect.grow(2), TINTA)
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
	_contar_vidas()
	var que: Variant = _que_ensenar()
	panel.visible = que != null
	if panel.visible:
		_informar(que)
		lienzo.queue_redraw()
	if botones_tropa.filter(func(b: Button) -> bool: return b.visible).size() != mini(grupos().size(), MAXIMO_TROPAS):
		_repartir_tropas()
	for n in mini(grupos().size(), MAXIMO_TROPAS):
		var b := botones_tropa[n]
		var elegida: bool = ordenes != null and grupos()[n] in ordenes.seleccion
		if b.get_meta("elegida", false) != elegida:
			b.set_meta("elegida", elegida)
			_marcar(b, elegida)
		b.material = null if _en_el_mapa(grupos()[n]) else _gris
		b.queue_redraw()

## Falso si lo que se miraba ha muerto.
func _se_puede_mirar() -> bool:
	return typeof(mirado) != TYPE_OBJECT or is_instance_valid(mirado) and (mirado == hoguera or mirado.vida > 0)

## Manda el boton que hay bajo el raton; luego lo elegido; luego lo que se senala en el mapa. Si no hay nada, null.
func _que_ensenar() -> Variant:
	if ordenes and ordenes.juego.construccion and ordenes.juego.construccion.martillo.is_hovered():
		return "martillo"
	if menu and menu.senalado() != null:
		return menu.senalado()
	if activa and puede_adelantar and inicio.is_hovered():
		return "adelantar"
	for n in botones_tropa.size():
		if botones_tropa[n].visible and botones_tropa[n].is_hovered():
			return _de(grupos()[n])
	if bendiciones:
		if bendiciones.senalada() != "":
			return bendiciones.senalada()
		if bendiciones.apuntando != "":
			return "carta " + bendiciones.apuntando
	if mirado != null:
		return mirado
	if ordenes and not ordenes.seleccion.is_empty():
		return _de(ordenes.seleccion[0]) if ordenes.seleccion.size() == 1 else ordenes.seleccion
	# Si lo senalado esta donde sale el panel, no se ensena: al salir lo taparia y el raton dejaria de senalarlo.
	if is_instance_valid(bajo_raton) and not panel.get_global_rect().has_point(panel.get_global_mouse_position()):
		return bajo_raton.get_meta("escuadron", bajo_raton)
	return null

## De un heroe se ensena su unidad, que es nueva cada vez que se recoloca.
func _de(e: Escuadron) -> Variant:
	return _unidad_heroe(e.heroe) if e.heroe else e

func _informar(que: Variant) -> void:
	_miembros.clear()
	_montones.clear()
	_cifras.clear()
	_estrellas = 0
	_carta = ""
	_vida = Vector2.ZERO
	rango.text = ""
	ayuda.text = ""
	if que is int:
		_informar_campamento(que)
	elif que is Array:
		_informar_varios(que)
	elif que is String and que.begins_with("carta "):
		_informar_carta(que.trim_prefix("carta "))
	elif que is String and que in ["lena", "muralla", "puerta", "torreta", "tala", "refuerzo", "trueque", "trampero", "estacas", "foso", "carne_huesos", "carne_madera", "madera_huesos"]:
		_informar_madera(que)
	elif que is String and que in ["militares", "civiles", "volver", "explorador", "explorar", "martillo"]:
		_informar_construccion(que)
	elif que is String and que == "adelantar":
		_informar_adelanto()
	elif que is String and que == "bendiciones":
		_informar_bendiciones()
	elif que is String:
		_informar_compra(que)
	elif que is Escuadron:
		_informar_escuadron(que)
	elif que is Edificio:
		_informar_edificio(que)
	elif que is Unidad:
		_informar_suelto(que)
	# Los nombres largos, con la letra mas pequena.
	var tam := 20
	while tam > 14 and Piezas.TITULOS.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > TEXTO.y - 6:
		tam -= 1
	titulo.add_theme_font_size_override("font_size", tam)

## Como se manda a los elegidos.
func _ayudar() -> void:
	ayuda.text = "%s · %s gira · %s forma" % ["Ctrl ataca" if activa else "Clic derecho mueve", Controles.tecla("girar"), Controles.tecla("formacion")]

## Un dinosaurio, un heroe o uno de los animales que invoca.
func _informar_suelto(u: Unidad) -> void:
	_fila_retrato = u.get_meta("retrato", FILA_ENEMIGO.get(u.tipo, 0))
	titulo.text = u.get_meta("nombre", u.get_meta("variedad", u.tipo.capitalize()))
	rango.text = u.get_meta("rango", "Invocado" if u.datos.aliado else "Enemigo")
	_vida = Vector2(u.vida, u.datos.vida)
	detalle.text = ""
	_cifrar(u.datos)
	if u.tipo == "dilofosaurio":
		detalle.text = "Escupe veneno a distancia. Puede atacar a las tropas de las mesetas."
	if u.datos.has("variante"):
		detalle.text += str({"cazador": "Ataca en vuelo y prefiere a las tropas a distancia. En el aire solo le dan los que disparan.", "acorazado": "Va a por las torretas. Pega el triple a lo construido. Resiste las flechas, pero no las lanzas.",
			"veloz": "Pasa de tus tropas y corre a la hoguera. Guerreros, mamuts y guardianes lo frenan.", "demoledor": "Va a por las chozas y les pega el doble.", "furia": "Ataca la hoguera más deprisa."}.get(u.datos.variante, ""))
	if u.datos.get("embiste", false):
		var fuerza := "triple" if u.datos.get("multiplicador_embestida", 2) == 3 else "doble"
		detalle.text += ("\n" if detalle.text else "") + "Su primer golpe hace el %s de daño." % fuerza
	if u.has_meta("heroe"):
		rango.text = u.get_meta("heroe").progreso()
		_estrellas = u.get_meta("heroe").rango()
		detalle.text += ("\n" if detalle.text else "") + menu.HEROES[u.get_meta("id_heroe")]
		_ayudar()

## Varios escuadrones a la vez: cuantos hay de cada clase y la vida que suman.
func _informar_varios(cuales: Array) -> void:
	var primero: Escuadron = cuales[0]
	_fila_retrato = fila_heroe(primero.heroe) if primero.heroe else primero.campamento.indice
	var heroes := 0
	var tropas := 0
	var clases := {}
	for e: Escuadron in cuales:
		heroes += int(not e.heroe.is_empty())
		var icono := numero_icono(e.heroe) if e.heroe else e.campamento.indice
		clases[icono] = clases.get(icono, 0) + 1
		for v in _vidas_de(e):
			tropas += 1
			_vida += v
	for icono: int in clases:
		_montones.append([icono, clases[icono]])
	var grupos_de := cuales.size() - heroes
	var partes := PackedStringArray()
	if grupos_de:
		partes.append("1 escuadrón" if grupos_de == 1 else "%d escuadrones" % grupos_de)
	if heroes:
		partes.append("1 héroe" if heroes == 1 else "%d héroes" % heroes)
	titulo.text = " y ".join(partes)
	rango.text = "%d en pie" % tropas
	detalle.text = ""
	_ayudar()

func _informar_carta(id: String) -> void:
	_carta = id
	titulo.text = bendiciones.CARTAS[id][0]
	rango.text = bendiciones.CLASES[bendiciones.grupo_de(id)]
	detalle.text = bendiciones.CARTAS[id][1]

## Lo que hace una tropa, un animal o una torreta, en columnas. Con vida, tambien lo que aguanta cada una.
func _cifrar(d: Dictionary, vida := false) -> void:
	if vida:
		_cifras.append([str(d.vida), "Vida"])
	_cifras.append([str(d.dano), "Cura" if d.has("sanador") else "Daño"])
	_cifras.append([String.num(d.pausa, 2).replace(".", ",").trim_suffix(",0") + " s", "Ritmo"])
	_cifras.append([str(d.alcance) if d.has("alcance") else "Cerca", "Alcance"])

func _informar_campamento(i: int) -> void:
	_fila_retrato = FILA_CAMPAMENTO + i
	titulo.text = NOMBRES[i]
	var precio := precio_choza(i)
	rango.text = "%d huesos" % precio if precio else "Gratis"
	var d: Dictionary = Unidad.TIPOS[TIPOS[i]]
	if hoguera.selva and i == 4:
		d = d.duplicate()
		d.vida = 800
	_cifras.append([str(CANTIDADES[i]), "Tropa" if CANTIDADES[i] == 1 else "Tropas"])
	_cifrar(d, true)
	detalle.text = "%s.\nEl primer grupo cuesta %d de carne." % [_papel(i), Edificio.CARNE_GRUPO[i]]
	if bendiciones.bloqueada(i):
		rango.text = "Bloqueada · Carta de la oleada 3"
	elif huesos < precio:
		detalle.text += "\nTe faltan %d huesos." % (precio - huesos)

func _papel(i: int) -> String:
	if not hoguera.selva or TIPOS[i] in [Unidad.GUARDIAN, Unidad.JINETE_RAPTOR]:
		return PAPELES[i]
	return ["Bloquea a un enemigo", "Media distancia · +75 % a triceratops", "+15 % de daño desde la meseta",
		"Curan al aliado con menos vida", "Bloquea a tres y frena embestidas"][i]

func _informar_edificio(e: Edificio) -> void:
	_vida = Vector2(maxf(0, e.vida), e.datos.vida)
	if e == hoguera:
		_fila_retrato = FILA_HOGUERA_APAGADA if e.vida <= 0 else FILA_HOGUERA_DEBIL if e.vida < e.datos.vida / 2.0 else FILA_HOGUERA
		titulo.text = "Gran hoguera"
		rango.text = "Se ha apagado" if e.vida <= 0 else "Si se apaga, pierdes"
		_cifrar(e.datos)
		detalle.text = "Dispara flechas durante la oleada."
		return
	if e.tipo == "explorador":
		_informar_construccion("explorador")
		rango.text = "Rutas y enemigos" if e.mejoras[0] else "Rutas"
		return
	if e.tipo != "campamento":
		_informar_madera(e.tipo)
		if e.tipo == "lena":
			rango.text = "%d de madera por ronda" % ordenes.juego.obras.por_ronda()
		elif e.tipo == "muralla":
			rango.text = "Ha costado %d de madera" % (ordenes.juego.obras.POR_SITIO * e.get_meta("largo"))
			detalle.text = "Cae entera de una vez. Los dinosaurios la rodean y, si no queda hueco, la rompen."
		elif e.tipo == "torreta":
			_fila_retrato = FILA_MADERA + ordenes.juego.obras.dibujo_de(e)
			rango.text = "Nivel %d de 3" % (e.mejoras[0] + 1)
			_cifras.clear()
			_cifrar(e.datos)
			detalle.text = "Dispara durante la oleada."
		return
	_fila_retrato = FILA_CAMPAMENTO + e.indice
	titulo.text = NOMBRES[e.indice]
	rango.text = "Escuadrones %d de %d" % [e.nivel, Edificio.NIVEL_MAX]
	if e.selva and e.nivel == 3:
		rango.text += [" · Elige especialidad", " · Fuerza", " · Fortaleza"][e.rama]
	detalle.text = _papel(e.indice) + "."
	if e.escuadrones.is_empty() and not activa:
		detalle.text += "\nRecluta un grupo por %d de carne." % Edificio.CARNE_GRUPO[e.indice]

## La choza de madera, lo que construye y su mejora.
func _informar_madera(que: String) -> void:
	var obras = ordenes.juego.obras
	_fila_retrato = FILA_MADERA + obras.DIBUJOS.get(que, 0)
	if que in obras.CHOZAS:
		titulo.text = obras.CHOZAS[que].nombre
		detalle.text = "Cambia huesos o madera por carne, o huesos por madera." if que == "trueque" else "Coloca estacas y fosos entre oleadas. Se consumen al activarse."
		return
	if que in obras.TRAMPAS:
		titulo.text = obras.TRAMPAS[que].nombre
		detalle.text = obras.TRAMPAS[que].detalle + "\nSolo enemigos terrestres."
		return
	if que in obras.OFERTAS:
		var oferta: Dictionary = obras.OFERTAS[que]
		titulo.text = "Intercambio"
		detalle.text = "Entregas 100 de %s.\nRecibes %d de %s." % [oferta.paga, oferta.cantidad, oferta.recibe]
		return
	if que == "lena":
		titulo.text = "Leñadores"
		var precio := precio_madera()
		rango.text = "%d huesos" % precio if precio else "Gratis"
		detalle.text = "%d de madera por ronda superada.\nCon ella se levantan murallas y torretas." % obras.POR_RONDA[0]
		if not activa and huesos < precio:
			detalle.text += "\nTe faltan %d huesos" % (precio - huesos)
	elif que == "refuerzo":
		var e: Edificio = edificio
		if not is_instance_valid(e) or e.tipo != "torreta":
			return
		var nivel: Dictionary = obras.siguiente(e)
		titulo.text = "Mejorar torreta"
		if nivel.is_empty():
			_fila_retrato = FILA_MADERA + obras.dibujo_de(e)
			rango.text = "Al máximo"
			_cifrar(e.datos, true)
			detalle.text = "Ya no se puede mejorar más."
			return
		_fila_retrato = FILA_MADERA + 4 + e.mejoras[0]
		rango.text = "Nivel %d · %d de madera" % [e.mejoras[0] + 2, nivel.cuesta]
		_cifras = [["%d → %d" % [e.datos.dano, nivel.dano], "Daño"], ["%d → %d" % [e.datos.vida, nivel.vida], "Vida"], ["%d → %d" % [e.datos.alcance, nivel.alcance], "Alcance"]]
		detalle.text = "Pega más fuerte, aguanta más y llega más lejos."
	elif que == "tala":
		var e: Edificio = obras.choza()
		var n: int = e.mejoras[0] if e else 0
		titulo.text = "Más madera"
		rango.text = "Al máximo" if n >= Edificio.MEJORA_MAX else "%d huesos" % precio_mejora(n)
		detalle.text = "Nivel %d de %d\nMadera por ronda: %s" % [n, Edificio.MEJORA_MAX, " · ".join(obras.POR_RONDA.map(func(m: int) -> String: return str(m)))]
		if n < Edificio.MEJORA_MAX and huesos < precio_mejora(n):
			detalle.text += "\nTe faltan %d huesos" % (precio_mejora(n) - huesos)
	else:
		var d: Dictionary = Edificio.EDIFICIOS[que]
		titulo.text = obras.NOMBRES[que]
		rango.text = "%d de madera%s" % [obras.PRECIOS[que], " cada trozo" if que == "muralla" else ""]
		if que == "torreta":
			_cifrar(d, true)
		else:
			_cifras.append([str(d.vida * (obras.TROZO if que == "muralla" else 1)), "Vida"])
		detalle.text = {"muralla": "Los dinosaurios la rodean. Si no queda hueco, la rompen.", "puerta": "Se abre sola para la tribu. Los dinosaurios no pasan si no la rompen.",
			"torreta": "Dispara durante la oleada y también corta el paso."}[que]

func _informar_construccion(que: String) -> void:
	_fila_retrato = FILA_MADERA
	var datos: Array = {
		"militares": ["Militares", "Construye una choza para reclutar y mejorar escuadrones."],
		"civiles": ["Civiles", "Elige un servicio para tu poblado."],
		"volver": ["Volver", "Vuelve a elegir la categoría del edificio."],
		"explorador": ["Explorador", "Revela las rutas de la próxima oleada. Mejora la choza para conocer los enemigos."],
		"explorar": ["Exploración", "Identifica los enemigos de cada ruta antes de cada oleada."],
		"martillo": ["Construir", "Elige una choza y pulsa donde quieras ponerla, dentro de la zona marcada. Con el clic derecho se cancela."]
	}[que]
	titulo.text = datos[0]
	rango.text = {"martillo": "Tecla " + Controles.tecla("abrir_solar"), "explorador": "Edificio civil"}.get(que, "")
	detalle.text = datos[1]


func _informar_adelanto() -> void:
	_fila_retrato = FILA_ENEMIGO.velocirraptor
	titulo.text = "Adelantar la oleada %d" % (ronda + 1)
	rango.text = "Al vencer, +%d huesos y +%d de carne" % [EXTRA_HUESOS, EXTRA_CARNE]
	detalle.text = "Llega ya otra manada, sin curar a tus tropas."

func _informar_bendiciones() -> void:
	_fila_retrato = FILA_HOGUERA
	titulo.text = "Bendiciones"
	rango.text = "%d conseguidas" % bendiciones.guardadas().size()
	detalle.text = "Pulsa para verlas y usar el poder.\nOleada 3: tropa · 6: héroe · 9: poder."

## Lo que se compra en el menu de una choza: "nivel", "reponer", "mejora0", "rama1"...
func _informar_compra(que: String) -> void:
	if not is_instance_valid(edificio):
		return
	_fila_retrato = FILA_CAMPAMENTO + edificio.indice
	var coste := 0
	if que == "nivel":
		coste = edificio.coste_nivel()
		titulo.text = "Reclutar " + NOMBRES[edificio.indice].to_lower()
		_cifras.append([str(CANTIDADES[edificio.indice]), "Tropa" if CANTIDADES[edificio.indice] == 1 else "Tropas"])
		_cifrar(edificio.mejorar_datos(Unidad.TIPOS[TIPOS[edificio.indice]]), true)
		detalle.text = "%s Sale de la choza y espera delante del poblado." % ("Una tropa." if CANTIDADES[edificio.indice] == 1 else "Un grupo de %d." % CANTIDADES[edificio.indice])
	elif que == "reponer":
		coste = precio_reponer(edificio.indice)
		titulo.text = "Reponer " + NOMBRES[edificio.indice].to_lower()
		detalle.text = "Un escuadrón caído sale entero de la choza y vuelve a su puesto."
	elif que.begins_with("rama"):
		titulo.text = menu.RAMAS[int(que)][0]
		detalle.text = "%s para toda la choza.\nSolo se elige una vez: la otra se pierde." % menu.RAMAS[int(que)][1].replace("daño", "cura" if edificio.indice == 3 else "daño")
	else:
		var k := int(que)
		coste = precio_mejora(edificio.mejoras[k]) if edificio.mejoras[k] < Edificio.MEJORA_MAX else -1
		titulo.text = "Curación" if edificio.indice == 3 and k == 0 else MEJORAS[k][0]
		detalle.text = "Nivel %d de %d\n%s para todos sus escuadrones" % [edificio.mejoras[k], Edificio.MEJORA_MAX, MEJORAS[k][1].replace("daño", "cura") if edificio.indice == 3 else MEJORAS[k][1]]
	rango.text = "Al máximo" if coste < 0 else "Gratis" if coste == 0 else "%d de carne" % coste
	if coste > carne:
		detalle.text += "\nTe faltan %d de carne." % (coste - carne)

func _informar_escuadron(e: Escuadron) -> void:
	var i := e.campamento.indice
	_fila_retrato = i
	_icono_miembro = i
	_estrellas = e.rango()
	titulo.text = NOMBRES[i]
	rango.text = e.progreso()
	var d := _datos_de(e)
	var estado := _papel(i)
	if e.caido:
		estado = "Púlsalo para reponerlo en su choza"
	elif not e.desplegado():
		estado = "Espera en su choza: no cabía fuera"
	if activa and TIPOS[i] == Unidad.GUARDIAN:
		var firmes := 0
		for u: Unidad in get_tree().get_nodes_in_group("aliados"):
			if u.has_meta("escuadron") and u.get_meta("escuadron") == e and u.en_guardia():
				firmes += 1
		estado = "En guardia: %d · -50 %% de daño frontal" % firmes
	_cifrar(d, true)
	detalle.text = estado
	if not e.caido:
		_ayudar()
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

## La vida y la vida maxima de cada tropa en pie, por escuadron y por heroe.
func _contar_vidas() -> void:
	_vidas.clear()
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		var de := "escuadron" if u.has_meta("escuadron") else "heroe"
		if u.vida > 0 and u.has_meta(de):
			var e: Escuadron = u.get_meta(de)
			if not _vidas.has(e):
				_vidas[e] = [] as Array[Vector2]
			_vidas[e].append(Vector2(u.vida, u.datos.vida))

## En reserva estan todas enteras.
func _vidas_de(e: Escuadron) -> Array[Vector2]:
	var vidas: Array[Vector2] = []
	if e.caido:
		return vidas
	if e.heroe.is_empty() and not e.desplegado():
		for n: int in CANTIDADES[e.campamento.indice]:
			vidas.append(Vector2.ONE * _datos_de(e).vida)
		return vidas
	vidas.assign(_vidas.get(e, []))
	return vidas

## La vida que le queda a un escuadron, de 0 a 1.
func _parte(e: Escuadron) -> float:
	var suma := 0.0
	for v in _vidas_de(e):
		suma += v.x / v.y
	return suma / (1 if e.heroe else CANTIDADES[e.campamento.indice])

func _dibujar_informacion() -> void:
	if _carta.is_empty():
		# De cerca: el cuadro es de 48 pixeles y cada uno sigue midiendo 2 puntos.
		pintar_retrato(lienzo, _fila_retrato, RETRATO, Rect2(8, 8, 48, 48))
	else:
		pintar_carta(lienzo, _carta, RETRATO)
	lienzo.draw_rect(RETRATO.grow(1), TINTA, false, 2)
	_dibujar_estrellas(lienzo, Vector2(RETRATO.get_center().x - maxi(0, _estrellas - 1) * 8, RETRATO.end.y - 8), _estrellas)
	if _vida.y > 0:
		_barra(lienzo, Rect2(TEXTO.x + 2, 63, 150, 8), _vida.x / _vida.y)
		lienzo.draw_string(Piezas.LETRA, Vector2(TEXTO.x + 156, 72), "%d / %d" % [_vida.x, _vida.y], HORIZONTAL_ALIGNMENT_RIGHT, TEXTO.y - 156, 14, CREMA)
	# Cada cifra en su columna, con lo que es debajo.
	var columna := TEXTO.y / maxf(3, _cifras.size())
	for n in _cifras.size():
		var x := TEXTO.x + n * columna
		if n:
			lienzo.draw_rect(Rect2(x - 2, 80, 2, 32), Color(ORO, 0.25))
		lienzo.draw_string(Piezas.LETRA, Vector2(x, 95), _cifras[n][0], HORIZONTAL_ALIGNMENT_CENTER, columna - 2, 17 if columna > 60 else 16, CREMA)
		lienzo.draw_string(Piezas.LETRA, Vector2(x, 111), _cifras[n][1], HORIZONTAL_ALIGNMENT_CENTER, columna - 2, 13 if columna > 60 else 12, Piezas.TENUE)
	Piezas.trazo(lienzo, Vector2(DEBAJO.position.x, 118), DEBAJO.size.x)
	for n in _miembros.size():
		var p := Vector2(DEBAJO.position.x + n * 72, 143)
		var v := _miembros[n]
		_pintar_icono(lienzo, _icono_miembro, Rect2(p, Vector2(24, 24)), Color.WHITE if v.x > 0 else Color(0.4, 0.4, 0.4, 0.6))
		_barra(lienzo, Rect2(p + Vector2(29, 9), Vector2(34, 6)), v.x / v.y)
	# Los de muchas clases, en dos filas, algo mas pequenos.
	var grande := _montones.size() <= 6
	for n in _montones.size():
		var p := DEBAJO.position + (Vector2(n * 60, 0) if grande else Vector2(n % 8 * 45, n / 8 * 21))
		var lado := 36.0 if grande else 20.0
		_pintar_icono(lienzo, _montones[n][0], Rect2(p, Vector2(lado, lado)))
		lienzo.draw_string(Piezas.LETRA, p + Vector2(lado + 3, lado / 2 + 6), "×%d" % _montones[n][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if grande else 13, ORO)

## Las personas y los animales respiran, parpadean y hablan un momento al seleccionarlos; el resto se mueve sin parar.
func _fotograma(fila: int) -> int:
	var t := Time.get_ticks_msec()
	if fila >= FILA_CAMPAMENTO and fila < FILA_CAMPAMENTO + TIPOS.size() or fila == FILA_HOGUERA:
		return t / 130 % 8
	if t < _habla_hasta:
		return 5 + t / 110 % 3
	return 4 if t % 3300 < 140 else t / 280 % 4

## Lo que se acaba de elegir habla un momento.
func saludar() -> void:
	_habla_hasta = Time.get_ticks_msec() + 1300


# ---- Estado ----

func en_mapa(p: Vector2) -> bool:
	return franja().has_point(p) and not tapado.has_point(p) and not islas.any(func(isla: Control) -> bool:
		return isla.is_visible_in_tree() and isla.get_global_rect().grow(isla.get_meta("marco", 0.0)).has_point(p))

func precio_choza(i: int) -> int:
	return 0 if i in desbloqueadas else HUESOS_CHOZA[i]


func precio_madera() -> int:
	return 0 if madera_desbloqueada else HUESOS_MADERA

func precio_reponer(i: int) -> int:
	return Edificio.CARNE_GRUPO[i] / 2

func precio_mejora(nivel_actual: int) -> int:
	return 60 * (nivel_actual + 1)

func _unidad_heroe(id: String) -> Unidad:
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u.vida > 0 and u.get_meta("id_heroe", "") == id and not id.is_empty():
			return u
	return null

func _cambiar_ritmo() -> void:
	velocidad = velocidad % 3 + 1
	if activa:
		Engine.time_scale = velocidad
	ritmo.text = "%d×  ▶" % velocidad

## Un aviso que tapa un momento la cuenta del combate.
func avisar(texto: String) -> void:
	aviso.text = texto
	_avisado_hasta = Time.get_ticks_msec() + 2000

## Como va el combate. Se escribe en cada fotograma, salvo que haya un aviso.
func contar_combate(texto: String) -> void:
	if Time.get_ticks_msec() >= _avisado_hasta:
		aviso.text = texto

func contar_recursos() -> void:
	saldo.text = str(huesos)
	saldo_carne.text = str(carne)
	saldo_madera.text = str(madera)

func actualizar(mensaje: String) -> void:
	aviso.text = mensaje
	contar_recursos()
	var normales := rondas - 1 if fase_extra else rondas
	contador.text = "Jefe final" if ronda > normales else "Oleada %d de %d" % [ronda, normales]
	if not is_instance_valid(edificio):
		edificio = null
	if menu:
		menu.refrescar()
	_repartir_tropas()
	if bendiciones:
		bendiciones.refrescar()
	inicio.disabled = activa or bendiciones != null and bendiciones.apuntando != ""
	inicio.text = "Jugar otra vez" if fin else "En combate" if activa else "Iniciar oleada"
	if activa and not fin and puede_adelantar:
		inicio.disabled = bendiciones != null and bendiciones.apuntando != ""
		inicio.text = "Adelantar +15 %"
