shader_type canvas_item;
// Todo negro menos un circulo de luz con el borde de brasa, como una antorcha que se apaga o se enciende.

uniform vec2 pantalla = vec2(1280.0, 720.0);
uniform vec2 centro = vec2(640.0, 360.0);
uniform float radio = 1300.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Cuadros de 4 puntos, para que parezca pixel art.
	vec2 p = floor(UV * pantalla / 4.0) * 4.0;
	float d = distance(p, centro) - radio + azar(p) * 26.0;
	COLOR = vec4(0.05, 0.03, 0.03, 1.0);
	if (d < -34.0) {
		COLOR.a = 0.0;
	} else if (d < -16.0) {
		COLOR = vec4(1.0, 0.78, 0.4, 0.55);
	} else if (d < 0.0) {
		COLOR = vec4(0.72, 0.25, 0.1, 0.9);
	}
}
