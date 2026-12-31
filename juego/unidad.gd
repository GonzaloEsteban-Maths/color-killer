class_name Unidad
extends AnimatedSprite2D
## Una tropa o un enemigo: busca al rival mas cercano, se acerca y pelea sola.

## Ancho en pixeles de una casilla del mapa.
const CASILLA := 12.0
## Las hojas de dibujos tienen 6 columnas y una fila por animacion.
const FILAS := {"caminar": 6, "atacar": 6, "dano": 3, "morir": 6}
## En este fotograma del ataque es cuando llega el golpe.
const FOTOGRAMA_GOLPE := 3

## Numeros sacados del Spec. "pausa" son los segundos entre golpes, "radio" lo que ocupa.
## La velocidad de los aliados no esta en el Spec: es provisional.
## "escala" encoge el dibujo para que una persona se vea pequena al lado de un mamut.
signal caida(tipo_caido: String)
signal ascendida

const JINETE_RAPTOR := "jinete_raptor_1"
const GUARDIAN := "guardian_hueso_1"
const TIPOS := {
	JINETE_RAPTOR: {"aliado": true, "vida": 150, "dano": 20, "pausa": 1.0, "velocidad": 5.0, "radio": 14.0},
	"guardian_hueso_1": {"aliado": true, "vida": 240, "dano": 10, "pausa": 1.5, "velocidad": 1.4, "radio": 10.0, "bloqueos": 2},
	"lancero_1": {"aliado": true, "vida": 60, "dano": 20, "pausa": 1.5, "velocidad": 2.0, "radio": 9.0, "escala": 0.7, "alcance": 8, "proyectil": "jabalina"},
	"arquero_1": {"aliado": true, "vida": 70, "dano": 22, "pausa": 1.7, "velocidad": 2.0, "radio": 9.0, "escala": 0.7, "alcance": 16, "proyectil": "flecha"},
	"hechicero_1": {"aliado": true, "vida": 50, "dano": 15, "pausa": 2.0, "velocidad": 2.0, "radio": 9.0, "escala": 0.7, "alcance": 5, "proyectil": "orbe", "sanador": true},
	"guerrero_maza_1": {"aliado": true, "vida": 110, "dano": 15, "pausa": 1.0, "velocidad": 2.0, "radio": 9.0, "escala": 0.7},
	"jinete_mamut_1": {"aliado": true, "vida": 600, "dano": 40, "pausa": 2.0, "velocidad": 1.5, "radio": 22.0},
	"dilofosaurio": {"aliado": false, "vida": 55, "dano": 25, "pausa": 2.5, "velocidad": 2.0, "radio": 16.0, "escala": 0.75, "alcance": 16, "proyectil": "veneno"},
	"velocirraptor": {"aliado": false, "vida": 70, "dano": 10, "pausa": 1.0, "velocidad": 2.5, "radio": 12.0, "escala": 0.75},
	"triceratops": {"aliado": false, "vida": 400, "dano": 25, "pausa": 1.0, "velocidad": 1.2, "radio": 22.0, "embiste": true},
}
## Distancia a la que un aliado sale al encuentro de un enemigo.
const VISTA_ALIADO := 12.0 * CASILLA
const VISTA_GUARDIAN := 16.0 * CASILLA
## Basta con pasar cerca de un punto de la ruta: si no, un grupo grande se atasca en el.
const CERCA_DEL_PUNTO := 30.0
## Si las demas la han desviado pero ya ha dejado atras el punto, tampoco vuelve a por el.
const PUNTO_PASADO := 60.0
## Quien ya pelea no deja de hacerlo porque la aparten estos pixeles.
const MARGEN_PELEA := 3.0
## Cada cuantos segundos mira si hay un rival mas cerca, y cuanto mas cerca tiene que estar para cambiar de rival.
const REPASO_RIVAL := 0.15
const VENTAJA_RIVAL := 6.0
## A esta distancia de su puesto ya ha llegado, y desde esta otra va frenando.
const LLEGADA := 3.0
const FRENADA := 16.0
## Una vez colocada, no vuelve a moverse hasta que la apartan todo esto.
const MARGEN_SITIO := 14.0
## Si su puesto ya esta ocupado, segundos que busca otro hueco al lado antes de conformarse.
const PACIENCIA := 0.7
## Cada cuantos segundos vuelve a preguntar por donde se rodea una pared.
const REPASO_CAMINO := 0.1
## Desde donde ve el anquilosaurio una torreta: 40 casillas.
const VISTA_TORRETA := 480.0
## Desde donde un dinosaurio deja su camino para ir a por una tropa: 20 casillas. No sigue hacia la hoguera mientras quede alguna.
const AGRESION := 240.0

## Lo que corren los proyectiles por segundo.
const VUELO := 350.0

## Que suena cuando el arma de cada tropa hace dano.
const SONIDO_ARMA := {
	JINETE_RAPTOR: "jabalina",
	"guerrero_maza_1": "maza", "lancero_1": "jabalina", "arquero_1": "jabalina",
	"hechicero_1": "orbe", "jinete_mamut_1": "pisoton", "lobo": "mordisco",
	"velocirraptor": "raptor_mordisco",
}
## Rugido al atacar y queja al recibir un golpe, con los milisegundos que cada uno descansa.
const RUGIDOS := {
	"velocirraptor": ["raptor_ataque", 1500], "triceratops": ["triceratops_ataque", 3000],
	"lobo": ["lobo_ataque", 1500],
}
const QUEJAS := {
	"jinete_mamut_1": ["mamut_dolor", 3000], "lobo": ["lobo_dolor", 900],
	"velocirraptor": ["raptor_dolor", 900], "triceratops": ["triceratops_dolor", 1500],
}
const QUEJA_HUMANA := ["quejido", 900]
## Ultimo grito al morir. Quien no tiene uno propio solo se queja.
const MUERTES := {"velocirraptor": "raptor_muerte"}
## Gritos y gorjeos mientras camina hacia el poblado, y los segundos (minimo y maximo) entre uno y otro.
const ACECHOS := {"velocirraptor": ["raptor_acecho", 4.0, 9.0]}

## Truco del modo desarrollador: ni las tropas ni los edificios pierden vida.
static var inmortales := false

