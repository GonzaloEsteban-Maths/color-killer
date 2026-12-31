extends SceneTree
## Comprueba que la tribu obedece: mover, atacar a un enemigo y retirarse. En la selva.
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_mando.gd

const P := Vector2(1025, 650)
var fallos := 0
var juego: Node2D
var ordenes


func _initialize() -> void:
	_probar.call_deferred()


func _ver(texto: String, ok: bool, dato: Variant = "") -> void:
	if not ok:
		fallos += 1
	print("bien  " if ok else "FALLO ", texto, "  ", dato)


func _pasos(n: int) -> void:
	for i in n:
		await physics_frame


func _tropas(e: Escuadron) -> Array:
	return juego._unidades.get_children().filter(func(u: Unidad) -> bool: return u.vida > 0 and juego._grupo_de(u) == e)


## Un escuadron de ese tipo, ya en combate.
func _escuadron(tipo: int, p: Vector2) -> Escuadron:
	var choza := Edificio.levantar("campamento", juego.claro + juego.sitios[0], tipo)
	juego.edificios.add_child(choza)
	choza.subir_nivel()
	var e: Escuadron = choza.escuadrones[-1]
	juego._llevar_grupo(e, p)
	for u: Unidad in _tropas(e):
		u.activa = true
		u.prisa = 1.35
	return e


## Un enemigo que no pelea ni muere: solo se mueve si lo mueve la prueba.
func _blanco(p: Vector2, tipo := "triceratops") -> Unidad:
	var u: Unidad = juego._enemigo(tipo, p, [] as Array[Vector2])
	u.activa = true
	u.datos = u.datos.duplicate()
	u.datos.vida = 100000
	u.vida = 100000
	u.set_physics_process(false)
	return u


func _limpiar() -> void:
	ordenes.soltar()
	for u: Node in juego._unidades.get_children() + juego.edificios.get_children().filter(func(e: Edificio) -> bool: return e != juego.hoguera):
		u.get_parent().remove_child(u)
		u.queue_free()


func _probar() -> void:
	seed(1)
	juego = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	ordenes = juego._ordenes
	juego.set_process(false)
	juego.ui.activa = true
	await _seleccion()
	await _mover()
	await _atacar()
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)


func _seleccion() -> void:
	var uno := _escuadron(0, P)
	var dos := _escuadron(1, P + Vector2(0, 90))
	ordenes.elegir([uno])
	ordenes.elegir([uno, dos], true)
	_ver("Mayusculas y recuadro suman", ordenes.seleccion.size() == 2)
	ordenes.elegir([uno, dos], true)
	_ver("Mayusculas y recuadro quitan si ya estaban todos", ordenes.seleccion.is_empty())
	var t := _blanco(P + Vector2(120, 0))
	var cuerpo: Rect2 = juego._cuerpo(t)
	var fuera: float = Mando.MARGEN_CLIC / juego.get_node("Camara").zoom.x
	_ver("vale pulsar al lado del enemigo", ordenes._enemigo_en(Vector2(cuerpo.end.x + fuera * 0.8, t.position.y - 5)) == t)
	_ver("pero no lejos", ordenes._enemigo_en(Vector2(cuerpo.end.x + fuera * 2 + 10, t.position.y - 5)) == null)
	_limpiar()


