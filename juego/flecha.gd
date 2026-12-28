extends Node2D
## La flecha viaja desde la hoguera y hace dano al alcanzar al enemigo.
const VELOCIDAD := 300.0
var objetivo: Unidad
## Lo que sube el dibujo cuando vuela sobre un sitio alto.
var alzada := 0.0:
	set(valor):
		alzada = valor
		queue_redraw()

func _ready() -> void:
	z_index = 4
	rotation = global_position.angle_to_point(objetivo.global_position)
	position = Vector2.RIGHT.rotated(rotation) * 16

func _physics_process(delta: float) -> void:
	var hoguera: Edificio = get_parent()
	if not hoguera.activa or hoguera.vida <= 0 or not is_instance_valid(objetivo) or objetivo.vida <= 0 or not objetivo.is_inside_tree():
		queue_free()
		return
	rotation = global_position.angle_to_point(objetivo.global_position)
	global_position = global_position.move_toward(objetivo.global_position, VELOCIDAD * delta)
	if global_position.distance_to(objetivo.global_position) <= objetivo.datos.radio * 0.5:
		Relato.pego("hoguera", mini(hoguera.datos.dano, int(objetivo.vida)))
		objetivo.recibir_dano(hoguera.datos.dano)
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2(0, -alzada).rotated(-global_rotation))
	draw_line(Vector2(-20,0), Vector2.ZERO, Color("42231b"), 4)
	draw_line(Vector2(-18,0), Vector2.ZERO, Color("ffce70"), 2)
	draw_colored_polygon([Vector2(4,0),Vector2(-4,-4),Vector2(-4,4)], Color("fff6d3"))
	for lado in [-1,1]:
		draw_line(Vector2(-15,0), Vector2(-21,3*lado), Color("ff8c35"), 3)
