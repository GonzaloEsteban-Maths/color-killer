extends CanvasLayer

const TIPOS := ["guerrero_maza_1", "lancero", "lanzapiedras", "hechicero", "jinete_mamut_1"]
const NOMBRES := ["Guerreros", "Lanceros", "Lanzapiedras", "Hechiceros", "Mamuts"]
const COSTES := [100, 120, 150, 180, 250]
const CANTIDADES := [3, 3, 2, 2, 1]
const COLORES := ["ed9957","83d8c0","adc3dc","cd96fe","f6cf70"]
const TINTA := Color("211c21")
const ORO := Color("ffd574")
const CREMA := Color("fff1cf")

signal elegido(indice: int)
signal iniciar
var dinero := 800
var ronda := 1
var activa := false
var seleccion := -1
var noche := false
var velocidad := 1
var tarjetas: Array[Button] = []
var saldo: Label
var contador: Label
var aviso: Label
var ficha: Label
var inicio: Button
var luz: Button
var ritmo: Button
var filtro: ColorRect

func _ready() -> void:
	scale = Vector2.ONE * 0.5
	filtro = ColorRect.new()
	filtro.size = Vector2(960,540)
	filtro.color = Color(0.06,0.07,0.32,0.45)
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filtro.hide()
	add_child(filtro)
	_panel(Rect2(14,12,310,46))
	saldo = _texto(Rect2(18,14,132,42),18,ORO)
	contador = _texto(Rect2(152,14,166,42),16)
	aviso = _texto(Rect2(330,15,300,40),15)
	aviso.add_theme_stylebox_override("normal",_estilo(TINTA,Color("71553c")))
	luz = _boton(Rect2(718,12,120,46),"Día")
	luz.pressed.connect(_cambiar_luz)
	ritmo = _boton(Rect2(846,12,100,46),"1×  ▶")
	ritmo.pressed.connect(_cambiar_ritmo)
	_panel(Rect2(14,439,932,90))
	_texto(Rect2(24,446,111,76),14,ORO).text = "CONSTRUIR\nCampamentos"
	for i in TIPOS.size():
		var b := _boton(Rect2(145+i*122,449,116,70),"")
		tarjetas.append(b)
		b.pressed.connect(elegido.emit.bind(i))
		var titulo := _texto(Rect2(0,3,116,25),14)
		titulo.reparent(b,false)
		titulo.text = NOMBRES[i]
		var precio := _texto(Rect2(34,30,80,30),16,ORO)
		precio.reparent(b,false)
		precio.text = "%d" % COSTES[i]
		b.draw.connect(dibujar_tienda.bind(b,Vector2(29,46),i))
	inicio = _boton(Rect2(761,449,175,70),"Iniciar oleada",Color("33714c"))
	inicio.pressed.connect(iniciar.emit)
	ficha = _texto(Rect2(16,354,332,76),14)
	ficha.add_theme_stylebox_override("normal",_estilo(TINTA,ORO))
	ficha.hide()
	actualizar("Prepara tus defensas")

func _estilo(fondo: Color, borde: Color) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(2)
	e.set_corner_radius_all(6)
	e.shadow_size = 3
	e.shadow_offset = Vector2(0,2)
	return e

func _panel(rect: Rect2) -> void:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",_estilo(TINTA,Color("ac7851")))
	add_child(p)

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
	var color := Color(COLORES[i])
	for y in range(10):
		var ancho := 2 + y
		lienzo.draw_rect(Rect2(centro+Vector2(-ancho,-10+y*2),Vector2(ancho*2,2)),color.darkened(y*0.025))
		lienzo.draw_rect(Rect2(centro+Vector2(0,-10+y*2),Vector2(ancho,2)),color.darkened(0.36))
		if y >= 5:
			lienzo.draw_rect(Rect2(centro+Vector2(4-y,-10+y*2),Vector2(2*(y-4),2)),TINTA)
	lienzo.draw_line(centro+Vector2(-12,10),centro+Vector2(12,10),TINTA,2)
	lienzo.draw_rect(Rect2(centro+Vector2(-1,-14),Vector2(3,6)),CREMA)

func _cambiar_luz() -> void:
	noche = not noche
	filtro.visible = noche
	luz.text = "Noche" if noche else "Día"

func _cambiar_ritmo() -> void:
	velocidad = velocidad % 3 + 1
	ritmo.text = "%d×  ▶" % velocidad

func actualizar(mensaje: String) -> void:
	aviso.text = mensaje
	saldo.text = "%d monedas" % dinero
	contador.text = "Oleada %02d" % ronda
	inicio.disabled = activa or seleccion >= 0
	inicio.text = "En combate" if activa else "Iniciar oleada"
	luz.disabled = activa
	ritmo.disabled = activa
	for i in tarjetas.size():
		var b := tarjetas[i]
		b.disabled = activa or dinero < COSTES[i]
		b.modulate.a = 0.58 if b.disabled else 1.0
		b.add_theme_stylebox_override("normal",_estilo(Color("65452f") if seleccion == i else Color("44312b"),ORO if seleccion == i else Color("98684b")))

func inspeccionar(unidad: Unidad) -> void:
	ficha.hide()
	ficha.position.x = 16
	for i in tarjetas.size():
		if tarjetas[i].is_hovered():
			var d: Dictionary = Unidad.TIPOS[TIPOS[i]]
			var ayuda := "Saldo insuficiente" if dinero < COSTES[i] else "Selecciona para construir"
			ficha.text = "%s  ·  %d unidades\n%d vida  ·  %d daño cada %s s\n%s" % [NOMBRES[i],CANTIDADES[i],d.vida,d.dano,d.pausa,"Construcción cerrada" if activa else ayuda]
			ficha.show()
			return
	if unidad:
		if get_viewport().get_mouse_position().x < 180:
			ficha.position.x = 612
		var i := TIPOS.find(unidad.tipo)
		var nombre: String = ["Guerrero con maza","Lancero","Lanzapiedras","Hechicero","Jinete de mamut"][i] if i >= 0 else unidad.tipo.capitalize()
		var d := unidad.datos
		ficha.text = "%s  ·  %s\nVida %d / %d    Daño %d cada %s s\n%s" % [nombre,"Aliado" if d.aliado else "Enemigo",unidad.vida,d.vida,d.dano,d.pausa,"Alcance %d casillas" % d.alcance if d.has("alcance") else "Cuerpo a cuerpo"]
		ficha.show()
