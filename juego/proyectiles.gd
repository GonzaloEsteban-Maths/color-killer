class_name Proyectiles
extends MultiMeshInstance2D
## Dibuja de una vez todo lo que vuela: jabalinas, flechas y orbes. No crea nodos: cada vuelo que acaba se guarda y se vuelve a usar.
## Lo de las tropas es solo el dibujo, porque el dano ya se ha hecho al soltarlo. Las flechas de la hoguera y de las torretas llevan
## su propia cuenta en flecha.gd, y aqui solo se pintan.

const Fichas := preload("res://juego/efectos_fichas.gd")
const HOJA := preload("res://disenos/efectos/proyectiles.png")
const FOTOGRAMAS := 4
const POR_SEGUNDO := 12.0
## Los que se dibujan a la vez. Los que pasen de aqui llegan igual, pero no se ven.
const TOPE := 600

class Vuelo:
	var fila := 0
	## Lo que se ve: de donde sale y a donde llega, ya con su altura.
	var desde := Vector2.ZERO
	var hasta := Vector2.ZERO
	var arco := 0.0
	var lleva := 0.0
	var tarda := 0.0
	## Para cuando llega.
	var quien := ""
	var sonido := ""
	var donde := Vector2.ZERO
	var hacia := Vector2.ZERO

static var actual: Proyectiles

var _vuelan: Array[Vuelo] = []
var _libres: Array[Vuelo] = []
var _siguen := []
var _tiempo := 0.0


## Los de ese nivel, justo debajo de los efectos.
static func en(nivel: Node) -> Proyectiles:
	if is_instance_valid(actual) and actual.get_parent() == nivel:
		return actual
	actual = Proyectiles.new()
	actual.name = "Proyectiles"
	nivel.add_child(actual)
	var delante := nivel.get_node_or_null("Efectos")
	if not delante:
		delante = nivel.get_node_or_null("Vidas")
	if delante:
		nivel.move_child(actual, delante.get_index())
	return actual


func _init() -> void:
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.use_custom_data = true
	multimesh.mesh = cuadro
	multimesh.instance_count = TOPE
	multimesh.visible_instance_count = 0
	texture = HOJA
	material = ShaderMaterial.new()
	material.shader = preload("res://juego/proyectiles.gdshader")


## desde y hasta: puntos del mapa. altos: lo que se ven por encima de ellos al salir y al llegar. sube: donde se dibuja su golpe, desde hasta.
func lanzar(tipo: String, quien: String, sonido: String, desde: Vector2, hasta: Vector2, altos: Vector2, tarda: float, sube := Vector2.ZERO) -> void:
	var v: Vuelo = _libres.pop_back() if _libres else Vuelo.new()
	var ficha: Dictionary = Fichas.VUELO[tipo]
	v.fila = ficha.fila
	v.arco = desde.distance_to(hasta) * ficha.arco
	v.desde = desde - Vector2(0, altos.x)
	v.hasta = hasta - Vector2(0, altos.y)
	v.lleva = 0.0
	v.tarda = maxf(tarda, 0.001)
	v.quien = quien
	v.sonido = sonido
	v.donde = hasta - sube
	v.hacia = desde.direction_to(hasta)
	_vuelan.append(v)


## Pinta un nodo que se mueve solo: necesita "fila" y "alzada".
func seguir(flecha: Node2D) -> void:
	_siguen.append(flecha)


func vivos() -> int:
	return _vuelan.size() + _siguen.size()


func _process(delta: float) -> void:
	if _vuelan.is_empty() and _siguen.is_empty():
		if multimesh.visible_instance_count:
			multimesh.visible_instance_count = 0
		return
	_tiempo += delta
	var foto := int(_tiempo * POR_SEGUNDO)
	var n := 0
	var i := 0
	while i < _vuelan.size():
		var v := _vuelan[i]
		v.lleva += delta
		if v.lleva >= v.tarda:
			_vuelan[i] = _vuelan[-1]
			_vuelan.pop_back()
			if not v.sonido.is_empty():
				Sonidos.sonar(get_tree(), v.sonido)
			Efectos.avisar("llegada", v.quien, v.donde, v.hacia)
			_libres.append(v)
			continue
		var t := v.lleva / v.tarda
		var va := v.hasta - v.desde - Vector2(0, v.arco * (4.0 - 8.0 * t))
		n = _pintar(n, v.desde.lerp(v.hasta, t) - Vector2(0, v.arco * 4.0 * t * (1.0 - t)), va.angle(), v.fila, foto + i)
		i += 1
	i = 0
	while i < _siguen.size():
		var f = _siguen[i]
		if not is_instance_valid(f) or not f.is_inside_tree():
			_siguen[i] = _siguen[-1]
			_siguen.pop_back()
			continue
		var donde: Vector2 = f.global_position - Vector2(0, f.alzada)
		if f.visto_antes == Vector2.INF:
			f.rumbo = f.rotation
		elif donde.distance_squared_to(f.visto_antes) > 0.04:
			f.rumbo = f.visto_antes.angle_to_point(donde)
		f.visto_antes = donde
		n = _pintar(n, donde, f.rumbo, f.fila, foto)
		i += 1
	multimesh.visible_instance_count = n


func _pintar(n: int, donde: Vector2, angulo: float, fila: int, foto: int) -> int:
	if n >= TOPE:
		return n
	multimesh.set_instance_transform_2d(n, Transform2D(angulo, donde))
	multimesh.set_instance_custom_data(n, Color(fila * FOTOGRAMAS + foto % FOTOGRAMAS, 0, 0))
	return n + 1
