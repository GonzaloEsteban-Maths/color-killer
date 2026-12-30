class_name Controles
## Las teclas del juego. El jugador las cambia en Ajustes y se guardan en su ordenador.

## Accion -> [nombre que ve el jugador, primera tecla, segunda]. "t" es una tecla y "r", un boton del raton.
const LISTA := {
	"camara_arriba": ["Mover la cámara arriba", "t%d" % KEY_W, "t%d" % KEY_UP],
	"camara_abajo": ["Mover la cámara abajo", "t%d" % KEY_S, "t%d" % KEY_DOWN],
	"camara_izquierda": ["Mover la cámara a la izquierda", "t%d" % KEY_A, "t%d" % KEY_LEFT],
	"camara_derecha": ["Mover la cámara a la derecha", "t%d" % KEY_D, "t%d" % KEY_RIGHT],
	"acercar": ["Acercar la vista", "r%d" % MOUSE_BUTTON_WHEEL_UP, ""],
	"alejar": ["Alejar la vista", "r%d" % MOUSE_BUTTON_WHEEL_DOWN, ""],
	"girar": ["Girar los escuadrones elegidos", "t%d" % KEY_R, ""],
	"formacion": ["Cambiar de formación", "t%d" % KEY_F, ""],
	"abrir_solar": ["Abrir el siguiente sitio libre", "t%d" % KEY_B, ""],
	"obra_muralla": ["Dibujar una muralla", "t%d" % KEY_Q, ""],
	"obra_puertas": ["Poner puertas", "t%d" % KEY_E, ""],
	"obra_torreta": ["Colocar torretas", "t%d" % KEY_T, ""],
	"obra_construir": ["Construir el plano", "t%d" % KEY_SPACE, "t%d" % KEY_ENTER],
	"obra_deshacer": ["Deshacer el último tramo", "t%d" % KEY_Z, ""],
	"obra_mejorar": ["Mejorar la torreta señalada", "t%d" % KEY_F, ""],
	"obra_quitar": ["Quitar lo que señala el ratón", "t%d" % KEY_X, ""],
	"desarrollador": ["Panel de desarrollador", "t%d" % KEY_F1, ""],
}
## Las que van en su propia pestana de Ajustes.
const CONSTRUIR := ["abrir_solar", "obra_muralla", "obra_puertas", "obra_torreta", "obra_construir", "obra_deshacer", "obra_mejorar", "obra_quitar"]
const RATON := {MOUSE_BUTTON_MIDDLE: "Botón central", MOUSE_BUTTON_WHEEL_UP: "Rueda arriba", MOUSE_BUTTON_WHEEL_DOWN: "Rueda abajo",
	MOUSE_BUTTON_WHEEL_LEFT: "Rueda izquierda", MOUSE_BUTTON_WHEEL_RIGHT: "Rueda derecha", MOUSE_BUTTON_XBUTTON1: "Botón lateral 1", MOUSE_BUTTON_XBUTTON2: "Botón lateral 2"}
const TECLAS := {KEY_UP: "Flecha arriba", KEY_DOWN: "Flecha abajo", KEY_LEFT: "Flecha izquierda", KEY_RIGHT: "Flecha derecha", KEY_SPACE: "Espacio",
	KEY_ENTER: "Intro", KEY_KP_ENTER: "Intro (números)", KEY_TAB: "Tabulador", KEY_BACKSPACE: "Retroceso", KEY_INSERT: "Insertar", KEY_HOME: "Inicio",
	KEY_END: "Fin", KEY_PAGEUP: "Re Pág", KEY_PAGEDOWN: "Av Pág", KEY_CAPSLOCK: "Bloq Mayús"}
## Pueden llevar la misma tecla: con tropas elegidas cambia la formacion y, si no, mejora la torreta.
const COMPARTEN := ["formacion", "obra_mejorar"]
## Solas no sirven: con Mayus se gira al otro lado.
const SUELTAS := [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

## Accion -> [primera, segunda]
static var puestas := {}


static func restablecer() -> void:
	for accion: String in LISTA:
		puestas[accion] = [LISTA[accion][1], LISTA[accion][2]]
	aplicar()


static func aplicar() -> void:
	for accion: String in puestas:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		InputMap.action_erase_events(accion)
		for codigo: String in puestas[accion]:
			if codigo.is_empty():
				continue
			var numero := codigo.substr(1).to_int()
			if codigo[0] == "t":
				var tecla := InputEventKey.new()
				tecla.physical_keycode = numero as Key
				InputMap.action_add_event(accion, tecla)
			else:
				var boton := InputEventMouseButton.new()
				boton.button_index = numero as MouseButton
				InputMap.action_add_event(accion, boton)


## Lo que se ha pulsado, o "" si no vale. El clic izquierdo y el derecho estan reservados.
static func codigo_de(evento: InputEvent) -> String:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode not in SUELTAS:
		return "t%d" % evento.physical_keycode if evento.physical_keycode != KEY_NONE else ""
	if evento is InputEventMouseButton and evento.pressed and evento.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return "r%d" % evento.button_index
	return ""


## Si la tecla ya la tenia otra accion, se las cambian. Devuelve el nombre de esa otra accion, o "".
static func poner(accion: String, cual: int, codigo: String) -> String:
	var antes: String = puestas[accion][cual]
	var otra := ""
	if not codigo.is_empty():
		for a: String in puestas:
			for n in 2:
				if puestas[a][n] == codigo and not (a == accion and n == cual) and not (a != accion and a in COMPARTEN and accion in COMPARTEN):
					puestas[a][n] = antes
					otra = LISTA[a][0]
	puestas[accion][cual] = codigo
	aplicar()
	return otra


static func rotulo(codigo: String) -> String:
	if codigo.is_empty():
		return "—"
	var numero := codigo.substr(1).to_int()
	if codigo[0] == "r":
		return RATON.get(numero, "Botón %d" % numero)
	if numero in TECLAS:
		return TECLAS[numero]
	# En un teclado de otro pais, la letra que hay pintada en esa tecla.
	if DisplayServer.get_name() == "headless":      # las pruebas sin pantalla no tienen teclado
		return OS.get_keycode_string(numero as Key)
	var letra := DisplayServer.keyboard_get_keycode_from_physical(numero as Key)
	return OS.get_keycode_string(letra if letra != KEY_NONE else numero as Key)


## Para los avisos: "R gira".
static func tecla(accion: String) -> String:
	for codigo: String in puestas.get(accion, []):
		if not codigo.is_empty():
			return rotulo(codigo)
	return "—"


static func leer(ajustes: ConfigFile) -> void:
	restablecer()
	for accion: String in LISTA:
		var guardada: Variant = ajustes.get_value("controles", accion, [])
		if guardada is Array and guardada.size() == 2 and guardada.all(func(c: Variant) -> bool: return c is String and (c == "" or c[0] in "tr" and c.substr(1).is_valid_int())):
			puestas[accion] = guardada.duplicate()
	# Una accion nueva no le quita la tecla a otra que el jugador ya habia cambiado.
	for accion: String in LISTA:
		if ajustes.has_section_key("controles", accion):
			continue
		for otra: String in LISTA:
			if ajustes.has_section_key("controles", otra) and not (accion in COMPARTEN and otra in COMPARTEN):
				for n in 2:
					if puestas[accion][n] in puestas[otra]:
						puestas[accion][n] = ""
	aplicar()


static func escribir(ajustes: ConfigFile) -> void:
	for accion: String in puestas:
		ajustes.set_value("controles", accion, puestas[accion])
