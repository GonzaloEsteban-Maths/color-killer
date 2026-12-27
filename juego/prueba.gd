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

const CENTRO := Vector2(430, 276)
## En la estampida llegan por los cinco caminos: [salida, por donde pasan].
const ENTRADAS := [
	[Vector2(990, 130), RUTA_NORTE],
	[Vector2(990, 430), RUTA_SUR],
	[Vector2(-30, 235), [Vector2(120, 275)]],
	[Vector2(365, -30), [Vector2(425, 90)]],
	[Vector2(325, 570), [Vector2(425, 440)]],
]

var _en_combate := false

@onready var _unidades: Node2D = $Unidades
@onready var _vidas: Node2D = $Vidas
@onready var _mensaje: Label = $Interfaz/Mensaje
@onready var _boton: Button = $Interfaz/Boton
@onready var _boton_estampida: Button = $Interfaz/BotonEstampida


func _ready() -> void:
	_vidas.draw.connect(_dibujar_vidas)
	_boton.pressed.connect(empezar)
	_boton_estampida.pressed.connect(empezar_estampida)
	_boton.text = "Ataque pequeño (7)"
	_boton_estampida.text = "¡Estampida! (60)"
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
	_lanzar()


## 60 dinosaurios a la vez contra un poblado con muchas mas tropas.
func empezar_estampida() -> void:
	for u in _unidades.get_children():
		_unidades.remove_child(u)
		u.queue_free()
	for i in 24:
		_unidades.add_child(Unidad.crear("guerrero_maza_1", _en_corro(i, 24, 120)))
	for i in 8:
		_unidades.add_child(Unidad.crear("jinete_mamut_1", _en_corro(i, 8, 62)))
	for i in 60:
		var entrada: Array = ENTRADAS[i % 5]
		var fuera: Vector2 = CENTRO.direction_to(entrada[0])
		var fila := i / 5
		var donde: Vector2 = entrada[0] + fuera * fila * 22 + fuera.orthogonal() * (fila % 3 - 1) * 26
		_enemigo("triceratops" if i % 15 >= 13 else "velocirraptor", donde, Array(entrada[1], TYPE_VECTOR2, "", null))
	_lanzar()


func _en_corro(i: int, total: int, radio: float) -> Vector2:
	var u := Vector2.from_angle(TAU * i / total) * radio
	return CENTRO + Vector2(u.x * 1.15, u.y)


func _lanzar() -> void:
	for u: Unidad in _unidades.get_children():
		u.activa = true
		if u.datos.aliado:
			u.rotation = CENTRO.angle_to_point(u.position)
	_boton.hide()
	_boton_estampida.hide()
	_mensaje.text = "¡Atacan los dinosaurios!"
	_en_combate = true


func _terminar(texto: String) -> void:
	_en_combate = false
	_mensaje.text = texto
	_boton.show()
	_boton_estampida.show()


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
