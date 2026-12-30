shader_type canvas_item;
// Lo que le pasa un momento al dibujo entero de una unidad o de un edificio. Cuanto lleva va en la transparencia del nodo,
// asi que todos los que hacen lo mismo comparten material. Pixel a pixel: nada se vuelve medio transparente.

uniform int modo = 0; // 0 destello, 1 deshacerse, 2 derrumbe y 3 brillo
uniform float alto = 64.0; // pixeles que mide el dibujo por encima del suelo

const vec3 HUESO = vec3(1.0, 0.95, 0.82);
const vec3 OCRE = vec3(1.0, 0.78, 0.42);

varying vec2 lugar;
varying flat float lleva;

void vertex() {
	lugar = VERTEX;
	lleva = COLOR.a;
}

void fragment() {
	vec4 dibujo = texture(TEXTURE, UV);
	if (dibujo.a < 0.1) {
		discard;
	}
	vec2 pixel = floor(lugar);
	// La trama de 4 x 4 de siempre.
	vec2 q = mod(pixel, 4.0);
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q / 2.0);
	float trama = (4.0 * mod(2.0 * a.x + 3.0 * a.y, 4.0) + mod(2.0 * b.x + 3.0 * b.y, 4.0) + 0.5) / 16.0;
	float luz = dot(dibujo.rgb, vec3(0.3, 0.6, 0.1));
	vec3 color = COLOR.rgb;
	if (modo == 0) {
		// En cuatro tonos: se sigue viendo quien es.
		color = mix(OCRE, HUESO, step(0.2, luz)) * (luz > 0.48 ? 1.0 : luz > 0.32 ? 0.9 : luz > 0.2 ? 0.78 : 0.45);
	} else if (modo == 1) {
		if (lleva < trama) {
			discard;
		}
	} else if (modo == 2) {
		// Primero cae lo de arriba.
		if (-pixel.y / alto > lleva * 1.4 - trama * 0.4) {
			discard;
		}
	} else {
		float banda = (1.0 - lleva) * (alto + 16.0) + pixel.y;
		if (banda > -2.0 && banda < 12.0 && banda / 12.0 < trama + 0.5) {
			color = mix(color, OCRE * (0.5 + luz), 0.85);
		}
	}
	COLOR = vec4(color, 1.0);
}
