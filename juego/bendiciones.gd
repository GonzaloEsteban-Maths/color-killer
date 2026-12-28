extends Node2D
## Las cartas elegidas quedan en el historial incluso cuando se han consumido.
const HEROE := preload("res://juego/heroe.gd")
const GRUPOS := [
	["sangre","furia","sabiduria","caza","espiritu"],
	["meteoritos","rayo","lluvia","invierno","estampida"],
	["ruk","gorak","zara","uma","bruk"]
]
const TIPOS := ["TRIBU", "PODER", "HÉROE"]
const COLORES := ["72daa5","cca1ff","ffc465"]
const CARTAS := {
	"sangre": ["Sangre de mamut","Tus tropas ganan un 25 % de vida máxima."],
	"furia": ["Furia primitiva","Tus tropas infligen un 20 % más de daño."],
	"sabiduria": ["Sabiduría de los ancianos","Tus tropas ganan un 50 % más de experiencia."],
	"caza": ["Cazadores expertos","Gana un 30 % más de monedas por dinosaurio abatido."],
	"espiritu": ["Espíritu indomable","Los escuadrones eliminados conservan la mitad de su experiencia."],
	"meteoritos": ["Lluvia de meteoritos","Elige una zona. Tres meteoritos causan 100 de daño cada uno en un radio de 90."],
	"rayo": ["Ira del cielo","Elige un enemigo. Recibe 450 de daño. El rayo salta a dos cercanos por 200 cada uno."],
	"lluvia": ["Lluvia de vida","Cura a todas tus tropas y héroes un 50 % de su vida máxima."],
	"invierno": ["Invierno eterno","Congela a todos los enemigos durante 4 segundos."],
	"estampida": ["Estampida espiritual","Elige un sendero. Los mamuts recorren el camino e infligen 350 de daño por enemigo."],
	"ruk": ["Ruk, domador de lobos","Cabalga sobre un lobo, invoca a tres lobos y acelera los ataques de aliados cercanos."],
	"gorak": ["Gorak, rompehuesos","Guerrero de gran resistencia. Su golpe sísmico aturde a los enemigos cercanos."],
	"zara": ["Zara, hija del fuego","Ataca a distancia. Incendia a sus víctimas y crea círculos de fuego."],
	"uma": ["Uma, madre de la tribu","Cura aliados cercanos y recupera combatientes caídos. No resucita héroes."],
	"bruk": ["Bruk, jinete de dinosaurios","Su triceratops embiste y empuja a los enemigos. Recibe menos daño frontal."]
}
const AYUDA := {"meteoritos":"Elige una zona","rayo":"Elige un enemigo","estampida":"Elige un camino"}
var juego
var ui
var eleccion: ColorRect
var pagina: Control
var adquiridas: Array[String] = []
var agotadas: Array[String] = []
var opciones: Array[String] = []
var heroes := {}
var apuntando := ""
var efectos := []
var marchas := []
var ambiente := preload("res://juego/efectos_poder.gd").new()

func preparar(partida) -> void:
	juego = partida
	ui = juego.ui
	z_index = 5
	ambiente.position.y = ui.MAPA_ARRIBA
	ambiente.size = Vector2(960,ui.MAPA_ABAJO-ui.MAPA_ARRIBA)
	ui.add_child(ambiente)
	pagina = ui._pagina()
	eleccion = ColorRect.new()
	eleccion.size = Vector2(960,720)
	eleccion.color = Color("110f1ce6")
	ui.add_child(eleccion)
	eleccion.hide()

func tiene(id: String) -> bool:
	return id in adquiridas

func _vaciar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()

func _rotulo(padre: Control, rect: Rect2, texto: String, tam: int, color: Color) -> void:
	var rotulo: Label = ui._texto(rect,tam,color)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if padre is Button and tam >= 16:
		rotulo.add_theme_font_override("font", LETRA_RUPESTRE)
	if padre.get_parent() == eleccion:
		rotulo.add_theme_constant_override("line_spacing", -2)
	rotulo.text = texto
	rotulo.reparent(padre,false)