func _mover() -> void:
	# Repetir el clic no frena.
	var hechos := []
	for repite: bool in [false, true]:
		var e := _escuadron(0, P)
		ordenes.elegir([e])
		var u: Unidad = _tropas(e)[0]
		var antes := u.position
		ordenes._marchar(P + Vector2(300, 0), false)
		for k in 20:
			await _pasos(6)
			if repite:
				ordenes._marchar(P + Vector2(300 + k % 2, 0), false)
		hechos.append(u.position.distance_to(antes))
		_limpiar()
	_ver("repetir la orden no frena", hechos[1] > hechos[0] * 0.95, hechos)
	# Diez ordenes seguidas: manda la ultima.
	var e := _escuadron(0, P)
	ordenes.elegir([e])
	for k in 10:
		ordenes._marchar(P + Vector2.from_angle(k * 2.0) * 120, false)
		await _pasos(4)
	ordenes._marchar(P + Vector2(120, 0), false)
	await _pasos(60 * 8)
	_ver("diez ordenes: van a la ultima", _tropas(e).all(func(u: Unidad) -> bool: return u.position.distance_to(P + Vector2(120, 0)) < 45))
	_limpiar()
	# Nadie se queda sin orden por caerle una roca.
	var varios := [_escuadron(0, P), _escuadron(1, P + Vector2(0, 80)), _escuadron(5, P + Vector2(0, -80)), _escuadron(2, P + Vector2(-80, 0))]
	ordenes.elegir(varios)
	var suyas: Array = ordenes.tropas()
	var sin := 0
	var clics := 0
	var peor := 0.0
	var suma := 0.0
	for x in range(400, 1700, 100):
		for y in range(300, 1200, 100):
			for u: Unidad in suyas:
				u.meta_marcha = Vector2.INF
			var antes := Time.get_ticks_usec()
			ordenes._marchar(Vector2(x, y), false)
			var ms := (Time.get_ticks_usec() - antes) / 1000.0
			peor = maxf(peor, ms)
			suma += ms
			clics += 1
			sin += suyas.filter(func(u: Unidad) -> bool: return not u.meta_marcha.is_finite()).size()
	_ver("todas reciben la orden", sin == 0, "%d sin orden · %.2f ms de media, %.2f el peor" % [sin, suma / clics, peor])
	_limpiar()


func _atacar() -> void:
	# A un enemigo que se aleja, los que pegan de cerca y los que disparan.
	for tipo: int in [0, 1, 2]:
		var e := _escuadron(tipo, P)
		ordenes.elegir([e])
		var t := _blanco(P + Vector2(130, 0))
		ordenes._atacar(t)
		for k in 720:
			t.position.x += 14.0 / 60
			await physics_frame
		_ver("persiguen y atacan, tropa %d" % tipo, t.vida < 100000 and _tropas(e).all(func(u: Unidad) -> bool: return u.senalado == t and u.position.distance_to(t.position) < 75 + u.datos.get("alcance", 0) * 12), 100000 - t.vida)
		# Al caer, a por el siguiente.
		if tipo == 0:
			var otro := _blanco(t.position + Vector2(60, 0))
			t.recibir_dano(200000)
			await _pasos(240)
			_ver("al caer van a por otro", otro.vida < 100000, 100000 - otro.vida)
		_limpiar()
	# Retirada, avance y cambio de enemigo en pleno golpe.
	for que: String in ["mover", "avanzar", "atacar"]:
		var e := _escuadron(0, P)
		ordenes.elegir([e])
		var t := _blanco(P + Vector2(55, 0))
		var lejos := _blanco(P + Vector2(-250, 0))
		ordenes._atacar(t)
		var u: Unidad = _tropas(e)[0]
		for k in 600:
			await physics_frame
			if u.animation == "atacar" and u.is_playing() and u.frame == 1:
				break
		if que == "avanzar":
			juego._unidades.remove_child(t)      # ya no hay a quien pegar
			t.queue_free()
			await _pasos(1)
		var desde := u.position
		if que == "atacar":
			ordenes._atacar(lejos)
		else:
			ordenes._marchar(P + Vector2(-200, 0), que == "avanzar")
		var tarda := 0
		while u.position.distance_to(desde) < 2 and tarda < 200:
			await physics_frame
			tarda += 1
		_ver("en pleno golpe obedecen al momento: " + que, tarda <= 9, "%d ms" % (tarda * 1000 / 60))
		_limpiar()
	# A quien vuela no le pegan los guerreros, pero lo acompanan.
	var e := _escuadron(0, P)
	ordenes.elegir([e])
	var ave := _blanco(P + Vector2(200, 0))
	ave.volador = true
	ave.set_meta("figura", {"vuelo": 0.0})
	ordenes._atacar(ave)
	await _pasos(300)
	_ver("acompanan a quien vuela", _tropas(e).all(func(u: Unidad) -> bool: return u.position.distance_to(ave.position) < 90) and ave.vida == 100000)
	_limpiar()
