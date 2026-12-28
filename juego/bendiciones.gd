extends Node2D
## Las cartas elegidas quedan en el historial incluso cuando se han consumido.
const HEROE := preload("res://juego/heroe.gd")
const GRUPOS := [
	["sangre","furia","sabiduria","caza","espiritu"],
	["meteoritos","rayo","lluvia","invierno","estampida"],
	["ruk","gorak","zara","uma","bruk"]
]
const TIPOS := ["TRIBU", "PODER", "HÉROE"]
## Los mismos colores que las manchas de sus pinturas.
const COLORES := ["e2b95c","f0906c","ddd0a4"]
const CARTAS := {
	"sangre": ["Sangre de mamut","Tus tropas ganan un 25 % de vida máxima."],
	"furia": ["Furia primitiva","Tus tropas infligen un 20 % más de daño."],
	"sabiduria": ["Sabiduría de los ancianos","Tus tropas ganan un 50 % más de experiencia."],
	"caza": ["Cazadores expertos","Gana un 30 % más de carne al superar oleadas."],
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
const PINTURAS := preload("res://disenos/pinturas/bendiciones.png")
## Cada pintura, en su dibujo.
const LADO := 104
## Las tres losas de piedra donde se ofrecen. Cada una tiene su forma y, en la fila de abajo, la misma senalada con ocre.
const PLAQUETAS := preload("res://disenos/pinturas/plaquetas.png")
const PLAQUETA := Vector2(168, 216)
const ENTRE_PLAQUETAS := 28.0
## Lo que ocupa el titulo encima de ellas.
const ALTO_CARTEL := 118.0
## Sobre la piedra clara se escribe con carbon y con los pigmentos mas oscuros.
const CARBON := Color("241815")
const PIGMENTOS := ["6b4308", "7c1f14", "3f3a34"]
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
	ui.add_child(ambiente)
	ui.move_child(ambiente, 0)
	pagina = ui._pagina()
	eleccion = ColorRect.new()
	# El poblado se sigue viendo detras, solo un poco mas oscuro.
	eleccion.color = Color(Piezas.TINTA, 0.42)
	ui.add_child(eleccion)
	eleccion.hide()
	get_viewport().size_changed.connect(_recolocar)
	_recolocar()

## La eleccion ocupa toda la pantalla, con las plaquetas en el centro, y el clima, solo el mapa.
func _recolocar() -> void:
	var franja: Rect2 = ui.franja()
	ambiente.position = franja.position
	ambiente.size = franja.size
	eleccion.size = ui.pantalla()
	for hijo: Control in eleccion.get_children():
		hijo.position = Pantalla.centrar(eleccion, hijo.size)

func tiene(id: String) -> bool:
	return id in adquiridas

func _vaciar(nodo: Node) -> void:
	for hijo in nodo.get_children():
		nodo.remove_child(hijo)
		hijo.queue_free()

func _rotulo(padre: Control, rect: Rect2, texto: String, tam: int, color: Color, letra: Font = null) -> Label:
	var rotulo := Piezas.texto(padre, rect, tam, color, HORIZONTAL_ALIGNMENT_CENTER, letra)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.text = texto
	return rotulo

## Donde esta la pintura de una carta en bendiciones.png.
func pintura(id: String) -> Rect2:
	for fila in GRUPOS.size():
		var n: int = GRUPOS[fila].find(id)
		if n >= 0:
			return Rect2(n * LADO, fila * LADO, LADO, LADO)
	return Rect2()

func ofrecer(ronda: int) -> void:
	_vaciar(eleccion)
	opciones.clear()
	# Con el modo desarrollador se pueden tener ya todas.
	if GRUPOS.any(func(grupo: Array) -> bool: return grupo.all(tiene)):
		return
	var mesa := _mesa()
	Piezas.panel(mesa, Rect2(mesa.size.x / 2 - 330, 0, 660, 112), "piel")
	_rotulo(mesa,Rect2(0,17,mesa.size.x,26),"Oleada %d superada" % ronda,19,ui.ORO,Piezas.TITULOS)
	_rotulo(mesa,Rect2(0,42,mesa.size.x,46),"Elige una bendición ancestral",34,ui.CREMA,Piezas.TITULOS)
	for i in 3:
		var disponibles: Array = GRUPOS[i].duplicate()
		for previa in adquiridas:
			disponibles.erase(previa)
		var id: String = disponibles.pick_random()
		opciones.append(id)
		_plaqueta(mesa, i, id)
	_recolocar()
	eleccion.show()


## Donde se ponen el titulo y las tres losas: siempre en el centro de la pantalla.
func _mesa() -> Control:
	var c := Control.new()
	c.size = Vector2(PLAQUETA.x * 6 + ENTRE_PLAQUETAS * 2, ALTO_CARTEL + PLAQUETA.y * 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eleccion.add_child(c)
	return c


## Una losa con su pintura y su texto. El boton no se mueve: lo que se levanta al apuntar es la piedra.
func _plaqueta(mesa: Control, i: int, id: String) -> void:
	var mide := PLAQUETA * 2
	var b := Button.new()
	b.position = Vector2(i * (mide.x + ENTRE_PLAQUETAS), ALTO_CARTEL)
	b.size = mide
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for estado in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	mesa.add_child(b)
	b.pressed.connect(elegir.bind(id))
	var piedra := _dibujo(b, PLAQUETAS, Rect2(Vector2(i * PLAQUETA.x, 0), PLAQUETA), Vector2(0, 46))
	_dibujo(piedra, PINTURAS, pintura(id), Vector2((mide.x - LADO * 2) / 2, 18))
	_grabado(piedra,Rect2(20,224,mide.x - 40,24),["Para toda la tribu","Un poder, un solo uso","Un héroe, una sola vida"][i],17,Color(PIGMENTOS[i]))
	var nombre := _grabado(piedra,Rect2(20,246,mide.x - 40,62),CARTAS[id][0],24,CARBON,Piezas.TITULOS)
	nombre.add_theme_constant_override("line_spacing", -10)
	_grabado(piedra,Rect2(32,316,mide.x - 64,80),CARTAS[id][1],17,CARBON).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# Llegan una detras de otra.
	piedra.modulate.a = 0
	var llega := piedra.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	llega.tween_interval(0.01 + i * 0.09)
	llega.tween_property(piedra, "position:y", 0.0, 0.28)
	llega.parallel().tween_property(piedra, "modulate:a", 1.0, 0.12)
	# La que se senala se levanta y sale con el borde repasado en ocre.
	var senalar := func(si: bool) -> void:
		llega.kill()
		piedra.modulate.a = 1
		piedra.position.y = -8 if si else 0
		piedra.texture.region.position.y = PLAQUETA.y if si else 0.0
	b.mouse_entered.connect(senalar.bind(true))
	b.mouse_exited.connect(senalar.bind(false))


func _dibujo(padre: Control, hoja: Texture2D, trozo: Rect2, donde: Vector2) -> TextureRect:
	var d := TextureRect.new()
	d.texture = AtlasTexture.new()
	d.texture.atlas = hoja
	d.texture.region = trozo
	d.stretch_mode = TextureRect.STRETCH_SCALE
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.position = donde
	d.size = trozo.size * 2
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(d)
	return d


## Un texto sobre la piedra: oscuro y sin borde.
func _grabado(padre: Control, rect: Rect2, texto: String, tam: int, color: Color, letra: Font = null) -> Label:
	var t := _rotulo(padre, rect, texto, tam, color, letra)
	t.add_theme_constant_override("outline_size", 0)
	return t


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
		_rotulo(pagina,Rect2(ui.REJILLA,Vector2(ui.ANCHO,ui.ALTO)),"No quedan bendiciones disponibles" if not adquiridas.is_empty() else "Bendiciones ancestrales\nElige una plaqueta al superar las oleadas 5 y 10.",17,ui.CREMA)
		pagina.get_child(0).add_theme_stylebox_override("normal", Piezas.estilo("hueco"))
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
		var x := 316*i if visibles.size()==2 else 158
		var sitio := Rect2(ui.REJILLA + Vector2(x,0),Vector2(312,ui.ALTO))
		if compacta:
			sitio = ui._casilla(i % ui.COLUMNAS, i / ui.COLUMNAS)
		var b: Button = ui._boton(sitio,"")
		var tono := Color(COLORES[2 if heroe else 1 if poder else 0])
		if compacta:
			b.draw.connect(func() -> void: ui._pintar_mini(b,ui.numero_icono(id),Vector2(40,2),Color(1,1,1,0.5 if usado else 1.0)))
			b.tooltip_text = CARTAS[id][0] + "\n" + estado
			ui._marcar(b,apuntando == id)
		else:
			_rotulo(b,Rect2(122,18,182,62),CARTAS[id][0],17,ui.CREMA,Piezas.TITULOS)
			_rotulo(b,Rect2(122,80,182,44),estado,15,tono)
			b.draw.connect(_pintar_bendicion.bind(b,id,usado))
		b.set_meta("carta",id)
		b.disabled = ui.fin or usado or not disponible
		b.pressed.connect(usar.bind(id))
		b.reparent(pagina,false)

func _pintar_bendicion(b: Button, id: String, usado: bool) -> void:
	ui.pintar_carta(b,id,Rect2(12,20,104,104))
	if usado:
		b.draw_rect(Rect2(12,20,104,104),Color("17131ab0"))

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
		grupo.heroe = id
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
			_danar(blanco,450 if i==0 else 200)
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

func _danar(u: Unidad, cuanto: int) -> void:
	Relato.pego("poderes",mini(cuanto,maxi(0,int(u.vida))))
	u.recibir_dano(cuanto)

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
	u.rotation = heroes[id].giro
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
	for efecto in efectos.duplicate():
		efecto[3] -= delta
		if efecto[4] == "meteorito" and efecto[3] <= 0.3:
			efecto[4] = "impacto"
			ambiente.impacto()
			for u in get_tree().get_nodes_in_group("enemigos"):
				if u.position.distance_to(efecto[0]) <= 90:
					_danar(u,100)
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
				_danar(u,350)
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
