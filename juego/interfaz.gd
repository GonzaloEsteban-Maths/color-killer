extends CanvasLayer

const TIPOS := ["guerrero_maza_1", "lancero_1", "lanzapiedras", "hechicero", "jinete_mamut_1"]
const NOMBRES := ["Guerreros", "Lanceros", "Lanzapiedras", "Hechiceros", "Mamuts"]
const COSTES := [100, 120, 150, 180, 250]
const CANTIDADES := [5, 3, 2, 2, 1]
const EDIFICIOS := ["guerreros", "lanceros", "lanzapiedras", "hechiceros", "jinetes"]
var tiendas: Array[Texture2D] = []
const TINTA := Color("211c21")
const ORO := Color("ffd574")
const CREMA := Color("fff1cf")

signal elegido(indice: int)
signal iniciar
signal desplegar(numero: int)
signal mejorar
var menu: Panel
var dinero := 800
var ronda := 1
var rondas := 10
## La partida ha acabado: el boton de iniciar sirve para jugar otra vez.
var fin := false
var activa := false
var seleccion := -1
var noche := false
var velocidad := 1
var tarjetas: Array[Button] = []
var construidos: Array[int] = []
var saldo: Label
var contador: Label
var aviso: Label
var ficha: Label
var estampida: Button
var inicio: Button
var luz: Button
var ritmo: Button
var filtro: ColorRect

func _ready() -> void:
	for nombre in EDIFICIOS:
		tiendas.append(load("res://disenos/edificios/campamento_%s.png" % nombre))
	_panel_fondo(0)
	_panel_fondo(630)
	filtro = ColorRect.new()
	filtro.position.y = 90
	filtro.size = Vector2(960,540)
	filtro.color = Color(0.06,0.07,0.32,0.45)
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filtro.hide()
	add_child(filtro)
	_panel(Rect2(14,22,310,46))
	saldo = _texto(Rect2(18,24,132,42),18,ORO)
	contador = _texto(Rect2(152,24,166,42),16)
	aviso = _texto(Rect2(330,25,300,40),15)
	aviso.add_theme_stylebox_override("normal",_estilo(TINTA,Color("71553c")))
	luz = _boton(Rect2(694,22,120,46),"Día")
	luz.pressed.connect(_cambiar_luz)
	ritmo = _boton(Rect2(824,22,122,46),"1×  ▶")
	ritmo.pressed.connect(_cambiar_ritmo)
	_panel(Rect2(14,630,932,90))
	_texto(Rect2(24,637,111,76),14,ORO).text = "CONSTRUIR\nCampamentos"
	for i in TIPOS.size():
		var b := _boton(Rect2(145+i*122,640,116,70),"")
		tarjetas.append(b)
		b.pressed.connect(elegido.emit.bind(i))
		var titulo := _texto(Rect2(0,3,116,25),14)
		titulo.reparent(b,false)
		titulo.text = NOMBRES[i]
		var precio := _texto(Rect2(34,30,80,30),16,ORO)
		precio.reparent(b,false)
		precio.text = "%d" % COSTES[i]
		b.draw.connect(dibujar_tienda.bind(b,Vector2(29,46),i))
	inicio = _boton(Rect2(761,636,175,37),"Iniciar oleada",Color("33714c"))
	inicio.pressed.connect(iniciar.emit)
	estampida = _boton(Rect2(761,676,175,38),"Estampida (60)")
	ficha = _texto(Rect2(16,544,332,76),14)
	ficha.add_theme_stylebox_override("normal",_estilo(TINTA,ORO))
	ficha.hide()
	menu = _panel(Rect2(612,110,332,300))
	menu.hide()
	actualizar("Prepara tus defensas")

func _panel_fondo(y: int) -> void:
	var fondo := ColorRect.new()
	fondo.position.y = y
	fondo.size = Vector2(960,90)
	fondo.color = TINTA
	add_child(fondo)

func _estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(2)
	e.set_corner_radius_all(6)
	e.shadow_size = 3
	e.shadow_offset = Vector2(0,2)
	return e

func _panel(rect: Rect2) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",_estilo(TINTA,Color("ac7851")))
	add_child(p)
	return p

func _texto(rect: Rect2, tam: int, color := CREMA) -> Label:
	var t := Label.new()
	t.position = rect.position
	t.size = rect.size
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size",tam)
	t.add_theme_color_override("font_color",color)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t

func _boton(rect: Rect2, texto: String, fondo := Color("44312b")) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",CREMA)
	b.add_theme_color_override("font_disabled_color",Color("dadada"))
	b.add_theme_stylebox_override("normal",_estilo(fondo,Color("98684b")))
	b.add_theme_stylebox_override("hover",_estilo(fondo.lightened(0.15),ORO))
	b.add_theme_stylebox_override("pressed",_estilo(Color("755133"),ORO))
	b.add_theme_stylebox_override("disabled",_estilo(Color("464449"),Color("77747a")))
	add_child(b)
	return b

