extends RefCounted
## Lo que se construye con madera: murallas con puertas y torretas. Se eligen en el menu de la choza de madera, entre oleadas.
## De la muralla se dibuja antes el plano entero, marcando esquinas, y «Construir» lo levanta de golpe. Tapan el paso: los
## dinosaurios las rodean y, si no queda ningun hueco, las rompen. Las puertas dejan pasar a la tribu, y solo a ella.

## Lo que cuesta cada una. La torreta vale lo que diez trozos de muralla.
const PRECIOS := {"muralla": 5, "torreta": 50, "puerta": 15}
const NOMBRES := {"muralla": "Muralla", "torreta": "Torreta", "puerta": "Puerta"}
## Lo que hay de mas en cada retrato e icono de la madera: ver iconos_madera.py.
const DIBUJOS := {"muralla": 1, "torreta": 2, "puerta": 3}
## Lo que cambia la torreta al mejorarla. El nivel de cada una esta en su mejoras[0]: 0, 1 o 2.
const NIVELES := [
	{"cuesta": 0, "dano": 20, "vida": 300, "alcance": 14, "dibujos": "res://disenos/edificios/torreta"},
	{"cuesta": 30, "dano": 32, "vida": 450, "alcance": 15, "dibujos": "res://disenos/edificios/torreta_2"},
	{"cuesta": 45, "dano": 50, "vida": 650, "alcance": 16, "dibujos": "res://disenos/edificios/torreta_3"},
]
## Madera de cada ronda superada segun las mejoras de la choza, y lo que da al levantarla la primera vez.
const POR_RONDA := [40, 60, 80, 100]
const AL_EMPEZAR := 40
## Se construye en cuadrados de este lado, que caen cada media pieza para poder arrimarlos a las paredes.
const LADO := 24.0
const REJA := 12.0
## Las entradas de los dinosaurios quedan libres.
const ENTRADA := 150.0

var juego
## Lo que se esta colocando, o "". Con la muralla y la puerta se dibuja un plano.
var colocando := ""
## El plano: las esquinas marcadas y las puertas, cada una con los dos trozos que ocupa.
var esquinas: Array[Vector2] = []
var puertas: Array = []
## Lo que sale de ahi: {tipo, sitio, vertical, pega}. Con pega no se construye. Y lo mismo del tramo que sigue al raton.
var plano: Array[Dictionary] = []
var _siguiente: Array[Dictionary] = []
var _senalado := Vector2.INF
var _pulsado := Vector2.INF
var _repaso_puertas := 0.0
var _agua: Image


func _init(nivel) -> void:
	juego = nivel


# ---- La choza de madera ----

## La choza en pie, o null.
func choza() -> Edificio:
	for e: Edificio in juego.edificios.get_children():
		if e.tipo == "lena" and e.vida > 0:
			return e
	return null


## La madera de una ronda superada. Sin choza no hay.
func por_ronda() -> int:
	var e := choza()
	return POR_RONDA[e.mejoras[0]] if e else 0


## En cualquier sitio, como las demas. Sin decir cual, en el del oeste o en el primero libre.
func levantar_choza(sitio := -1) -> void:
	var ui = juego.ui
	var precio: int = ui.precio_madera()
	if ui.activa or ui.fin or choza() or ui.huesos < precio:
		return
	if sitio < 0:
		sitio = juego._sitio_para(juego.sitios.size() - 1)
	if sitio < 0 or not juego._sitio_libre(sitio):
		return
	var e := Edificio.levantar("lena", juego.claro + juego.sitios[sitio])
	juego.edificios.add_child(e)
	ui.huesos -= precio
	if not ui.madera_desbloqueada:
		ui.madera_desbloqueada = true
		ui.madera += AL_EMPEZAR
	juego._actualizar_poblado()
	juego._elegir_edificio(e)
	Sonidos.sonar(juego.get_tree(), "construir")
	ui.actualizar("Choza lista · Elige qué construir con la madera")


## Cada nivel da mas madera por ronda. Se paga con carne, como las demas mejoras.
func mejorar() -> void:
	var ui = juego.ui
	var e := choza()
	if ui.activa or ui.fin or not e or e.mejoras[0] >= Edificio.MEJORA_MAX:
		return
	var precio: int = ui.precio_mejora(e.mejoras[0])
	if ui.carne < precio:
		return
	ui.carne -= precio
	e.mejoras[0] += 1
	Sonidos.sonar(juego.get_tree(), "mejorar")
	ui.actualizar("Ahora ganas %d de madera por ronda" % por_ronda())


