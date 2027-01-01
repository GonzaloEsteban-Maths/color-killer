shader_type canvas_item;
// La luz de la antorcha del menu y del final: calida cerca del raton y oscura lejos.

uniform vec2 pantalla = vec2(1280.0, 720.0);
uniform vec2 centro = vec2(640.0, 390.0);
uniform float alcance = 1.0;

void fragment() {
	float d = distance(UV * pantalla, centro) / alcance;
	vec4 c = mix(vec4(1.0, 0.67, 0.27, 0.16), vec4(0.47, 0.2, 0.04, 0.08), clamp(d / 200.0, 0.0, 1.0));
	c = mix(c, vec4(0.07, 0.035, 0.024, 0.6), clamp((d - 200.0) / 230.0, 0.0, 1.0));
	COLOR = mix(c, vec4(0.07, 0.035, 0.024, 0.82), clamp((d - 430.0) / 210.0, 0.0, 1.0));
}