func ofrecer(ronda: int) -> void:
	_vaciar(eleccion)
	opciones.clear()
	# Con el modo desarrollador se pueden tener ya todas.
	if GRUPOS.any(func(grupo: Array) -> bool: return grupo.all(tiene)):
		return
	eleccion.show()
	_rotulo(eleccion,Rect2(0,95,960,34),"OLEADA %d SUPERADA" % ronda,16,ui.ORO)
	_rotulo(eleccion,Rect2(0,132,960,55),"Elige una bendición ancestral",31,ui.CREMA)
	for i in 3:
		var disponibles: Array = GRUPOS[i].duplicate()
		for previa in adquiridas:
			disponibles.erase(previa)
		var id: String = disponibles.pick_random()
		opciones.append(id)
		var color := Color(PIGMENTOS[i])
		var b: Button = ui._boton(Rect2(54+290*i,219,272,354),"")
		for estado in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		b.reparent(eleccion,false)
		b.pressed.connect(elegir.bind(id))
		b.draw.connect(_papiro.bind(b,id,i))
		_rotulo(b,Rect2(56,24,160,28),TIPOS[i],16,color)
		_rotulo(b,Rect2(18,135,236,50),CARTAS[id][0],17,TINTA)
		_rotulo(b,Rect2(20,185,232,68),CARTAS[id][1],14,TINTA)
		_rotulo(b,Rect2(52,253,168,24),["Toda la partida","Un uso en combate","Una vida · En reserva"][i],13,color)
		_rotulo(b,Rect2(53,282,166,40),"ELEGIR",16,Color("fff0c2"))

const PIGMENTOS := ["285448", "59374d", "913b21"]
const TINTA := Color("371e16")
const LETRA_RUPESTRE := preload("res://disenos/menu/letra/FingerPaint-Regular.ttf")

func _papiro(b: Button, id: String, tipo: int) -> void:
	var pigmento := Color(PIGMENTOS[tipo])
	var activo := b.is_hovered() or b.button_pressed
	var borde := Color("ffcb65") if activo else Color("754222")
	var azar := RandomNumberGenerator.new()
	azar.seed = 246 + tipo
	# Dos bordes desgastados y fibras de tinta diluida.
	var hoja := PackedVector2Array()
	for y in range(10, 345, 6):
		hoja.append(Vector2(7 + azar.randf_range(-3,3), y))
	for y in range(344, 9, -6):
		hoja.append(Vector2(265 + azar.randf_range(-3,3), y))
	b.draw_colored_polygon(hoja, Color("ffe4a7") if activo else Color("edc886"))
	hoja.append(hoja[0])
	b.draw_polyline(hoja, borde, 3)
	for i in 180:
		var p := Vector2(azar.randf_range(12,245), azar.randf_range(15,337))
		b.draw_line(p, p + Vector2(azar.randf_range(2,18), 0.6), Color("81320818"))
	for lado: int in [-1,1]:
		var x := 136 + lado * 120
		b.draw_line(Vector2(x,15), Vector2(x,338), Color("86411a55"), 2)
		for j in 3:
			var p := Vector2(136 + lado * (76 + j * 13), 38)
			b.draw_colored_polygon([p + Vector2(-5,-4),p + Vector2(0,4),p + Vector2(5,-4)], pigmento)
		# Manos de ocre a ambos lados del retrato.
		b.draw_set_transform(Vector2(136 + lado * 80, 104), lado * 0.32, Vector2(lado,1))
		var ocre := Color("a04227bc")
		b.draw_circle(Vector2.ZERO, 9, ocre)
		for j in 4:
			var dedo := Vector2(j * 5 - 7, -5)
			b.draw_line(dedo, dedo + Vector2(j - 2, [-12,-17,-19,-14][j]), ocre, 3.5)
		b.draw_line(Vector2(-6,2), Vector2(-16,-7), ocre, 5)
		b.draw_set_transform(Vector2.ZERO)
	# Rollos de papiro con luz sobre el pliegue y extremos en espiral.
	for y in [10,344]:
		b.draw_line(Vector2(8,y), Vector2(264,y), borde, 18)
		b.draw_line(Vector2(8,y), Vector2(264,y), Color("bd793e"), 14)
		b.draw_line(Vector2(8,y-2), Vector2(264,y-2), Color("f5cb81"), 8)
		b.draw_line(Vector2(8,y-4), Vector2(264,y-4), Color("ffe5a7"), 2)
		for x in [9,263]:
			b.draw_circle(Vector2(x,y), 9, borde)
			b.draw_circle(Vector2(x,y), 6, Color("ebae61"))
			b.draw_circle(Vector2(x,y), 3, Color("753e21"))
	var centro := Vector2(136,95)
	b.draw_rect(Rect2(99,58,74,74), pigmento)
	b.draw_rect(Rect2(102,61,68,68), Color("ffdc91"))
	ui.pintar_carta(b,id,Rect2(104,63,64,64))
	b.draw_rect(Rect2(104,63,64,64), TINTA, false, 2)
	var boton := Rect2(53,282,166,40)
	b.draw_rect(boton, pigmento.lightened(0.13) if activo else pigmento)
	b.draw_rect(boton.grow(-3), Color("ffdf98"), false, 1)
	for x in [72,200]:
		b.draw_circle(Vector2(x,302), 3, Color("ffe3a2"))

