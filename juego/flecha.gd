extends Node2D
## La flecha viaja desde la hoguera o una torreta y hace dano al alcanzar al enemigo.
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
		Relato.pego(hoguera.tipo, mini(hoguera.datos.dano, int(objetivo.vida)))
		objetivo.recibir_dano(hoguera.datos.dano)
		queue_free()

func _draw() -> void:
	draw_set_transform(Vector2(0, -alzada).rotated(-global_rotation))
	# Asta de madera con el borde superior iluminado.
	draw_rect(Rect2(-21, -1, 21, 2), Color("49271c"))
	draw_rect(Rect2(-21, -1, 20, 1), Color("efbc73"))
	# Plumas cortadas al sesgo y ataduras de cuero.
	for lado in [-1, 1]:
		draw_colored_polygon([Vector2(-20, 0), Vector2(-22, 3 * lado),
			Vector2(-17, 3 * lado), Vector2(-14, 0)], Color("ef893b" if lado < 0 else "9d3e21"))
		draw_line(Vector2(-19, 3 * lado), Vector2(-16, 0), Color("ffda8b"), 0.5)
	for x in [-15, -5, -3]:
		draw_rect(Rect2(x, -1, 1, 2), Color("793e25"))
	# Dos caras de silex con el filo claro.
	draw_colored_polygon([Vector2(4, 0), Vector2(-2, -2.5), Vector2(-1, 0), Vector2(-2, 2.5)], Color("433535"))
	draw_colored_polygon([Vector2(4, 0), Vector2(-2, -2.5), Vector2(-1, 0)], Color("fff2cc"))
	draw_colored_polygon([Vector2(3, 0), Vector2(-1, 0), Vector2(-1.5, 1.5)], Color("ad9880"))
