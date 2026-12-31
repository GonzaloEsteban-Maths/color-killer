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
	"hechicero": ["Hechiceros","Curan a las tropas heridas. Abre su choza: 120 huesos."],
	"mamut": ["Jinetes de mamut","Aguantan muchísimo y frenan a varios enemigos. Abre su choza: 160 huesos."],
	"guardian": ["Guardianes de Hueso","Quietos, su escudo para la mitad del daño de frente. Abre su choza: 120 huesos."],
	"jinete": ["Jinetes de raptor","Muy rápidos, con lanza. Abre su choza: 60 huesos."]
}
const AYUDA := {"meteoritos":"Elige una zona","rayo":"Elige un enemigo","estampida":"Elige un camino"}
var juego
var ui
const PINTURAS := preload("res://disenos/pinturas/bendiciones.png")
## Cada pintura, en su dibujo.
const LADO := 104
## Las tres tablillas de piedra donde se ofrecen. Cada una tiene su forma y, en la fila de abajo, la misma senalada con ocre.
const TABLILLAS := preload("res://disenos/pinturas/plaquetas.png")
const TABLILLA := Vector2(168, 216)
const ENTRE_TABLILLAS := 28.0
## Cuantas se ofrecen, sorteadas entre las de su clase.
const CUANTAS := 3
## Lo que ocupa el titulo encima de ellas.
const ALTO_CARTEL := 118.0
## Sobre la piedra clara se escribe con carbon y con los pigmentos mas oscuros, uno por grupo.
const CARBON := Color("241815")
const PIGMENTOS := ["6b4308", "7c1f14", "3f3a34", "1f4468"]
var eleccion: ColorRect
## La bolita de piedra de encima del minimapa, y lo que se despliega al pulsarla.
var bola: Button
var desplegable: Panel
const LADO_BOLA := 56.0
const FILA := Vector2(290, 48)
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

# --- El dibujo de los poderes. Los golpes, el polvo y las quemaduras van aparte, en efectos_fichas.gd ---
const HOJA := preload("res://disenos/efectos/efectos.png")
const MAMUT := preload("res://disenos/unidades/jinete_mamut_1/caminar.png")
const PIXEL := 0.5
const OCRE := Piezas.ORO
const PALIDO := Piezas.TENUE
## Lo que tarda en caer un meteorito y desde que altura.
const CAIDA := 0.42
const ALTURA := 420.0
## Las llamas de su estela.
const LLAMAS := 60
## Los mamuts de la estampida, con el material que los convierte en pinturas.
var pinturas := Node2D.new()
var _mamut := {}
var _aros := {}
var _huellas := []
## Su propio azar: el de todos lo usa la pelea.
var _azar := RandomNumberGenerator.new()

func preparar(partida) -> void:
	juego = partida
	ui = juego.ui
	z_index = 5
	pinturas.material = ShaderMaterial.new()
	pinturas.material.shader = preload("res://juego/pintura.gdshader")
	pinturas.draw.connect(_pintar_mamuts)
	add_child(pinturas)
	_mamut = JSON.parse_string(FileAccess.get_file_as_string("res://disenos/unidades/jinete_mamut_1/datos.json"))
	pinturas.material.set_shader_parameter("celda",Vector2(_mamut.celda[0],_mamut.celda[1]))
	ui.add_child(ambiente)
	ui.move_child(ambiente, 0)
	desplegable = Piezas.panel(ui, Rect2())
	desplegable.mouse_filter = Control.MOUSE_FILTER_STOP
	desplegable.hide()
	bola = Piezas.boton(ui, Rect2(0, 0, LADO_BOLA, LADO_BOLA), "", "bola")
	bola.pressed.connect(func() -> void: desplegar(not desplegable.visible))
	bola.draw.connect(func() -> void: ui._pintar_icono(bola, ui.ICONOS.estrella, Rect2(bola.size / 2 - Vector2(19, 20), Vector2(38, 38)), ui.ORO))
	ui.islas.append_array([bola, desplegable] as Array[Control])
	eleccion = ColorRect.new()
	# El poblado se sigue viendo detras, solo un poco mas oscuro.
	eleccion.color = Color(Piezas.TINTA, 0.42)
	ui.add_child(eleccion)
	eleccion.hide()
	get_viewport().size_changed.connect(_recolocar)
	_recolocar()