var tipo := ""
var rango := 0
var datos := {}
var vida := 0.0
## Puntos por los que pasa un enemigo antes de ir a por las tropas.
var ruta: Array[Vector2] = []
var activa := false
var hielo := 0.0
var ardiendo := 0.0
var impulso := 0.0
var bloqueado_por: Unidad
## Solo el nivel de la selva activa estas reglas.
var selva := false
var demora := 0.0
var recarga_embestida := 0.0
var sujetos: Array[Unidad] = []
var tiempo_firme := 0.0
var _puesto_guardia := Vector2.INF
var origen_fuego: Unidad
## Solo en los mapas con paredes que no se cruzan.
var terreno: Terreno
## En las mesetas de la selva se dispara sin bajar a perseguir enemigos. Solo se baja si lo manda el jugador.
var en_meseta := false
## El pterodactilo: pasa por encima de paredes y tropas. En vuelo solo le alcanza quien dispara; baja para atacar.
var volador := false
## Dice si un punto esta en lo alto de una meseta. Lo necesitan quien vuela y, en la selva, la tribu.
var en_cima: Callable
## Solo para las manadas RTS. La carrera afecta al paso, nunca a los ataques.
var puede_correr := false
var corriendo := false
## Entre oleadas la tribu va a la carrera a su puesto, y en combate, algo mas ligera. Los dinosaurios, siempre 1.
var prisa := 1.0
## Como se mueve entre las demas.
var mov := Movimiento.new(self)

func congelar(segundos: float) -> void:
	hielo = maxf(hielo,segundos)
	speed_scale = 0.0
	modulate = Color("7cdfff")
## Sitio que defiende una tropa: vuelve a el cuando no ve enemigos.
var puesto := Vector2.ZERO
enum Orden { AUTOMATICA, AVANZAR, MANTENER, MOVER, DEFENDER, ATACAR }
var orden_marcha := Orden.AUTOMATICA
var meta_marcha := Vector2.INF
## Con la orden ATACAR, el enemigo que ha elegido el jugador.
var senalado: Unidad
## Hacia donde mira su formacion en combate, en radianes. INF: hacia donde estuviera.
var mira := INF

## Los dibujos que la siguen: uno, o uno por cada sitio en una muralla. Les cuenta los golpes para que se vean.
var figuras: Array[Figura] = []
## Del golpe que esta recibiendo, solo para el dibujo: hacia donde empuja, con que fuerza y lo que tarda en llegar lo lanzado.
var _golpe_hacia := Vector2.ZERO
var _golpe_fuerza := 0
var _golpe_tarda := 0.0

## Los dibujos se preparan una sola vez por tipo y se comparten.
static var _dibujos_listos := {}

var _espera := 0.0
var _objetivo: Unidad
## Enemigo al que persigue un aliado: no lo deja hasta que muere, por lejos que se vaya.
var _presa: Unidad
## El rival mas cercano, que se repasa cada poco.
var _rival: Unidad
var _repaso := randf_range(0.0, REPASO_RIVAL)
var _peleando := false
var _presa_galli: Unidad
var _espalda := Vector2.ZERO
var _lado_galli := 0.0
var _tiempo_rodeo := 0.0
## Donde se ha quedado al llegar, y el puesto al que iba.
var _sitio := Vector2.INF
var _puesto_del_sitio := Vector2.INF
var _ultimo_destino := Vector2.INF
## Siguiente punto del camino alrededor de las paredes.
var _paso_siguiente := Vector2.INF
## La muralla o la torreta que hay que romper para seguir, si no queda otro camino.
var _muro: Unidad
var _cambios_vistos := 0
## Un dinosaurio que ha dejado su camino para ir a por una tropa.
var _persigue := false
## De una muralla: del centro del trozo al centro de su ultimo sitio. Los demas no son alargados.
var medio_largo := Vector2.ZERO
## Pasa junto a una muralla con el camino abierto: se aprieta con las demas, para que quepan por el hueco sin hacer tapon.
var apretada := false
var _repaso_camino := randf_range(0.0, REPASO_CAMINO)
## Cada una repasa su camino a un ritmo algo distinto, entre 0,8 y 1,2.
var _compas := 0.8 + 0.4 * _repaso_camino / REPASO_CAMINO
var _golpe_dado := false
var _primer_golpe := true
var _sombra: AnimatedSprite2D
var _proximo_rugido := 0
var _proxima_queja := 0
## El primero llega pronto, para que se note que ya vienen.
var _proximo_acecho := randf_range(1.0, 3.0)


static func crear(nuevo_tipo: String, donde: Vector2) -> Unidad:
	var u := Unidad.new()
	u.tipo = nuevo_tipo
	u.datos = TIPOS[nuevo_tipo]
	u.vida = u.datos.vida
	u.position = donde
	u.puesto = donde
	return u


func _ready() -> void:
	sprite_frames = _cargar_dibujos()
	scale = Vector2.ONE * datos.get("escala", 1.0)
	add_to_group("aliados" if datos.aliado else "enemigos")
	rotation = 0.0 if datos.aliado else PI
	_sombra = AnimatedSprite2D.new()
	_sombra.sprite_frames = sprite_frames
	_sombra.modulate = Color(0.08, 0.06, 0.15, 0.35)
	_sombra.show_behind_parent = true
	add_child(_sombra)
	animation_finished.connect(_al_acabar_animacion)
	frame_changed.connect(_al_cambiar_fotograma)
	animation = "caminar"


func _process(_delta: float) -> void:
	_sombra.animation = animation
	_sombra.frame = frame
	_sombra.global_position = global_position + Vector2(2, 3)