func elegir(id: String) -> void:
	if not eleccion.visible or not id in opciones:
		return
	adquiridas.append(id)
	Sonidos.sonar(get_tree(), "bendicion")
	eleccion.hide()
	juego._colocar_aliados()
	ui.pestana = 2
	ui.actualizar(CARTAS[id][0])

func refrescar() -> void:
	pagina.visible = ui.pestana == 2
	if not pagina.visible:
		return
	_vaciar(pagina)
	var visibles := adquiridas.filter(func(id): return id not in GRUPOS[1] or id not in agotadas)
	if visibles.is_empty():
		_rotulo(pagina,Rect2(ui.REJILLA,Vector2(ui.ANCHO,ui.ALTO)),"No quedan bendiciones disponibles" if not adquiridas.is_empty() else "Bendiciones ancestrales\nElige una carta al superar las oleadas 5 y 10.",14,ui.CREMA)
		pagina.get_child(0).add_theme_stylebox_override("normal",ui._estilo(ui.TINTA,Color("4a382f")))
	for i in visibles.size():
		var id: String = visibles[i]
		var poder := id in GRUPOS[1]
		var heroe := id in GRUPOS[2]
		var usado := id in agotadas
		var estado := "Activa toda la partida"
		var disponible := false
		if poder:
			estado = "Usar en combate" if not ui.activa else "Usar una vez"
			disponible = ui.activa
		if heroe:
			estado = "Desplegar" if not ui.activa else "En reserva"
			disponible = not ui.activa
		if usado:
			estado = "En el mapa" if heroes.has(id) else "Ha caído"
		if apuntando == id:
			estado = "Cancelar"
		# En modo desarrollador puede haber hasta quince cartas.
		var compacta := visibles.size() > 2
		var x := 239*i if visibles.size()==2 else 119
		var sitio := Rect2(ui.REJILLA + Vector2(x,0),Vector2(231,ui.ALTO))
		if compacta:
			sitio = ui._casilla(i % ui.COLUMNAS, i / ui.COLUMNAS)
		var b: Button = ui._boton(sitio,"")
		var tono := Color(COLORES[2 if heroe else 1 if poder else 0])
		if compacta:
			b.icon = ui.icono_carta(id)
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_theme_color_override("icon_disabled_color",Color(1,1,1,0.5 if usado else 1.0))
			b.tooltip_text = CARTAS[id][0] + "\n" + estado
			ui._marcar(b,apuntando == id)
		else:
			_rotulo(b,Rect2(4,59,223,24),CARTAS[id][0],14,ui.CREMA)
			_rotulo(b,Rect2(4,85,223,26),estado,14,tono)
			b.draw.connect(_pintar_bendicion.bind(b,id,usado))
		b.add_theme_stylebox_override("disabled",ui._estilo(Color("32272a"),tono.darkened(0.35)))
		b.set_meta("carta",id)
		b.disabled = ui.fin or usado or not disponible
		b.pressed.connect(usar.bind(id))
		b.reparent(pagina,false)

func _pintar_bendicion(b: Button, id: String, usado: bool) -> void:
	ui._pintar_icono(b,ui.numero_icono(id),Rect2(90,6,50,50),Color(1,1,1,0.5 if usado else 1.0))

func usar(id: String) -> void:
	if ui.fin or eleccion.visible or not tiene(id) or id in agotadas:
		return
	if apuntando == id:
		juego._cancelar()
		return
	if id in GRUPOS[2] and not ui.activa:
		ui.escuadron = null
		apuntando = id
		ui.actualizar("Coloca al héroe · Esc cancela")
	elif id in GRUPOS[1] and ui.activa:
		apuntando = id
		if AYUDA.has(id):
			ui.actualizar(AYUDA[id] + " · Esc cancela")
		else:
			aplicar(Vector2.ZERO)

