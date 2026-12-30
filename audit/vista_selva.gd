extends "res://audit/capturas.gd"

func _todo() -> void:
	await abrir("nivel_oblicuo")
	juego.get_node("Camara").set_process(false)
	juego.ui.ronda = 9
	juego._construir(0)
	for i in 3:
		juego.ui.edificio.subir_nivel()
	juego._actualizar_poblado()
	juego.ui.actualizar("Elige una especialidad")
	await esperar(4)
	await foto("selva_prevision")
	juego.empezar()
	var p := Vector2(1025, 650)
	juego.get_node("Camara").ir_a(p)
	var i := 0
	for variedad in juego.manadas.COLORES:
		var tipo := "velocirraptor" if i < 2 else "triceratops"
		var u: Unidad = juego._enemigo(tipo, p + Vector2(-160 + 95 * i, 0), [] as Array[Vector2], "pterodactilo" if variedad == "cazador" else "")
		juego.manadas._variar(u, variedad)
		i += 1
	await esperar(6)
	await foto("selva_variantes")
	quit()
