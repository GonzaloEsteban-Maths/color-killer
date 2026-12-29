extends "res://audit/simular.gd"
## Misma compra y despliegue que la auditoria. Cuenta las bajas antes de que se reponga el poblado.
var bajas := {}


func _initialize() -> void:
	node_added.connect(_registrar)
	if "especializar=si" in OS.get_cmdline_user_args():
		process_frame.connect(_especializar)
	super()


func _especializar() -> void:
	var juego = root.get_node_or_null("NivelOblicuo")
	if not juego or juego.ui.activa or juego.ui.fin:
		return
	for e: Edificio in juego.edificios.get_children():
		if e.nivel == 3 and e.rama == 0:
			juego._elegir_edificio(e)
			juego.manadas.elegir_rama(1)


func _registrar(nodo: Node) -> void:
	if nodo is Unidad and nodo.datos.aliado:
		nodo.caida.connect(_baja.bind(nodo is Edificio))


func _baja(_tipo: String, edificio: bool) -> void:
	var ronda: int = root.get_node("NivelOblicuo").ui.ronda
	if not bajas.has(ronda):
		bajas[ronda] = {"tropas": 0, "edificios": 0}
	bajas[ronda]["edificios" if edificio else "tropas"] += 1


func _todo() -> void:
	await super()
	if o.salida:
		var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(o.salida))
		for fila in datos.oleadas:
			fila.bajas = bajas.get(int(fila.n), {"tropas": 0, "edificios": 0})
		FileAccess.open(o.salida, FileAccess.WRITE).store_string(JSON.stringify(datos, " "))
