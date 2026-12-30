extends SceneTree
## Prueba automatica del gestor de efectos (juego/efectos.gd). No forma parte del juego.
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_efectos.gd
## Usa unos cuadrados blancos inventados, que el juego no tiene.

const FALSOS := {
	"chispa": {"cantidad": 10, "prioridad": Efectos.BAJA, "dura": [0.5, 0.5]},
	"clave": {"cantidad": 10, "prioridad": Efectos.CRITICA, "dura": [0.5, 0.5]},
	"sangre": {"cantidad": 4, "prioridad": Efectos.BAJA, "sangre": true, "agrupa": 48.0},
	"golpes": {"cantidad": 6, "prioridad": Efectos.MEDIA, "agrupa": 48.0, "dura": [0.5, 0.5]},
	"mancha": {"cantidad": 1, "prioridad": Efectos.BAJA, "suelo": true, "dura": [5, 5], "velocidad": [0, 0]},
	"muerte": {"cantidad": 1, "prioridad": Efectos.MEDIA, "grupo": "muerte", "dura": [1, 1]},
}
var e: Efectos
var fallos := 0


func _initialize() -> void:
	_todo.call_deferred()


func _ver(que: String, bien: bool, detalle: Variant = "") -> void:
	fallos += int(not bien)
	print("%s  %s  %s" % ["bien" if bien else "MAL ", que, detalle])


func _nuevo() -> void:
	if e:
		e.get_parent().free()
	Efectos.automatica = false
	Efectos.calidad_maxima = Efectos.ULTRA
	Efectos.sangre = true
	var nivel := Node2D.new()
	var abajo := Node2D.new()
	var arriba := Node2D.new()
	nivel.add_child(abajo)
	nivel.add_child(arriba)
	root.add_child(nivel)
	e = Efectos.montar(nivel, func(p: Vector2) -> Vector2: return p, abajo, arriba)
	await process_frame
	await process_frame


func _pedir(tipo: String, veces: int, separados := 0.0) -> void:
	for i in veces:
		e.pedir(tipo, Vector2(100 + i * separados, 100))


