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

## Nombre y efecto por nivel de cada mejora, segun el Spec.
const MEJORAS := [["Armas", "+25 % daño"], ["Resistencia", "+30 % vida"], ["Instinto", "+15 % ritmo"]]

signal elegido(indice: int)
signal escuadron_elegido(escuadron: Escuadron)
signal nivel_pedido
signal mejora_pedida(cual: int)
signal pestana_elegida(cual: int)
signal iniciar
var dinero := 800
var ronda := 1
var rondas := 10
## La partida ha acabado: el boton de iniciar sirve para jugar otra vez.
var fin := false
var activa := false
## Campamento que se esta construyendo.
var seleccion := -1
## Escuadron que se esta desplegando.
var escuadron: Escuadron
## Campamento cuyas mejoras se ven.
var edificio: Edificio
var escuadrones: Array[Escuadron] = []
var bendiciones
## 0: poblado, 1: unidades, 2: bendiciones.
var pestana := 0
var pestanas: Array[Button] = []
var pagina_construir: Control
var pagina_edificio: Control
var pagina_unidades: ScrollContainer
var fila_unidades: HBoxContainer
var datos_edificio: Label
var boton_nivel: Button
var botones_mejora: Array[Button] = []
var retratos: Array[Texture2D] = []
var noche := false
var velocidad := 1
var tarjetas: Array[Button] = []
## Tipos de campamento en pie: solo cabe uno de cada, en su sitio.
var construidos: Array[int] = []
var saldo: Label
var contador: Label
var aviso: Label
var ficha: Label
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
	for i in 3:
		var p := _boton(Rect2(22,633+i*28,116,26),"")
		p.add_theme_font_size_override("font_size",14)
		p.pressed.connect(pestana_elegida.emit.bind(i))
		pestanas.append(p)
	pagina_construir = _pagina()
	pagina_edificio = _pagina()
	datos_edificio = _texto(Rect2(145,640,150,70),14)
	datos_edificio.reparent(pagina_edificio)
	boton_nivel = _boton(Rect2(301,640,132,70),"")
	boton_nivel.add_theme_font_size_override("font_size",13)
	boton_nivel.reparent(pagina_edificio)
	boton_nivel.pressed.connect(nivel_pedido.emit)
	for i in MEJORAS.size():
		var m := _boton(Rect2(439+i*105,640,101,70),"")
		m.add_theme_font_size_override("font_size",13)
		m.reparent(pagina_edificio)
		m.pressed.connect(mejora_pedida.emit.bind(i))
		botones_mejora.append(m)
	pagina_unidades = ScrollContainer.new()
	pagina_unidades.position = Vector2(145,636)
	pagina_unidades.size = Vector2(606,80)
	pagina_unidades.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(pagina_unidades)
	fila_unidades = HBoxContainer.new()
	fila_unidades.add_theme_constant_override("separation",6)
	pagina_unidades.add_child(fila_unidades)
	for tipo in TIPOS:
		var u := Unidad.crear(tipo, Vector2.ZERO)
		for rango in Escuadron.RANGOS.size():
			u.rango = rango
			retratos.append(u._cargar_dibujos().get_frame_texture("caminar",0))
		u.free()
	for i in TIPOS.size():
		var b := _boton(Rect2(145+i*122,640,116,70),"")
		b.reparent(pagina_construir)
		tarjetas.append(b)
		b.pressed.connect(elegido.emit.bind(i))
		var titulo := _texto(Rect2(0,3,116,25),14)
		titulo.reparent(b,false)
		titulo.text = NOMBRES[i]
		var precio := _texto(Rect2(34,30,80,30),16,ORO)
		precio.reparent(b,false)
		precio.text = "%d" % COSTES[i]
		b.draw.connect(dibujar_tienda.bind(b,Vector2(29,46),i))
	inicio = _boton(Rect2(761,640,175,70),"Iniciar oleada",Color("33714c"))
	inicio.pressed.connect(iniciar.emit)
	ficha = _texto(Rect2(16,544,332,76),14)
	ficha.add_theme_stylebox_override("normal",_estilo(TINTA,ORO))
	ficha.hide()
	actualizar("Prepara tus defensas")

