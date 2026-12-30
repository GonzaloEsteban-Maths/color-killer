class_name Piezas
## Con que se monta toda la interfaz: piedra, cuero y piel dibujados en pixeles, y las dos unicas letras del juego.
## Los dibujos los hace disenos/interfaz/generar_piezas.js. Todo va en puntos pares: un pixel de la interfaz son 2 puntos.

## Para titulos y nombres. Es la misma del menu.
const TITULOS := preload("res://disenos/menu/letra/FingerPaint-Regular.ttf")
## Para numeros y explicaciones. Tambien es la que sale si no se dice nada (project.godot).
const LETRA := preload("res://disenos/letras/AveriaSansLibre-Bold.ttf")
const TINTA := Color("1c1312")
const ORO := Color("ffc766")
const CREMA := Color("f4e8cc")
const VERDE := Color("a5d46e")
const ROJO := Color("ff8f7a")
const TENUE := Color("cbb795")

enum {NORMAL, SENALADO, PULSADO, APAGADO, ELEGIDO}
## Material -> [dibujo, lado de cada cuadro, esquina que no se estira], en puntos.
const MATERIALES := {
	"piedra": [preload("res://disenos/interfaz/piezas/piedra.png"), 96, 16],
	"ocre": [preload("res://disenos/interfaz/piezas/ocre.png"), 96, 16],
	"cuero": [preload("res://disenos/interfaz/piezas/cuero.png"), 96, 16],
	"hueco": [preload("res://disenos/interfaz/piezas/hueco.png"), 96, 16],
	"piel": [preload("res://disenos/interfaz/piezas/piel.png"), 192, 32],
	"bola": [preload("res://disenos/interfaz/piezas/bola.png"), 56, 0],      # no se estira: mide siempre eso
}

static var _hechos := {}


static func estilo(material: String, estado := NORMAL) -> StyleBoxTexture:
	var clave := material + str(estado)
	if not _hechos.has(clave):
		var m: Array = MATERIALES[material]
		var e := StyleBoxTexture.new()
		e.texture = m[0]
		e.region_rect = Rect2(estado * m[1], 0, m[1], m[1])
		e.set_texture_margin_all(m[2])
		e.set_content_margin_all(4)
		e.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		e.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		_hechos[clave] = e
	return _hechos[clave]


static func panel(padre: Node, rect: Rect2, material := "piel") -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", estilo(material))
	padre.add_child(p)
	return p


static func boton(padre: Node, rect: Rect2, texto: String, material := "piedra") -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", CREMA)
	b.add_theme_color_override("font_pressed_color", ORO)
	b.add_theme_color_override("font_disabled_color", Color("a39a8e"))
	b.add_theme_color_override("font_outline_color", TINTA)
	b.add_theme_constant_override("outline_size", 4)
	b.set_meta("material", material)
	marcar(b, false)
	b.pressed.connect(func() -> void: Sonidos.sonar(b.get_tree(), "clic"))
	padre.add_child(b)
	return b


## Lo elegido va repasado con ocre.
static func marcar(b: Button, elegido: bool) -> void:
	var material: String = b.get_meta("material")
	b.add_theme_stylebox_override("normal", estilo(material, ELEGIDO if elegido else NORMAL))
	b.add_theme_stylebox_override("hover", estilo(material, ELEGIDO if elegido else SENALADO))
	b.add_theme_stylebox_override("pressed", estilo(material, PULSADO))
	b.add_theme_stylebox_override("disabled", estilo(material, APAGADO))


static func texto(padre: Node, rect: Rect2, tam: int, color := CREMA, lado := HORIZONTAL_ALIGNMENT_CENTER, letra: Font = null) -> Label:
	var t := Label.new()
	t.position = rect.position
	t.size = rect.size
	t.horizontal_alignment = lado
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if letra:
		t.add_theme_font_override("font", letra)
	t.add_theme_font_size_override("font_size", tam)
	t.add_theme_color_override("font_color", color)
	t.add_theme_color_override("font_outline_color", TINTA)
	t.add_theme_constant_override("outline_size", 4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(t)
	return t


## La pared de la cueva a pantalla completa. Sobra roca por los lados para los monitores grandes.
static func pared(padre: Control) -> TextureRect:
	var p := TextureRect.new()
	p.texture = preload("res://disenos/pinturas/pared.png")
	p.stretch_mode = TextureRect.STRETCH_SCALE
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.size = p.texture.get_size() * 2.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(p)
	return p
