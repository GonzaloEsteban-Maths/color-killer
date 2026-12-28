shader_type canvas_item;
// El suelo del mapa RTS, con el agua viva. modelar_mapa.py marca el agua con una transparencia casi invisible:
// 250 de 255 es el rio y 245, el vado. Todo va a pasos y sobre los pixeles del dibujo, como el resto del juego.
uniform vec4 brillo : source_color = vec4(0.49, 0.62, 0.61, 1.0);
// 1: los destellos bajan con la corriente. 0: hielo, solo brillan.
uniform float corre = 1.0;
// Pasos por segundo. Cada destello dura cuatro.
uniform float ritmo = 4.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = COLOR;      // aqui ya viene el pixel del dibujo
	if (c.a < 0.99) {
		float vado = step(c.a, 0.97);
		vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
		vec2 lado = mix(vec2(26.0, 11.0), vec2(15.0, 7.0), vado);
		vec2 casilla = floor(p / lado);
		float cuando = floor(TIME * ritmo) + floor(azar(casilla + 3.7) * 8.0);
		float vuelta = floor(cuando / 8.0);
		float paso = cuando - vuelta * 8.0;
		if (paso < 4.0) {
			vec2 dentro = p - casilla * lado;
			vec2 sitio = floor(vec2(azar(casilla + vuelta), azar(casilla.yx + vuelta * 1.7)) * (lado - vec2(8.0, 5.0)));
			sitio.y += paso * corre;
			float largo = (paso == 1.0 || paso == 2.0) ? 7.0 : 3.0;
			if (dentro.y == sitio.y && dentro.x >= sitio.x && dentro.x < sitio.x + largo) {
				c.rgb = mix(c.rgb, brillo.rgb, 0.75);
			}
		}
	}
	COLOR = vec4(c.rgb, 1.0);
}
