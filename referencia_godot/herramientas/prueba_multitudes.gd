extends SceneTree
## Prueba automatica del movimiento en grupo. No forma parte del juego.
## godot --headless --fixed-fps 60 --path . -s res://herramientas/prueba_multitudes.gd -- 1 2 3
## Sin numeros hace los diez casos. Por cada uno escribe:
##   giros    cambios de direccion del dibujo, por unidad y segundo
##   rebotes  veces que el dibujo vuelve a la direccion de antes en menos de medio segundo (temblor)
##   temblor  pixeles por segundo que se mueven de verdad las unidades en el ultimo tramo
##   solape   lo mas juntas que acaban dos companeras: 1 es sin tocarse, 0 una encima de otra
##   bien     unidades que cumplen lo que se les pide en ese caso
##   ms       lo que tarda cada fotograma

const CASOS := {
	1: ["una sola", 12.0], 2: ["dos de frente", 32.0], 3: ["cruce", 24.0], 4: ["20 al mismo sitio", 20.0],
	5: ["50 por un paso", 45.0], 6: ["100 aglomeradas", 40.0], 7: ["quietas empujadas", 45.0],
	8: ["rodeada", 28.0], 9: ["orden contraria", 22.0], 10: ["pelea entre aliados", 15.0],
}
const ULTIMO_TRAMO := 3.0

var unidades: Array[Unidad] = []
var figuras: Array[Figura] = []
var grupo: Node2D
var terreno: Terreno
var fallos := 0


func _initialize() -> void:
	seed(7)
	_todo.call_deferred()


func _todo() -> void:
	var cuales: Array = Array(OS.get_cmdline_user_args()).map(func(a: String) -> int: return int(a))
	for n: int in (cuales if cuales else CASOS.keys()):
		await _caso(n)
	quit(1 if fallos else 0)


func _poner(tipo: String, donde: Vector2, ruta: Array[Vector2] = []) -> Unidad:
	var u := Unidad.crear(tipo, donde)
	u.ruta = ruta
	u.terreno = terreno
	# Nadie muere: aqui solo importa como se mueven.
	u.datos = u.datos.duplicate()
	u.datos.vida = 10000000
	u.vida = u.datos.vida
	var f := Figura.vestir(u, "res://disenos/unidades/" + tipo, func(_p: Vector2) -> float: return 0.0)
	grupo.add_child(f)
	grupo.add_child(f.sombra)
	grupo.add_child(u)
	u.activa = true
	unidades.append(u)
	figuras.append(f)
	return u


func _montar(n: int) -> void:
	match n:
		1:
			_poner("velocirraptor", Vector2(0, 0), [Vector2(150, 40), Vector2(300, 0)])
		2:
			_poner("triceratops", Vector2(0, 0), [Vector2(300, 0)])
			_poner("triceratops", Vector2(200, 0), [Vector2(-100, 0)])
		3:
			for i in 12:
				_poner("velocirraptor", Vector2(-120 - i / 3 * 28, i % 3 * 26 - 26), [Vector2(200, i % 3 * 26 - 26)])
				_poner("velocirraptor", Vector2(i % 3 * 26 - 26, -120 - i / 3 * 28), [Vector2(i % 3 * 26 - 26, 200)])
		4:
			for i in 20:
				_poner("guerrero_maza_1", Vector2(-200 + i % 5 * 22, i / 5 * 22 - 33)).puesto = Vector2(100, 0)
		5:
			# Una pared en x = 400 con un hueco de 60.
			var imagen := Image.create(200, 100, false, Image.FORMAT_L8)
			imagen.fill(Color.WHITE)
			imagen.fill_rect(Rect2i(98, 0, 6, 100), Color.BLACK)
			imagen.fill_rect(Rect2i(98, 42, 6, 15), Color.WHITE)
			terreno = Terreno.new(imagen)
			for i in 50:
				_poner("velocirraptor", Vector2(300 - i / 7 * 26, 110 + i % 7 * 28), [Vector2(700, 198)])
		6:
			# Alrededor de la hoguera solo caben unas quince sin pisarse.
			var h := Edificio.levantar("hoguera", Vector2.ZERO)
			h.vida = 1e9
			grupo.add_child(h)
			for i in 100:
				_poner("triceratops" if i % 12 == 11 else "velocirraptor", Vector2(140 + i / 10 * 26, i % 10 * 26 - 117))
		7:
			for i in 12:
				_poner("lancero_1", Vector2(i % 3 * 22, i / 3 * 22))
			for i in 4:
				_poner("jinete_mamut_1", Vector2(-120 - i * 50, 40)).puesto = Vector2(260 - i * 50, 40)
		8:
			for i in 37:
				# Un panal: la del medio tiene tres anillos alrededor.
				var p := Vector2.ZERO
				if i > 0:
					var anillo := 1 if i < 7 else 2 if i < 19 else 3
					var k: int = i - [0, 1, 7, 19][anillo]
					var lado := k / anillo
					p = Vector2.from_angle(lado * PI / 3).lerp(Vector2.from_angle((lado + 1) * PI / 3), float(k % anillo) / anillo) * anillo * 18
				_poner("guerrero_maza_1", p)
			unidades[0].puesto = Vector2(150, 0)
		9:
			for i in 20:
				_poner("guerrero_maza_1", Vector2(i % 4 * 22, i / 4 * 22)).puesto = Vector2(250 + i % 4 * 22, i / 4 * 22)
		10:
			for i in 30:
				_poner("guerrero_maza_1", Vector2(-60 - i / 6 * 20, i % 6 * 20 - 50))
			_poner("triceratops", Vector2(20, 0))