## La eleccion ocupa toda la pantalla, con las tablillas en el centro, y el clima, solo el mapa.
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
	opciones.shuffle()
	opciones.resize(mini(CUANTAS, opciones.size()))
	var mesa := Control.new()
	mesa.size = Vector2(TABLILLA.x * 6 + ENTRE_TABLILLAS * 2, ALTO_CARTEL + TABLILLA.y * 2)
	mesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eleccion.add_child(mesa)
	Piezas.panel(mesa, Rect2(mesa.size.x / 2 - 330, 0, 660, 112), "losa")
	_rotulo(mesa, Rect2(0, 17, mesa.size.x, 26), "Oleada %d superada" % ronda, 19, ui.ORO, Piezas.TITULOS)
	_rotulo(mesa, Rect2(0, 42, mesa.size.x, 46), PREGUNTAS[grupo], 34, ui.CREMA, Piezas.TITULOS)
	for i in opciones.size():
		_tablilla(mesa, i, opciones[i])
	_recolocar()
	eleccion.show()


## Una losa con su pintura y su texto. El boton no se mueve: lo que se levanta al apuntar es la piedra.
func _tablilla(mesa: Control, i: int, id: String) -> void:
	var mide := TABLILLA * 2
	var b := Button.new()
	# En el modo desarrollador pueden quedar menos de tres: van centradas.
	var sobra := (CUANTAS - opciones.size()) * (mide.x + ENTRE_TABLILLAS) / 2
	b.position = Vector2(sobra + i * (mide.x + ENTRE_TABLILLAS), ALTO_CARTEL)
	b.size = mide
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for estado in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	mesa.add_child(b)
	b.pressed.connect(elegir.bind(id))
	var piedra := _dibujo(b, TABLILLAS, Rect2(Vector2(i * TABLILLA.x, 0), TABLILLA), Vector2(0, 46))
	_dibujo(piedra, PINTURAS, pintura(id), Vector2((mide.x - LADO * 2) / 2, 18))
	_grabado(piedra, Rect2(20, 224, mide.x - 40, 24), CLASES[grupo_de(id)], 17, Color(PIGMENTOS[grupo_de(id)]))
	var nombre := _grabado(piedra, Rect2(34, 246, mide.x - 68, 62), CARTAS[id][0], 24, CARBON, Piezas.TITULOS)
	nombre.add_theme_constant_override("line_spacing", -10)
	_grabado(piedra, Rect2(32, 312, mide.x - 64, 84), CARTAS[id][1], 17, CARBON).vertical_alignment = VERTICAL_ALIGNMENT_TOP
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
		piedra.texture.region.position.y = TABLILLA.y if si else 0.0
	b.mouse_entered.connect(senalar.bind(true))
	b.mouse_exited.connect(senalar.bind(false))


## Un texto sobre la piedra: oscuro y sin borde.
func _grabado(padre: Control, rect: Rect2, texto: String, tam: int, color: Color, letra: Font = null) -> Label:
	var t := _rotulo(padre, rect, texto, tam, color, letra)
	t.add_theme_constant_override("outline_size", 0)
	return t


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
	ui.actualizar(CARTAS[id][0] + (" · Construye su choza" if id in GRUPOS[3] else ""))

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
	var margen := Vector2.ONE * Piezas.MARGEN
	desplegable.size = margen * 2 + Vector2((FILA.x + 4) * columnas - 4, (FILA.y + 2) * clampi(visibles.size(), 1, FILAS) - 2)
	if visibles.is_empty():
		_rotulo(desplegable, Rect2(margen - Vector2(0, 2), FILA + Vector2(0, 4)), "Elige una al superar\nlas oleadas 3, 6 y 9", 16, ui.CREMA)
	for i in visibles.size():
		var id: String = visibles[i]
		var b := Piezas.boton(desplegable, Rect2(margen + Vector2(i / FILAS * (FILA.x + 4), i % FILAS * (FILA.y + 2)), FILA), "", "fila")
		b.set_meta("carta", id)
		b.disabled = ui.fin or id not in GRUPOS[1] or not ui.activa or id in agotadas
		b.draw.connect(_pintar_fila.bind(b, id))
		b.pressed.connect(usar.bind(id))
	_recolocar()

