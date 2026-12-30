shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// Los proyectiles, en los mismos pixeles que las tropas aunque apunten a cualquier lado: ver efectos.gdshader.
// INSTANCE_CUSTOM.x: la casilla de la hoja.

uniform vec2 hoja = vec2(4.0, 7.0); // columnas y filas

const float PIXEL = 0.5;
const vec2 CASILLA = vec2(56.0, 24.0);
const float GIROS = 32.0;

varying vec2 punto;
varying flat vec4 pieza;
varying flat vec2 casilla;

void vertex() {
	float angulo = floor(atan(MODEL_MATRIX[0].y, MODEL_MATRIX[0].x) / TAU * GIROS + 0.5) / GIROS * TAU;
	vec2 rumbo = vec2(cos(angulo), sin(angulo));
	vec2 centro = floor(MODEL_MATRIX[3].xy / PIXEL + 0.5) * PIXEL;
	vec2 esquina = VERTEX * (CASILLA + 3.0) * PIXEL;
	VERTEX = centro + rumbo * esquina.x + vec2(-rumbo.y, rumbo.x) * esquina.y;
	punto = VERTEX;
	pieza = vec4(centro, rumbo);
	casilla = vec2(mod(INSTANCE_CUSTOM.x, hoja.x), floor(INSTANCE_CUSTOM.x / hoja.x));
}

void fragment() {
	vec2 d = (floor(punto / PIXEL) + 0.5) * PIXEL - pieza.xy;
	vec2 uv = vec2(dot(d, pieza.zw), dot(d, vec2(-pieza.w, pieza.z))) / PIXEL / CASILLA + 0.5;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		discard;
	}
	vec4 color = textureLod(TEXTURE, (uv + casilla) / hoja, 0.0);
	if (color.a < 0.5) {
		discard;
	}
	COLOR = vec4(color.rgb, 1.0);
}
