extends Control
## Capa del clima recortada al mapa. Un segundo real incluso a velocidad triple.
var climas: Array[Dictionary] = []

## Un pixel de la interfaz mide 2 puntos.
const PUNTO := 2.0
const HUESO := Color("f0e6c8")
const BLANCO := Color("fffbe8")
const FRIO := Color("c4d8d2")
const AGUA := [Color("e8fff4"), Color("a6ffdc"), Color("49c9ae")]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)

func activar(id: String) -> void:
	match id:
		"invierno":
			_clima(id)
			_sonar("jabalina_2.wav",0.48,0.28)
			for i in 3:
				_sonar("orbe_1.wav",1.35+i*0.25,0.16,i*0.16)
		"lluvia":
			_clima(id)
			for i in 4:
				_sonar("orbe_2.wav",0.8*pow(1.19,i),0.21,i*0.14)
		"rayo":
			fogonazo()
			_sonar("maza_3.wav",1.65,0.55)
			_sonar("pisoton_1.ogg",0.56,0.52,0.08)
			_sonar("piedra_1.ogg",0.62,0.22,0.19)
		"meteoritos":
			_sonar("jabalina_1.wav",0.58,0.42)
		"estampida":
			_sonar("mamut_dolor.wav",0.85,0.32)

func _sonar(nombre: String, tono: float, volumen: float, retraso := 0.0) -> void:
	if retraso > 0:
		create_tween().set_ignore_time_scale(true).tween_interval(retraso).finished.connect(_sonar.bind(nombre,tono,volumen))
		return
	var voz := AudioStreamPlayer.new()
	voz.stream = load("res://sonidos/" + nombre)
	voz.pitch_scale = tono
	voz.volume_linear = volumen
	voz.bus = &"Combate"
	voz.finished.connect(voz.queue_free)
	add_child(voz)
	voz.play()

func impacto() -> void:
	_sonar("pisoton_1.ogg",randf_range(0.65,0.9),0.5)
	_sonar("piedra_1.ogg",1.2,0.24)

func pisada() -> void:
	_sonar("pisoton_1.ogg",randf_range(0.8,1.15),0.24)

func _clima(id: String) -> void:
	var semillas := PackedVector3Array()
	for i in 170:
		semillas.append(Vector3(randf()*size.x,randf()*size.y,randf()))
	climas.append({"id":id,"tiempo":0.0,"semillas":semillas})
	set_process(true)

func _process(delta: float) -> void:
	for clima in climas.duplicate():
		clima.tiempo += delta / Engine.time_scale
		if clima.tiempo >= 1.0:
			climas.erase(clima)
	queue_redraw()
	if climas.is_empty():
		set_process(false)

## Un fogonazo muy corto en toda la pantalla. Con las sacudidas reducidas no sale.
func fogonazo() -> void:
	if Efectos.sacudidas == Efectos.NORMAL:
		climas.append({"id":"fogonazo","tiempo":0.0,"semillas":PackedVector3Array()})
		set_process(true)

## Un cuadro de tantos pixeles de la interfaz, siempre en su cuadricula.
func _pixel(p: Vector2, ancho: int, alto: int, color: Color) -> void:
	draw_rect(Rect2((p/PUNTO).floor()*PUNTO,Vector2(ancho,alto)*PUNTO),color)

func _draw() -> void:
	for clima in climas:
		var t: float = clima.tiempo
		if clima.id == "fogonazo":
			if t < 0.1:
				draw_rect(Rect2(Vector2.ZERO,size),Color(HUESO,0.2 if t < 0.05 else 0.08))
			continue
		var nieve: bool = clima.id == "invierno"
		# El color de la pantalla entra y sale en cuatro escalones.
		var fuerza := ceilf(minf(1.0,minf(t*9,(1.0-t)*4))*4)/4
		draw_rect(Rect2(Vector2.ZERO,size),Color(Color("c4d8d2") if nieve else Color("2c8c7c"),fuerza*0.13))
		for s: Vector3 in clima.semillas:
			# Entran y se van de una en una, sin volverse transparentes.
			if s.z > fuerza:
				continue
			var p := Vector2(s.x,fposmod(s.y + t*(100+180*s.z)*(1 if nieve else 3),size.y))
			if nieve:
				p.x += sin(t*5+s.y)*12 + 15*t
				if s.z < 0.45:
					_pixel(p,1,1,HUESO)
				elif s.z < 0.75:
					_pixel(p,2,2,BLANCO)
				else:
					# Un copo: una cruz y cuatro puntas sueltas.
					_pixel(p,1,5,BLANCO)
					_pixel(p+Vector2(-2,2)*PUNTO,5,1,BLANCO)
					for lado in [-2,2]:
						_pixel(p+Vector2(lado,0)*PUNTO,1,1,FRIO)
						_pixel(p+Vector2(lado,4)*PUNTO,1,1,FRIO)
			else:
				# Una gota: tres tramos que se tuercen, con la punta clara.
				p.x -= t*40
				var largo := 2+int(s.z*3)
				_pixel(p,1,largo,AGUA[0])
				_pixel(p+Vector2(1,-largo)*PUNTO,1,largo,AGUA[1])
				if s.z > 0.5:
					_pixel(p+Vector2(2,-largo*2)*PUNTO,1,largo,AGUA[2])