func _pintar_fila(b: Button, id: String) -> void:
	var poder := id in GRUPOS[1]
	var estado := "Toda la partida" if not poder else "Vuelve en la próxima oleada" if id in agotadas else "Cancelar" if apuntando == id else "Pulsa para usarla" if ui.activa else "Se usa en combate"
	ui._pintar_icono(b, ui.numero_icono(id), Rect2(7, 3, 42, 42))
	ui._letra(b, CARTAS[id][0], 56, 21, 226, 16, ui.CREMA, HORIZONTAL_ALIGNMENT_LEFT, Piezas.TITULOS)
	ui._letra(b, estado, 56, 40, 226, 14, Color(COLORES[grupo_de(id)]), HORIZONTAL_ALIGNMENT_LEFT)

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
				Efectos.avisar("poder","lluvia",u.position)
	elif id == "invierno":
		for u in enemigos:
			u.congelar(2.5)
			Efectos.avisar("poder","invierno",u.position)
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
			efectos.append([blanco.position,Color("ffe27a"),32,0.55,"rayo",arco])
			Efectos.avisar("poder","rayo",blanco.position)
			origen = fin
			enemigos.erase(blanco)
			_danar(blanco,300 if i==0 else 125)
			blanco = _objetivo(blanco.position,enemigos,140)
			if not blanco:
				break
	elif id == "meteoritos":
		Efectos.avisar("poder","peligro",p)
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

func _process(delta: float) -> void:
	queue_redraw()
	pinturas.queue_redraw()
	for efecto in efectos.duplicate():
		efecto[3] -= delta
		if efecto[4] == "meteorito" and efecto[3] <= 0.3:
			efecto[4] = "impacto"
			ambiente.impacto()
			Efectos.avisar("poder","meteoritos",efecto[0])
			Efectos.temblar("meteorito",efecto[0])
			for u in get_tree().get_nodes_in_group("enemigos"):
				if u.position.distance_to(efecto[0]) <= 90:
					_danar(u,70)
		if efecto[3] <= 0:
			efectos.erase(efecto)
	for m in marchas.duplicate():
		var paso := floori(m.avance/65.0)
		var tramo := floori(m.avance/20.0)
		m.avance += delta * 215
		if floori(m.avance/65.0) != paso:
			ambiente.pisada()
		var p: Vector2 = m.curva.sample_baked(m.avance)
		var hacia := p.direction_to(m.curva.sample_baked(m.avance+5))
		if floori(m.avance/20.0) != tramo:
			for i in [-1,0,1]:
				Efectos.avisar("poder","estampida",p+_puesto(i,hacia.angle()),hacia)
		for u in get_tree().get_nodes_in_group("enemigos"):
			var clave: int = u.get_instance_id()
			if u.get_meta("ruta",-1) == m.ruta and not m.golpeados.has(clave) and u.position.distance_to(p) < 70:
				m.golpeados[clave] = true
				Efectos.avisar("poder","arrolla",u.position,hacia)
				_danar(u,225)
		if m.avance >= m.curva.get_baked_length():
			marchas.erase(m)

# ---- Dibujo. Todo cae en los pixeles del juego, de media unidad ----

func _al_pixel(p: Vector2) -> Vector2:
	return p.snapped(Vector2(PIXEL,PIXEL))

## Una casilla de efectos.png, pixel a pixel y sin girar. espejo le da la vuelta.
func _casilla(cual: int, centro: Vector2, color := Color.WHITE, espejo := false) -> void:
	var lado := Efectos.CASILLA*PIXEL
	draw_texture_rect_region(HOJA,Rect2(_al_pixel(centro-Vector2(lado,lado)/2),Vector2(-lado if espejo else lado,lado)),
		Rect2(Vector2(cual%8,cual/8)*Efectos.CASILLA,Vector2(Efectos.CASILLA,Efectos.CASILLA)),color)

## Un circulo a pinceladas. Se dibuja una vez para cada radio y se guarda.
func _aro(radio: int) -> Texture2D:
	if not _aros.has(radio):
		var centro := radio*2+2
		var dibujo := Image.create_empty(centro*2,centro*2,false,Image.FORMAT_RGBA8)
		var trazos := maxi(8,roundi(radio*0.27))
		var pasos := ceili(TAU*radio*2.6)
		for k in pasos:
			var parte := fposmod(k*trazos/float(pasos),1.0)
			if parte < 0.72:
				var grosor := (4 if parte < 0.5 else 2) - int(_azar.randf() < 0.3)
				for g in grosor:
					var punto := Vector2.from_angle(k*TAU/pasos)*(radio*2-g)
					dibujo.set_pixelv(Vector2i(punto.round())+Vector2i(centro,centro),Color.WHITE)
		_aros[radio] = ImageTexture.create_from_image(dibujo)
	return _aros[radio]