func _durante(n: int, t: int) -> void:
	if n == 8 and t == 360:
		unidades[0].puesto = Vector2(-150, 0)
	if n == 9 and t == 240:
		for i in 20:
			unidades[i].puesto = Vector2(-150 + i % 4 * 22, i / 4 * 22)


## Cuantas han hecho lo que tocaba, y cuantas tenian que hacerlo.
func _bien(n: int) -> Array:
	var cuenta := func(prueba: Callable) -> Array: return [unidades.filter(prueba).size(), unidades.size()]
	match n:
		1, 2:
			return cuenta.call(func(u: Unidad) -> bool: return u.ruta.is_empty())
		3:
			# Las primeras en llegar tapan la meta: basta con haber dejado atras el cruce.
			return cuenta.call(func(u: Unidad) -> bool: return maxf(u.position.x, u.position.y) > 80)
		4:
			return cuenta.call(func(u: Unidad) -> bool: return u.position.distance_to(u.puesto) < 75)
		5:
			return cuenta.call(func(u: Unidad) -> bool: return u.position.x > 420)
		6:
			# Alrededor de la hoguera solo caben unas quince sin pisarse.
			return [unidades.filter(func(u: Unidad) -> bool: return u.position.length() <= 36 + u.datos.radio + 5).size(), 12]
		7, 9:
			return cuenta.call(func(u: Unidad) -> bool: return u.position.distance_to(u.puesto) < 35)
		8:
			return [int(unidades[0].position.distance_to(unidades[0].puesto) < 35), 1]
	return [unidades.filter(func(u: Unidad) -> bool: return u.position.distance_to(unidades[-1].position) < 36).size() - 1, 8]


func _caso(n: int) -> void:
	terreno = null
	unidades.clear()
	figuras.clear()
	var raiz := Node2D.new()
	root.add_child(raiz)
	grupo = Node2D.new()
	raiz.add_child(grupo)
	_montar(n)
	await process_frame
	await process_frame
	var total := int(CASOS[n][1] * 60)
	var tramo := int(ULTIMO_TRAMO * 60)
	var giros := 0
	var rebotes := 0
	var recorrido := 0.0
	var ultima: Array = figuras.map(func(f: Figura) -> int: return f.direccion)
	var anterior := ultima.duplicate()
	var cuando := PackedInt32Array()
	cuando.resize(unidades.size())
	cuando.fill(-1000)
	var sitios := PackedVector2Array()
	sitios.resize(unidades.size())
	var tiempo := 0
	for t in total:
		_durante(n, t)
		var antes := Time.get_ticks_usec()
		await process_frame
		tiempo += Time.get_ticks_usec() - antes
		for i in unidades.size():
			var d := figuras[i].direccion
			if d != ultima[i]:
				giros += 1
				if d == anterior[i] and t - cuando[i] < 30:
					rebotes += 1
				anterior[i] = ultima[i]
				ultima[i] = d
				cuando[i] = t
			if t >= total - tramo:
				recorrido += sitios[i].distance_to(unidades[i].position)
			sitios[i] = unidades[i].position
		if t == total - tramo:
			recorrido = 0.0
	var solape := 1.0
	for i in unidades.size():
		for j in i:
			if unidades[i].datos.aliado == unidades[j].datos.aliado:
				solape = minf(solape, sitios[i].distance_to(sitios[j]) / (unidades[i].datos.radio + unidades[j].datos.radio))
	var bien := _bien(n)
	var cumple: bool = bien[0] >= bien[1]
	fallos += int(not cumple)
	print("%2d %-20s giros %5.2f  rebotes %4d  temblor %5.2f  solape %4.2f  bien %d/%d %s  ms %.2f" % [n, CASOS[n][0],
		giros / float(unidades.size()) / CASOS[n][1], rebotes, recorrido / unidades.size() / ULTIMO_TRAMO, solape,
		bien[0], bien[1], "" if cumple else "MAL", tiempo / 1000.0 / total])
	raiz.free()
	await process_frame