# ---- Colocar ----

func empezar(tipo: String) -> void:
	if juego.ui.activa or juego.ui.fin or not choza():
		return
	juego._cerrar_menu()
	juego._ordenes.soltar()
	_borrar_plano()
	colocando = tipo
	if con_plano():
		juego.menu.plano(func() -> Rect2:
			var cabe: Rect2 = juego.ui.despejado()
			return Rect2(cabe.end.x, cabe.position.y, 0, 0))
	_avisar()


func dejar() -> void:
	if con_plano():
		juego._cerrar_menu()
	colocando = ""
	_borrar_plano()


func con_plano() -> bool:
	return colocando in ["muralla", "puerta"]


func _borrar_plano() -> void:
	esquinas.clear()
	puertas.clear()
	plano.clear()
	_siguiente.clear()
	_senalado = Vector2.INF
	_pulsado = Vector2.INF


func _avisar() -> void:
	juego.ui.actualizar({"muralla": "Pulsa para marcar esquinas · Clic derecho deshace", "puerta": "Pulsa en un tramo de muralla para poner una puerta",
		"torreta": "Pulsa donde quieras la torreta · Clic derecho termina"}[colocando])


## Mientras se coloca, el raton solo sirve para esto. Verdadero si el clic ya esta atendido.
func entrada(evento: InputEvent) -> bool:
	if colocando.is_empty():
		return false
	var derecho: bool = evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_RIGHT
	if derecho and con_plano() and (colocando == "puerta" or not esquinas.is_empty()):
		deshacer()
		return true
	if derecho or evento.is_action_pressed("ui_cancel"):
		dejar()
		juego.ui.actualizar("Prepara tus defensas")
		return true
	if con_plano() and evento.is_action_pressed("obra_construir"):
		if not plano.is_empty() and juego.ui.madera >= precio_plano():
			construir()
		return true
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if not juego._raton_en_mapa():
			_pulsado = Vector2.INF
			return true
		var p: Vector2 = juego._en_mapa(evento)
		if colocando == "muralla":
			# Tambien vale arrastrar: al soltar lejos se marca la otra esquina.
			if evento.pressed or _pulsado != Vector2.INF and _pulsado.distance_to(p) > LADO:
				marcar(p)
			_pulsado = p if evento.pressed else Vector2.INF
		elif evento.pressed:
			var mal := poner_puerta(p) if colocando == "puerta" else poner(p)
			if not mal.is_empty():
				juego.ui.avisar(mal)
		return true
	return false


## Las teclas de construir. Verdadero si era una de ellas.
func atajo(evento: InputEvent) -> bool:
	var que := ""
	for accion: String in ["obra_muralla", "obra_puertas", "obra_torreta", "obra_deshacer", "obra_quitar", "obra_mejorar"]:
		if evento.is_action_pressed(accion, false, false):
			que = accion
	if que.is_empty():
		return false
	var ui = juego.ui
	if ui.fin:
		return true
	if ui.activa:
		ui.avisar("Se construye entre oleadas")
	elif que == "obra_deshacer":
		if con_plano() and not (plano.is_empty() and puertas.is_empty()):
			deshacer()
	elif que == "obra_mejorar":
		# La del menu abierto o, si no, la que senala el raton.
		var e: Edificio = ui.edificio if juego.menu.visible and is_instance_valid(ui.edificio) else null
		if not con_plano() and not e and juego._raton_en_mapa():
			e = juego._edificio_en(juego._punto_raton())
		if e and e.tipo == "torreta":
			reforzar(e)
	elif que == "obra_quitar":
		# Con un plano a medias no, para no perderlo.
		var e: Edificio = null if con_plano() or not juego._raton_en_mapa() else juego._edificio_en(juego._punto_raton())
		if e and es_obra(e):
			if Input.is_key_pressed(KEY_SHIFT) and e.tipo != "torreta":
				quitar_entera(e)
			else:
				quitar(e)
			if colocando:
				_avisar()
	elif not choza():
		ui.avisar("Primero construye la choza de madera")
	elif que == "obra_torreta":
		if con_plano() and not plano.is_empty():
			ui.avisar("Antes construye o cancela el plano")
		else:
			empezar("torreta")
	else:
		var tipo := "muralla" if que == "obra_muralla" else "puerta"
		if con_plano():
			cambiar(tipo)
		else:
			empezar(tipo)
	return true


