extends Unidad

# Dibujo base, vida, ataque, pausa, velocidad, radio y color.
const FICHAS := {
	"ruk":["guerrero_maza_1",620,42,0.8,4.0,16,"89dafa"],
	"gorak":["guerrero_maza_1",1450,65,1.3,1.8,21,"ffb35c"],
	"zara":["lancero_1",380,45,1.3,2.4,12,"ff754d"],
	"uma":["lancero_1",450,18,1.5,2.1,12,"7affad"],
	"bruk":["guerrero_maza_1",1050,80,1.6,2.5,21,"ffe38e"]
}
var identidad: String
var cartas
var espera_habilidad := 0.0
var montura: AnimatedSprite2D
var lobos: Array[Unidad] = []
var bajas := []
var invocado := false
var pulso := 0.0

func preparar(id: String, grupo: Escuadron, sistema) -> void:
	identidad = id
	cartas = sistema
	var f: Array = FICHAS[id]
	tipo = f[0]
	datos = {"aliado":true,"vida":f[1],"dano":f[2],"pausa":f[3],"velocidad":f[4],"radio":f[5]}
	var fuerza := 0.6 if cartas.juego.hoguera.selva else 0.8
	datos.vida = roundi(datos.vida * fuerza)
	datos.dano = roundi(datos.dano * fuerza)
	if cartas.juego.hoguera.selva:
		grupo.umbrales = Escuadron.UMBRALES_SELVA
	if id in ["uma","zara"]:
		datos.alcance = 7
	if id == "zara":
		datos.area = 1.8
	if id == "gorak":
		datos.escala = 1.35
	vida = datos.vida
	cartas.bonificar(self)
	datos.vida_base = datos.vida
	datos.dano_base = datos.dano
	puesto = grupo.puesto
	position = puesto
	set_meta("heroe",grupo)
	set_meta("id_heroe",id)
	grupo.ascenso.connect(aplicar_rango)

func _ready() -> void:
	super()
	self_modulate = Color(FICHAS[identidad][6])
	if identidad == "bruk":
		montura = AnimatedSprite2D.new()
		var base := Unidad.crear("triceratops",Vector2.ZERO)
		montura.sprite_frames = base._cargar_dibujos()
		base.free()
		montura.show_behind_parent = true
		montura.position.x = 5
		add_child(montura)
	if identidad == "uma":
		for u in get_tree().get_nodes_in_group("aliados"):
			if u.has_meta("escuadron"):
				u.caida.connect(_registrar.bind(u))

func _registrar(tipo_caido: String, u: Unidad) -> void:
	bajas.append([tipo_caido,u.puesto,u.get_meta("escuadron")])

func _draw() -> void:
	if identidad.is_empty():
		return
	var color := Color(FICHAS[identidad][6])
	draw_arc(Vector2.ZERO,datos.radio+3,0,TAU,32,color,2)
	if identidad == "ruk":
		dibujar_lobo(self,1.25)

static func dibujar_lobo(lienzo: Node2D, tam: float) -> void:
	var silueta := PackedVector2Array([Vector2(-24,-4),Vector2(-12,1),Vector2(-7,-6),Vector2(7,-6),Vector2(6,-10),Vector2(14,-6),Vector2(20,-3),Vector2(20,3),Vector2(14,6),Vector2(6,10),Vector2(7,6),Vector2(-8,6),Vector2(-14,3)])
	for i in silueta.size():
		silueta[i] *= tam
	lienzo.draw_colored_polygon(silueta,Color("586279"))
	lienzo.draw_polyline(silueta,Color("272331"),1.5)
	for lado in [-1,1]:
		lienzo.draw_circle(Vector2(14,3*lado)*tam,1.5,Color("ffd976"))

func _golpear(rival: Unidad, cantidad: int) -> int:
	if identidad == "zara":
		rival.ardiendo = 0.8
		rival.origen_fuego = self
	return super(rival,cantidad)

