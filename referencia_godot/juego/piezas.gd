class_name Piezas
## Con que se monta toda la interfaz: losas y piedras dibujadas en pixeles, y las dos unicas letras del juego.
## Los dibujos los hace disenos/interfaz/generar_piezas.js. Todo va en puntos pares: un pixel de la interfaz son 2 puntos.

## Para titulos y nombres. Es la misma del menu.
const TITULOS := preload("res://disenos/menu/letra/FingerPaint-Regular.ttf")
## Para numeros y explicaciones. Tambien es la que sale si no se dice nada (project.godot).
const LETRA := preload("res://disenos/letras/AveriaSansLibre-Bold.ttf")
const TINTA := Color("180f0d")
const ORO := Color("ffca70")
const CREMA := Color("fff0d2")
const VERDE := Color("a5d46e")
const ROJO := Color("ff8f7a")
const TENUE := Color("e0c49c")

enum {NORMAL, SENALADO, PULSADO, APAGADO, ELEGIDO}
## Material -> [dibujo, lado de cada cuadro, esquina que no se estira], en puntos.
const MATERIALES := {
	"piedra": [preload("res://disenos/interfaz/piezas/piedra.png"), 96, 16],
	"ocre": [preload("res://disenos/interfaz/piezas/ocre.png"), 96, 16],
	"hueco": [preload("res://disenos/interfaz/piezas/hueco.png"), 96, 16],
	"losa": [preload("res://disenos/interfaz/piezas/losa.png"), 192, 32],      # las ventanas
	"fila": [preload("res://disenos/interfaz/piezas/fila.png"), 96, 16],      # cada linea de un menu
	"bola": [preload("res://disenos/interfaz/piezas/bola.png"), 56, 0],      # no se estira: mide siempre eso
}

## Lo que se deja libre entre el borde de una ventana y lo que lleva dentro. Con menos, la letra se junta con el canto.
const MARGEN := 22.0
const TRAZO := preload("res://disenos/interfaz/piezas/trazo.png")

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


static func panel(padre: Node, rect: Rect2, material := "losa") -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", estilo(material))
	padre.add_child(p)
	return p


## El brochazo de ocre que separa el titulo de lo demas. Si no cabe entero, pierde el principio, no el final gastado.
static func trazo(donde: CanvasItem, desde: Vector2, ancho: float) -> void:
	var mide := Vector2(minf(ancho, TRAZO.get_width()), TRAZO.get_height())
	donde.draw_texture_rect_region(TRAZO, Rect2(desde, mide), Rect2(Vector2(TRAZO.get_width() - mide.x, 0), mide))


static func boton(padre: Node, rect: Rect2, texto: String, material := "piedra") -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = texto
	b.add_theme_font_override("font", LETRA)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", Color("fff9e6"))
	b.add_theme_color_override("font_pressed_color", ORO)
	b.add_theme_color_override("font_disabled_color", Color("b9ab99"))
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
	t.add_theme_font_override("font", letra if letra else LETRA)
	t.add_theme_font_size_override("font_size", tam)
	t.add_theme_color_override("font_color", color)
	t.add_theme_color_override("font_outline_color", TINTA)
	t.add_theme_constant_override("outline_size", contorno(tam))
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


static func contorno(tam: int) -> int:
	return 2 if tam <= 15 else 4


static func volumen(barra: HSlider) -> void:
	barra.add_theme_icon_override("grabber", preload("res://disenos/interfaz/piezas/punta.png"))
	barra.add_theme_icon_override("grabber_highlight", preload("res://disenos/interfaz/piezas/punta_ocre.png"))
	var fondo := StyleBoxTexture.new()
	fondo.texture = preload("res://disenos/interfaz/piezas/ranura.png")
	fondo.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	fondo.set_content_margin_all(5)
	var lleno := fondo.duplicate() as StyleBoxTexture
	lleno.texture = preload("res://disenos/interfaz/piezas/volumen.png")
	barra.add_theme_stylebox_override("slider", fondo)
	barra.add_theme_stylebox_override("grabber_area", lleno)
	barra.add_theme_stylebox_override("grabber_area_highlight", lleno)
