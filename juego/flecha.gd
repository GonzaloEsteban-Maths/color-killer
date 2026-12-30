extends Node2D
## La flecha viaja desde la hoguera o una torreta y hace dano al alcanzar al enemigo. La pinta proyectiles.gd.
## Cuando acaba se guarda en su edificio, que la vuelve a usar en el siguiente disparo.
const VELOCIDAD := 300.0
var objetivo: Unidad
## Lo que sube el dibujo por encima del suelo.
var alzada := 0.0
## Cual es de la hoja de proyectiles, y hacia donde apunta su dibujo.
var fila := 0
var rumbo := 0.0
var visto_antes := Vector2.INF
## Quien la ha lanzado, para los efectos.
var quien := ""

func _ready() -> void:
	z_index = 4
	rotation = 0.0
	position = Vector2.ZERO
	rotation = global_position.angle_to_point(objetivo.global_position)
	position = Vector2.RIGHT.rotated(rotation) * 16
	visto_antes = Vector2.INF
	# De la hoguera o la torreta a su grupo, y de ahi al nivel.
	Proyectiles.en(get_parent().get_parent().get_parent()).seguir(self)

func _physics_process(delta: float) -> void:
	var hoguera: Edificio = get_parent()
	if not hoguera.activa or hoguera.vida <= 0 or not is_instance_valid(objetivo) or objetivo.vida <= 0 or not objetivo.is_inside_tree():
		hoguera.recoger(self)
		return
	rotation = global_position.angle_to_point(objetivo.global_position)
	global_position = global_position.move_toward(objetivo.global_position, VELOCIDAD * delta)
	if global_position.distance_to(objetivo.global_position) <= objetivo.datos.radio * 0.5:
		var hacia := Vector2.from_angle(rotation)
		Relato.pego(hoguera.tipo, mini(hoguera.datos.dano, int(objetivo.vida)))
		Efectos.avisar("llegada", quien, objetivo.position - objetivo.alto_cuerpo(), hacia)
		objetivo.recibir_golpe(hoguera.datos.dano, hacia)
		hoguera.recoger(self)
