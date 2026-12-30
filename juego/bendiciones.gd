extends Node2D
## Las cartas de bendicion: al superar la oleada 3, una tropa; la 6, un heroe, y la 9, un poder.
## Las cartas elegidas quedan en el historial incluso cuando se han consumido.
const HEROE := preload("res://juego/heroe.gd")
## Las de tribu (la primera fila) estan deshabilitadas: no se ofrecen nunca.
const GRUPOS := [
	["sangre","furia","sabiduria","caza","espiritu"],
	["meteoritos","rayo","lluvia","invierno","estampida"],
	["ruk","gorak","zara","uma","bruk"],
	["hechicero","mamut","guardian","jinete"]
]
## Oleada superada -> el grupo de cartas que se ofrece.
const RONDAS := {3: 3, 6: 2, 9: 1}
const PREGUNTAS := ["Elige una bendición", "Elige un poder", "Elige a un héroe", "Desbloquea una tropa"]
const CLASES := ["Tribu · Permanente", "Poder · Una vez por oleada", "Héroe · Una sola vida", "Tropa · Toda la partida"]
## La primera tropa bloqueada, en el orden de ui.TIPOS. Las demas van detras, como en su grupo.
const PRIMERA_TROPA := 3
## Los mismos colores que las manchas de sus pinturas.
const COLORES := ["e2b95c","f0906c","ddd0a4","9fc4ea"]
const CARTAS := {
	"sangre": ["Sangre de mamut","Tus tropas ganan un 15 % de vida máxima."],
	"furia": ["Furia primitiva","Tus tropas infligen un 12 % más de daño."],
	"sabiduria": ["Sabiduría de los ancianos","Tus tropas ganan un 25 % más de experiencia."],
	"caza": ["Cazadores expertos","Gana un 15 % más de carne al superar oleadas."],
	"espiritu": ["Espíritu indomable","Los escuadrones eliminados conservan el 25 % de su experiencia."],
	"meteoritos": ["Lluvia de meteoritos","Elige una zona. Tres meteoritos causan 70 de daño cada uno en un radio de 90."],
	"rayo": ["Ira del cielo","Elige un enemigo. Recibe 300 de daño. El rayo salta a dos cercanos por 125 cada uno."],
	"lluvia": ["Lluvia de vida","Cura a todas tus tropas y héroes un 30 % de su vida máxima."],
	"invierno": ["Invierno eterno","Congela a todos los enemigos durante 2,5 segundos."],
	"estampida": ["Estampida espiritual","Elige un sendero. Los mamuts recorren el camino e infligen 225 de daño por enemigo."],
	"ruk": ["Ruk, domador de lobos","Cabalga sobre un lobo, invoca a tres lobos y acelera los ataques de aliados cercanos."],
	"gorak": ["Gorak, rompehuesos","Guerrero de gran resistencia. Su golpe sísmico aturde a los enemigos cercanos."],
	"zara": ["Zara, hija del fuego","Ataca a distancia. Incendia a sus víctimas y crea círculos de fuego."],
	"uma": ["Uma, madre de la tribu","Cura aliados cercanos y recupera combatientes caídos. No resucita héroes."],
	"bruk": ["Bruk, jinete de dinosaurios","Su triceratops embiste y empuja a los enemigos. Recibe menos daño frontal."],
	"hechicero": ["Hechiceros","Curan a las tropas heridas. Permite construir su choza, por 120 huesos."],
	"mamut": ["Jinetes de mamut","Aguantan muchísimo y frenan a varios enemigos. Permite construir su choza, por 160 huesos."],
	"guardian": ["Guardianes de Hueso","Quietos, su escudo para la mitad del daño de frente. Permite construir su choza, por 120 huesos."],
	"jinete": ["Jinetes de raptor","Muy rápidos, con lanza. Permite construir su choza, por 60 huesos."]
}
const AYUDA := {"meteoritos":"Elige una zona","rayo":"Elige un enemigo","estampida":"Elige un camino"}
var juego
var ui
const PINTURAS := preload("res://disenos/pinturas/bendiciones.png")
## Cada pintura, en su dibujo.
const LADO := 104
var eleccion: ColorRect
## La bolita de piedra de encima del minimapa, y lo que se despliega al pulsarla.
var bola: Button
var desplegable: Panel
const LADO_BOLA := 56.0
const FILA := Vector2(248, 48)
const FILAS := 6      # en modo desarrollador puede haber mas cartas: siguen en otra columna
var adquiridas: Array[String] = []
## Los poderes ya usados en esta oleada y los heroes que ya han venido.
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
	desplegable = Piezas.panel(ui, Rect2())
	desplegable.mouse_filter = Control.MOUSE_FILTER_STOP
	desplegable.hide()
	bola = Piezas.boton(ui, Rect2(0, 0, LADO_BOLA, LADO_BOLA), "", "bola")
	bola.pressed.connect(func() -> void: desplegar(not desplegable.visible))
	ui.islas.append_array([bola, desplegable] as Array[Control])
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
	bola.position = ui.sitio_minimapa() - Vector2(ui.MARCO, ui.MARCO + LADO_BOLA + 4)
	desplegable.position = bola.position - Vector2(0, desplegable.size.y + 2)