## A ritmo fijo, para que la pelea salga igual en ordenadores rapidos y lentos.
func _physics_process(delta: float) -> void:
	if not activa or vida <= 0:
		return
	if demora > 0:
		demora -= delta
		return
	if tipo == GUARDIAN:
		if _puesto_guardia != position:
			_bajar_escudo()
			_puesto_guardia = position
		if orden_marcha != Orden.MOVER:
			tiempo_firme = minf(1.0, tiempo_firme + delta)
	if recarga_embestida > 0:
		recarga_embestida -= delta
		if recarga_embestida <= 0:
			_primer_golpe = true
	if ardiendo > 0:
		ardiendo -= delta
		if ardiendo <= 0:
			if is_instance_valid(origen_fuego) and origen_fuego.vida > 0:
				origen_fuego._acreditar(origen_fuego._golpear(self,25))
			else:
				recibir_dano(25)
			if vida <= 0:
				return
	if hielo > 0:
		hielo -= delta
		if hielo <= 0:
			speed_scale = 1.0
			modulate = Color.WHITE
		mov.parar()
		return
	impulso -= delta
	_espera -= delta * (1.3 if impulso > 0 else 1.0)
	# La tribu sube y baja por las rampas de la selva.
	if en_cima.is_valid():
		en_meseta = en_cima.call(position)
	if orden_marcha == Orden.MOVER and position.distance_to(meta_marcha) <= 6.0:
		ordenar(Orden.DEFENDER, meta_marcha)
	# Ha caido un trozo de muralla: deja el que estaba rompiendo y vuelve a mirar por donde se pasa.
	if terreno and _cambios_vistos != terreno.cambios:
		_cambios_vistos = terreno.cambios
		if is_same(_rival, _muro):
			_rival = null
		_muro = null
	var rival := _elegir_rival(delta)
	if animation == "atacar" and is_playing():
		mov.avanzar(Vector2.ZERO, delta, rival.position if rival else Vector2.INF)
		return
	var alcance := 0.0
	if rival:
		alcance = maxf(datos.radio + rival.datos.radio + 2.0, datos.get("alcance",0) * CASILLA)
	var frente := punto_de(rival) if rival else Vector2.INF
	var margen := MARGEN_PELEA if _peleando else -Mando.MARGEN_TIRO if orden_marcha == Orden.ATACAR and datos.has("alcance") else 0.0
	_peleando = rival != null and position.distance_to(frente) <= alcance + margen
	# Desde lo alto no se pega con la maza a quien pasa por debajo: antes hay que bajar.
	if orden_marcha == Orden.ATACAR and rival and not datos.has("alcance") and en_meseta != rival.en_meseta:
		_peleando = false
	var desvio := Vector2.INF
	if datos.get("variante", "") == "veloz":
		desvio = _flanquear(rival, delta)
		if desvio != Vector2.INF:
			_peleando = false
	if not datos.aliado:
		corriendo = puede_correr and not _peleando
	if _peleando:
		_ultimo_destino = Vector2.INF
		mov.avanzar(Vector2.ZERO, delta, frente)
		_girar_hacia(frente, delta)
		if _espera <= 0:
			_atacar(rival)
		elif animation == "caminar":
			stop()
		return
	if not datos.aliado and terreno and terreno.hay_obras() and _repaso_camino <= delta:
		_dejar_atras_tapados()
	var destino := desvio if desvio != Vector2.INF else _destino(rival)
	if destino == Vector2.INF:
		_ultimo_destino = Vector2.INF
		mov.avanzar(Vector2.ZERO, delta)
		if is_finite(mira) and orden_marcha in [Orden.DEFENDER, Orden.MANTENER]:
			_girar_hacia(position + Vector2.from_angle(mira) * 50, delta)
		if animation == "caminar":
			stop()
		return
	var orden := destino.distance_to(_ultimo_destino) > CASILLA * 2
	_ultimo_destino = destino
	var ritmo := clampf(position.distance_to(puesto) / FRENADA, 0.3, 1.0) if datos.aliado and destino == puesto else 1.0
	if terreno:
		_repaso_camino -= delta
		if orden or _repaso_camino <= 0 or position.distance_to(_paso_siguiente) < CASILLA / 2:
			# Cada una con un compas algo distinto: si no, una manada entera repasa su camino en el mismo instante y da un tiron.
			_repaso_camino = REPASO_CAMINO * _compas * (3.0 if terreno.hay_obras() else 1.0)
			_paso_siguiente = terreno.guiar(self, destino)
			_muro = null if datos.aliado else terreno.muro
			apretada = not datos.aliado and not _muro and terreno.hay_obras() and terreno.obra_cerca(position)
		destino = _paso_siguiente
	var rumbo := position.direction_to(destino) * ritmo
	if orden:
		mov.orden_nueva(rumbo)
	mov.avanzar(rumbo, delta)
	# Mira hacia donde quiere ir, nunca hacia donde la empujan.
	if not mov.atascada and mov.mirada.length() > Movimiento.ZONA_MUERTA:
		_girar_hacia(position + mov.mirada, delta)
	if mov.atascada:
		if animation == "caminar":
			stop()
	elif animation != "dano" or not is_playing():
		play("caminar")
	_acechar(delta)


## Con una muralla en medio del sendero no se va punto por punto: se busca el primero que haya al otro lado.
func _dejar_atras_tapados() -> void:
	var antes := position
	var ultimo := -1
	for i in mini(ruta.size(), 10):
		if terreno.corta(antes, ruta[i]):
			ultimo = i
		antes = ruta[i]
	# El primer punto libre detras de lo ultimo que corta.
	while ultimo >= 0 and ultimo < ruta.size() - 1 and not terreno.se_pisa(ruta[ultimo]):
		ultimo += 1
	for i in ultimo:
		ruta.pop_front()
	# Si hay que dar la vuelta por otro sendero, se olvida de este: si no, volveria atras a buscarlo.
	if ultimo >= 0 and terreno.rodeo(self, ruta[0]) > position.distance_to(ruta[0]) * 2.0 + 150.0:
		ruta.clear()


func _andar(paso: Vector2) -> void:
	if orden_marcha == Orden.MANTENER:
		return
	position = terreno.frenar(position, position + paso) if terreno else position + paso


## Un salto o un empujon largo, a pasitos para no atravesar paredes.
func _empujar(salto: Vector2) -> void:
	for i in 12:
		_andar(salto / 12)


## Un golpe del que se sabe de donde viene. El dano es el mismo y a la vez que en recibir_dano: lo demas es para el dibujo.
func recibir_golpe(cantidad: float, hacia: Vector2, fuerza := 0, tarda := 0.0) -> void:
	_golpe_hacia = hacia
	_golpe_fuerza = fuerza
	_golpe_tarda = tarda
	recibir_dano(cantidad)
	_golpe_hacia = Vector2.ZERO
	_golpe_fuerza = 0
	_golpe_tarda = 0.0


func _sentir(quita: float) -> void:
	for f in figuras:
		f.golpear(_golpe_hacia, _golpe_fuerza, _golpe_tarda, quita)


## Lo que se ve por encima del suelo del mapa el sitio donde le dan, y lo que sube solo por ir volando.
func alto_golpe() -> float:
	return figuras[0].alto_golpe() if figuras else 0.0