func _pintar_aro(centro: Vector2, radio: int, color: Color) -> void:
	var aro := _aro(radio)
	draw_texture_rect(aro,Rect2(_al_pixel(centro-aro.get_size()*PIXEL/2),aro.get_size()*PIXEL),false,color)

## Donde va cada mamut de los tres respecto al del medio.
func _puesto(i: int, giro: float) -> Vector2:
	return Vector2(-absi(i)*26,i*36).rotated(giro)

## Las huellas de mamut de cada camino, para elegir por donde pasa la estampida. Se calculan una vez.
func _pisadas(ruta: int) -> PackedVector2Array:
	if _huellas.is_empty():
		for puntos: Array in juego.rutas:
			var curva := Curve2D.new()
			for punto: Vector2 in puntos:
				curva.add_point(punto)
			var sitios := PackedVector2Array()
			for k in floori(curva.get_baked_length()/18):
				var p := curva.sample_baked(k*18)
				var lado := p.direction_to(curva.sample_baked(k*18+5)).orthogonal()
				sitios.append(juego._visto(p+lado*(7 if k%2 else -7)))
			_huellas.append(sitios)
	return _huellas[ruta]

func _draw() -> void:
	var p := get_global_mouse_position()
	if apuntando == "estampida":
		var ruta := _ruta(juego._punto_raton())
		var vista := (get_canvas_transform().affine_inverse()*get_viewport_rect()).grow(20)
		var paso := Time.get_ticks_msec()/90
		for i in juego.rutas.size():
			var sitios := _pisadas(i)
			for k in sitios.size():
				if vista.has_point(sitios[k]):
					# En el camino elegido, la marcha corre hacia donde iran los mamuts.
					_casilla(79,sitios[k],PALIDO*Color(1,1,1,0.55) if i != ruta else Color.WHITE if (k+paso)%8 < 2 else OCRE)
	elif apuntando != "":
		_pintar_aro(p,90 if apuntando == "meteoritos" else 20,OCRE)
	for e in efectos:
		if e[4] == "rayo":
			_pintar_rayo(e)
		else:
			_pintar_meteorito(e,juego._visto(e[0]))

## Cae ardiendo y deja llamas que se apagan en humo. Al llegar solo queda la estela: la explosion es de Efectos.
func _pintar_meteorito(e: Array, centro: Vector2) -> void:
	var falta: float = e[3]-0.3
	var viene := Vector2(e[5].x,-ALTURA)/CAIDA
	for k in range(LLAMAS,-1,-1):
		var nace := k*CAIDA/LLAMAS
		var edad := nace-falta
		# Tras el choque, abajo del todo manda la explosion.
		if edad > 0 and edad < 0.27 and (falta > 0 or nace > 0.08):
			# Siempre el mismo desorden para la misma llama.
			var baila := Vector2(sin(k*12.9),cos(k*7.3))*(4+edad*30)
			_casilla(65+mini(2,int(edad/0.09+absf(sin(k*5.1))*0.8)),centro+viene*nace+baila,Color.WHITE,k%2 == 0)
	if falta > 0 and falta < CAIDA:
		_casilla(68,centro+viene*falta,Color.WHITE,int(falta/0.05)%2 == 0)

## El rayo sale dos veces, entero y roto, como un parpadeo, y se deshace en trozos.
func _pintar_rayo(e: Array) -> void:
	if e.size() < 7:
		e.append(_tallar_rayo(e[5]))
	var pasado: float = 0.55-e[3]
	var como := 0 if pasado < 0.07 or pasado > 0.12 and pasado < 0.2 else 1 if pasado < 0.3 else -1
	if como >= 0:
		var dibujo: Texture2D = e[6][como]
		draw_texture_rect(dibujo,Rect2(e[6][2],dibujo.get_size()*PIXEL),false)