func tiene(id: String) -> bool:
	return id in adquiridas

## Si una tropa (por su numero en ui.TIPOS) aun no se puede construir.
func bloqueada(i: int) -> bool:
	return i >= PRIMERA_TROPA and not tiene(GRUPOS[3][i - PRIMERA_TROPA])

## Si aun no se ha elegido la carta de tropa.
func falta_tropa() -> bool:
	return not adquiridas.any(func(id: String) -> bool: return id in GRUPOS[3])

## Sin pasar por la carta: para el panel de desarrollo y las pruebas.
func desbloquear(i: int) -> void:
	if bloqueada(i):
		adquiridas.append(GRUPOS[3][i - PRIMERA_TROPA])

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
	var grupo: int = RONDAS[ronda]
	opciones.assign(GRUPOS[grupo].filter(func(id: String) -> bool: return not tiene(id)))
	if opciones.is_empty():
		return
	var mesa := Control.new()
	mesa.size = Vector2(1200, 628)
	mesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eleccion.add_child(mesa)
	Piezas.panel(mesa, Rect2(270, 0, 660, 88), "piel")
	_rotulo(mesa, Rect2(270, 10, 660, 26), "Oleada %d superada" % ronda, 18, ui.ORO, Piezas.TITULOS)
	_rotulo(mesa, Rect2(270, 34, 660, 42), PREGUNTAS[grupo], 30, ui.CREMA, Piezas.TITULOS)
	for i in opciones.size():
		_plaqueta(mesa, i, opciones[i])
	_recolocar()
	eleccion.show()


func _plaqueta(mesa: Control, i: int, id: String) -> void:
	# Dos filas centradas: cuatro son dos y dos, y cinco, tres y dos.
	var arriba := ceili(opciones.size() / 2.0) if opciones.size() > 3 else opciones.size()
	var en_fila := arriba if i < arriba else opciones.size() - arriba
	var sitio := Vector2(604 - 200 * en_fila + 400 * (i if i < arriba else i - arriba), 96 + 270 * int(i >= arriba))
	var b := Piezas.boton(mesa, Rect2(sitio, Vector2(392, 262)), "")
	b.pressed.connect(elegir.bind(id))
	_rotulo(b, Rect2(12, 12, 368, 38), CARTAS[id][0], 20, ui.CREMA, Piezas.TITULOS)
	_dibujo(b, PINTURAS, pintura(id), Vector2(0, 48))
	_rotulo(b, Rect2(202, 52, 174, 42), CLASES[grupo_de(id)], 16, ui.ORO)
	_rotulo(b, Rect2(202, 94, 174, 150), CARTAS[id][1], 17, ui.CREMA)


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


## En que fila de GRUPOS esta una carta.
func grupo_de(id: String) -> int:
	for n in GRUPOS.size():
		if id in GRUPOS[n]:
			return n
	return -1


## El heroe elegido sale de la hoguera, gratis, y va al punto de reunion como cualquier tropa.
func llamar(id: String) -> void:
	if ui.activa or ui.fin or id not in GRUPOS[2] or id in agotadas:
		return
	var grupo := Escuadron.new(null)
	grupo.heroe = id
	heroes[id] = grupo
	if not juego._presentar(grupo):
		juego._salir(grupo, juego._frente())      # sin hueco libre, se aprieta con las demas: la carta no se pierde
	agotadas.append(id)
	Sonidos.sonar(get_tree(), "heroe_llega")
	ui.actualizar("%s se une a la tribu" % id.capitalize())