func _todo() -> void:
	await _nuevo()
	# Las flechas no tienen estela ni impacto aprobados.
	var bien := Efectos.eventos.keys() == ["golpe", "disparo", "llegada", "herida", "muerte"] and Efectos.tipos.keys().all(func(t: String) -> bool:
		return t.begins_with("impacto_") or t.begins_with("estela_") or (t.contains("_muerte") or t.contains("_herida")) and Efectos.tipos[t].get("sangre", false))
	for quien: String in Unidad.TIPOS.keys() + ["ruk", "gorak", "zara", "uma", "bruk", "lobo"]:
		var lanza: bool = Unidad.TIPOS.get(quien, {}).has("proyectil")
		var con_efecto := lanza and quien != "arquero_1"
		bien = bien and Efectos.eventos.llegada.has(quien) == con_efecto and Efectos.eventos.disparo.has(quien) == con_efecto and Efectos.eventos.golpe.has(quien) != lanza
	_ver("solo estan los efectos aprobados para cada unidad", bien)
	_ver("la lanza del jinete de raptor pincha como la jabalina", Efectos.eventos.golpe[Unidad.JINETE_RAPTOR] == ["impacto_jabalina"])
	for que: String in Efectos.eventos:
		for quien: String in Efectos.eventos[que]:
			await _nuevo()
			Efectos.avisar(que, quien, Vector2(100, 100), Vector2.RIGHT)
			await process_frame
			var suma := 0
			var corto := true
			for tipo: String in Efectos.eventos[que][quien]:
				var ficha: Dictionary = Efectos.tipos[tipo]
				suma += int(Efectos._cantidad(ficha))
				corto = corto and Efectos._duracion(ficha) <= (10.0 if ficha.get("suelo", false) else 0.6)
			if e.emitidas != suma or not corto:
				_ver("sale entero y es corto: " + quien, false, e.emitidas)
	await _nuevo()
	Efectos.avisar("muerte", "velocirraptor", Vector2(100, 100))
	await process_frame
	var habia := e.suelo.cuenta.vivas
	Efectos.sangre = false
	Efectos.avisar("muerte", "velocirraptor", Vector2(200, 100))
	await process_frame
	_ver("al quitar la sangre se van las manchas y no salen mas", habia == 1 and e.suelo.cuenta.vivas == 0 and e.emitidas == 9)
	Efectos.sangre = true
	Efectos.avisar("muerte", "velocirraptor", Vector2(200, 100))
	await process_frame
	_ver("al volver a ponerla salen otra vez", e.suelo.cuenta.vivas == 1 and e.emitidas == 18)
	await _nuevo()
	Efectos.automatica = true
	for i in 120:
		e.medir(40.0)
	_ver("Ultra puede bajar a emergencia", e.calidad == Efectos.EMERGENCIA)
	Efectos.avisar("herida", "velocirraptor", Vector2(100, 100), Vector2.RIGHT)
	Efectos.avisar("muerte", "velocirraptor", Vector2(100, 100))
	await process_frame
	_ver("en emergencia quedan la herida, una gota y la mancha", e.emitidas == 3 and e.suelo.cuenta.vivas == 1)
	Efectos.sangre = false
	Efectos.avisar("herida", "velocirraptor", Vector2(100, 100))
	await process_frame
	_ver("en emergencia se respeta quitar sangre", e.emitidas == 3 and e.suelo.cuenta.vivas == 0)
	await _nuevo()
	Efectos.avisar("golpe", "lancero_1", Vector2(100, 100))
	Efectos.avisar("disparo", "guerrero_maza_1", Vector2(100, 100))
	_ver("un aviso sin efecto no hace nada", e.pedidos == 0)
	_ver("sin particulas no se dibuja nada", not e.aire.visible and not e.suelo.visible)
	# La estela se reparte por todo el camino, y cada trozo nace cuando pasa el proyectil.
	var puntos: Array[float] = []
	e._visto = func(p: Vector2) -> Vector2:
		puntos.append(p.x)
		return p
	Efectos.avisar("disparo", "lancero_1", Vector2(100, 100), Vector2(100, 0), 1.0, 0.5)
	await process_frame
	var caducan: Array[float] = []
	for i in 5:
		caducan.append(e.aire._caduca[i] - e._tiempo)
	puntos = puntos.slice(1)
	_ver("la estela sigue al proyectil", puntos.size() == 5 and puntos.min() < 120 and puntos.max() > 180 and caducan[4] > 0.5 and caducan[0] < 0.4, [puntos, caducan])
	for i in 50:
		await process_frame
	_ver("y desaparece al acabar", e.vivas() == 0)
	await _nuevo()
	Efectos.tipos = FALSOS

	# Topes
	for t in 240:
		_pedir("chispa", 50)
		_pedir("clave", 50)
		_pedir("mancha", 50)
		_pedir("muerte", 50)
		await process_frame
		if e.aire.cuenta.vivas > Efectos.TOPE_AIRE or e.suelo.cuenta.vivas > Efectos.TOPE_SUELO or e._grupos.muerte.vivas > 75 or e._cola.size() > Efectos.TOPE_COLA:
			_ver("topes", false, [e.aire.cuenta.vivas, e.suelo.cuenta.vivas, e._grupos.muerte.vivas])
			break
	_ver("con 200 avisos por fotograma no pasa de los topes", e.aire.cuenta.vivas <= 1000 and e.suelo.cuenta.vivas <= 150, e.resumen())
	_ver("el sitio no crece", e.aire.multimesh.instance_count == 1000 and e.suelo.multimesh.instance_count == 150 and e.get_child_count() == 1)
	_ver("la cuenta de vivas es exacta", e.aire.cuenta.vivas == _contar(e.aire), [e.aire.cuenta.vivas, _contar(e.aire)])
	for t in 330:
		await process_frame
	_ver("al parar, todo desaparece y deja de dibujarse", e.vivas() == 0 and _contar(e.aire) == 0 and not e.aire.visible and not e.suelo.visible, e.vivas())

	# Prioridades
	await _nuevo()
	for t in 60:
		_pedir("chispa", 40)
		await process_frame
	var llenas := e.aire.cuenta.vivas
	_ver("lo poco importante deja sitio libre", llenas <= 620 and llenas > 400, llenas)
	var antes := e.emitidas
	_pedir("chispa", 40)
	_pedir("clave", 1)
	await process_frame
	_ver("lo importante entra primero", e.emitidas - antes >= 10 and Array(e.aire._prioridad).count(Efectos.CRITICA) == 10)

	# Reutilizar
	await _nuevo()
	for t in 10:
		_pedir("mancha", 40, 0.1)
		await process_frame
	_ver("las manchas nuevas quitan a las viejas", e.suelo.cuenta.vivas == 150 and _contar(e.suelo) == 150, e.suelo.cuenta.vivas)

	# Agrupar
	await _nuevo()
	_pedir("sangre", 500)
	await process_frame
	_ver("500 en el mismo sitio y momento se juntan en uno", e.emitidas == 12 and e.descartados == 0, e.emitidas)
	await _nuevo()
	# Cuantos efectos se dibujan en cada cuarto de la batalla.
	var cuartos := [0, 0, 0, 0]
	e._visto = func(p: Vector2) -> Vector2:
		cuartos[clampi(int(p.y / 105), 0, 3)] += 1
		return p
	for i in 500:
		e.pedir("golpes", Vector2(20 + i % 25 * 30, 20 + i / 25 * 20))
		e.pedir("mancha", Vector2(20 + i % 25 * 30, 20 + i / 25 * 20))
	await process_frame
	_ver("una matanza se reparte por toda la pantalla, tambien por el suelo", cuartos.min() >= 25 and e.suelo.cuenta.vivas >= 30, [cuartos, e.suelo.cuenta.vivas])
	await _nuevo()
	_pedir("sangre", 500)
	await process_frame
	Efectos.sangre = false
	_pedir("sangre", 500)
	await process_frame
	_ver("sin sangre no sale ninguna", e.emitidas == 12)
	e.pedir("chispa", Vector2(90000, 0))
	await process_frame
	_ver("fuera de la camara no se crea", e.fuera == 1 and e.emitidas == 12)

	# Calidad
	await _nuevo()
	Efectos.automatica = true
	e.calidad = Efectos.ULTRA
	_ver("fluido: no baja", _simular(16.7, 10) == [])
	_ver("un tiron suelto no la baja", _simular(80, 0.08) == [])
	_simular(16.7, 5)
	var baja := _simular(30, 10)
	_ver("lento: baja paso a paso hasta el minimo", baja == [3, 2, 1, 0], baja)
	var sube := _simular(16.7, 200)
	_ver("al recuperarse sube paso a paso", sube == [1, 2, 3, 4], sube)
	_simular(16.7, 100)
	var cambios := 0
	# Lo peor: va bien con pocos efectos y mal con muchos.
	for i in 60 * 120:
		var c := e.calidad
		e.medir(16.7 if e.calidad <= Efectos.MEDIO else 22.0)
		cambios += int(c != e.calidad)
	_ver("no va y viene sin parar: cambios en 2 minutos", cambios <= 16, cambios)
	Efectos.calidad_maxima = Efectos.BAJO
	_simular(16.7, 100)
	_ver("respeta la calidad maxima elegida", e.calidad == Efectos.BAJO)
	Efectos.calidad_maxima = Efectos.ULTRA

	# La pelea
	var con := await _pelear(true)
	var sin := await _pelear(false)
	_ver("la pelea sale identica con efectos y sin gestor", con[0] == sin[0] and con[1] > 1000, "%d datos comparados, %d particulas emitidas" % [con[0].size(), con[1]])
	print("FALLOS: %d" % fallos)
	quit(int(fallos > 0))