func _pagina() -> Control:
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p

## Hay algo a medio colocar en el mapa.
func ocupada() -> bool:
	return seleccion >= 0 or escuadron != null

## Provisional: recuperar un escuadron caido cuesta la mitad que su campamento.
func precio_reponer(i: int) -> int:
	return COSTES[i] / 2

func precio_mejora(nivel_actual: int) -> int:
	return 60 * (nivel_actual + 1)

func _pintar(b: Button, elegido_ya: bool) -> void:
	b.modulate.a = 0.58 if b.disabled else 1.0
	b.add_theme_stylebox_override("normal",_estilo(Color("65452f") if elegido_ya else Color("44312b"),ORO if elegido_ya else Color("98684b")))

func _actualizar_edificio(cerrado: bool) -> void:
	var i := edificio.indice
	datos_edificio.text = "%s\nNivel %d de %d\n%d %s" % [NOMBRES[i],edificio.nivel,Edificio.NIVEL_MAX,edificio.escuadrones.size(),"escuadrón" if edificio.escuadrones.size() == 1 else "escuadrones"]
	var coste := edificio.coste_nivel()
	var tope := coste < 0
	boton_nivel.text = "Nivel máximo" if tope else "Subir a nivel %d\n+1 escuadrón\n%d monedas" % [edificio.nivel+1,coste]
	boton_nivel.disabled = cerrado or tope or dinero < coste
	_pintar(boton_nivel,false)
	for k in MEJORAS.size():
		var n: int = edificio.mejoras[k]
		var b := botones_mejora[k]
		tope = n >= Edificio.MEJORA_MAX
		b.text = "%s %d/%d\n%s\n%s" % [MEJORAS[k][0],n,Edificio.MEJORA_MAX,MEJORAS[k][1],"Al máximo" if tope else "%d mon." % precio_mejora(n)]
		b.disabled = cerrado or tope or dinero < precio_mejora(n)
		_pintar(b,false)

func _actualizar_unidades(cerrado: bool) -> void:
	for c in fila_unidades.get_children():
		fila_unidades.remove_child(c)
		c.queue_free()
	if bendiciones:
		for id in bendiciones.adquiridas:
			if id not in bendiciones.GRUPOS[2] or id in bendiciones.agotadas:
				continue
			var heroe := _boton(Rect2(0,0,146,66),bendiciones.CARTAS[id][0].split(",")[0] + "\nDesplegar")
			heroe.custom_minimum_size = Vector2(146,66)
			heroe.add_theme_color_override("font_color", ORO)
			heroe.disabled = cerrado
			heroe.pressed.connect(bendiciones.usar.bind(id))
			heroe.reparent(fila_unidades,false)
	if escuadrones.is_empty() and fila_unidades.get_child_count() == 0:
		var vacio := _texto(Rect2(0,0,600,70),15)
		vacio.custom_minimum_size = Vector2(600,70)
		vacio.text = "Aún no tienes escuadrones.\nConstruye un campamento en Poblado."
		vacio.reparent(fila_unidades,false)
	for e in escuadrones:
		if not is_instance_valid(e.campamento):
			continue
		var i := e.campamento.indice
		var b := _boton(Rect2(0,0,146,66),"")
		b.custom_minimum_size = Vector2(146,66)
		b.add_theme_font_size_override("font_size",13)
		b.add_theme_constant_override("icon_max_width",40)
		if Unidad.TIPOS[TIPOS[i]].has("tinte"):
			b.add_theme_color_override("icon_normal_color",Color(Unidad.TIPOS[TIPOS[i]].tinte))
		var estado := "En reserva\nDesplegar"
		if e.caido:
			estado = "Caído\nReponer: %d" % precio_reponer(i)
			b.add_theme_color_override("font_color",Color("ff8f7a"))
		_rotular_grupo(b,e,i,estado)
		e.ascenso.connect(_rotular_grupo.bind(b,e,i,estado))
		b.disabled = cerrado or e.caido and dinero < precio_reponer(i)
		_pintar(b,e == escuadron)
		b.pressed.connect(escuadron_elegido.emit.bind(e))
		b.reparent(fila_unidades,false)
		b.tree_exiting.connect(_desconectar_grupo.bind(b,e,i,estado), CONNECT_ONE_SHOT)

