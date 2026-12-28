class_name Transicion
extends CanvasLayer
## Cambia de escena cerrando un circulo de luz en un punto y abriendolo en otro.

const SOMBRA := preload("res://juego/transicion.gdshader")
const RADIO := 1300.0

static var _en_marcha := false

var _luz := ShaderMaterial.new()


static func ir(arbol: SceneTree, escena: String, desde: Vector2, hasta: Vector2) -> void:
	if _en_marcha:
		return
	_en_marcha = true
	var t := Transicion.new()
	arbol.root.add_child(t)
	t._cambiar(escena, desde, hasta)


func _ready() -> void:
	layer = 100
	_luz.shader = SOMBRA
	var tapa := ColorRect.new()
	tapa.size = Vector2(960, 720)
	tapa.material = _luz
	add_child(tapa)


## Mientras dura, no se puede pulsar nada.
func _input(_evento: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _cambiar(escena: String, desde: Vector2, hasta: Vector2) -> void:
	_luz.set_shader_parameter("centro", desde)
	await _mover(RADIO, 0.0, 0.6, Tween.EASE_OUT)
	get_tree().change_scene_to_file(escena)
	await get_tree().create_timer(0.15, true, false, true).timeout
	_luz.set_shader_parameter("centro", hasta)
	await _mover(0.0, RADIO, 0.8, Tween.EASE_IN)
	_en_marcha = false
	queue_free()


func _mover(de: float, a: float, segundos: float, forma: Tween.EaseType) -> Signal:
	var t := create_tween().set_ignore_time_scale().set_trans(Tween.TRANS_QUAD).set_ease(forma)
	t.tween_method(func(r: float) -> void: _luz.set_shader_parameter("radio", r), de, a, segundos)
	return t.finished
