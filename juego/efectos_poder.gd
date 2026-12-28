extends Control
## Capa del clima recortada al mapa. Un segundo real incluso a velocidad triple.
var climas: Array[Dictionary] = []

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

func _draw() -> void:
	for clima in climas:
		var nieve: bool = clima.id == "invierno"
		var t: float = clima.tiempo
		var alfa := minf(1.0,minf(t*9,(1.0-t)*4))
		var tinte := Color("78c9ff") if nieve else Color("49eabb")
		draw_rect(Rect2(Vector2.ZERO,size),Color(tinte,alfa*0.16))
		for s: Vector3 in clima.semillas:
			var p := Vector2(s.x,fposmod(s.y + t*(100+180*s.z)*(1 if nieve else 2),size.y))
			var color := Color(Color("edfaff") if nieve else Color("a6ffdc"),alfa*(0.5+0.5*s.z))
			if nieve:
				p.x += sin(t*5+s.y)*12 + 15*t
				if s.z < 0.6:
					draw_circle(p,1+s.z,color)
				else:
					for k in 3:
						var eje := Vector2.from_angle(k*PI/3+t+s.x)*s.z*6
						draw_line(p-eje,p+eje,color,1.5)
						for lado in [-1,1]:
							draw_line(p+eje*0.55,p+eje*0.55+eje.rotated(lado*0.88)*0.43,color)
			else:
				p.x -= t*40
				draw_line(p,p+Vector2(2,-7-10*s.z),color,1.5)
				draw_circle(p,1.7,color)