# ---- El plano de la muralla ----

func marcar(p: Vector2) -> void:
	if esquinas.is_empty():
		esquinas.append(centrar(p))
	else:
		var tramo := _tramo(esquinas[-1], p)
		if tramo.is_empty():
			return
		esquinas.append(tramo[-1])
	_rehacer()


## Pasa de marcar la muralla a poner puertas, y al reves.
func cambiar(tipo: String) -> void:
	colocando = tipo
	_rehacer()
	_avisar()


## Quita la ultima puerta si se estan poniendo puertas; si no, el ultimo tramo, con las puertas que tuviera.
func deshacer() -> void:
	if colocando == "puerta" and not puertas.is_empty():
		puertas.pop_back()
	elif colocando == "puerta":
		cambiar("muralla")
		return
	else:
		esquinas.pop_back()
	_rehacer()


## Los trozos que van de una esquina a otra, sin contar el primero. Casi recto es recto; en diagonal va a escalones, sin huecos.
func _tramo(desde: Vector2, hasta: Vector2) -> Array[Vector2]:
	var falta := hasta - desde
	if absf(falta.y) < absf(falta.x) * 0.27:
		hasta.y = desde.y
	elif absf(falta.x) < absf(falta.y) * 0.27:
		hasta.x = desde.x
	var sitios: Array[Vector2] = []
	var donde := desde
	for i in 250:
		falta = hasta - donde
		if maxf(absf(falta.x), absf(falta.y)) < LADO / 2:
			break
		donde += Vector2(signf(falta.x), 0) * LADO if absf(falta.x) > absf(falta.y) else Vector2(0, signf(falta.y)) * LADO
		sitios.append(donde)
	return sitios


func _trozo(sitio: Vector2) -> Dictionary:
	return {"tipo": "muralla", "sitio": sitio, "vertical": false, "pega": pega(sitio)}


## Vuelve a sacar el plano de las esquinas y las puertas. Solo al cambiar algo: mirar si cabe cada trozo cuesta.
func _rehacer() -> void:
	plano.clear()
	if not esquinas.is_empty():
		var sitios: Array[Vector2] = [esquinas[0]]
		for i in range(1, esquinas.size()):
			for sitio in _tramo(esquinas[i - 1], esquinas[i]):
				if sitio not in sitios:
					sitios.append(sitio)
		for sitio in sitios:
			plano.append(_trozo(sitio))
	var valen := []
	var trozos := _trozos()
	for par: Array in puertas:
		if par[0] in trozos and par[1] in trozos:
			valen.append(par)
	puertas = valen
	for par: Array in puertas:
		plano = plano.filter(func(t: Dictionary) -> bool: return t.sitio not in par)
		plano.append({"tipo": "puerta", "sitio": (par[0] + par[1]) / 2, "vertical": par[0].x == par[1].x, "pega": ""})
	_senalado = Vector2.INF
	juego.menu.refrescar()


## Donde hay muralla, en el plano o ya construida.
func _trozos() -> Array[Vector2]:
	var sitios: Array[Vector2] = []
	for t in plano:
		if t.tipo == "muralla" and t.pega.is_empty():
			sitios.append(t.sitio)
	for e: Edificio in juego.edificios.get_children():
		if e.tipo == "muralla" and e.vida > 0:
			sitios.append(e.position)
	return sitios


## Los dos trozos seguidos que ocuparia una puerta ahi, o [] si no cabe.
func _par(p: Vector2) -> Array:
	var trozos := _trozos()
	var usados := []
	for par: Array in puertas:
		usados += par
	var mejor := []
	var lejos := LADO * 1.5
	for a in trozos:
		if a in usados or a.distance_to(p) > LADO * 2:
			continue
		for eje: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var otro := a + eje * LADO
			var d := ((a + otro) / 2).distance_to(p)
			if d < lejos and otro in trozos and otro not in usados and _da_paso(a, otro, eje.orthogonal(), trozos):
				mejor = [a, otro]
				lejos = d
	return mejor


## Por una puerta hay que poder pasar: ni en una esquina ni contra una pared.
func _da_paso(a: Vector2, b: Vector2, lado: Vector2, trozos: Array[Vector2]) -> bool:
	for s: float in [-1.0, 1.0]:
		for sitio: Vector2 in [a, b]:
			var fuera := sitio + lado * LADO * s
			if not juego._tribu.se_pisa(fuera) or trozos.any(func(t: Vector2) -> bool: return hueco(t).intersects(hueco(fuera))):
				return false
	return true


