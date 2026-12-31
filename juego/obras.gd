extends RefCounted
## Lo que se construye con madera: murallas con puertas y torretas. Se eligen en el menu de la choza de madera, entre oleadas.
## De la muralla se dibuja antes el plano entero, marcando esquinas, y «Construir» lo levanta de golpe. Tapan el paso: los
## dinosaurios las rodean y, si no queda ningun hueco, las rompen. Las puertas dejan pasar a la tribu, y solo a ella.

## Un trozo de muralla ocupa cuatro sitios seguidos y cae entero. Si topa con la roca, con una puerta o con otra obra se
## recorta, y solo cuesta (y aguanta) los sitios que ocupa.
const TROZO := 4
const POR_SITIO := 5
## Lo que cuesta cada una; la muralla, el trozo entero.
const PRECIOS := {"muralla": 20, "torreta": 80, "puerta": 15}
const NOMBRES := {"muralla": "Muralla", "torreta": "Torreta", "puerta": "Puerta"}
## Lo que hay de mas en cada retrato e icono de la madera: ver iconos_madera.py.
const DIBUJOS := {"muralla": 1, "torreta": 2, "puerta": 3}
## Lo que cambia la torreta al mejorarla. El nivel de cada una esta en su mejoras[0]: 0, 1 o 2.
const NIVELES := [
	{"cuesta": 0, "dano": 18, "vida": 300, "alcance": 14, "dibujos": "res://disenos/edificios/torreta"},
	{"cuesta": 35, "dano": 28, "vida": 450, "alcance": 15, "dibujos": "res://disenos/edificios/torreta_2"},
	{"cuesta": 50, "dano": 44, "vida": 650, "alcance": 16, "dibujos": "res://disenos/edificios/torreta_3"},
]
## Madera de cada ronda superada segun las mejoras de la choza, y lo que da al levantarla la primera vez.
const POR_RONDA := [40, 60, 80, 100]
const AL_EMPEZAR := 40
## Se construye en cuadrados de este lado, que caen cada media pieza para poder arrimarlos a las paredes.
const LADO := 24.0
const REJA := 12.0
## Las entradas de los dinosaurios quedan libres.
const ENTRADA := 150.0

const CHOZAS := {
	"trueque": {"nombre": "Intercambios", "detalle": "Cambia tus recursos"},
	"trampero": {"nombre": "Trampería", "detalle": "Coloca trampas"}
}
const OFERTAS := {
	"carne_huesos": {"paga": "huesos", "recibe": "carne", "cantidad": 50},
	"carne_madera": {"paga": "madera", "recibe": "carne", "cantidad": 40},
	"madera_huesos": {"paga": "huesos", "recibe": "madera", "cantidad": 60}
}
const TRAMPAS := {
	"estacas": {"nombre": "Estacas", "huesos": 10, "madera": 30, "detalle": "60 de daño en un radio de 3 casillas."},
	"foso": {"nombre": "Foso", "huesos": 30, "madera": 40, "detalle": "Inmoviliza a un dinosaurio terrestre durante 4 s."}
}
var pagadas := {}
var trampas: Array[Dictionary] = []
var juego
## Lo que se esta colocando, o "". Con la muralla y la puerta se dibuja un plano.
var colocando := ""
## El plano: las esquinas marcadas y las puertas, cada una con los dos trozos que ocupa.
var esquinas: Array[Vector2] = []
## Los trozos que llegan a cada esquina, cada uno con sus sitios. A la primera no llega ninguno.
var _tramos := []
var puertas: Array = []
## Lo que sale de ahi: {tipo, sitio, vertical, largo, pega}. sitio es el centro y largo, los sitios que ocupa. Con pega no se construye. Y lo mismo del tramo que sigue al raton.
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
func choza(tipo := "lena") -> Edificio:
	for e: Edificio in juego.edificios.get_children():
		if e.tipo == tipo and e.vida > 0:
			return e
	return null


## La madera de una ronda superada. Sin choza no hay.
func por_ronda() -> int:
	var e := choza()
	return POR_RONDA[e.mejoras[0]] if e else 0