## Donde se dibuja lo que hace en el un proyectil al llegar: mas arriba si vuela o si es un jefe.
func alto_cuerpo() -> Vector2:
	return Vector2(0, figuras[0].alto_cuerpo()) if figuras else Vector2.ZERO


func alto_vuelo() -> Vector2:
	return Vector2(0, figuras[0].vuelo * Figura.ESCALA) if volador and figuras else Vector2.ZERO


func recibir_dano(cantidad: float) -> void:
	if vida <= 0 or inmortales and datos.aliado:
		return
	_sentir(minf(cantidad, vida))
	vida -= cantidad
	if vida > 0 or not MUERTES.has(_suena_a()) or not Sonidos.sonar(get_tree(), MUERTES[_suena_a()]):
		_quejarse()
	if vida <= 0:
		speed_scale = 1.0
		caida.emit(tipo)
		remove_from_group("aliados")
		remove_from_group("enemigos")
		z_index = -1
		play("morir")
		Efectos.avisar("muerte", _quien(), position - alto_vuelo(), _golpe_hacia, get_meta("tamano_efectos", 1.0), _golpe_tarda)
		if figuras:
			figuras[0].morir(_golpe_tarda)
	elif animation != "atacar" or not is_playing():
		play("dano")


## Quien es para los sonidos: los lobos de Ruk son guerreros por dentro, pero suenan a lobo.
func _suena_a() -> String:
	return get_meta("sonido", "guerrero_maza_1" if tipo == GUARDIAN else tipo)


## Quien es para los efectos: tres heroes tambien son guerreros por dentro, pero no pegan como ellos. Y un anquilosaurio es por
## dentro un triceratops.
func _quien() -> String:
	if not datos.aliado:
		return get_meta("aspecto", tipo)
	return GUARDIAN if tipo == GUARDIAN else get_meta("id_heroe", _suena_a())


func _quejarse() -> void:
	var queja: Array = QUEJAS.get(_suena_a(), QUEJA_HUMANA)
	var ahora := Time.get_ticks_msec()
	if ahora >= _proxima_queja and Sonidos.sonar(get_tree(), queja[0]):
		_proxima_queja = ahora + queja[1]


func _acechar(delta: float) -> void:
	var acecho: Array = ACECHOS.get(_suena_a(), [])
	if acecho.is_empty():
		return
	_proximo_acecho -= delta
	if _proximo_acecho <= 0:
		_proximo_acecho = randf_range(acecho[1], acecho[2])
		Sonidos.sonar(get_tree(), acecho[0])


func _rugir() -> void:
	var rugido: Array = RUGIDOS.get(_suena_a(), [])
	var ahora := Time.get_ticks_msec()
	if rugido and ahora >= _proximo_rugido and Sonidos.sonar(get_tree(), rugido[0]):
		_proximo_rugido = ahora + rugido[1]


func _atacar(rival: Unidad) -> void:
	_objetivo = rival
	_golpe_dado = false
	_espera = datos.pausa
	play("atacar")
	_rugir()


func _al_cambiar_fotograma() -> void:
	if animation != "atacar" or frame < FOTOGRAMA_GOLPE or _golpe_dado:
		return
	_golpe_dado = true
	if is_instance_valid(_objetivo) and _objetivo.vida > 0:
		if datos.has("sanador"):
			_objetivo = _herido()
			if _objetivo:
				_lanzar_proyectil(_objetivo.position)
				_curar(_objetivo)
			return
		if datos.has("proyectil"):
			_lanzar_proyectil(_objetivo.position)
		elif SONIDO_ARMA.has(_suena_a()):
			Sonidos.sonar(get_tree(), SONIDO_ARMA[_suena_a()])
		if datos.has("area"):
			var total := 0
			for enemigo: Unidad in get_tree().get_nodes_in_group("enemigos"):
				if _llego_a(enemigo) and enemigo.position.distance_to(_objetivo.position) <= datos.area * CASILLA + enemigo.datos.radio:
					total += _golpear(enemigo, datos.dano)
			_acreditar(total)
			return
		if datos.has("coletazo"):
			_coletazo()
			return
		var embiste: bool = datos.get("embiste", false) and _primer_golpe
		if selva and embiste:
			if get_meta("aspecto", "") == "cuerno_rojo":
				recarga_embestida = 8.0
			if _objetivo.tipo == "jinete_mamut_1":
				embiste = false
		var multiplicador: int = datos.get("multiplicador_embestida", 2) if embiste else 1
		_primer_golpe = false
		_acreditar(_golpear(_objetivo, datos.dano * multiplicador))


## El anquilosaurio da una vuelta entera: la maza alcanza a su rival y a todas las tropas que tenga alrededor.
func _coletazo() -> void:
	_primer_golpe = false
	var principal := _objetivo
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u == principal or u is Edificio or u.vida <= 0 or u.en_meseta != en_meseta:
			continue
		if position.distance_to(u.position) <= datos.radio + u.datos.radio + datos.coletazo:
			_golpear(u, datos.dano)
	_golpear(principal, datos.dano)