## Pone una puerta en el plano. Al pulsar en una que ya esta en el plano, la quita. Devuelve por que no.
func poner_puerta(p: Vector2) -> String:
	for par: Array in puertas:
		if ((par[0] + par[1]) / 2).distance_to(p) < LADO:
			puertas.erase(par)
			_rehacer()
			return ""
	var par := _par(p)
	if par.is_empty():
		return "Pon la puerta en un tramo recto de muralla"
	puertas.append(par)
	_rehacer()
	return ""


## Lo que cuesta algo del plano. Una puerta en una muralla ya construida solo paga la diferencia.
func _precio(t: Dictionary) -> int:
	if not t.pega.is_empty():
		return 0
	var precio: int = PRECIOS[t.tipo]
	if t.tipo == "puerta":
		for e: Edificio in juego.edificios.get_children():
			if e.tipo == "muralla" and e.vida > 0 and hueco(t.sitio, t.vertical, "puerta").has_point(e.position):
				precio -= PRECIOS.muralla
	return precio


func precio_plano(con_raton := false) -> int:
	return (plano + (_siguiente if con_raton else [] as Array[Dictionary])).reduce(func(suma: int, t: Dictionary) -> int: return suma + _precio(t), 0)


## Cuantos trozos o puertas hay en el plano que se puedan construir.
func cuenta(tipo: String) -> int:
	return plano.filter(func(t: Dictionary) -> bool: return t.tipo == tipo and t.pega.is_empty()).size()


## Levanta el plano entero.
func construir() -> void:
	var ui = juego.ui
	var precio := precio_plano()
	if ui.activa or ui.fin or cuenta("muralla") + cuenta("puerta") == 0 or ui.madera < precio:
		return
	ui.madera -= precio
	for t in plano:
		if t.pega.is_empty():
			_levantar(t.tipo, t.sitio, t.vertical)
	juntar()
	dejar()
	Sonidos.sonar(juego.get_tree(), "construir")
	ui.actualizar("Muralla lista")


## Cambia por una puerta un trozo ya construido y el de al lado.
func abrir_puerta(e: Edificio) -> void:
	var ui = juego.ui
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0:
		return
	_borrar_plano()
	var mal := poner_puerta(e.position)
	juego._cerrar_menu()
	if mal.is_empty():
		construir()
	else:
		ui.avisar(mal)
	_borrar_plano()


func _levantar(tipo: String, sitio: Vector2, vertical := false) -> void:
	if tipo == "puerta":
		for otra: Edificio in juego.edificios.get_children():
			if otra.tipo == "muralla" and otra.vida > 0 and hueco(sitio, vertical, tipo).has_point(otra.position):
				_retirar(otra)
	var e := Edificio.levantar(tipo, sitio)
	if tipo == "puerta":
		e.set_meta("vertical", vertical)
		e.set_meta("forma", 3 if vertical else 0)
	juego.edificios.add_child(e)
	tapar(e)


## Cada fotograma: el tramo que sigue al raton, y las puertas que se abren cuando se acerca alguien de la tribu.
func actualizar(delta: float) -> void:
	if con_plano():
		if not juego.menu.visible:      # se ha cerrado al pulsar en otra cosa
			dejar()
			return
		_seguir_raton()
	_repaso_puertas -= delta
	if _repaso_puertas > 0:
		return
	_repaso_puertas = 0.08
	for e: Edificio in juego.edificios.get_children():
		if e.tipo != "puerta" or e.vida <= 0:
			continue
		var cerca := hueco_de(e).grow(LADO * 0.8)
		var pasa: bool = juego._unidades.get_children().any(func(u: Unidad) -> bool:
			return u.datos.aliado and u.vida > 0 and cerca.has_point(u.position))
		var cerrada := 3 if e.get_meta("vertical") else 0
		e.set_meta("forma", cerrada + clampi(e.get_meta("forma") - cerrada + (1 if pasa else -1), 0, 2))


