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
const AVISOS := ["golpe", "disparo", "llegada", "herida", "muerte", "desplome", "restos", "poder", "habilidad", "mella", "levantar", "mejorar", "vender", "derrumbe", "paso", "momento"]
## Lo mas que puede durar en el aire lo de cada aviso. Lo que no esta aqui, 0,6 segundos. Los jefes, el doble.
const TOPES := {"mella": 0.9, "levantar": 0.7, "mejorar": 1.5, "vender": 0.7, "poder": 3.0, "habilidad": 2.0, "derrumbe": 5.5, "momento": 4.0}
## Y los que duran mas que los de su aviso: la cura sube despacio.
const TOPES_PROPIOS := {"cura_hechicero": 1.4}
## Los que ha aprobado la persona. Uno nuevo se apunta aqui cuando lo apruebe.
const APROBADOS := [
	"hilos_veneno", "salpica_veneno",
	# Golpes
	"impacto_maza", "impacto_hueso", "impacto_jabalina", "impacto_flecha", "cura_hechicero", "cura_hechicero_suelo",
	"impacto_mamut", "impacto_mordisco", "impacto_ruk", "impacto_gorak", "impacto_fuego", "impacto_espiritu",
	"impacto_bruk", "impacto_garra", "impacto_patada", "impacto_picotazo", "impacto_cuernos", "impacto_coletazo",
	"impacto_cabezazo", "impacto_cuerno_rojo", "impacto_sarka", "impacto_torreta", "impacto_torreta_2", "impacto_torreta_3",
	"impacto_ascuas", "boca_torreta", "boca_hoguera", "sangre_herida", "sangre_herida_grande", "sangre_herida_jefe",
	"sangre_herida_sarka", "placas_herida", "sangre_herida_poca", "sangre_muerte", "sangre_muerte_grande", "sangre_muerte_jefe",
	"sangre_muerte_sarka", "mancha_muerte", "mancha_muerte_grande", "mancha_muerte_jefe", "mancha_muerte_sarka", "caida_pequena",
	"caida_media", "caida_grande", "caida_jefe", "caida_sarka", "restos_pequenos", "restos_grandes",
	"restos_jefe", "restos_sarka", "estela_jabalina", "estela_flecha", "estela_piedra", "estela_orbe",
	"estela_torreta", "estela_ascuas",
	# Poderes y heroes
	"poder_peligro", "poder_meteorito", "poder_crater", "poder_rayo", "poder_rayo_suelo", "poder_polvareda",
	"poder_arrolla", "poder_cura", "poder_copos", "poder_escarcha", "habilidad_gorak", "habilidad_gorak_suelo",
	"habilidad_zara", "habilidad_zara_suelo", "habilidad_bruk", "habilidad_bruk_suelo", "habilidad_uma", "habilidad_uma_suelo",
	# Edificios
	"mella_madera", "mella_choza", "mella_hoguera", "levantar_choza", "levantar_torre", "levantar_muralla",
	"mejorar_choza", "mejorar_torre", "vender_torre", "vender_muralla", "derrumbe_choza", "derrumbe_lena",
	"derrumbe_torre", "derrumbe_muralla", "polvo_choza", "polvo_torre", "humo_choza", "humo_torre",
	"humo_muralla", "escombros_choza", "escombros_torre", "escombros_muralla", "derrumbe_hoguera", "humo_hoguera",
	"ceniza_hoguera", "escombros_hoguera",
	# Momentos y ambiente
	"paso", "paso_galope", "paso_jefe", "paso_sarka", "ascuas_inicio", "ascuas_superada",
	"ascuas_victoria", "polvo_jefe", "polvo_sarka", "polvo_entrada",
]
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
	var nombres := Efectos.tipos.keys()
	nombres.sort()
	var aprobados := APROBADOS.duplicate()
	aprobados.sort()
	_ver("solo estan los efectos aprobados", nombres == aprobados, [nombres.filter(func(n: String) -> bool: return n not in APROBADOS), APROBADOS.filter(func(n: String) -> bool: return n not in nombres)])
	var sueltos := {}
	var bien := Efectos.eventos.keys() == AVISOS
	for que: String in Efectos.eventos:
		for quien: String in Efectos.eventos[que]:
			for tipo: String in Efectos.eventos[que][quien]:
				sueltos[tipo] = true
				bien = bien and Efectos.tipos.has(tipo)
	_ver("cada aviso tiene su efecto y no sobra ninguno", bien and nombres.all(func(n: String) -> bool: return sueltos.has(n) or n == "estela_piedra"), nombres.filter(func(n: String) -> bool: return not sueltos.has(n)))      # la de los lanzapiedras, que ya no estan
	bien = true
	for quien: String in Unidad.TIPOS.keys() + ["ruk", "gorak", "zara", "uma", "bruk", "lobo", "torreta", "torreta_2", "torreta_3", "hoguera", "gallimimus", "pterodactilo", "anquilosaurio", "paquicefalosaurio", "cuerno_rojo", "sarka"]:
		var lanza: bool = FichasEfectos.VUELO.has(quien)
		bien = bien and Efectos.eventos.llegada.has(quien) == lanza and Efectos.eventos.disparo.has(quien) == lanza and Efectos.eventos.golpe.has(quien) != lanza
	_ver("todas las armas tienen su golpe, o su disparo y su llegada", bien)
	_ver("todos los edificios se notan al levantarlos y al caer", Edificio.EDIFICIOS.keys().all(func(t: String) -> bool:
		return Efectos.eventos.derrumbe.has(t) and (t == "hoguera" or Efectos.eventos.levantar.has(t))))
	var raros := []
	for tipo: String in Efectos.tipos:
		for parte: Dictionary in Efectos._partes(Efectos.tipos[tipo]):
			if parte.tamano[0] != parte.tamano[1] or parte.tamano[0] not in [4, 8, 12, 24]:
				raros.append(tipo)
	_ver("todos llevan el pixel del juego, sin estirar", raros.is_empty(), raros)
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
				var tope: float = TOPES_PROPIOS.get(tipo, TOPES.get(que, 0.6)) * (2.0 if quien in ["cuerno_rojo", "sarka"] else 1.0)
				corto = corto and Efectos._duracion(ficha) <= (Efectos.Cuenta.VIDA_MAXIMA if ficha.get("suelo", false) else tope)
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

	await _respuesta()
	# La pelea
	var con := await _pelear(true)
	var sin := await _pelear(false)
	_ver("la pelea sale identica con efectos y sin gestor", con[0] == sin[0] and con[1] > 1000, "%d datos comparados, %d particulas emitidas" % [con[0].size(), con[1]])
	print("FALLOS: %d" % fallos)
	quit(int(fallos > 0))