func _physics_process(delta: float) -> void:
	super(delta)
	if montura:
		montura.animation = animation
		montura.frame = frame
	if not activa or vida <= 0:
		return
	espera_habilidad -= delta * (0.64 if selva else 0.8)
	if orden_marcha == Orden.MOVER:
		return
	pulso -= delta
	if pulso > 0:
		return
	pulso = 0.25
	var enemigos := get_tree().get_nodes_in_group("enemigos")
	var rival := _rival_mas_cercano()
	if identidad == "uma":
		for u in get_tree().get_nodes_in_group("aliados"):
			if not u is Edificio and position.distance_to(u.position) < 120:
				u.vida = minf(u.datos.vida,u.vida + (2 if selva else 3))
		if espera_habilidad <= 0 and not bajas.is_empty():
			var baja: Array = bajas.pop_front()
			var grupo: Escuadron = baja[2]
			if is_instance_valid(grupo.campamento) and grupo.campamento.vida > 0:
				var u: Unidad = cartas.juego._crear_tropa(grupo,baja[1])
				# Si hay una pared de por medio, reaparece en su puesto.
				if not en_meseta and not u.en_meseta:
					u.position = position
				u.activa = true
				u.prisa = prisa
				u.caida.connect(_registrar.bind(u))
				Efectos.avisar("habilidad",identidad,position)
				Sonidos.sonar(get_tree(), "uma")
				espera_habilidad = 12.0
		return
	if identidad == "ruk":
		for u in get_tree().get_nodes_in_group("aliados"):
			if not u is Edificio and position.distance_to(u.position)<110:
				u.impulso = 0.5
	if not rival or position.distance_to(rival.position)>100:
		return
	if identidad == "gorak":
		var bloqueados := 0
		for u in enemigos:
			if position.distance_to(u.position)<55 and bloqueados<5:
				u.bloqueado_por = self
				bloqueados += 1
	if espera_habilidad > 0:
		return
	match identidad:
		"ruk":
			if not invocado:
				invocado = true
				Sonidos.sonar(get_tree(), "lobo_aullido")
				for i in 3:
					var sitio := position + Vector2.from_angle(i * TAU / 3) * 18
					if terreno and not terreno.alcanzable(position, sitio):
						sitio = position
					var lobo := Unidad.crear("guerrero_maza_1", sitio)
					lobo.datos = lobo.datos.duplicate()
					lobo.datos.velocidad = 4.0
					if selva:
						lobo.datos.vida = 90
						lobo.vida = 90
						lobo.datos.dano = 11
					lobo.activa = true
					lobo.prisa = prisa
					lobo.set_meta("nombre","Lobo de Ruk")
					lobo.set_meta("invocado",true)
					lobo.set_meta("sonido","lobo")
					lobo.set_meta("retrato",cartas.ui.FILA_LOBO)
					get_parent().add_child(lobo)
					lobo.self_modulate.a = 0
					if not lobo.has_meta("figura"):      # en los mapas nuevos ya lleva su dibujo
						var piel := Node2D.new()
						lobo.add_child(piel)
						piel.draw.connect(dibujar_lobo.bind(piel,1.0))
					lobos.append(lobo)
		"gorak":
			if position.distance_to(rival.position)>65:
				return
			Efectos.avisar("habilidad",identidad,position)
			Efectos.temblar(identidad,position)
			Sonidos.sonar(get_tree(), "gorak")
			for u in enemigos:
				if position.distance_to(u.position)<80:
					u.congelar(1.7)
					_acreditar(_golpear(u,40))
			espera_habilidad = 7
		"zara":
			Efectos.avisar("habilidad",identidad,rival.position)
			Sonidos.sonar(get_tree(), "zara")
			for u in enemigos:
				if rival.position.distance_to(u.position)<60:
					_acreditar(_golpear(u,70))
			espera_habilidad = 6
		"bruk":
			var direccion := position.direction_to(rival.position)
			_empujar(direccion*minf(60,position.distance_to(rival.position)))
			var borde: Rect2 = cartas.juego.limites().grow(-20)
			position = position.clamp(borde.position,borde.end)
			Efectos.avisar("habilidad",identidad,position,direccion)
			Sonidos.sonar(get_tree(), "bruk")
			Sonidos.sonar(get_tree(), "triceratops_ataque")
			for u in enemigos:
				if position.distance_to(u.position)<55:
					u._empujar(direccion * 35)
					_acreditar(_golpear(u,80))
			espera_habilidad = 8
