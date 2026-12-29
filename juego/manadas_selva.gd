extends RefCounted
## El plan se sortea una sola vez. La prevision y la batalla leen las mismas filas.
const NOMBRES := ["Primeras huellas", "La manada", "Ataque dividido", "La embestida",
	"Cuerno Rojo", "La contraofensiva", "La estampida", "La emboscada", "El asedio",
	"La gran horda", "Sarka, la Matriarca"]
const CAMINOS := ["Norte", "Centro", "Sur"]
## Raptores, triceratops (incluido Cuerno Rojo), caminos simultaneos o sucesivos.
const GRUPOS := [[8, 0, 1], [14, 0, 1], [20, 0, 2], [18, 3, 1], [28, 4, 2],
	[36, 4, 2], [30, 10, 2], [60, 5, 2], [60, 13, 3], [96, 18, 3]]
const PASO_RAPTOR := 0.24
const PASO_GRANDE := 0.52
const REFUERZOS := 7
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
var ramas: Array[Button] = []
var anunciada := 0
var _ultima := 0


func _init(nivel) -> void:
	juego = nivel
	for n in range(1, 11):
		planes[n] = plan(n, randi_range(0, 2) if n >= 3 else 0)
	planes[11] = [{"texto": "Centro · Sarka"}, {"texto": "Norte y sur · %d raptores por lado al 70 %%" % REFUERZOS},
		{"texto": "Al 35 % buscará la hoguera"}]
	cartel = juego.ui._texto(Rect2(0, 0, 340, 40), 15)
	cartel.add_theme_stylebox_override("normal", Piezas.estilo("piedra"))
	cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for texto in ["Fuerza · +20 % daño", "Fortaleza · +25 % vida"]:
		var boton: Button = juego.ui._boton(Rect2(0, 0, 212, 42), texto)
		boton.pressed.connect(elegir_rama.bind(ramas.size() + 1))
		boton.tooltip_text = "Elige una especialidad permanente para los tres escuadrones"
		ramas.append(boton)
	actualizar()


static func plan(n: int, version: int) -> Array:
	var datos: Array = GRUPOS[n - 1]
	var cantidad: int = datos[2]
	var filas := []
	var raptores: int = datos[0]
	var grandes: int = datos[1]
	for i in cantidad:
		var camino := (n - 1 + version + i) % 3
		var r := ceili(float(raptores) / (cantidad - i))
		var g := ceili(float(grandes) / (cantidad - i))
		if i == 0 and cantidad > 1 and version != 0:
			r += 2 if version == 1 else -2
		if n == 7 and version == 0:
			g = grandes
		raptores -= r
		grandes -= g
		var demora := 0
		if i > 0:
			demora = 12 if n == 8 else (i * 5 if n >= 6 and version == 2 else 0)
		var jefe := n == 5 and i == 0
		var especial := ""
		if n >= 6:
			especial = "cazador" if n == 6 or (n >= 8 and i == 0) else "veloz"
		var pesado := ""
		if n >= 7 and g > 0:
			pesado = "demoledor" if n >= 9 and i == 1 else "acorazado"
		var raros := ceili(r / 4.0) if especial else 0
		var texto: String = "%s · %d raptores" % [CAMINOS[camino], r - raros]
		var triceratops := g - int(jefe) - int(pesado != "")
		if triceratops > 0:
			texto += " · %d triceratops" % triceratops
		if jefe:
			texto += " · Cuerno Rojo"
		if demora:
			texto += " · +%d s" % demora
		var variantes := PackedStringArray()
		if especial:
			variantes.append("%d %s" % [raros, "pterodáctilos" if especial == "cazador" else "gallimimus"])
		if pesado:
			variantes.append("1 " + TIPOS[pesado].to_lower())
		if variantes.size():
			texto += "\n   " + " · ".join(variantes)
		filas.append({"camino": camino, "r": r, "g": g, "jefe": jefe, "demora": demora,
			"especial": especial, "pesado": pesado, "texto": texto})
	return filas