## Dibuja el rayo en dos imagenes, entero y roto, una sola vez. Devuelve tambien donde va su esquina.
func _tallar_rayo(arco: PackedVector2Array) -> Array:
	var cae := arco[0].distance_to(arco[-1]) > 200
	var puntos := PackedVector2Array([arco[0]/PIXEL])
	if cae:
		for k in range(1,arco.size()):
			for parte: float in [0.35,0.7]:
				puntos.append(arco[k-1].lerp(arco[k],parte)/PIXEL+Vector2(_azar.randf_range(-9,9),_azar.randf_range(-4,4)))
			puntos.append(arco[k]/PIXEL)
	else:
		# El que salta de uno a otro es corto: con tantos puntos seria un ovillo. Va en zigzag.
		var lado := arco[0].direction_to(arco[-1]).orthogonal()
		for k in range(1,6):
			puntos.append(arco[0].lerp(arco[-1],k/6.0+_azar.randf_range(-0.05,0.05))/PIXEL+lado*_azar.randf_range(5,13)*(1 if k%2 else -1))
		puntos.append(arco[-1]/PIXEL)
	var trozos := []
	for k in range(1,puntos.size()):
		trozos.append([puntos[k-1],puntos[k],3 if cae else 1])
		# De vez en cuando sale una rama, mas fina y cada vez mas corta.
		if cae and k < puntos.size()-3 and _azar.randf() < 0.3:
			var rama := puntos[k]
			var gira := (puntos[k]-puntos[k-1]).normalized().rotated(_azar.randf_range(0.5,1.0)*(1 if _azar.randf() < 0.5 else -1))
			for largo: float in [22,15,9]:
				var sigue := rama+gira.rotated(_azar.randf_range(-0.6,0.6))*largo
				trozos.append([rama,sigue,0])
				rama = sigue
	var caja := Rect2(puntos[0],Vector2.ZERO)
	for trozo: Array in trozos:
		caja = caja.expand(trozo[0]).expand(trozo[1])
	caja = Rect2(caja.position.floor(),caja.size.ceil()).grow(6)
	var salida := []
	for roto: bool in [false,true]:
		var dibujo := Image.create_empty(int(caja.size.x),int(caja.size.y),false,Image.FORMAT_RGBA8)
		var quedan := trozos.filter(func(t: Array) -> bool: return not roto or t[2] > 0 and _azar.randf() < 0.6)
		# De fuera adentro: borde de fuego, amarillo y el centro de hueso.
		for capa: Array in [[4,Color("d9481f")],[2,Color("ffe27a")],[0,Color("fffbe8")]]:
			for trozo: Array in quedan:
				var ancho: int = (1 if roto else trozo[2])+capa[0]
				# Las ramas son una raya amarilla, sin borde ni centro.
				if trozo[2] == 0 and capa[0] != 2:
					continue
				var desde: Vector2 = trozo[0]-caja.position
				var hasta: Vector2 = trozo[1]-caja.position
				var pasos := maxi(1,ceili(maxf(absf(hasta.x-desde.x),absf(hasta.y-desde.y))))
				for k in pasos+1:
					dibujo.fill_rect(Rect2i(Vector2i(desde.lerp(hasta,k/float(pasos)).round())-Vector2i(ancho/2,ancho/2),Vector2i(ancho,ancho)),capa[1])
		salida.append(ImageTexture.create_from_image(dibujo))
	salida.append(caja.position*PIXEL)
	return salida

## Los mamuts de la estampida: los de verdad, en sus ocho direcciones. pintura.gdshader los vuelve de ocre y hueso.
func _pintar_mamuts() -> void:
	var celda := Vector2(_mamut.celda[0],_mamut.celda[1])
	var apoyo := Vector2(_mamut.apoyo[0],_mamut.apoyo[1])
	var pasos := int(_mamut.animaciones.caminar.fotogramas)
	for m in marchas:
		var pos: Vector2 = juego._visto(m.curva.sample_baked(m.avance))
		var giro := pos.angle_to_point(juego._visto(m.curva.sample_baked(m.avance+5)))
		var fila := posmod(roundi(giro/(PI/4))-2,8)
		# Aparecen al salir y se borran al final del camino, como el humo.
		var se_ve := clampf(minf(m.avance,m.curva.get_baked_length()-m.avance)/90.0,0.0,1.0)
		var sitios := [-1,0,1].map(func(i: int) -> Vector3:
			var s := pos+_puesto(i,giro)
			return Vector3(s.x,s.y,i))
		sitios.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.y < b.y)
		for s: Vector3 in sitios:
			var cual := posmod(int(m.avance/12)+int(s.z)*3,pasos)
			pinturas.draw_texture_rect_region(MAMUT,Rect2(_al_pixel(Vector2(s.x,s.y)-apoyo*PIXEL),celda*PIXEL),
				Rect2(Vector2(cual,fila)*celda,celda),Color(1,1,1,se_ve))
