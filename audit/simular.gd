extends SceneTree
## Partidas completas sin pantalla, para comparar estrategias. Ejemplo:
## godot --headless --fixed-fps 60 --audio-driver Dummy --path . -s res://audit/simular.gd -- tipos=0 sitio=frente nivel=nivel_oblicuo semilla=1 carta=0 salida=C:/.../x.json
const Robot := preload("res://audit/robot.gd")
var o := {"tipos": "0", "sitio": "frente", "nivel": "nivel_oblicuo", "semilla": "1", "carta": "0", "salida": "", "nombre": "", "madera": "no"}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_todo.call_deferred()

func _todo() -> void:
	seed(int(o.semilla))
	Sonidos._sonando = 100000
	var juego: Node2D = load("res://juego/%s.tscn" % o.nivel).instantiate()
	root.add_child(juego)
	# Solo se apaga el dibujo: las reglas estan en las unidades.
	juego._vidas.hide()
	juego._aros.hide()
	juego.get_node("Mini").process_mode = Node.PROCESS_MODE_DISABLED
	juego.get_node("Mini").hide()
	juego._mundo.process_mode = Node.PROCESS_MODE_DISABLED
	juego.ui.process_mode = Node.PROCESS_MODE_DISABLED
	juego.ui.hide()
	Efectos.actual.free()
	await process_frame
	var tipos: Array = Array(o.tipos.split(",", false)).map(func(x: String) -> int: return int(x))
	var r := Robot.new(juego, tipos, o.sitio)
	r.torretas = o.madera in ["torretas", "mejoras"]
	r.refuerza = o.madera == "mejoras"
	var oleadas := []
	var puestos := []
	var ui = juego.ui
	while not ui.fin:
		if juego.cartas.eleccion.visible:
			juego.cartas.elegir(juego.cartas.opciones[int(o.carta)])
			await process_frame
			if int(o.carta) == 2:
				juego.cartas.usar(juego.cartas.adquiridas[-1])
				var t := r.meta()
				for k in 400:
					juego.cartas.aplicar(t + Vector2.from_angle(k * 0.7) * k * 0.6)
					if juego.cartas.apuntando == "":
						break
		var antes := {"huesos": ui.huesos, "carne": ui.carne}
		r.comprar()
		await process_frame
		r.desplegar()
		await process_frame
		var aliados := get_nodes_in_group("aliados").filter(func(u: Unidad) -> bool: return not u is Edificio).size()
		var n: int = ui.ronda
		juego.empezar()
		var enemigos := get_node_count_in_group("enemigos")
		var t := 0
		var contacto := -1
		var hog: float = juego.hoguera.vida
		var poderes := 0
		while ui.activa and t < 60 * 400:
			await process_frame
			t += 1
			if contacto < 0 and t % 6 == 0:
				for u: Unidad in get_nodes_in_group("enemigos") + get_nodes_in_group("aliados"):
					if u.vida < u.datos.vida and u != juego.hoguera or u == juego.hoguera and u.vida < hog:
						contacto = t
						break
			if int(o.carta) == 1 and t % 60 == 0 and contacto > 0:
				for id: String in juego.cartas.adquiridas:
					if id not in juego.cartas.agotadas:
						juego.cartas.usar(id)
						var cerca: Unidad = juego.hoguera._rival_mas_cercano()
						if cerca:
							juego.cartas.aplicar(cerca.position)
						if juego.cartas.apuntando != "":
							juego.cartas.apuntando = ""
						break
		for k in 4:
			await process_frame
		if n == 1:
			puestos = juego._escuadrones().map(func(e: Escuadron) -> String: return str(e.puesto))
		var caidos: int = juego._escuadrones().filter(func(e: Escuadron) -> bool: return e.caido).size()
		oleadas.append({"n": n, "antes": antes, "despues": {"huesos": ui.huesos, "carne": ui.carne}, "aliados": aliados, "enemigos": enemigos,
			"dura_s": t / 60.0, "contacto_s": contacto / 60.0, "hoguera": maxf(0, juego.hoguera.vida), "caidos": caidos, "atascada": ui.activa})
		if ui.activa:
			break
	var gana: bool = ui.fin and juego.hoguera.vida > 0
	var res := {"opciones": o, "gana": gana, "ultima": oleadas[-1].n, "hoguera": maxf(0, juego.hoguera.vida), "gasto": r.gasto, "cartas": juego.cartas.adquiridas, "oleadas": oleadas, "puestos": puestos}
	if o.salida:
		FileAccess.open(o.salida, FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	print("%-14s %-8s %-14s sem %s carta %s: %s en la %d, hoguera %d, gastado %d, %s" % [o.nombre, o.sitio, o.nivel, o.semilla, o.carta, "GANA" if gana else "PIERDE", oleadas[-1].n, res.hoguera, r.gasto, res.cartas])
	quit()