func elegir(id: String) -> void:
	if not eleccion.visible or not id in opciones:
		return
	adquiridas.append(id)
	Sonidos.sonar(get_tree(), "bendicion")
	eleccion.hide()
	juego._renovar_aliados()
	if id in GRUPOS[2]:
		llamar(id)
		return
	desplegar(true)      # para que se vea donde queda guardada
	ui.actualizar(CARTAS[id][0] + (" · Construye su choza en un «+»" if id in GRUPOS[3] else ""))

# ---- La bolita y su desplegable ----

## Las tropas desbloqueadas y los poderes, tambien los ya usados en esta oleada. Los heroes no: esos estan en el mapa.
func guardadas() -> Array:
	return adquiridas.filter(func(id: String) -> bool: return id not in GRUPOS[2])

func desplegar(si: bool) -> void:
	desplegable.visible = si
	Piezas.marcar(bola, si)
	refrescar()

## Lo que explica el panel de informacion si se senala la bolita o una fila, o "".
func senalada() -> String:
	if bola.is_hovered():
		return "bendiciones"
	if desplegable.visible:
		for b in desplegable.get_children():
			if b is Button and b.is_hovered():
				return "carta " + b.get_meta("carta")
	return ""

func refrescar() -> void:
	if not desplegable.visible:
		return
	_vaciar(desplegable)
	var visibles := guardadas()
	var columnas := maxi(1, ceili(visibles.size() / float(FILAS)))
	desplegable.size = Vector2(FILA.x * columnas + 32, 32 + (FILA.y + 2) * clampi(visibles.size(), 1, FILAS))
	if visibles.is_empty():
		_rotulo(desplegable, Rect2(Vector2(16, 14), FILA + Vector2(0, 4)), "Elige una al superar\nlas oleadas 3, 6 y 9", 16, ui.CREMA)
	for i in visibles.size():
		var id: String = visibles[i]
		var b := Piezas.boton(desplegable, Rect2(Vector2(16 + i / FILAS * FILA.x, 16 + i % FILAS * (FILA.y + 2)), FILA), "")
		b.set_meta("carta", id)
		b.disabled = ui.fin or id not in GRUPOS[1] or not ui.activa or id in agotadas
		b.draw.connect(_pintar_fila.bind(b, id))
		b.pressed.connect(usar.bind(id))
	_recolocar()

func _pintar_fila(b: Button, id: String) -> void:
	var poder := id in GRUPOS[1]
	var estado := "Toda la partida" if not poder else "Vuelve en la próxima oleada" if id in agotadas else "Cancelar" if apuntando == id else "Pulsa para usarla" if ui.activa else "Se usa en combate"
	ui._pintar_mini(b, ui.numero_icono(id), Vector2(4, 4))
	ui._letra(b, CARTAS[id][0], 50, 21, 194, 14, ui.CREMA, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	ui._letra(b, estado, 50, 39, 194, 13, Color(COLORES[grupo_de(id)]), HORIZONTAL_ALIGNMENT_LEFT)

## Un poder, en combate. Si hay que elegir donde, espera al clic.
func usar(id: String) -> void:
	if ui.fin or not ui.activa or eleccion.visible or not tiene(id) or id not in GRUPOS[1] or id in agotadas:
		return
	if apuntando == id:
		dejar()
		return
	apuntando = id
	if AYUDA.has(id):
		ui.actualizar(AYUDA[id] + " · Esc cancela")
	else:
		aplicar(Vector2.ZERO)

## Ya no se elige donde usar el poder.
func dejar() -> void:
	apuntando = ""
	ui.actualizar("Bendición guardada")

func aplicar(p: Vector2) -> void:
	var id := apuntando
	if id.is_empty() or not juego.dentro_del_mapa(p):
		return
	var enemigos := get_tree().get_nodes_in_group("enemigos")
	if not ui.activa:
		return
	if id == "lluvia":
		for u in get_tree().get_nodes_in_group("aliados"):
			if not u is Edificio:
				u.vida = minf(u.datos.vida,u.vida + u.datos.vida * 0.3)
				efectos.append([u.position,Color("66ffba"),28,0.9,"cura"])
	elif id == "invierno":
		for u in enemigos:
			u.congelar(2.5)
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
			_danar(blanco,300 if i==0 else 125)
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
		d.vida = roundi(d.vida * 1.15)
	if tiene("furia"):
		d.dano = roundi(d.dano * 1.12)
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

func finalizar() -> void:
	apuntando = ""
	efectos.clear()
	marchas.clear()
	# Los poderes se recargan al acabar la oleada.
	for id: String in GRUPOS[1]:
		agotadas.erase(id)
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
					_danar(u,70)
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
				_danar(u,225)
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