func _seguir_raton() -> void:
	var p: Vector2 = juego._punto_raton() if juego._raton_en_mapa() else Vector2.INF
	var sitio := p if p == Vector2.INF else (p / REJA).round() * REJA
	if sitio == _senalado:
		return
	_senalado = sitio
	_siguiente.clear()
	if sitio != Vector2.INF:
		if colocando == "puerta":
			var par := _par(p)
			if par:
				_siguiente.append({"tipo": "puerta", "sitio": (par[0] + par[1]) / 2, "vertical": par[0].x == par[1].x, "pega": ""})
		elif esquinas.is_empty():
			_siguiente.append(_trozo(centrar(p)))
		else:
			for donde in _tramo(esquinas[-1], p):
				if not plano.any(func(t: Dictionary) -> bool: return t.sitio == donde):
					_siguiente.append(_trozo(donde))
	juego.menu.refrescar()


## El centro del cuadrado donde caeria. Cerca de otra obra se arrima a ella, para no dejar medio hueco.
func centrar(p: Vector2) -> Vector2:
	var mejor := (p / REJA).round() * REJA
	var lejos := LADO * 0.75
	for e: Edificio in juego.edificios.get_children():
		if e.vida <= 0 or not es_obra(e) or e.position.distance_to(p) > LADO * 2:
			continue
		for lado: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var largo := LADO * 1.5 if e.tipo == "puerta" and (lado.y != 0) == e.get_meta("vertical") else LADO
			var junto := e.position + lado * largo
			if junto.distance_to(p) < lejos and not _ocupado(junto):
				mejor = junto
				lejos = junto.distance_to(p)
	return mejor


func _ocupado(centro: Vector2) -> bool:
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and es_obra(e) and hueco_de(e).intersects(hueco(centro)):
			return true
	return false


static func hueco(centro: Vector2, vertical := false, tipo := "") -> Rect2:
	var mide := Vector2.ONE * LADO
	if tipo == "puerta":
		mide *= Vector2(1, 2) if vertical else Vector2(2, 1)
	return Rect2(centro - mide / 2, mide)


## Lo que ocupa una obra, en su sitio o donde se diga.
static func hueco_de(e: Unidad, centro := Vector2.INF) -> Rect2:
	return hueco(e.position if centro == Vector2.INF else centro, e.get_meta("vertical", false), e.tipo)


## Por que no se puede poner ahi, o "" si se puede. No mira el precio.
func pega(centro: Vector2) -> String:
	var zona := hueco(centro)
	if not Rect2(Vector2.ZERO, juego._tamano).encloses(zona) or juego._en_claro(centro, LADO * 0.7):
		return "Constrúyelo fuera del poblado"
	for ruta: Array in juego.rutas:
		if centro.distance_to(ruta[0]) < ENTRADA:
			return "Demasiado cerca de la entrada"
	if _ocupado(centro):
		return "Ahí ya hay algo construido"
	for y in range(2, int(LADO), 4):
		for x in range(2, int(LADO), 4):
			var p := zona.position + Vector2(x, y)
			if juego._en_rampa(p):
				return "Deja libre la rampa"
			if not juego._tribu.se_pisa(p) or juego._en_cima(p) != juego._en_cima(centro):
				return "Busca un terreno llano"
			if _moja(p):
				return "En el agua no se puede"
	for u: Unidad in juego._unidades.get_children():
		if u.vida > 0 and (zona.grow(u.datos.radio * 0.7).has_point(u.puesto) or zona.grow(u.datos.radio * 0.7).has_point(u.position)):
			return "Hay una tropa ahí"
	return ""


## Construye una sola cosa, sin plano, si se puede. Devuelve por que no.
func poner(p: Vector2, arrimar := true) -> String:
	var ui = juego.ui
	var precio: int = PRECIOS[colocando]
	if ui.activa or ui.fin:
		return "Entre oleadas"
	if ui.madera < precio:
		return "Te faltan %d de madera" % (precio - ui.madera)
	var centro := centrar(p) if arrimar else p
	var mal := pega(centro)
	if not mal.is_empty():
		return mal
	ui.madera -= precio
	_levantar(colocando, centro)
	juntar()
	Sonidos.sonar(juego.get_tree(), "construir")
	_avisar()
	return ""


## Si alguien parado ahi estorbaria en una puerta.
func en_puerta(p: Vector2, radio: float) -> bool:
	return juego.edificios.get_children().any(func(e: Edificio) -> bool: return e.tipo == "puerta" and e.vida > 0 and hueco_de(e).grow(radio).has_point(p))


static func es_obra(e: Unidad) -> bool:
	return PRECIOS.has(e.tipo)


