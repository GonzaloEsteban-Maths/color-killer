extends Node2D
## Primera prueba: unas tropas defienden el claro de un ataque de dinosaurios.

const ALIADOS := [
	["guerrero_maza_1", Vector2(535, 228)],
	["guerrero_maza_1", Vector2(515, 276)],
	["guerrero_maza_1", Vector2(535, 324)],
	["jinete_mamut_1", Vector2(565, 276)],
]
## Los dos cruces del rio por donde llegan los enemigos.
const RUTA_NORTE: Array[Vector2] = [Vector2(860, 160), Vector2(758, 150), Vector2(620, 218)]
const RUTA_SUR: Array[Vector2] = [Vector2(860, 405), Vector2(719, 410), Vector2(620, 340)]

var _en_combate := false

@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var _mensaje: Label = $Interfaz/Mensaje
@onready var _boton: Button = $Interfaz/Boton


func _ready() -> void:
	_vidas.draw.connect(_dibujar_vidas)
	_boton.pressed.connect(empezar)
	_boton.text = "¡Que vengan!"
	_mensaje.text = "Tus tropas están listas"
	_colocar_aliados()


func _process(_delta: float) -> void:
	_vidas.queue_redraw()
	if not _en_combate:
		return
	if get_tree().get_nodes_in_group("enemigos").is_empty():
		_terminar("¡Victoria! El poblado está a salvo")
	elif get_tree().get_nodes_in_group("aliados").is_empty():
		_terminar("Derrota: han caído todas tus tropas")


func empezar() -> void:
	_colocar_aliados()
	for i in 3:
		_enemigo("velocirraptor", Vector2(975 + i * 34, 130 + (i % 2) * 14), RUTA_NORTE)
		_enemigo("velocirraptor", Vector2(975 + i * 34, 430 + (i % 2) * 14), RUTA_SUR)
	_enemigo("triceratops", Vector2(930, 140), RUTA_NORTE)
	for u: Unidad in _unidades.get_children():
		u.activa = true
	_boton.hide()
	_mensaje.text = "¡Atacan los dinosaurios!"
	_en_combate = true


func _terminar(texto: String) -> void:
	_en_combate = false
	_mensaje.text = texto
	_boton.text = "Otra vez"
	_boton.show()


func _colocar_aliados() -> void:
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for a in ALIADOS:
		_unidades.add_child(Unidad.crear(a[0], a[1]))


func _enemigo(tipo: String, donde: Vector2, ruta: Array[Vector2]) -> void:
	var u := Unidad.crear(tipo, donde)
	u.ruta = ruta.duplicate()
	_unidades.add_child(u)


func _dibujar_vidas() -> void:
	for u: Unidad in _unidades.get_children():
		if u.vida <= 0 or u.vida >= u.datos.vida:
			continue
		var ancho: float = u.datos.radio * 1.4
		var esquina := u.position + Vector2(-ancho / 2, -u.datos.radio - 8)
		_vidas.draw_rect(Rect2(esquina - Vector2.ONE, Vector2(ancho + 2, 4)), Color("1d1520"))
		_vidas.draw_rect(Rect2(esquina, Vector2(ancho * u.vida / u.datos.vida, 2)), Color("7fd15a") if u.datos.aliado else Color("e0533d"))