## En cualquier sitio, como las demas. Sin decir cual, en el del oeste o en el primero libre.
func levantar_choza(sitio := -1, punto := Vector2.INF) -> void:
	var ui = juego.ui
	var precio: int = ui.precio_madera()
	if ui.activa or ui.fin or choza() or ui.huesos < precio:
		return
	if not punto.is_finite():
		if sitio < 0:
			sitio = juego._sitio_para(juego.sitios.size() - 1)
		if sitio < 0 or not juego._sitio_libre(sitio):
			return
		punto = juego.claro + juego.sitios[sitio]
	var e := Edificio.levantar("lena", punto)
	juego.edificios.add_child(e)
	ui.huesos -= precio
	if not ui.madera_desbloqueada:
		ui.madera_desbloqueada = true
		ui.madera += AL_EMPEZAR
	juego._actualizar_poblado()
	juego._elegir_edificio(e)
	Sonidos.sonar(juego.get_tree(), "construir")
	ui.actualizar("Choza lista · Elige qué construir con la madera")


## Cada nivel da mas madera por ronda. Se paga con huesos, no con carne como las de las tropas.
func mejorar() -> void:
	var ui = juego.ui
	var e := choza()
	if ui.activa or ui.fin or not e or e.mejoras[0] >= Edificio.MEJORA_MAX:
		return
	var precio: int = ui.precio_mejora(e.mejoras[0])
	if ui.huesos < precio:
		return
	ui.huesos -= precio
	e.mejoras[0] += 1
	Sonidos.sonar(juego.get_tree(), "mejorar")
	e.efecto("mejorar")
	e.get_meta("figura").brillar()
	ui.actualizar("Ahora ganas %d de madera por ronda" % por_ronda())


func precio_servicio(tipo: String) -> int:
	return 0 if pagadas.has(tipo) else 40


func levantar_servicio(sitio: int, tipo: String, punto := Vector2.INF) -> void:
	var ui = juego.ui
	var precio := precio_servicio(tipo)
	if ui.activa or ui.fin or choza(tipo) or ui.huesos < precio or (not punto.is_finite() and not juego._sitio_libre(sitio)):
		return
	var e := Edificio.levantar(tipo, punto if punto.is_finite() else juego.claro + juego.sitios[sitio])
	juego.edificios.add_child(e)
	ui.huesos -= precio
	pagadas[tipo] = true
	juego._actualizar_poblado()
	juego._elegir_edificio(e)
	Sonidos.sonar(juego.get_tree(), "construir")


func intercambiar(id: String) -> void:
	var ui = juego.ui
	var oferta: Dictionary = OFERTAS[id]
	if ui.activa or ui.fin or not choza("trueque") or ui[oferta.paga] < 100:
		return
	ui[oferta.paga] -= 100
	ui[oferta.recibe] += oferta.cantidad
	ui.actualizar("Recibes %d de %s" % [oferta.cantidad, oferta.recibe])


# ---- Colocar ----

func empezar(tipo: String) -> void:
	if juego.ui.activa or juego.ui.fin or not choza("trampero" if tipo in TRAMPAS else "lena"):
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
	_tramos.clear()
	puertas.clear()
	plano.clear()
	_siguiente.clear()
	_senalado = Vector2.INF
	_pulsado = Vector2.INF


func _avisar() -> void:
	if colocando in TRAMPAS:
		juego.ui.actualizar("%s · Pulsa para colocar · Clic derecho termina" % TRAMPAS[colocando].nombre)
		return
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
		_tramos.append([])
	else:
		var tramo := _tramo(p)
		if tramo.is_empty():
			return
		esquinas.append(tramo[-1][-1])
		_tramos.append(tramo)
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
		_tramos.pop_back()
	_rehacer()


## Los trozos que van de la ultima esquina a un punto. Casi recto es recto; en diagonal va a escalones, sin huecos.
func _tramo(hasta: Vector2) -> Array:
	var donde := esquinas[-1]
	var falta := hasta - donde
	if absf(falta.y) < absf(falta.x) * 0.27:
		hasta.y = donde.y
	elif absf(falta.x) < absf(falta.y) * 0.27:
		hasta.x = donde.x
	var trozos := []
	for i in 80:
		falta = hasta - donde
		if maxf(absf(falta.x), absf(falta.y)) < LADO * TROZO / 2:
			break
		var paso := Vector2(signf(falta.x), 0) * LADO if absf(falta.x) > absf(falta.y) else Vector2(0, signf(falta.y)) * LADO
		# El primero de todos cuenta con la esquina de la que sale.
		var trozo: Array[Vector2] = []
		if i == 0 and esquinas.size() == 1:
			trozo.append(donde)
		while trozo.size() < TROZO:
			donde += paso
			trozo.append(donde)
		trozos.append(trozo)
	return trozos


