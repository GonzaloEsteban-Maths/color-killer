class_name Edificio
extends Unidad
## Los edificios permanecen fijos. Solo la hoguera y las torretas disparan durante la oleada.

## La vida de los edificios es provisional.
const EDIFICIOS := {
	"hoguera": {"aliado": true, "vida": 1000, "radio": 36.0, "alcance": 12, "dano": 20, "pausa": 1.0},
	"campamento": {"aliado": true, "vida": 300, "radio": 18.0},
	# Lo de la madera: solo en la selva. Ver obras.gd.
	"trueque": {"aliado": true, "vida": 300, "radio": 18.0},
	"trampero": {"aliado": true, "vida": 300, "radio": 18.0},
	"lena": {"aliado": true, "vida": 300, "radio": 18.0},
	# La vida de la muralla es por cada sitio que ocupa el trozo.
	"muralla": {"aliado": true, "vida": 200, "radio": 14.0},
	"puerta": {"aliado": true, "vida": 200, "radio": 20.0},
	"torreta": {"aliado": true, "vida": 300, "radio": 14.0, "alcance": 14, "dano": 18, "pausa": 1.5},
}
const LADO_HOGUERA := 88
const CAMPAMENTOS := ["guerreros", "lanceros", "lanzapiedras", "hechiceros", "jinetes", "guardianes", "raptores"]

## Que campamento es, en el mismo orden que las tarjetas de la interfaz.
var indice := -1
## Cada choza admite tres compras de escuadron, todas al mismo precio.
const NIVEL_MAX := 3
const CARNE_GRUPO := [100, 120, 150, 180, 250, 180, 120]
const MEJORA_MAX := 3
var nivel: int:
	get:
		return escuadrones.size()
## Niveles de armas, resistencia e instinto: valen para todos sus escuadrones.
var mejoras := [0, 0, 0]
var rama := 0
var escuadrones: Array[Escuadron] = []


static func levantar(nuevo_tipo: String, donde: Vector2, cual := -1) -> Edificio:
	var e := Edificio.new()
	e.tipo = nuevo_tipo
	e.indice = cual
	e.datos = EDIFICIOS[nuevo_tipo]
	e.vida = e.datos.vida
	e.position = donde
	return e


## Carne para reclutar un grupo, o -1 si la choza esta llena.
func coste_nivel() -> int:
	return CARNE_GRUPO[indice] if indice >= 0 and nivel < NIVEL_MAX else -1


func subir_nivel() -> void:
	if coste_nivel() >= 0:
		escuadrones.append(Escuadron.new(self))


## Los numeros de una tropa con las mejoras compradas, con los porcentajes del Spec.
func mejorar_datos(base: Dictionary) -> Dictionary:
	var d := base.duplicate()
	if selva and indice == 4:
		d.vida = 800
	d.dano = roundi(d.dano * (1 + 0.25 * mejoras[0]))
	d.vida = roundi(d.vida * (1 + 0.3 * mejoras[1]))
	d.pausa = snappedf(d.pausa / (1 + 0.15 * mejoras[2]), 0.01)
	if selva:
		if rama == 1:
			d.dano = roundi(d.dano * 1.2)
		elif rama == 2:
			d.vida = roundi(d.vida * 1.25)
	return d


func mejorar_tropa(u: Unidad) -> void:
	u.datos = mejorar_datos(u.datos)
	u.vida = u.datos.vida


func _ready() -> void:
	add_to_group("aliados")
	sprite_frames = SpriteFrames.new()
	if tipo in ["trueque", "trampero", "lena", "muralla", "puerta", "torreta"]:
		return      # solo existen en los mapas nuevos, con su Figura
	if tipo == "campamento":
		if CAMPAMENTOS[indice] not in ["guardianes", "raptores"]:
			sprite_frames.add_frame("default", load("res://disenos/edificios/campamento_%s.png" % CAMPAMENTOS[indice]))
		# Ocupa 3 x 3 casillas, como al colocarlo.
		scale = Vector2.ONE * 0.75
		return
	var hoja: Texture2D = load("res://disenos/edificios/central_hoguera_fuego.png")
	var fila := 0
	for nombre: String in ["fuerte", "debil", "apagada"]:
		sprite_frames.add_animation(nombre)
		sprite_frames.set_animation_speed(nombre, 8.0)
		for columna in 6:
			var trozo := AtlasTexture.new()
			trozo.atlas = hoja
			trozo.region = Rect2(columna * LADO_HOGUERA, fila * LADO_HOGUERA, LADO_HOGUERA, LADO_HOGUERA)
			sprite_frames.add_frame(nombre, trozo)
		fila += 1
	play("fuerte")


func _process(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if not datos.has("alcance") or not activa or vida <= 0:
		return
	_espera -= delta
	if _espera > 0:
		return
	var rival := _rival_mas_cercano()
	if rival and position.distance_to(rival.position) <= datos.alcance * CASILLA:
		_espera = datos.pausa
		var flecha := preload("res://juego/flecha.gd").new()
		flecha.objetivo = rival
		if tipo == "torreta":
			flecha.set_meta("alto", get_meta("base", 0.0) + [24.0, 26.0, 32.0][mejoras[0]])      # sale de lo alto y va bajando
			flecha.alzada = flecha.get_meta("alto")
		add_child(flecha)


func recibir_dano(cantidad: float) -> void:
	if vida <= 0 or inmortales:
		return
	vida -= cantidad
	if tipo == "hoguera":
		play("apagada" if vida <= 0 else "debil" if vida < datos.vida / 2.0 else "fuerte")
	if vida <= 0:
		remove_from_group("aliados")
		caida.emit(tipo)
		# Las ruinas se quitan al acabar la oleada: hasta entonces sus escuadrones siguen luchando.
		if tipo != "hoguera":
			Sonidos.sonar(get_tree(), "destruido")
			hide()
