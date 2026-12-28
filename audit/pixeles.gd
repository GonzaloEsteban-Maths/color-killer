extends SceneTree
## Mide cosas de los dibujos: colores, contraste con el suelo, y si el dibujo cambia al moverse (temblor). Sin red ni cambios.
func _initialize() -> void:
	_todo.call_deferred()

func lum(c: Color) -> float:
	return 0.2126 * c.srgb_to_linear().r + 0.7152 * c.srgb_to_linear().g + 0.0722 * c.srgb_to_linear().b

func medio(ruta: String, brillo := 1.0, region := Rect2i()) -> Dictionary:
	var i: Image = (load(ruta) as Texture2D).get_image()
	if i.is_compressed(): i.decompress()
	var r := region if region.size.x else Rect2i(Vector2i.ZERO, i.get_size())
	var colores := {}
	var l := 0.0
	var s := 0.0
	var n := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := i.get_pixel(x, y)
			if c.a < 0.5: continue
			c = Color(minf(1, c.r * brillo), minf(1, c.g * brillo), minf(1, c.b * brillo))
			colores[c.to_html(false)] = true
			l += lum(c); s += c.s; n += 1
	return {"colores": colores.size(), "lum": l / maxi(n, 1), "sat": s / maxi(n, 1)}

func _todo() -> void:
	await process_frame
	print("== colores, brillo y saturacion")
	for q: String in ["guerrero_maza_1", "lancero_1", "lanzapiedras_1", "hechicero_1", "jinete_mamut_1", "velocirraptor", "triceratops", "sarka", "bruk"]:
		print(q, " ", medio("res://disenos/unidades/%s/caminar.png" % q, 1.2))
	for m: String in ["selva_oblicua", "nieve_oblicua"]:
		var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://disenos/mapas/%s/mapa.json" % m))
		var c := Vector2i(int(mapa.centro[0] * 2), int(mapa.centro[1] * 2))
		print(m, " claro ", medio("res://disenos/mapas/%s/suelo.png" % m, 1.0, Rect2i(c - Vector2i(260, 200), Vector2i(500, 400))))
		var piezas := {}
		for p: Dictionary in mapa.piezas: piezas[p.n] = piezas.get(p.n, 0) + 1
		print(m, " piezas ", mapa.piezas.size(), " ", piezas)
		for ruta: Array in mapa.rutas:
			var largo := 0.0
			for k in range(1, ruta.size()): largo += Vector2(ruta[k][0], ruta[k][1]).distance_to(Vector2(ruta[k-1][0], ruta[k-1][1]))
			print("  ruta larga ", largo, " unidades = ", largo / 30.0, " s a 2,5 casillas/s")
	print("== temblor: el mismo dibujo quieto, movido 1 pixel de dibujo cada vez")
	var fondo := ColorRect.new(); fondo.color = Color("6d6253"); fondo.size = Vector2(960, 720); root.add_child(fondo)
	var esc: float = root.get_final_transform().get_scale().x
	for nivel: float in [0.5, 0.75, 1.0, 2.0]:
		var n := Node2D.new(); root.add_child(n)
		n.scale = Vector2.ONE * 2.0 * nivel / esc
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if nivel < 1 else CanvasItem.TEXTURE_FILTER_NEAREST
		var s := Sprite2D.new(); n.add_child(s)
		s.texture = load("res://disenos/unidades/guerrero_maza_1/caminar.png"); s.region_enabled = true; s.region_rect = Rect2(0, 0, 128, 128); s.centered = false; s.scale = Vector2.ONE * 0.5
		var fotos: Array[Image] = []
		for k in 5:
			s.position = Vector2(20 + k * 0.5, 20)
			await process_frame
			await RenderingServer.frame_post_draw
			fotos.append(root.get_texture().get_image())
		var peor := 0.0
		for k in range(1, 5):
			# se compara con la primera, corrida los pixeles enteros mas cercanos
			var mejor := INF
			for d in range(0, 10):
				var suma := 0.0; var cuenta := 0
				for y in range(0, int(150 * nivel * 2), 1):
					for x in range(0, int(150 * nivel * 2), 1):
						var a := fotos[0].get_pixel(x, y); var b := fotos[k].get_pixel(x + d, y)
						var dif := absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
						if a.to_html() != Color("6d6253").to_html(): suma += dif / 3; cuenta += 1
				mejor = minf(mejor, suma / maxi(1, cuenta))
			peor = maxf(peor, mejor)
		print("zoom ", nivel, ": cambia de media un ", snappedf(peor * 100, 0.1), " % el color de cada pixel de la figura")
		n.free()
	quit()