## Un trozo suelto, de oeste a este.
func _suelto(desde: Vector2) -> Array[Vector2]:
	var trozo: Array[Vector2] = []
	for i in TROZO:
		trozo.append(desde + Vector2(i * LADO, 0))
	return trozo


## Lo que se puede levantar de un trozo: se corta donde algo no cabe. vistos: sitio -> su pega, para no mirarlo dos veces ni
## repetirlo. fuera: los sitios que se quedan las puertas. ultimo: el del final de un tramo; si topa con la roca acaba ahi,
## para no dejar (ni cobrar) una sobra al otro lado.
func _piezas(trozo: Array, vistos: Dictionary, fuera := [], ultimo := false) -> Array[Dictionary]:
	var piezas: Array[Dictionary] = []
	var buenos: Array[Vector2] = []
	for sitio: Vector2 in trozo:
		if vistos.has(sitio):
			continue
		vistos[sitio] = pega(sitio)
		if not vistos[sitio].is_empty():
			piezas.append({"tipo": "muralla", "sitio": sitio, "vertical": false, "largo": 1, "pega": vistos[sitio]})
			if ultimo and not buenos.is_empty() and not _ocupado(sitio):
				break
		elif sitio not in fuera:
			buenos.append(sitio)
	return piezas + partir(buenos)


## Junta los sitios seguidos en trozos de cuatro como mucho.
func partir(sitios: Array[Vector2]) -> Array[Dictionary]:
	var piezas: Array[Dictionary] = []
	var i := 0
	while i < sitios.size():
		var fin := i
		while fin + 1 < sitios.size() and fin + 1 - i < TROZO:
			var paso := sitios[fin + 1] - sitios[fin]
			if not is_equal_approx(paso.length(), LADO) or fin > i and paso != sitios[i + 1] - sitios[i] or juego._en_cima(sitios[fin + 1]) != juego._en_cima(sitios[i]):
				break
			fin += 1
		piezas.append({"tipo": "muralla", "sitio": (sitios[i] + sitios[fin]) / 2, "vertical": sitios[i].y != sitios[fin].y, "largo": fin - i + 1, "pega": ""})
		i = fin + 1
	return piezas


## Vuelve a sacar el plano de las esquinas y las puertas. Solo al cambiar algo: mirar si cabe cada trozo cuesta.
func _rehacer() -> void:
	_trazar([])
	var trozos := _trozos()
	puertas = puertas.filter(func(par: Array) -> bool: return par[0] in trozos and par[1] in trozos)
	if not puertas.is_empty():
		var fuera := []
		for par: Array in puertas:
			fuera += par
		_trazar(fuera)
		for par: Array in puertas:
			plano.append(_puerta(par))
	_senalado = Vector2.INF
	juego.menu.refrescar()


func _trazar(fuera: Array) -> void:
	plano.clear()
	var vistos := {}
	if esquinas.size() == 1:
		plano = _piezas(_suelto(esquinas[0]), vistos, fuera)
	for tramo: Array in _tramos:
		for trozo: Array in tramo:
			plano += _piezas(trozo, vistos, fuera, is_same(trozo, tramo[-1]))


func _puerta(par: Array) -> Dictionary:
	return {"tipo": "puerta", "sitio": (par[0] + par[1]) / 2, "vertical": par[0].x == par[1].x, "largo": 2, "pega": ""}


## Los sitios con muralla, en el plano o ya construida.
func _trozos() -> Array[Vector2]:
	var sitios: Array[Vector2] = []
	for t in plano:
		if t.tipo == "muralla" and t.pega.is_empty():
			sitios.append_array(sitios_de(t.sitio, t.vertical, t.largo))
	for e: Edificio in juego.edificios.get_children():
		if e.tipo == "muralla" and e.vida > 0:
			sitios.append_array(trozos_de(e))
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
	if t.tipo == "muralla":
		return POR_SITIO * t.largo
	var precio: int = PRECIOS[t.tipo]
	if t.tipo == "puerta":
		for e: Edificio in juego.edificios.get_children():
			if e.tipo == "muralla" and e.vida > 0:
				for sitio in trozos_de(e):
					if hueco(t.sitio, t.vertical, "puerta").has_point(sitio):
						precio -= POR_SITIO
	return precio