## Como responden los dibujos en la selva: el dano es inmediato y lo que se ve espera a que llegue el golpe.
func _respuesta() -> void:
	if e and is_instance_valid(e):
		e.get_parent().free()
		e = null
	Sonidos._sonando = 100000
	Efectos.eventos = FichasEfectos.avisos()
	Efectos.tipos = FichasEfectos.fichas()
	Efectos.automatica = false
	Efectos.calidad_maxima = Efectos.ULTRA
	root.size = Vector2i(1280, 720)      # sin pantalla la ventana es minuscula y la vibracion no llegaria a un pixel
	var juego: Node2D = load("res://juego/nivel_oblicuo.tscn").instantiate()
	root.add_child(juego)
	await process_frame
	var camara: Camera2D = juego.get_node("Camara")
	camara.set_process(false)
	var p: Vector2 = juego.claro + Vector2(150, 0)
	camara.ir_a(p)
	var lancero := Unidad.crear("lancero_1", p)
	juego._unidades.add_child(lancero)
	var dilo: Unidad = juego._enemigo("dilofosaurio", p + Vector2(90, 0), [] as Array[Vector2])
	await process_frame
	var antes := lancero.vida
	dilo._atacar(lancero)
	for paso in 22:
		await process_frame
	_ver("escupe una vez al abrir la gola", lancero.vida == antes - dilo.datos.dano and Proyectiles.actual.vivos() == 1)
	for paso in 27:
		await process_frame
	_ver("el veneno llega sin repetir el dano", Proyectiles.actual.vivos() == 0 and lancero.vida == antes - dilo.datos.dano)
	dilo.free()
	var raptor: Unidad = juego._enemigo("velocirraptor", p + Vector2(90, 0), [] as Array[Vector2])
	await process_frame
	var figura: Figura = raptor.get_meta("figura")
	var tenia := raptor.vida
	lancero._objetivo = raptor
	lancero._golpear(raptor, 20)
	lancero._lanzar_proyectil(raptor.position)
	_ver("el dano es inmediato y la barra espera a la lanza", raptor.vida == tenia - 20 and figura.pendiente == 20.0 and figura._luz <= 0.0 and Proyectiles.actual.vivos() == 1)
	for i in 20:
		await process_frame
	_ver("cuando llega, el dibujo lo nota", figura.pendiente == 0.0 and figura._ultima_luz > 0 and Proyectiles.actual.vivos() == 0)
	lancero._golpear(raptor, 1000)
	_ver("muere al momento, pero no cae hasta que llega", raptor.vida <= 0 and figura.estado == Figura.ESPERA)
	for i in 20:
		await process_frame
	_ver("cae", figura.estado == Figura.CAE)
	juego._unidades.remove_child(raptor)
	raptor.free()
	for i in 90:
		await process_frame
	_ver("el cuerpo se queda aunque la unidad ya no exista", is_instance_valid(figura) and figura.estado == Figura.YACE)
	for i in 150:
		await process_frame
	_ver("y al final se deshace", not is_instance_valid(figura) and Figura._cuerpos.is_empty())
	for i in 70:
		var u: Unidad = juego._enemigo("velocirraptor", p + Vector2(i % 10 * 12, i / 10 * 12), [] as Array[Vector2])
		await process_frame
		u.recibir_dano(1e6)
	for i in 80:
		await process_frame
	_ver("no quedan mas cuerpos que el tope", Figura._cuerpos.size() > 10 and Figura._cuerpos.size() <= FichasEfectos.CUERPOS.tope[Efectos.ULTRA], Figura._cuerpos.size())

	# Las flechas de una torreta se vuelven a usar.
	juego.obras._levantar("torreta", p + Vector2(0, 60))
	var torreta: Edificio = juego.edificios.get_child(-1)
	torreta.activa = true
	var blanco: Unidad = juego._enemigo("triceratops", p + Vector2(90, 60), [] as Array[Vector2])
	blanco.datos = blanco.datos.duplicate()
	blanco.datos.velocidad = 0.0
	var flechas := {}
	for i in 60 * 5:
		await physics_frame
		for hija: Node in torreta.get_children():
			if "alzada" in hija:
				flechas[hija.get_instance_id()] = true
	_ver("cuatro disparos y una sola flecha", flechas.size() == 1 and blanco.vida <= blanco.datos.vida - 60, [flechas.size(), blanco.vida])

	# La vibracion no mueve el sitio de la camara, y se puede quitar.
	var borde := Ajustes.borde
	Ajustes.borde = false      # aqui el raton esta en la esquina y empujaria
	camara.set_process(true)
	camara._vibra_queda = 0.0
	camara.mover(Vector2.ZERO)
	var sitio := camara.position
	var movida := 0.0
	Efectos.temblar("jefe_cae", p)
	for i in 60:
		await process_frame
		movida = maxf(movida, camara.position.distance_to(sitio) * camara.zoom.x * camara._estirado())
	_ver("la camara vibra unos puntos y vuelve a su sitio", movida >= 2.0 and movida < 8.0 and camara.position == sitio, movida)
	Efectos.sacudidas = Efectos.QUIETO
	Efectos.temblar("jefe_cae", p)
	blanco.recibir_golpe(1, Vector2.RIGHT, 2)
	_ver("sin vibracion ni destellos si se quitan en Ajustes", camara._vibra_queda == 0.0 and blanco.get_meta("figura")._luz <= 0.0)
	Efectos.sacudidas = Efectos.NORMAL
	Ajustes.borde = borde
	juego.free()
	Efectos.tipos = FALSOS
	await process_frame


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