func _desconectar_grupo(b: Button, e: Escuadron, i: int, estado: String) -> void:
	e.ascenso.disconnect(_rotular_grupo.bind(b,e,i,estado))

func _rotular_grupo(b: Button, e: Escuadron, i: int, estado: String) -> void:
	b.icon = retratos[i * Escuadron.RANGOS.size() + e.rango()]
	if e.desplegado():
		estado = "%s\n%s" % [Escuadron.RANGOS[e.rango()], "En combate" if activa else "Mover"]
	b.text = "%s\n%s" % [NOMBRES[i], estado]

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
	var lado := 36 if lienzo is Button else 48
	var tam := Vector2.ONE * lado
	lienzo.draw_texture_rect(tiendas[i], Rect2(centro - tam / 2, tam), false)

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
	if edificio and not is_instance_valid(edificio):
		edificio = null
	var cerrado := activa or fin
	var pendientes := escuadrones.filter(func(e: Escuadron) -> bool: return not e.desplegado()).size()
	pestanas[2].text = "Bendiciones"
	pestanas[0].text = "Poblado"
	pestanas[1].text = "Unidades (%d)" % pendientes if pendientes else "Unidades"
	for i in 3:
		pestanas[i].disabled = fin or (activa and i != 2)
		_pintar(pestanas[i],i == pestana)
	pagina_construir.visible = pestana == 0 and not edificio
	pagina_edificio.visible = pestana == 0 and edificio
	pagina_unidades.visible = pestana == 1
	if edificio:
		_actualizar_edificio(cerrado)
	_actualizar_unidades(cerrado)
	if bendiciones:
		bendiciones.refrescar()
	inicio.disabled = activa or ocupada() or (bendiciones != null and bendiciones.apuntando != "")
	inicio.text = "Jugar otra vez" if fin else "En combate" if activa else "Iniciar oleada"
	luz.disabled = activa
	for i in tarjetas.size():
		var b := tarjetas[i]
		b.disabled = activa or fin or dinero < COSTES[i] or i in construidos
		_pintar(b,seleccion == i)

func inspeccionar(unidad: Unidad) -> void:
	ficha.hide()
	ficha.position.x = 612 if get_viewport().get_mouse_position().x < 480 else 16
	for i in tarjetas.size():
		if tarjetas[i].is_hovered():
			var d: Dictionary = Unidad.TIPOS[TIPOS[i]]
			var ayuda := "Saldo insuficiente" if dinero < COSTES[i] else "Selecciona para construir"
			if i in construidos:
				ayuda = "Pulsa el edificio para mejorarlo"
			ficha.text = "%s  ·  escuadrón de %d\n%d vida  ·  %d daño cada %s s\n%s" % [NOMBRES[i],CANTIDADES[i],d.vida,d.dano,d.pausa,"Construcción cerrada" if activa else ayuda]
			ficha.show()
			return
	if unidad:
		if get_viewport().get_mouse_position().x < 360:
			ficha.position.x = 612
		var i := TIPOS.find(unidad.tipo)
		var nombre: String = ["Guerrero con maza","Lancero","Lanzapiedras","Hechicero","Jinete de mamut"][i] if i >= 0 else unidad.tipo.capitalize()
		nombre = unidad.get_meta("nombre", nombre)
		var d := unidad.datos
		ficha.text = "%s  ·  %s\nVida %d / %d    Daño %d cada %s s\n%s" % [nombre,"Aliado" if d.aliado else "Enemigo",unidad.vida,d.vida,d.dano,d.pausa,"Alcance %d casillas" % d.alcance if d.has("alcance") else "Cuerpo a cuerpo"]
		if unidad.has_meta("heroe"):
			ficha.text = ficha.text.replace("Aliado", unidad.get_meta("heroe").progreso())
		if unidad.has_meta("escuadron"):
			var grupo: Escuadron = unidad.get_meta("escuadron")
			ficha.text = ficha.text.replace("Aliado", grupo.progreso())
		ficha.show()