func actualizar() -> void:
	var ui = juego.ui
	var preparar: bool = not ui.activa and not ui.fin and not juego.cartas.eleccion.visible
	anunciada = ui.ronda if preparar else 0
	if ui.activa and ui.puede_adelantar and ui.inicio.is_hovered() and not ui.fin and not juego.ensayo:
		anunciada = ui.ronda + 1
	cartel.visible = planes.has(anunciada) and not ui.escuadron and juego.cartas.apuntando == ""
	var e: Edificio = ui.edificio
	for i in ramas.size():
		ramas[i].visible = preparar and cartel.visible and ui.pestana == 0 and is_instance_valid(e) and e.nivel == 3 and e.rama == 0
		if ramas[i].visible:
			ramas[i].position = Vector2(ui.franja().get_center().x - 216 + i * 220, ui.franja().end.y - 52)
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
	juego._colocar_aliados()
	juego.ui.actualizar("Especialidad elegida para toda la choza")
	actualizar()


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
	for fila in planes[n]:
		var salida: float = fila.demora
		# Al adelantar, se respeta la cola de la oleada que ya esta saliendo.
		for anterior: Unidad in juego.get_tree().get_nodes_in_group("enemigos"):
			if anterior.get_meta("ruta", -1) == fila.camino and anterior.demora > 0:
				salida = maxf(salida, anterior.demora + PASO_GRANDE)
		for i in fila.r + fila.g:
			var grande: bool = i >= fila.r
			var variante := ""
			if not grande and i % 4 == 0:
				variante = fila.especial
			elif i == fila.r:
				variante = fila.pesado
			var u: Unidad = juego._formar("triceratops" if grande else "velocirraptor", i,
				[fila.camino], fila.r, fila.g, fila.jefe and i == fila.r, ASPECTOS.get(variante, ""))
			u.demora = salida
			salida += PASO_GRANDE if grande or i == fila.r - 1 else PASO_RAPTOR
			if variante:
				_variar(u, variante)


func _variar(u: Unidad, variante: String) -> void:
	u.datos = u.datos.duplicate()
	u.datos.variante = variante
	u.set_meta("variedad", TIPOS[variante])
	var figura: Figura = u.get_meta("figura")
	figura.self_modulate = COLORES[variante]
	match variante:
		"veloz":
			u.datos.vida = 45
			u.vida = 45
			u.datos.velocidad = 4.5
			# Lo que corre por segundo en los tramos sin defensas; los demas, 134.
			u.datos.carrera = 180.0
		"cazador":
			u.datos.vida = 60
			u.vida = 60
			u.datos.velocidad = 2.8
		"acorazado":
			# Pega algo menos y mas despacio que un triceratops, pero a todos los que lo rodean. No embiste.
			u.datos.embiste = false
			u.datos.dano = 20
			u.datos.pausa = 1.4
			u.datos.velocidad = 1.0
			u.datos.coletazo = 26.0
		"demoledor":
			# Sus cabezazos valen doble contra las chozas. La hoguera no: esa la cuidan las tropas.
			u.datos.ariete = 2


## Sin tipo: cuando cae Sarka y aun quedan refuerzos, aqui llega una unidad que ya no existe.
func revisar_jefa(jefa) -> void:
	if fase == 0 or not is_instance_valid(jefa) or jefa.vida <= 0:
		return
	if fase == 1 and jefa.vida <= jefa.datos.vida * 0.7:
		fase = 2
		if not Relato.oleadas.is_empty() and Relato.oleadas[-1].ronda == 11:
			Relato.oleadas[-1].raptores += 2 * REFUERZOS
			Relato.oleadas[-1].caminos.merge({0: true, 2: true})
		for camino in [0, 2]:
			for i in REFUERZOS:
				var u: Unidad = juego._formar("velocirraptor", i, [camino], REFUERZOS, 0, false)
				u.demora = i * PASO_RAPTOR
				u.activa = true
	if fase == 2 and jefa.vida <= jefa.datos.vida * 0.35:
		fase = 3
		jefa.datos.pausa *= 0.7
		jefa.datos.variante = "furia"
	if juego.cartas.apuntando == "":
		juego.ui.aviso.text = "%s · %d PV" % [["", "Sarka", "Sarka · Refuerzos", "Sarka · Furia"][fase], jefa.vida]
