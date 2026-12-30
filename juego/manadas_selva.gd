extends RefCounted
## El plan se sortea una sola vez. La prevision y la batalla leen las mismas filas.
const NOMBRES := ["Primeras huellas", "La manada", "Ataque dividido", "La embestida",
	"Cuerno Rojo", "La contraofensiva", "La estampida", "La emboscada", "El asedio",
	"La gran horda", "Sarka, la Matriarca"]
const CAMINOS := ["Norte", "Centro", "Sur"]
## Los de este mapa.
var caminos: Array
## Raptores, triceratops (incluido Cuerno Rojo), caminos simultaneos o sucesivos.
const GRUPOS := [[8, 0, 1], [14, 0, 1], [20, 0, 2], [18, 3, 1], [28, 4, 2],
	[80, 0, 2], [120, 0, 2], [60, 5, 2], [60, 13, 3], [216, 0, 3]]
## En el valle se conservan sus propios caminos y se ajusta la cantidad por entrada.
const AVALANCHAS := {6: 24, 7: 24, 10: 40}
const PASO_AVALANCHA := 0.10
const PRIMER_VUELO := 4
const PASO_RAPTOR := 0.24
const PASO_GRANDE := 0.52
const COLORES := {"cazador": Color(1.2, 1.2, 1.2), "veloz": Color(1.2, 1.2, 1.2),
	"acorazado": Color(1.2, 1.2, 1.2), "demoledor": Color(1.2, 1.2, 1.2)}
## Cada variante tiene dibujo propio.
const ASPECTOS := {"cazador": "pterodactilo", "veloz": "gallimimus", "acorazado": "anquilosaurio", "demoledor": "paquicefalosaurio"}
const TIPOS := {"cazador": "Pterodáctilo", "veloz": "Gallimimus",
	"acorazado": "Anquilosaurio", "demoledor": "Paquicefalosaurio"}

var planes := {}
var juego
var cartel: Label
var fase := 0
var anunciada := 0
var _ultima := 0


func _init(nivel) -> void:
	juego = nivel
	caminos = nivel.nivel.get("entradas", CAMINOS)
	for n in range(1, 11):
		planes[n] = plan(n, randi_range(0, 2) if n >= 3 else 0, caminos)
	planes[11] = [{"texto": caminos[1] + " · Sarka"},
		{"texto": "Norte y sur · %d raptores por lado" % juego.RAPTORES_POR_LADO},
		{"texto": "A los %d s y luego cada %d s" % [juego.PRIMERA_LLAMADA, juego.ENTRE_LLAMADAS]},
		{"texto": "Al 35 % buscará la hoguera"}]
	cartel = juego.ui._texto(Rect2(0, 0, 340, 40), 15)
	cartel.add_theme_stylebox_override("normal", Piezas.estilo("piedra"))
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actualizar()


static func avalancha(n: int, camino: int, cantidad: int, nombre: String) -> Dictionary:
	var tipos := PackedStringArray()
	for i in cantidad:
		if n == 7:
			tipos.append("veloz" if i % 2 else "")
		elif i % 8 == 7:
			tipos.append("cazador")
		else:
			tipos.append("veloz" if i % 8 in [1, 4, 6] else "")
	var texto := "%s · %d raptores · %d gallimimus" % [nombre, tipos.count(""), tipos.count("veloz")]
	if tipos.has("cazador"):
		texto += "\n   %d pterodáctilos" % tipos.count("cazador")
	return {"camino": camino, "r": cantidad, "g": 0, "jefe": false, "demora": 0, "tipos": tipos,
		"pesado": "", "texto": texto, "paso": PASO_AVALANCHA}


static func plan(n: int, version: int, nombres := CAMINOS) -> Array:
	var datos: Array = GRUPOS[n - 1]
	var cantidad: int = datos[2]
	var filas := []
	var raptores: int = datos[0]
	var grandes: int = datos[1]
	for i in cantidad:
		var camino := (n - 1 + version + i) % 3
		if n in AVALANCHAS:
			filas.append(avalancha(n, camino, raptores / cantidad, nombres[camino]))
			continue
		var r := ceili(float(raptores) / (cantidad - i))
		var g := ceili(float(grandes) / (cantidad - i))
		if i == 0 and cantidad > 1 and version != 0:
			r += 2 if version == 1 else -2
		raptores -= r
		grandes -= g
		var demora := 0
		if i > 0:
			demora = 12 if n == 8 else (i * 5 if n >= 6 and version == 2 else 0)
		var jefe := n == 5 and i == 0
		# Se reserva uno de cada cuatro puestos para los gallimimus en sus caminos.
		var veloces := n >= 8 and i > 0
		var tipos := PackedStringArray()
		for k in r:
			tipos.append("veloz" if veloces and k % 4 == 0 else "")
		if n >= PRIMER_VUELO:
			for k in range(0, r, 3):
				var sitio := k
				if tipos[k] == "veloz":
					sitio += 1 if k + 1 < r else -1
				tipos[sitio] = "cazador"
		var pesado := ""
		if n >= 7 and g > 0:
			pesado = "demoledor" if n >= 9 and i == 1 else "acorazado"
		var raros := r - tipos.count("")
		var texto: String = "%s · %d raptores" % [nombres[camino], r - raros]
		var triceratops := g - int(jefe) - int(pesado != "")
		if triceratops > 0:
			texto += " · %d triceratops" % triceratops
		if jefe:
			texto += " · Cuerno Rojo"
		if demora:
			texto += " · +%d s" % demora
		var variantes := PackedStringArray()
		if tipos.has("cazador"):
			variantes.append("%d pterodáctilos" % tipos.count("cazador"))
		if veloces:
			variantes.append("%d gallimimus" % tipos.count("veloz"))
		if pesado:
			variantes.append("1 " + TIPOS[pesado].to_lower())
		if variantes.size():
			texto += "\n   " + " · ".join(variantes)
		filas.append({"camino": camino, "r": r, "g": g, "jefe": jefe, "demora": demora,
			"tipos": tipos, "pesado": pesado, "texto": texto})
	return filas