func tapar(e: Edificio) -> void:
	juego._terreno.tapar(hueco_de(e), e)
	if e.tipo != "puerta":
		juego._tribu.tapar(hueco_de(e), e)
	e.caida.connect(_caer.bind(e).unbind(1))


func _caer(e: Edificio) -> void:
	for t: Terreno in [juego._terreno, juego._tribu]:
		t.destapar(hueco_de(e))
	juntar()


## Lo que se recupera al quitarla: la mitad de todo lo gastado, tambien en mejoras.
static func devuelve(e: Edificio) -> int:
	var gastado: int = PRECIOS[e.tipo]
	if e.tipo == "torreta":
		for n in e.mejoras[0]:
			gastado += NIVELES[n + 1].cuesta
	return gastado / 2


## Cual de sus retratos e iconos le toca: ver iconos_madera.py.
static func dibujo_de(e: Edificio) -> int:
	return DIBUJOS[e.tipo] if e.tipo != "torreta" or e.mejoras[0] == 0 else 3 + e.mejoras[0]


## El siguiente nivel de una torreta, o {} si ya esta al maximo.
static func siguiente(e: Edificio) -> Dictionary:
	return NIVELES[e.mejoras[0] + 1] if e.mejoras[0] + 1 < NIVELES.size() else {}


func reforzar(e: Edificio) -> void:
	var ui = juego.ui
	if ui.activa or ui.fin or not is_instance_valid(e) or e.vida <= 0 or e.tipo != "torreta":
		return
	var nivel := siguiente(e)
	if nivel.is_empty():
		ui.avisar("Esa torreta ya está al máximo")
		return
	if ui.madera < nivel.cuesta:
		ui.avisar("Te faltan %d de madera" % (nivel.cuesta - ui.madera))
		return
	ui.madera -= nivel.cuesta
	e.mejoras[0] += 1
	e.datos = e.datos.duplicate()
	for cual: String in ["dano", "vida", "alcance"]:
		e.datos[cual] = nivel[cual]
	e.vida = e.datos.vida
	e.get_meta("figura").cambiar(nivel.dibujos)
	Sonidos.sonar(juego.get_tree(), "mejorar")
	ui.actualizar("Torreta de nivel %d" % (e.mejoras[0] + 1))


func _retirar(e: Edificio) -> void:
	e.vida = 0
	for t: Terreno in [juego._terreno, juego._tribu]:
		t.destapar(hueco_de(e))
	juego.edificios.remove_child(e)
	e.queue_free()


func quitar(e: Edificio) -> void:
	_quitar([e])


## La muralla entera de la que forma parte un trozo: todos los que se tocan, con sus puertas.
func entera(e: Edificio) -> Array:
	var suyas := [e]
	var i := 0
	while i < suyas.size():
		var borde := hueco_de(suyas[i])
		for otra: Edificio in juego.edificios.get_children():
			if otra.vida > 0 and otra.tipo in ["muralla", "puerta"] and otra not in suyas:
				var toca := borde.grow(1).intersection(hueco_de(otra))
				# Tocarse solo por la punta no cuenta.
				if toca.size.x + toca.size.y > 4:
					suyas.append(otra)
		i += 1
	return suyas


func quitar_entera(e: Edificio) -> void:
	_quitar(entera(e))


func _quitar(cuales: Array) -> void:
	if juego.ui.activa or juego.ui.fin or cuales.any(func(e: Edificio) -> bool: return not is_instance_valid(e) or e.vida <= 0):
		return
	juego._cerrar_menu()
	for e: Edificio in cuales:
		juego.ui.madera += devuelve(e)
		_retirar(e)
	juntar()
	Sonidos.sonar(juego.get_tree(), "destruido")
	juego.ui.actualizar("Recuperas la mitad de la madera")


## Cada trozo de muralla se dibuja unido a los que tiene al lado: este 1, oeste 2, sur 4 y norte 8.
func juntar() -> void:
	var hay := []
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and es_obra(e):
			hay.append([e.position, e.tipo, e.get_meta("vertical", false)])
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and e.tipo == "muralla":
			e.set_meta("forma", _forma(e.position, hay))


