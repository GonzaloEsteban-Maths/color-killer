class_name Edificio
extends Unidad
## Los edificios permanecen fijos. Solo la hoguera y las torretas disparan durante la oleada.

## La vida de los edificios es provisional.
const EDIFICIOS := {
	"hoguera": {"aliado": true, "vida": 1000, "radio": 36.0, "alcance": 12, "dano": 20, "pausa": 1.0},
	"campamento": {"aliado": true, "vida": 300, "radio": 18.0},
	# Lo de la madera: solo en la selva. Ver obras.gd.
	"explorador": {"aliado": true, "vida": 300, "radio": 18.0},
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
## Cada choza admite tres compras de escuadron, cada una cuesta un cuarto del precio base mas.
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
## Las flechas que ya han llegado, listas para volver a salir.
var _flechas := []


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
	return roundi(CARNE_GRUPO[indice] * (1.0 + nivel * 0.25)) if indice >= 0 and nivel < NIVEL_MAX else -1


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
	if tipo in ["explorador", "trueque", "trampero", "lena", "muralla", "puerta", "torreta"]:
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
		_disparar(rival)


func _disparar(rival: Unidad) -> void:
	var flecha = _flechas.pop_back() if _flechas else preload("res://juego/flecha.gd").new()
	flecha.objetivo = rival
	flecha.quien = tipo if mejoras[0] == 0 else "%s_%d" % [tipo, mejoras[0] + 1]
	var ficha: Dictionary = FichasEfectos.VUELO[flecha.quien]
	flecha.fila = ficha.fila
	# Sale de lo alto y va bajando hasta su blanco. En el mapa antiguo todo va a ras de suelo.
	var altos := Vector2.ZERO if figuras.is_empty() else Vector2(get_meta("base", 0.0) + ficha.mano, rival.alto_golpe())
	flecha.alzada = altos.x
	add_child(flecha)
	var salto := rival.position - position
	Efectos.avisar("disparo", flecha.quien, position + salto.limit_length(16.0), salto - salto.limit_length(16.0), 1.0, salto.length() / flecha.VELOCIDAD, altos)


## Un efecto en todo el edificio: en un trozo de muralla se reparte del primer sitio al ultimo.
func efecto(que: String) -> void:
	Efectos.avisar(que, tipo, position - medio_largo, medio_largo * 2.0)


## La flecha que ha acabado se guarda para el siguiente disparo.
func recoger(flecha: Node2D) -> void:
	remove_child(flecha)
	flecha.request_ready()
	_flechas.append(flecha)


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE:
		for flecha in _flechas:
			flecha.free()


func recibir_dano(cantidad: float) -> void:
	if vida <= 0 or inmortales:
		return
	_sentir(minf(cantidad, vida))
	vida -= cantidad
	if tipo == "hoguera":
		play("apagada" if vida <= 0 else "debil" if vida < datos.vida / 2.0 else "fuerte")
	if vida <= 0:
		remove_from_group("aliados")
		caida.emit(tipo)
		# Las ruinas se quitan al acabar la oleada: hasta entonces sus escuadrones siguen luchando.
		efecto("derrumbe")
		if tipo != "hoguera":
			Sonidos.sonar(get_tree(), "destruido")
			if figuras:
				figuras[0].despedir("derrumbe")
			hide()
		else:
			Efectos.temblar("hoguera_cae", position)