func aplicar(p: Vector2) -> void:
	var id := apuntando
	if id.is_empty() or not juego.dentro_del_mapa(p):
		return
	var enemigos := get_tree().get_nodes_in_group("enemigos")
	if id in GRUPOS[2]:
		var radio := 20.0
		if juego._en_claro(p,radio) or not juego.dentro_del_mapa(p, radio):
			ui.aviso.text = "Busca espacio fuera del claro"
			return
		for u in juego._unidades.get_children():
			if u.position.distance_to(p) < radio + u.datos.radio:
				ui.aviso.text = "Elige un espacio libre"
				return
		var grupo := Escuadron.new(null)
		grupo.puesto = p
		heroes[id] = grupo
		_crear_heroe(id)
		Sonidos.sonar(get_tree(), "heroe_llega")
	elif not ui.activa:
		return
	elif id == "lluvia":
		for u in get_tree().get_nodes_in_group("aliados"):
			if not u is Edificio:
				u.vida = minf(u.datos.vida,u.vida + u.datos.vida * 0.5)
				efectos.append([u.position,Color("66ffba"),28,0.9,"cura"])
	elif id == "invierno":
		for u in enemigos:
			u.congelar(4.0)
	elif id == "rayo":
		var blanco := _objetivo(p,enemigos)
		if not blanco:
			return
		var origen: Vector2 = juego._visto(blanco.position) + Vector2(45,-580)
		for i in 3:
			var arco := PackedVector2Array([origen])
			var fin: Vector2 = juego._visto(blanco.position)
			for k in range(1,12):
				arco.append(origen.lerp(fin,k/12.0)+Vector2(randf_range(-11,11),randf_range(-7,7)))
			arco.append(fin)
			efectos.append([blanco.position,Color("e1ccff"),32,0.55,"rayo",arco])
			origen = fin
			enemigos.erase(blanco)
			blanco.recibir_dano(450 if i==0 else 200)
			blanco = _objetivo(blanco.position,enemigos,140)
			if not blanco:
				break
	elif id == "meteoritos":
		for i in 3:
			efectos.append([p,Color("ff942e"),90,0.7+i*0.32,"meteorito",Vector2(150-i*135,-350)])
	elif id == "estampida":
		var indice := _ruta(p)
		if indice < 0:
			return
		var recorrido := Curve2D.new()
		var puntos: Array = juego.rutas[indice].duplicate()
		puntos.reverse()
		for punto in puntos:
			recorrido.add_point(punto)
		marchas.append({"curva":recorrido,"avance":0.0,"golpeados":{},"ruta":indice})
	if id in GRUPOS[1]:
		ambiente.activar(id)
	agotadas.append(id)
	apuntando = ""
	ui.actualizar("Bendición utilizada")

func _objetivo(p: Vector2, lista: Array, margen := 8.0) -> Unidad:
	var mejor: Unidad
	for u in lista:
		if p.distance_to(u.position) <= u.datos.radio + margen and (not mejor or p.distance_to(u.position) < p.distance_to(mejor.position)):
			mejor = u
	return mejor

func _ruta(p: Vector2) -> int:
	var distancia := 24.0
	var indice := -1
	for i in juego.rutas.size():
		var puntos: Array = juego.rutas[i]
		for k in range(1,puntos.size()):
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,puntos[k-1],puntos[k]))
			if d < distancia:
				distancia = d
				indice = i
	return indice

func bonificar(u: Unidad) -> void:
	bonificar_datos(u.datos)
	u.vida = u.datos.vida

func bonificar_datos(d: Dictionary) -> void:
	if tiene("sangre"):
		d.vida = roundi(d.vida * 1.25)
	if tiene("furia"):
		d.dano = roundi(d.dano * 1.2)
	d.sabiduria = tiene("sabiduria")

func recrear_heroes() -> void:
	for id in heroes:
		_crear_heroe(id)

func _crear_heroe(id: String) -> void:
	var u := HEROE.new()
	u.preparar(id,heroes[id],self)
	u.set_meta("nombre",CARTAS[id][0].split(",")[0])
	u.set_meta("retrato",ui.fila_heroe(id))
	u.caida.connect(_caer.bind(id))
	juego._unidades.add_child(u)
	u.aplicar_rango()
	u.ascendida.connect(juego.celebrar.bind(u))

func _caer(_tipo: String,id: String) -> void:
	heroes.erase(id)
	Sonidos.sonar(get_tree(), "heroe_muere")
	refrescar()

func finalizar() -> void:
	apuntando = ""
	efectos.clear()
	marchas.clear()
	queue_redraw()

func destello(p: Vector2,color: Color,radio: float) -> void:
	efectos.append([p,color,radio,0.5,"onda"])