func precio_plano(con_raton := false) -> int:
	return (_a_la_vista() if con_raton else plano).reduce(func(suma: int, t: Dictionary) -> int: return suma + _precio(t), 0)


## El plano con el tramo que sigue al raton. Con una sola esquina, su trozo suelto deja sitio al tramo que se esta marcando.
func _a_la_vista() -> Array[Dictionary]:
	return _siguiente if esquinas.size() == 1 and colocando == "muralla" and not _siguiente.is_empty() else plano + _siguiente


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
			_levantar(t.tipo, t.sitio, t.vertical, t.largo)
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


## largo: los sitios que ocupa un trozo de muralla.
## ya_estaba: es lo que queda de un trozo que ya habia, asi que no se dibuja cayendo como uno nuevo.
func _levantar(tipo: String, sitio: Vector2, vertical := false, largo := 1, ya_estaba := false) -> void:
	if tipo == "puerta":
		for otra: Edificio in juego.edificios.get_children():
			if otra.tipo != "muralla" or otra.vida <= 0 or not hueco_de(otra).intersects(hueco(sitio, vertical, tipo)):
				continue
			# Lo que sobra del trozo a cada lado de la puerta se queda.
			var resto := trozos_de(otra).filter(func(s: Vector2) -> bool: return not hueco(sitio, vertical, tipo).has_point(s))
			_retirar(otra)
			for t in partir(resto):
				_levantar("muralla", t.sitio, t.vertical, t.largo, true)
	var e := Edificio.levantar(tipo, sitio)
	if ya_estaba:
		e.set_meta("ya_estaba", true)
	e.set_meta("vertical", vertical)
	if tipo == "puerta":
		e.set_meta("forma", 3 if vertical else 0)
	elif tipo == "muralla":
		e.set_meta("largo", largo)
		e.medio_largo = (Vector2.DOWN if vertical else Vector2.RIGHT) * LADO * (largo - 1) / 2.0
		e.datos = e.datos.duplicate()
		e.datos.vida *= largo
		e.vida = e.datos.vida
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
	if juego.ui.activa and not trampas.is_empty():
		_activar_trampas()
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
				_siguiente.append(_puerta(par))
		elif esquinas.is_empty():
			_siguiente = _piezas(_suelto(centrar(p)), {})
		else:
			var vistos := {}
			if esquinas.size() > 1:
				for t in plano:
					for donde in sitios_de(t.sitio, t.vertical, t.largo):
						vistos[donde] = ""
			var tramo := _tramo(p)
			for trozo: Array in tramo:
				_siguiente += _piezas(trozo, vistos, [], is_same(trozo, tramo[-1]))
	juego.menu.refrescar()


## El centro del cuadrado donde caeria. Cerca de otra obra se arrima a ella, para no dejar medio hueco.
func centrar(p: Vector2) -> Vector2:
	var mejor := (p / REJA).round() * REJA
	var lejos := LADO * 0.75
	for e: Edificio in juego.edificios.get_children():
		if e.vida <= 0 or not es_obra(e) or not hueco_de(e).grow(LADO * 1.5).has_point(p):
			continue
		for sitio in trozos_de(e):
			for lado: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var largo := LADO * 1.5 if e.tipo == "puerta" and (lado.y != 0) == e.get_meta("vertical") else LADO
				var junto := sitio + lado * largo
				if junto.distance_to(p) < lejos and not _ocupado(junto):
					mejor = junto
					lejos = junto.distance_to(p)
	return mejor


func _ocupado(centro: Vector2) -> bool:
	for t in trampas:
		if hueco(t.sitio).intersects(hueco(centro)):
			return true
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and (hueco_de(e) if es_obra(e) else juego._huella(e.position)).intersects(hueco(centro)):
			return true
	return false


static func hueco(centro: Vector2, vertical := false, tipo := "", largo := 1) -> Rect2:
	if tipo == "puerta":
		largo = 2
	var mide := Vector2(1, largo) * LADO if vertical else Vector2(largo, 1) * LADO
	return Rect2(centro - mide / 2, mide)