func actualizar() -> void:
	var ui = juego.ui
	var preparar: bool = not ui.activa and not ui.fin and not juego.cartas.eleccion.visible
	anunciada = ui.ronda if preparar else 0
	if ui.activa and ui.puede_adelantar and ui.inicio.is_hovered() and not ui.fin and not juego.ensayo:
		anunciada = ui.ronda + 1
	cartel.visible = planes.has(anunciada) and not juego.menu.visible and juego.cartas.apuntando == ""
	if not cartel.visible:
		return
	if _ultima != anunciada:
		_ultima = anunciada
		var lineas := PackedStringArray(["%d  ·  %s" % [anunciada, NOMBRES[anunciada - 1]]])
		for fila in planes[anunciada]:
			lineas.append(fila.texto)
		cartel.text = "\n".join(lineas)
		cartel.size = Vector2(340, 18 + 24 * (cartel.text.count("\n") + 1))
	cartel.position = ui.franja().position + Vector2(16, 46)


func elegir_rama(rama: int) -> void:
	var e: Edificio = juego.ui.edificio
	if rama not in [1, 2] or juego.ui.activa or juego.ui.fin or not is_instance_valid(e) or e.nivel != 3 or e.rama != 0:
		return
	e.rama = rama
	juego._renovar_aliados()
	juego.ui.actualizar("Especialidad elegida para toda la choza")


func entradas(n: int) -> Array:
	if n == 11:
		return [1, 0, 2]
	return planes.get(n, []).map(func(f): return f.camino)


func lanzar(n: int) -> void:
	fase = 0
	if n == 11:
		juego._llegar_jefa()
		fase = 1
		return
	lanzar_filas(juego, planes[n])


static func lanzar_filas(nivel, filas: Array) -> void:
	for fila in filas:
		var salida: float = fila.demora
		# Al adelantar, se respeta la cola de la oleada que ya esta saliendo.
		for anterior: Unidad in nivel.get_tree().get_nodes_in_group("enemigos"):
			if anterior.get_meta("ruta", -1) == fila.camino and anterior.demora > 0:
				salida = maxf(salida, anterior.demora + PASO_GRANDE)
		for i in fila.r + fila.g:
			var grande: bool = i >= fila.r
			var variante := ""
			if not grande:
				variante = fila.tipos[i]
			elif i == fila.r:
				variante = fila.pesado
			var u: Unidad = nivel._formar("triceratops" if grande else "velocirraptor", i,
				[fila.camino], fila.r, fila.g, fila.jefe and i == fila.r, ASPECTOS.get(variante, ""))
			u.demora = salida
			salida += PASO_GRANDE if grande or i == fila.r - 1 else fila.get("paso", PASO_RAPTOR)
			if variante:
				aplicar_variante(u, variante, nivel.nivel)


func _variar(u: Unidad, variante: String) -> void:
	aplicar_variante(u, variante, juego.nivel)


static func aplicar_variante(u: Unidad, variante: String, nivel: Dictionary) -> void:
	u.datos = u.datos.duplicate()
	u.datos.variante = variante
	u.set_meta("variedad", TIPOS[variante])
	var figura: Figura = u.get_meta("figura")
	figura.self_modulate = COLORES[variante]
	match variante:
		"veloz":
			u.datos.vida = roundi(45 * nivel.vida)
			u.vida = u.datos.vida
			u.datos.velocidad = 4.5
			# Lo que corre por segundo en los tramos sin defensas; los demas, 134.
			u.datos.carrera = 180.0 * nivel.get("ritmo", 1.0)
		"cazador":
			u.datos.vida = roundi(100 * nivel.vida)
			u.vida = u.datos.vida
			u.datos.dano = 15
			u.datos.velocidad = 2.8
		"acorazado":
			# Pega algo menos y mas despacio que un triceratops, pero a todos los que lo rodean. No embiste.
			u.datos.embiste = false
			u.datos.dano = 20
			u.datos.pausa = 1.4
			u.datos.velocidad = 1.0
			u.datos.coletazo = 26.0
			# Va a por las torretas y pega el triple a todo lo construido, menos a la hoguera.
			u.datos.derribo = 3
		"demoledor":
			# Sus cabezazos valen doble contra las chozas. La hoguera no: esa la cuidan las tropas.
			u.datos.ariete = 2


## Sin tipo: cuando cae Sarka y aun quedan refuerzos, aqui llega una unidad que ya no existe.
func revisar_jefa(jefa) -> void:
	if fase == 0 or not is_instance_valid(jefa) or jefa.vida <= 0:
		return
	if fase == 1 and jefa.vida <= jefa.datos.vida * 0.35:
		fase = 2
		jefa.datos.pausa *= 0.7
		jefa.datos.variante = "furia"
	if juego.cartas.apuntando == "":
		juego.ui.contar_combate("%s · %d PV" % [["", "Sarka", "Sarka · Furia"][fase], jefa.vida])