func _process(delta: float) -> void:
	queue_redraw()
	if eleccion.visible:
		for b in eleccion.find_children("*","Button",false,false):
			b.queue_redraw()
	for efecto in efectos.duplicate():
		efecto[3] -= delta
		if efecto[4] == "meteorito" and efecto[3] <= 0.3:
			efecto[4] = "impacto"
			ambiente.impacto()
			for u in get_tree().get_nodes_in_group("enemigos"):
				if u.position.distance_to(efecto[0]) <= 90:
					u.recibir_dano(100)
		if efecto[3] <= 0:
			efectos.erase(efecto)
	for m in marchas.duplicate():
		var paso := floori(m.avance/65.0)
		m.avance += delta * 215
		if floori(m.avance/65.0) != paso:
			ambiente.pisada()
		var p: Vector2 = m.curva.sample_baked(m.avance)
		for u in get_tree().get_nodes_in_group("enemigos"):
			var clave: int = u.get_instance_id()
			if u.get_meta("ruta",-1) == m.ruta and not m.golpeados.has(clave) and u.position.distance_to(p) < 70:
				m.golpeados[clave] = true
				u.recibir_dano(350)
		if m.avance >= m.curva.get_baked_length():
			marchas.erase(m)

func _draw() -> void:
	var p := get_global_mouse_position()
	if apuntando == "estampida":
		var ruta := _ruta(juego._punto_raton())
		for i in juego.rutas.size():
			draw_polyline(PackedVector2Array(juego.rutas[i].map(juego._visto)),Color("ffdf80cc") if i == ruta else Color("c29eff70"),7)
	elif apuntando != "":
		var radio := 90 if apuntando == "meteoritos" else 20
		draw_circle(p,radio,Color("d9a5ff38"))
		draw_circle(p,radio,Color("fff3a4"),false,2)
	for e in efectos:
		var centro: Vector2 = juego._visto(e[0])
		var color: Color = e[1]
		if e[4] == "rayo":
			var brillo := clampf(e[3]*3,0,1)
			draw_polyline(e[5],Color("9d75ff",0.45*brillo),10)
			draw_polyline(e[5],Color("fbf6ff",brillo),3)
			draw_circle(centro,20*brillo,Color("e4ddff",0.55*brillo))
		elif e[4] == "meteorito":
			var bola: Vector2 = centro + e[5] * (e[3]-0.3)
			for k in range(8,-1,-1):
				draw_circle(bola+e[5]*k*0.022,13-k,Color(color,0.9-k*0.1))
			draw_circle(bola,9,Color("fff099"))
		elif e[4] == "impacto":
			var avance := clampf(1.0-e[3]/0.3,0,1)
			draw_circle(centro,90*avance,Color("ffce66",1.0-avance),5)
			for k in 20:
				var chispa := Vector2.from_angle(k*TAU/20)*(48+k%4*14)
				draw_line(centro+chispa*avance,centro+chispa*avance*0.73,Color("ffda75",1.0-avance),3)
		elif e[4] == "cura":
			var cruz := centro - Vector2(0,12+(0.9-e[3])*32)
			var verde := Color("a4ffbc",minf(1,e[3]*3))
			draw_rect(Rect2(cruz-Vector2(7,2),Vector2(14,4)),verde)
			draw_rect(Rect2(cruz-Vector2(2,7),Vector2(4,14)),verde)
			draw_circle(centro,28,Color(color,e[3]*0.22))
			continue
		draw_circle(centro,e[2],Color(color,0.16))
		draw_circle(centro,e[2],color,false,2)
	for m in marchas:
		var pos: Vector2 = juego._visto(m.curva.sample_baked(m.avance))
		for k in range(1,12):
			var huella: Vector2 = juego._visto(m.curva.sample_baked(maxf(0,m.avance-k*8)))
			for lado in [-1,1]:
				draw_circle(huella+Vector2(sin(k*3.7)*7,lado*(12+k)),4+k,Color("cba3ff",0.28-k*0.022))
		var giro := pos.angle_to_point(juego._visto(m.curva.sample_baked(m.avance+5)))
		var textura: Texture2D = preload("res://disenos/unidades/jinete_mamut_1.png")
		var lado := textura.get_height()/4.0
		for i in [-1,0,1]:
			draw_set_transform(pos+Vector2(-abs(i)*26,i*36).rotated(giro),giro)
			draw_texture_rect_region(textura,Rect2(-36,-36,72,72),Rect2((int(m.avance/12)%6)*lado,0,lado,lado),Color("c4aeffbd"))
		draw_set_transform(Vector2.ZERO)