## hay: [sitio, tipo, vertical] de todo lo que puede tener al lado.
func _forma(sitio: Vector2, hay: Array) -> int:
	var forma := 0
	for otra: Array in hay:
		var d: Vector2 = otra[0] - sitio
		var puerta: bool = otra[1] == "puerta"
		# A una puerta solo se une por los postes.
		if absf(d.x) == LADO * (1.5 if puerta else 1.0) and absf(d.y) < LADO and not (puerta and otra[2]):
			forma |= 1 if d.x > 0 else 2
		elif absf(d.y) == LADO * (1.5 if puerta else 1.0) and absf(d.x) < LADO and not (puerta and not otra[2]):
			forma |= 4 if d.y > 0 else 8
	return forma


## El suelo lleva el agua marcada en la transparencia: ver modelar_mapa.py.
func leer_agua(suelo: Image) -> void:
	_agua = suelo.duplicate()
	_agua.resize(int(juego._tamano.x) / 4, int(juego._tamano.y) / 4, Image.INTERPOLATE_NEAREST)


func _moja(p: Vector2) -> bool:
	return _agua.get_pixelv(Vector2i(p / 4).clamp(Vector2i.ZERO, _agua.get_size() - Vector2i.ONE)).a8 < 253


## Lo que se va a poner, transparente: con un marco verde lo del plano, en ocre el tramo que sigue al raton y en rojo lo que no cabe.
func dibujar(lienzo: Node2D) -> void:
	if con_plano():
		_dibujar_plano(lienzo)
		return
	# Hasta donde llega la torreta elegida.
	var elegida: Edificio = juego.ui.edificio if juego.menu.visible and is_instance_valid(juego.ui.edificio) else null
	if elegida and elegida.tipo == "torreta" and elegida.vida > 0:
		lienzo.draw_arc(juego._visto(elegida.position), elegida.datos.alcance * Unidad.CASILLA, 0, TAU, 64, Color(Piezas.ORO, 0.5), 1.5)
	if colocando.is_empty() or not juego._raton_en_mapa():
		return
	var centro := centrar(juego._punto_raton())
	var bien: bool = juego.ui.madera >= PRECIOS[colocando] and pega(centro).is_empty()
	var color := Color("98ee84") if bien else Color("f0523c")
	_dibujar_cosa(lienzo, {"tipo": colocando, "sitio": centro, "vertical": false}, 0, color)
	if colocando == "torreta":
		lienzo.draw_arc(juego._visto(centro), Edificio.EDIFICIOS.torreta.alcance * Unidad.CASILLA, 0, TAU, 64, Color(color, 0.5), 1.5)


func _dibujar_plano(lienzo: Node2D) -> void:
	var hay := []
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and es_obra(e):
			hay.append([e.position, e.tipo, e.get_meta("vertical", false)])
	var cosas := []
	for t in plano:
		cosas.append([t, Color("98ee84")])
	for t in _siguiente:
		cosas.append([t, Piezas.ORO])
	for c: Array in cosas:
		if c[0].pega.is_empty():
			hay.append([c[0].sitio, c[0].tipo, c[0].vertical])
	cosas.sort_custom(func(a: Array, b: Array) -> bool: return a[0].sitio.y < b[0].sitio.y)
	for c: Array in cosas:
		var t: Dictionary = c[0]
		if t.pega.is_empty():
			_dibujar_cosa(lienzo, t, (3 if t.vertical else 0) if t.tipo == "puerta" else _forma(t.sitio, hay), c[1])
		elif not _ocupado(t.sitio):      # donde ya hay muralla no hace falta nada
			lienzo.draw_rect(hueco(juego._visto(t.sitio)).grow(-3), Color(Color("f0523c"), 0.35))
	if colocando == "muralla" and not esquinas.is_empty():
		lienzo.draw_rect(hueco(juego._visto(esquinas[-1])).grow(2), Piezas.CREMA, false, 1.5)


func _dibujar_cosa(lienzo: Node2D, t: Dictionary, fotograma: int, color: Color) -> void:
	var visto: Vector2 = juego._visto(t.sitio)
	var zona := hueco(visto, t.vertical, t.tipo)
	lienzo.draw_rect(zona, Color(color, 0.25))
	var listo := Figura._preparar(juego.OBRAS[t.tipo])
	var dibujo: Texture2D = listo.dibujos.get_frame_texture("reposo_0", fotograma)
	lienzo.draw_texture_rect(dibujo, Rect2(visto - listo.apoyo * Figura.ESCALA, dibujo.get_size() * Figura.ESCALA), false, Color(1, 1, 1, 0.7))
	lienzo.draw_rect(zona, Color(color, 0.8), false, 1.0)