func _golpear(rival: Unidad, cantidad: int) -> int:
	if selva and datos.aliado:
		if tipo == "lancero_1" and rival.tipo == "triceratops" and not has_meta("heroe"):
			cantidad = roundi(cantidad * 1.75)
		if tipo == "arquero_1" and not has_meta("heroe"):
			if en_meseta:
				cantidad = roundi(cantidad * 1.15)
			if rival.datos.get("variante", "") == "acorazado":
				cantidad = roundi(cantidad * 0.5)
	if datos.has("ariete") and rival.tipo in ["campamento", "lena", "trueque", "trampero", "explorador"]:
		cantidad *= datos.ariete
	if datos.has("derribo") and rival is Edificio and rival.tipo != "hoguera":
		cantidad *= datos.derribo
	if rival.tipo == GUARDIAN and rival.en_guardia() and Vector2.RIGHT.rotated(rival.rotation).dot(rival.position.direction_to(position)) >= 0.5:
		cantidad = ceili(cantidad * 0.5)
	var efectivo := mini(cantidad, maxi(0, int(rival.vida)))
	if rival.get_meta("id_heroe","") == "bruk" and Vector2.RIGHT.rotated(rival.rotation).dot(rival.position.direction_to(position)) > 0:
		cantidad = ceili(cantidad * 0.5)
	var frente := punto_de(rival)
	var hacia := position.direction_to(frente)
	var quien := _quien()
	var fuerza: int = FichasEfectos.FUERZA.get(quien, 0)
	Efectos.avisar("golpe", quien, frente - hacia * rival.datos.radio * 0.6 - rival.alto_vuelo(), hacia, get_meta("tamano_efectos", 1.0))
	# El dano se hace al soltar el proyectil, pero la sangre y la queja esperan a que llegue.
	var tarda := _duracion_vuelo(_objetivo.position) if datos.has("proyectil") else 0.0
	if rival is Edificio:
		Efectos.avisar("mella", rival.tipo, frente, hacia, 1.0, tarda)
	else:
		Efectos.avisar("herida", rival._quien(), rival.position - rival.alto_vuelo(), hacia, rival.get_meta("tamano_efectos", 1.0), tarda)
	if fuerza:
		if fuerza > 1:
			Efectos.temblar("jefe_pega", position)
		if figuras:
			figuras[0].congelar(FichasEfectos.GOLPE.pausa[fuerza])
	rival.recibir_golpe(cantidad, hacia, fuerza, tarda)
	if datos.aliado:
		Relato.pego(_quien(), efectivo)
	elif rival is Edificio and rival.tipo == "hoguera":
		Relato.hirio_hoguera(get_meta("ruta", -1), efectivo)
	return efectivo


func _acreditar(puntos: int) -> void:
	if activa and (has_meta("escuadron") or has_meta("heroe")):
		var grupo: Escuadron = get_meta("heroe") if has_meta("heroe") else get_meta("escuadron")
		if datos.get("sabiduria",false):
			var extra: int = puntos + datos.get("resto",0)
			datos.resto = extra % 4
			puntos += floori(extra / 4.0)
		grupo.ganar_experiencia(puntos)


## Solo es el dibujo volando: el dano ya se ha hecho al soltarlo.
func _duracion_vuelo(hasta: Vector2) -> float:
	return 0.45 if tipo == "dilofosaurio" else position.distance_to(hasta) / VUELO


func _lanzar_proyectil(hasta: Vector2) -> void:
	var desde: Vector2 = position + position.direction_to(hasta) * datos.radio
	var tarda := _duracion_vuelo(hasta)
	# De la mano al cuerpo del rival. En el mapa antiguo todo va a ras de suelo.
	var altos := Vector2.ZERO
	if figuras:
		var vuelo: Dictionary = FichasEfectos.VUELO[tipo]
		altos = Vector2(figuras[0].subida * Figura.ESCALA + vuelo.mano, _objetivo.alto_golpe())
		if vuelo.has("hocico"):
			# La vista oblicua acorta el hocico cuando mira hacia arriba o abajo.
			desde = position + Vector2.from_angle((figuras[0].direccion + 2) * Movimiento.SECTOR) * vuelo.hocico
	Proyectiles.en(get_parent().get_parent()).lanzar(tipo, _quien(), SONIDO_ARMA.get(tipo, ""), desde, hasta, altos, tarda, _objetivo.alto_cuerpo())
	Efectos.avisar("disparo", _quien(), desde, hasta - desde, 1.0, tarda, altos)


func _al_acabar_animacion() -> void:
	if animation == "morir":
		queue_free()
	else:
		animation = "caminar"
		frame = 0


func en_guardia() -> bool:
	return tiempo_firme >= 1.0 and position == _puesto_guardia and vida > 0


func _bajar_escudo() -> void:
	tiempo_firme = 0.0
	for enemigo in sujetos:
		if is_instance_valid(enemigo) and enemigo.bloqueado_por == self:
			enemigo.bloqueado_por = null
	sujetos.clear()


## Una orden sustituye a la anterior y se obedece al momento, tambien a mitad de un golpe.
func ordenar(tipo_orden: Orden, meta := Vector2.INF, contra: Unidad = null) -> void:
	# Repetir el clic sobre el mismo enemigo no le hace empezar el golpe otra vez.
	if tipo_orden == Orden.ATACAR and orden_marcha == Orden.ATACAR and is_same(contra, senalado):
		return
	_rival = null
	_repaso = 0.0
	senalado = contra
	var corta := tipo_orden == Orden.MOVER
	if tipo_orden == Orden.AVANZAR:      # si aun lo tiene a tiro, seguiria pegandole
		corta = not _a_tiro(_objetivo)
	elif tipo_orden == Orden.ATACAR:
		corta = not is_same(_objetivo, contra)
		mira = INF
	if corta:
		_peleando = false
		if animation == "atacar":
			stop()
	if tipo_orden == Orden.MOVER or (tipo == GUARDIAN and meta.is_finite()):
		_bajar_escudo()
	orden_marcha = tipo_orden
	meta_marcha = meta
	_presa = null
	_repaso_camino = 0.0
	_ultimo_destino = Vector2.INF
	if tipo_orden in [Orden.MANTENER, Orden.DEFENDER]:
		mov.parar()
	if meta.is_finite():
		mov.orden_nueva(position.direction_to(meta))
	elif animation == "caminar":
		stop()


func _a_tiro(rival: Variant) -> bool:      # puede haber desaparecido ya
	if not is_instance_valid(rival) or rival.vida <= 0:
		return false
	var alcance: float = maxf(datos.radio + rival.datos.radio + 2.0, datos.get("alcance", 0) * CASILLA)
	return position.distance_to(punto_de(rival)) <= alcance + MARGEN_PELEA


## Hacia donde va quien persigue al enemigo que ha elegido el jugador.
func _perseguir(rival: Unidad) -> Vector2:
	if not is_instance_valid(senalado):
		return Vector2.INF
	if datos.has("sanador"):
		return senalado.position if position.distance_to(senalado.position) > Mando.CURANDEROS else Vector2.INF
	# A quien vuela no le llegan todos: los demas acompanan y pelean con lo que haya cerca.
	if rival and not is_same(rival, senalado) and position.distance_to(rival.position) < VISTA_ALIADO and (not terreno or terreno.rodeo(self, rival.position) < VISTA_ALIADO * 2):
		return rival.position
	return senalado.position


## Los voladores atacan sin aterrizar.
func _llego_a(otra: Unidad) -> bool:
	return not otra.volador or datos.has("alcance")