## Lo que ocupa una obra, en su sitio o donde se diga.
static func hueco_de(e: Unidad, centro := Vector2.INF) -> Rect2:
	return hueco(e.position if centro == Vector2.INF else centro, e.get_meta("vertical", false), e.tipo, e.get_meta("largo", 1))


## Los centros de los sitios que ocupa un trozo.
static func sitios_de(centro: Vector2, vertical: bool, largo: int) -> Array[Vector2]:
	var sitios: Array[Vector2] = []
	for i in largo:
		sitios.append(centro + (Vector2.DOWN if vertical else Vector2.RIGHT) * LADO * (i - (largo - 1) / 2.0))
	return sitios


static func trozos_de(e: Unidad) -> Array[Vector2]:
	return sitios_de(e.position, e.get_meta("vertical", false), e.get_meta("largo", 1))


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


## Construye una sola cosa, sin plano, si se puede: una torreta o, en las pruebas, un sitio de muralla. Devuelve por que no.
func poner(p: Vector2, arrimar := true) -> String:
	var ui = juego.ui
	if colocando in TRAMPAS:
		return _poner_trampa(centrar(p))
	var precio: int = POR_SITIO if colocando == "muralla" else PRECIOS[colocando]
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


func _poner_trampa(centro: Vector2) -> String:
	var ui = juego.ui
	var ficha: Dictionary = TRAMPAS[colocando]
	if ui.activa or ui.fin or not choza("trampero"):
		return "Necesitas la trampería entre oleadas"
	if ui.huesos < ficha.huesos or ui.madera < ficha.madera:
		return "Necesitas %d huesos y %d de madera" % [ficha.huesos, ficha.madera]
	var mal := pega(centro)
	if not mal.is_empty():
		return mal
	if juego._en_cima(centro):
		return "Los dinosaurios no suben a las mesetas"
	ui.huesos -= ficha.huesos
	ui.madera -= ficha.madera
	trampas.append({"tipo": colocando, "sitio": centro})
	Sonidos.sonar(juego.get_tree(), "construir")
	_avisar()
	return ""


func _activar_trampas() -> void:
	var enemigos: Array = juego.get_tree().get_nodes_in_group("enemigos")
	for i in range(trampas.size() - 1, -1, -1):
		var t := trampas[i]
		for u: Unidad in enemigos:
			if u.vida <= 0 or u.demora > 0 or u.volador or u.position.distance_to(t.sitio) > REJA + u.datos.radio:
				continue
			trampas.remove_at(i)
			if t.tipo == "foso":
				u.congelar(4.0)
			else:
				for otro: Unidad in enemigos:
					if otro.vida > 0 and otro.demora <= 0 and not otro.volador and otro.position.distance_to(t.sitio) <= 3 * Unidad.CASILLA + otro.datos.radio:
						otro.recibir_dano(60)
			break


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
	var gastado: int = POR_SITIO * e.get_meta("largo", 1) if e.tipo == "muralla" else PRECIOS[e.tipo]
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
	e.get_meta("figura").brillar()
	e.efecto("mejorar")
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
		e.efecto("vender")
		e.get_meta("figura").despedir("deshacer")
		_retirar(e)
	juntar()
	Sonidos.sonar(juego.get_tree(), "destruido")
	juego.ui.actualizar("Recuperas la mitad de la madera")


## Cada sitio de muralla se dibuja unido a los que tiene al lado: este 1, oeste 2, sur 4 y norte 8. Los de en medio de un
## trozo van sin poste: 16 mas.
func juntar() -> void:
	var hay := _para_unir()
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and e.tipo == "muralla":
			e.set_meta("formas", _formas(trozos_de(e), hay))


func _para_unir() -> Array:
	var hay := []
	for e: Edificio in juego.edificios.get_children():
		if e.vida > 0 and es_obra(e):
			for sitio in trozos_de(e):
				hay.append([sitio, e.tipo, e.get_meta("vertical", false)])
	return hay