func dibujar_tienda(lienzo: CanvasItem, centro: Vector2, i: int) -> void:
	var lado := 36 if lienzo is Button else 48
	var tam := Vector2.ONE * lado
	lienzo.draw_texture_rect(tiendas[i], Rect2(centro - tam / 2, tam), false)

func mostrar_campamento(e: Edificio, coste: int) -> void:
	for hijo in menu.get_children():
		menu.remove_child(hijo)
		hijo.queue_free()
	menu.show()
	var titulo := _texto(Rect2(10,12,270,30),19,ORO)
	titulo.text = "%s  ·  Nivel %d" % [NOMBRES[e.indice], e.nivel]
	titulo.reparent(menu,false)
	var cerrar := _boton(Rect2(280,10,40,34),"×")
	cerrar.pressed.connect(menu.hide)
	cerrar.reparent(menu,false)
	var resumen := _texto(Rect2(10,50,312,48),15)
	resumen.text = "Escuadrones desplegados   %d / %d\n%d por escuadrón" % [e.puestos.size(), e.nivel, CANTIDADES[e.indice]]
	resumen.reparent(menu,false)
	var y := 110
	for numero in e.nivel:
		var ocupado := numero < e.puestos.size()
		if numero > e.puestos.size():
			break
		var accion := "Mover" if ocupado else "Desplegar"
		var boton := _boton(Rect2(16,y,300,38),"%s escuadrón %d" % [accion, numero+1],Color("33714c"))
		boton.pressed.connect(desplegar.emit.bind(numero))
		boton.reparent(menu,false)
		y += 46
	var texto := "Nivel máximo" if coste < 0 else "Subir a nivel %d · %d monedas" % [e.nivel+1, coste]
	var subir := _boton(Rect2(16,y+6,300,42),texto)
	subir.disabled = coste < 0 or dinero < coste
	subir.pressed.connect(mejorar.emit)
	subir.reparent(menu,false)
	menu.size.y = y + 64

func _cambiar_luz() -> void:
	noche = not noche
	filtro.visible = noche
	luz.text = "Noche" if noche else "Día"

func _cambiar_ritmo() -> void:
	velocidad = velocidad % 3 + 1
	if activa:
		Engine.time_scale = velocidad
	ritmo.text = "%d×  ▶" % velocidad

func actualizar(mensaje: String) -> void:
	aviso.text = mensaje
	saldo.text = "%d monedas" % dinero
	contador.text = "Oleada %d de %d" % [ronda, rondas]
	inicio.disabled = activa or seleccion >= 0
	inicio.text = "Jugar otra vez" if fin else "En combate" if activa else "Iniciar oleada"
	estampida.disabled = inicio.disabled or fin
	luz.disabled = activa
	for i in tarjetas.size():
		var b := tarjetas[i]
		b.disabled = activa or fin or dinero < COSTES[i] or i in construidos
		b.modulate.a = 0.58 if b.disabled else 1.0
		b.add_theme_stylebox_override("normal",_estilo(Color("65452f") if seleccion == i else Color("44312b"),ORO if seleccion == i else Color("98684b")))

func inspeccionar(unidad: Unidad) -> void:
	ficha.hide()
	if menu.visible:
		return
	ficha.position.x = 612 if get_viewport().get_mouse_position().x < 480 else 16
	for i in tarjetas.size():
		if tarjetas[i].is_hovered():
			var d: Dictionary = Unidad.TIPOS[TIPOS[i]]
			var ayuda := "Saldo insuficiente" if dinero < COSTES[i] else "Selecciona para construir"
			if i in construidos:
				ayuda = "Pulsa el edificio para abrir su menú"
			ficha.text = "%s  ·  %d unidades\n%d vida  ·  %d daño cada %s s\n%s" % [NOMBRES[i],CANTIDADES[i],d.vida,d.dano,d.pausa,"Construcción cerrada" if activa else ayuda]
			ficha.show()
			return
	if unidad:
		if get_viewport().get_mouse_position().x < 360:
			ficha.position.x = 612
		var i := TIPOS.find(unidad.tipo)
		var nombre: String = ["Guerrero con maza","Lancero","Lanzapiedras","Hechicero","Jinete de mamut"][i] if i >= 0 else unidad.tipo.capitalize()
		var d := unidad.datos
		ficha.text = "%s  ·  %s\nVida %d / %d    Daño %d cada %s s\n%s" % [nombre,"Aliado" if d.aliado else "Enemigo",unidad.vida,d.vida,d.dano,d.pausa,"Alcance %d casillas" % d.alcance if d.has("alcance") else "Cuerpo a cuerpo"]
		ficha.show()