## Lo que queda mas cerca de alguien: a una muralla se la golpea por donde se llega, no por el centro.
func punto_de(rival: Unidad) -> Vector2:
	if rival.medio_largo == Vector2.ZERO:
		return rival.position
	return Geometry2D.get_closest_point_to_segment(position, rival.position - rival.medio_largo, rival.position + rival.medio_largo)


func puede_atacar_a(blanco: Unidad) -> bool:
	if datos.has("sanador") or not is_instance_valid(blanco) or blanco.vida <= 0 or blanco.datos.aliado or blanco.demora > 0 or not _llego_a(blanco):
		return false
	if datos.has("alcance") and position.distance_to(blanco.position) <= datos.alcance * CASILLA:
		return true
	return en_meseta == blanco.en_meseta and (not terreno or terreno.alcanzable(position, blanco.position))


func _defender_puesto(centro: Vector2, rival: Unidad) -> Vector2:
	var vista := VISTA_GUARDIAN if tipo == GUARDIAN else VISTA_ALIADO
	if rival and not datos.has("alcance") and centro.distance_to(rival.position) < vista:
		if puede_atacar_a(rival) and (not terreno or terreno.rodeo(self, rival.position) < vista * 2):
			_sitio = Vector2.INF
			return rival.position
	if orden_marcha == Orden.AUTOMATICA:
		return Vector2.INF if _colocada() else centro
	return centro if position.distance_to(centro) > 6.0 else Vector2.INF


func _marchar(rival: Unidad) -> Vector2:
	if orden_marcha == Orden.MANTENER:
		return Vector2.INF
	if orden_marcha == Orden.DEFENDER:
		return _defender_puesto(meta_marcha, rival)
	if position.distance_to(meta_marcha) <= 6.0:
		if tipo == GUARDIAN:
			ordenar(Orden.DEFENDER, meta_marcha)
		else:
			ordenar(Orden.MANTENER)
		return Vector2.INF
	# Los tiradores disparan al entrar en alcance. Los demas interceptan por cualquier lado.
	if orden_marcha == Orden.AVANZAR and rival and not datos.has("alcance"):
		var vista := VISTA_GUARDIAN if tipo == GUARDIAN else VISTA_ALIADO
		if position.distance_to(rival.position) < vista and (not terreno or terreno.rodeo(self, rival.position) < vista * 2):
			return rival.position
	return meta_marcha


func _destino(rival: Unidad) -> Vector2:
	if datos.aliado:
		if orden_marcha == Orden.ATACAR:
			return _perseguir(rival)
		if orden_marcha != Orden.AUTOMATICA:
			return _marchar(rival)
		if tipo == GUARDIAN:
			return _defender_puesto(puesto, rival)
		# Quien esta en lo alto no baja a por un enemigo que pasa al pie de la pared: tendria que dar mucha vuelta.
		if not en_meseta and rival and position.distance_to(rival.position) < VISTA_ALIADO and (not terreno or terreno.rodeo(self, rival.position) < VISTA_ALIADO * 2):
			_presa = rival
		# Nadie persigue por todo el mapa a quien corre mucho mas: dejaria su puesto vacio.
		if is_instance_valid(_presa) and _presa.datos.get("variante", "") == "veloz" and position.distance_to(_presa.position) > VISTA_ALIADO:
			_presa = null
		if is_instance_valid(_presa) and _presa.vida > 0 and _llego_a(_presa):
			_sitio = Vector2.INF
			return _presa.position
		return Vector2.INF if _colocada() else puesto
	if rival and rival == bloqueado_por:
		return rival.position
	if rival and datos.has("variante"):
		if datos.variante == "veloz" and not rival is Edificio:
			_olvidar_pasados()
			return rival.position
		if datos.variante in ["furia", "veloz"] or datos.variante == "demoledor" and rival is Edificio:
			if position.distance_to(rival.position) < 220 or ruta.is_empty():
				return _esquivar(rival.position) if datos.variante == "veloz" else rival.position
		if datos.variante == "acorazado" and rival is Edificio and rival.tipo != "hoguera":
			_olvidar_pasados()
			return rival.position
	if _persigue and rival and not rival is Edificio:
		_olvidar_pasados()
		return rival.position
	if not ruta.is_empty():
		var falta := position.distance_to(ruta[0])
		if falta < CERCA_DEL_PUNTO or falta < PUNTO_PASADO and ruta.size() > 1 and (position - ruta[0]).dot(ruta[1] - ruta[0]) > 0:
			ruta.pop_front()
		if not ruta.is_empty():
			return _esquivar(ruta[0]) if datos.get("variante", "") == "veloz" else ruta[0]
	return rival.position if rival else Vector2.INF


## Quien deja su camino lo retoma despues desde donde este, sin volver atras.
func _olvidar_pasados() -> void:
	while ruta.size() > 1 and position.distance_to(ruta[1]) < position.distance_to(ruta[0]):
		ruta.pop_front()


## Recuerda la orientacion al iniciar el rodeo para no dar vueltas si la tropa lo sigue con la mirada.
func _flanquear(rival: Unidad, delta: float) -> Vector2:
	if not rival or rival is Edificio or rival == bloqueado_por:
		_presa_galli = null
		return Vector2.INF
	var desde := rival.position.direction_to(position)
	var radio: float = datos.radio + rival.datos.radio + 22.0
	if not is_same(rival, _presa_galli):
		_presa_galli = rival
		_espalda = Vector2.LEFT.rotated(rival.rotation)
		_lado_galli = signf(desde.angle_to(_espalda))
		_tiempo_rodeo = 4.0
		# Si el lado corto esta cerrado, prueba por el otro.
		var lado := _espalda.rotated(-_lado_galli * PI / 2)
		if terreno and not terreno.se_pisa(rival.position + lado * radio):
			_lado_galli *= -1.0
	_tiempo_rodeo -= delta
	if _tiempo_rodeo <= 0 or desde.dot(_espalda) >= 0.75 or _lado_galli == 0:
		_tiempo_rodeo = 0.0
		return Vector2.INF
	var paso := rival.position + desde.rotated(_lado_galli * PI / 4) * radio
	if terreno and (not terreno.se_pisa(paso) or terreno.corta(position, paso)):
		_tiempo_rodeo = 0.0
		return Vector2.INF
	return paso