func _formas(sitios: Array[Vector2], hay: Array) -> Array:
	return range(sitios.size()).map(func(i: int) -> int: return _forma(sitios[i], hay) + (16 if i > 0 and i < sitios.size() - 1 else 0))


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
func dibujar_trampa(lienzo: CanvasItem, tipo: String, p: Vector2, borde: Color) -> void:
	var suelo := Rect2(p - Vector2(12, 8), Vector2(24, 16))
	lienzo.draw_rect(suelo, Color("39231b"))
	lienzo.draw_rect(suelo, borde, false, 2)
	if tipo == "estacas":
		for x in [-6, 0, 6]:
			lienzo.draw_rect(Rect2(p + Vector2(x - 2, -6), Vector2(4, 12)), Color("b58048"))
			lienzo.draw_rect(Rect2(p + Vector2(x - 1, -10), Vector2(2, 6)), Color("ffe6ae"))
	else:
		lienzo.draw_rect(suelo.grow(-4), Color("140f0c"))
		for x in [-6, 0, 6]:
			lienzo.draw_rect(Rect2(p + Vector2(x, -6), Vector2(2, 6)), Color("99824e"))


func dibujar(lienzo: Node2D) -> void:
	for t in trampas:
		dibujar_trampa(lienzo, t.tipo, juego._visto(t.sitio), Color("d59d57"))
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
	if colocando in TRAMPAS:
		var ficha: Dictionary = TRAMPAS[colocando]
		var cabe: bool = juego.ui.madera >= ficha.madera and juego.ui.huesos >= ficha.huesos and pega(centro).is_empty() and not juego._en_cima(centro)
		dibujar_trampa(lienzo, colocando, juego._visto(centro), Color("98ee84") if cabe else Color("f0523c"))
		return
	var bien: bool = juego.ui.madera >= PRECIOS[colocando] and pega(centro).is_empty()
	var color := Color("98ee84") if bien else Color("f0523c")
	_dibujar_cosa(lienzo, {"tipo": colocando, "sitio": centro, "vertical": false, "largo": 1}, [0], color)
	if colocando == "torreta":
		lienzo.draw_arc(juego._visto(centro), Edificio.EDIFICIOS.torreta.alcance * Unidad.CASILLA, 0, TAU, 64, Color(color, 0.5), 1.5)


func _dibujar_plano(lienzo: Node2D) -> void:
	var hay := _para_unir()
	var cosas := []
	for t in _a_la_vista():
		cosas.append([t, Piezas.ORO if t in _siguiente else Color("98ee84")])
	for c: Array in cosas:
		if c[0].pega.is_empty():
			for sitio in [c[0].sitio] if c[0].tipo == "puerta" else sitios_de(c[0].sitio, c[0].vertical, c[0].largo):
				hay.append([sitio, c[0].tipo, c[0].vertical])
	cosas.sort_custom(func(a: Array, b: Array) -> bool: return a[0].sitio.y < b[0].sitio.y)
	for c: Array in cosas:
		var t: Dictionary = c[0]
		if t.pega.is_empty():
			_dibujar_cosa(lienzo, t, [3 if t.vertical else 0] if t.tipo == "puerta" else _formas(sitios_de(t.sitio, t.vertical, t.largo), hay), c[1])
		elif not _ocupado(t.sitio):      # donde ya hay muralla no hace falta nada
			lienzo.draw_rect(hueco(juego._visto(t.sitio)).grow(-3), Color(Color("f0523c"), 0.35))
	if colocando == "muralla" and not esquinas.is_empty():
		lienzo.draw_rect(hueco(juego._visto(esquinas[-1])).grow(2), Piezas.CREMA, false, 1.5)


## fotogramas: uno por cada sitio de la muralla; los demas, uno solo.
func _dibujar_cosa(lienzo: Node2D, t: Dictionary, fotogramas: Array, color: Color) -> void:
	var zona := hueco(juego._visto(t.sitio), t.vertical, t.tipo, t.largo)
	lienzo.draw_rect(zona, Color(color, 0.25))
	var listo := Figura._preparar(juego.OBRAS[t.tipo])
	var sitios: Array[Vector2] = sitios_de(t.sitio, t.vertical, fotogramas.size())
	for i in sitios.size():
		var dibujo: Texture2D = listo.dibujos.get_frame_texture("reposo_0", fotogramas[i])
		lienzo.draw_texture_rect(dibujo, Rect2(juego._visto(sitios[i]) - listo.apoyo * Figura.ESCALA, dibujo.get_size() * Figura.ESCALA), false, Color(1, 1, 1, 0.7))
	lienzo.draw_rect(zona, Color(color, 0.8), false, 1.0)