func _contar(capa: Efectos.Capa) -> int:
	return Array(capa._caduca).filter(func(c: float) -> bool: return not capa.cuenta.pasada(c)).size()


## Pasa unos segundos con fotogramas de esos milisegundos y devuelve por que calidades pasa.
func _simular(ms: float, segundos: float) -> Array:
	var paso := []
	for i in ceili(segundos * 1000 / ms):
		var c := e.calidad
		e.medir(ms)
		if c != e.calidad:
			paso.append(e.calidad)
	return paso


## Una batalla real en la selva con la misma semilla. Apunta la vida y el sitio de todas cada medio segundo.
func _pelear(efectos: bool) -> Array:
	if e and is_instance_valid(e):
		e.get_parent().free()
		e = null
	seed(7)
	Sonidos._sonando = 100000
	var juego: Node2D = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	juego.get_node("Camara").set_process(false)
	juego.get_node("Camara").zoom = Vector2.ONE
	if efectos:
		Efectos.eventos = {"golpe": {"todos": ["chispa", "sangre"]}, "muerte": {"todos": ["muerte", "mancha"]}, "disparo": {"todos": ["clave"]}, "llegada": {"todos": ["chispa"]}}
	else:
		juego.get_node("Efectos").free()
	await process_frame
	var tropas := ["guerrero_maza_1", "lancero_1", "arquero_1", "hechicero_1", "jinete_mamut_1"]
	seed(7)
	for i in 80:
		var p: Vector2 = juego.claro + Vector2(100 + i % 10 * 28, i / 10 * 28 - 100)
		if i % 2:
			juego._enemigo("triceratops" if i % 9 == 0 else "velocirraptor", p, [] as Array[Vector2])
		else:
			juego._unidades.add_child(Unidad.crear(tropas[i / 2 % 5], p))
	juego._lanzar()
	var datos := []
	for t in 60 * 20:
		await physics_frame
		if t % 30 == 0:
			for u: Unidad in juego._unidades.get_children():
				datos.append([u.tipo, u.vida, u.position])
	var emitidas: int = Efectos.actual.emitidas if Efectos.actual else 0
	juego.free()
	Efectos.eventos = {}
	await process_frame
	return [datos, emitidas]