## Mientras sigue el sendero esquiva los obstaculos.
func _esquivar(destino: Vector2) -> Vector2:
	var rumbo := position.direction_to(destino)
	var estorbo: Unidad = null
	var distancia := 80.0
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u.tipo in ["hoguera", "muralla", "puerta"] or u.en_meseta != en_meseta or u.datos.has("bloqueos"):
			continue
		var resto := u.position - position
		var d: float = resto.length() - u.datos.radio
		if d < distancia and resto.dot(rumbo) > 0 and absf(resto.cross(rumbo)) < datos.radio + u.datos.radio + 4.0:
			distancia = d
			estorbo = u
	if not estorbo:
		return destino
	var lado := -1.0 if rumbo.cross(estorbo.position - position) > 0 else 1.0
	return position + rumbo.rotated(lado * PI / 3) * 40.0


## Si ya esta en su puesto. Cuando otra lo ocupa, vale el hueco libre que haya encontrado al lado.
func _colocada() -> bool:
	# Mientras deja pasar a otra no vuelve a su puesto: si no, se empujarian las dos sin parar.
	if mov.cediendo:
		return true
	if _sitio != Vector2.INF and _puesto_del_sitio == puesto and position.distance_to(_sitio) < MARGEN_SITIO:
		return true
	_sitio = Vector2.INF
	var ocupado: bool = is_instance_valid(mov.delante) and mov.delante._sitio != Vector2.INF and mov.delante.puesto.distance_to(puesto) < datos.radio
	if position.distance_to(puesto) > LLEGADA and not (ocupado and (mov.atascada or mov.tapada > PACIENCIA * (1.0 + position.distance_to(puesto) / (datos.radio * 3.0)))):
		return false
	_sitio = position
	_puesto_del_sitio = puesto
	return true


## El rival no cambia a cada instante: entre dos igual de cerca, se queda con el que tenia.
func _puedo_curar(u: Unidad) -> bool:
	return is_instance_valid(u) and u != self and not u is Edificio and u.datos.aliado and u.vida > 0 and u.vida < u.datos.vida and position.distance_to(u.position) <= datos.alcance * CASILLA


func _herido() -> Unidad:
	var elegido: Unidad
	var menor := INF
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if _puedo_curar(u) and u.vida < menor:
			menor = u.vida
			elegido = u
	return elegido


func _curar(u: Unidad) -> void:
	# La potencia de las mejoras y del rango se aplica a la cura.
	var recuperado := minf(datos.dano, u.datos.vida - u.vida)
	u.vida += recuperado
	_acreditar(int(recuperado))


func _elegir_rival(delta: float) -> Unidad:
	if orden_marcha == Orden.MOVER:
		return null
	if orden_marcha == Orden.ATACAR:
		if not is_instance_valid(senalado) or senalado.vida <= 0:
			ordenar(Orden.DEFENDER, position)      # ha caido: se queda aqui y sigue con los que haya cerca
		elif not datos.has("sanador") and _llego_a(senalado):
			_rival = senalado
			return senalado
	if datos.has("sanador"):
		_repaso -= delta
		if _repaso <= 0:
			_repaso = REPASO_RIVAL
			_rival = _herido()
		return _rival if _puedo_curar(_rival) else null
	var vale := is_instance_valid(_rival) and _rival.vida > 0 and _llego_a(_rival)
	_repaso -= delta
	if vale and _repaso > 0:
		return _rival
	# Tras quedarse sin rival, cada una espera un rato distinto: si no, buscarian todas en el mismo instante y daria un tiron.
	_repaso = REPASO_RIVAL if vale else randf_range(0.0, REPASO_RIVAL)
	var nuevo := _rival_mas_cercano()
	if not vale or nuevo == null or is_same(nuevo, bloqueado_por) or datos.has("variante") or not datos.aliado and (nuevo is Edificio) != (_rival is Edificio) or position.distance_to(nuevo.position) + VENTAJA_RIVAL < position.distance_to(_rival.position):
		_rival = nuevo
	return _rival


## El bloqueo acaba al separarse, morir o ser provocado por Gorak.
func _sujetar(enemigo: Unidad) -> bool:
	var plazas: int = datos.get("bloqueos", 0)
	if plazas == 0 or enemigo.volador or orden_marcha == Orden.MOVER or (tipo == GUARDIAN and not en_guardia()):
		return false
	for i in range(sujetos.size() - 1, -1, -1):
		var otro := sujetos[i]
		if not is_instance_valid(otro) or otro.vida <= 0 or otro.bloqueado_por != self or position.distance_to(otro.position) >= datos.radio + otro.datos.radio + 16:
			sujetos.remove_at(i)
	if sujetos.size() >= plazas:
		return false
	sujetos.append(enemigo)
	enemigo.bloqueado_por = self
	return true


## Los voladores siguen la ruta de la manada. Solo se desvian por tropas en la zona de combate.
func _buscar_tirador() -> Unidad:
	bloqueado_por = null
	corriendo = puede_correr
	var mejor: Unidad = null
	var importa := 0
	var distancia := INF
	for u: Unidad in get_tree().get_nodes_in_group("aliados"):
		if u.vida <= 0 or u.tipo in ["muralla", "puerta"]:
			continue
		var cerca := position.distance_to(u.position)
		if cerca > AGRESION and (not u is Edificio or not ruta.is_empty()):
			continue
		var valor := 1 if u is Edificio else 3 if u.datos.has("alcance") else 2
		if valor < importa:
			continue
		# Entre dos igual de cerca, sigue con el que tenia.
		var d := cerca - (VENTAJA_RIVAL if u == _rival else 0.0)
		if valor > importa or d < distancia:
			mejor = u
			importa = valor
			distancia = d
	_persigue = importa > 1
	return mejor


## Lo que le interesa una construccion al anquilosaurio: primero la torreta mas cercana y, si no, la choza que tenga al lado.
## INF es que no va a por ella. d: la distancia al cuadrado.
func _para_derribar(e: Unidad, d: float) -> float:
	if e.tipo == "torreta":
		return d if d < VISTA_TORRETA ** 2 and (not terreno or terreno.rodeo(self, e.position) < VISTA_TORRETA * 2) else INF
	return d + VISTA_TORRETA ** 2 if e.tipo in ["campamento", "lena", "trueque", "trampero", "explorador"] and d < 220 * 220 else INF


func _rival_mas_cercano() -> Unidad:
	if datos.has("sanador"):
		return null
	_persigue = false
	if datos.get("variante", "") == "cazador":
		return _buscar_tirador()
	corriendo = false
	if is_instance_valid(bloqueado_por) and bloqueado_por.en_meseta == en_meseta and bloqueado_por.vida > 0:
		var limite := 60.0
		if bloqueado_por.datos.has("bloqueos"):
			limite = datos.radio + bloqueado_por.datos.radio + 16.0
		if position.distance_to(bloqueado_por.position) < limite:
			return bloqueado_por
	if selva or (is_instance_valid(bloqueado_por) and bloqueado_por.tipo == GUARDIAN):
		bloqueado_por = null
	corriendo = puede_correr
	var mejor: Unidad = null
	var distancia := INF
	var preferido: Unidad
	var cerca := INF
	var tropa: Unidad
	var lejos := AGRESION ** 2
	var variante: String = datos.get("variante", "")
	for u: Unidad in get_tree().get_nodes_in_group("enemigos" if datos.aliado else "aliados"):
		# La muralla y sus puertas solo se atacan si cierra el paso.
		if u.demora > 0 or u.tipo in ["muralla", "puerta"] or not _llego_a(u):
			continue
		var d := position.distance_squared_to(u.position)
		if en_meseta != u.en_meseta and not datos.has("alcance"):
			continue
		if not datos.aliado and (selva or variante == "veloz" or u.tipo == GUARDIAN):
			if u.vida <= 0:
				continue
			if u.datos.has("bloqueos") and d <= (datos.radio + u.datos.radio + 6.0) ** 2 and u._sujetar(self):
				corriendo = false
				return u
			if d < cerca:
				var busca := variante in ["furia", "veloz"] and u.tipo == "hoguera"
				busca = busca or (variante == "demoledor" and u is Edificio and d < 220 * 220)
				if busca:
					preferido = u
					cerca = d
			if variante == "acorazado" and u is Edificio:
				var interes := _para_derribar(u, d)
				if interes < cerca:
					preferido = u
					cerca = interes
		if not datos.aliado and terreno and not u is Edificio and u.vida > 0:
			# A la que ya persigue le da algo mas de margen, para no dudar en el limite.
			var suya := d * (0.64 if u == _rival else 1.0)
			if suya < lejos:
				tropa = u
				lejos = suya
		if d < distancia:
			distancia = d
			mejor = u
	if is_instance_valid(_muro) and _muro.vida > 0 and position.distance_to(punto_de(_muro)) <= datos.radio + _muro.datos.radio + 2.0 + MARGEN_PELEA:
		# Si ademas tiene encima a una tropa, primero la tropa.
		if not mejor or position.distance_to(mejor.position) > datos.radio + mejor.datos.radio + 2.0:
			corriendo = false
			return _muro
	if variante == "veloz" and tropa and lejos < 120.0 ** 2 and terreno.rodeo(self, tropa.position) < 160.0 and not terreno.corta(position, tropa.position):
		return tropa
	if preferido:
		return preferido
	# Si ya tiene algo encima, pelea con eso. Si no, va a por la tropa, siempre que se pueda llegar sin dar mucha vuelta.
	if tropa and (tropa == mejor or position.distance_to(mejor.position) > datos.radio + mejor.datos.radio + 2.0 + MARGEN_PELEA) and terreno.rodeo(self, tropa.position) < AGRESION * 2:
		_persigue = true
		return tropa
	return mejor


func _girar_hacia(punto: Vector2, delta: float) -> void:
	rotation = rotate_toward(rotation, position.angle_to_point(punto), Movimiento.VELOCIDAD_GIRO * delta)


func aplicar_rango() -> void:
	if vida <= 0 or not is_inside_tree():
		return
	var grupo: Escuadron = get_meta("heroe") if has_meta("heroe") else get_meta("escuadron")
	var antes := rango
	rango = grupo.rango()
	var proporcion := vida / float(datos.vida)
	datos.vida = roundi(datos.vida_base * grupo.factor())
	datos.dano = roundi(datos.dano_base * grupo.factor())
	vida = ceilf(datos.vida * proporcion)
	var accion := animation
	var fotograma := frame
	var progreso := frame_progress
	var animando := is_playing()
	sprite_frames = _cargar_dibujos()
	_sombra.sprite_frames = sprite_frames
	animation = accion
	if animando:
		play(accion)
	set_frame_and_progress(fotograma, progreso)
	if rango > antes:
		ascendida.emit()


func _cargar_dibujos() -> SpriteFrames:
	var nombre_hoja := tipo
	if datos.aliado and tipo != JINETE_RAPTOR:
		nombre_hoja = nombre_hoja.trim_suffix("_1") + "_" + str(rango + 1)
	if _dibujos_listos.has(nombre_hoja):
		return _dibujos_listos[nombre_hoja]
	var hoja: Texture2D
	var oblicua := tipo in ["arquero_1", GUARDIAN, JINETE_RAPTOR, "dilofosaurio"]
	if not oblicua:
		hoja = load("res://disenos/unidades/%s.png" % nombre_hoja)
	var dibujos := SpriteFrames.new()
	var fila := 0
	for nombre: String in FILAS:
		dibujos.add_animation(nombre)
		dibujos.set_animation_loop(nombre, nombre == "caminar")
		dibujos.set_animation_speed(nombre, 5.0 if nombre == "morir" else 10.0)
		# Las tropas con modelo oblicuo usan directamente la fila que mira a la derecha del modelo de Blender.
		if oblicua:
			hoja = load("res://disenos/unidades/%s/%s.png" % [nombre_hoja, nombre])
			fila = 6
		var lado := hoja.get_height() / (8.0 if oblicua else 4.0)
		var columnas: int = 8 if tipo in [JINETE_RAPTOR, "dilofosaurio"] and nombre == "caminar" else FILAS[nombre]
		var ancho := hoja.get_width() / float(columnas) if tipo == JINETE_RAPTOR else lado
		for columna in columnas:
			var trozo := AtlasTexture.new()
			trozo.atlas = hoja
			trozo.region = Rect2(columna * ancho, fila * lado, ancho, lado)
			dibujos.add_frame(nombre, trozo)
		fila += 1
	_dibujos_listos[nombre_hoja] = dibujos
	return dibujos
