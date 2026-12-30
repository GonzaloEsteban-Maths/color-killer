shader_type canvas_item;
render_mode unshaded;
// Convierte el dibujo de un animal en una pintura rupestre: contorno de hueso, relleno de ocre y almagre, y granos sin pintar.
// La transparencia no lo aclara: le quita pixeles, con la misma trama que los efectos.

uniform vec2 celda = vec2(208.0, 192.0); // pixeles de cada postura en la hoja
uniform vec3 hueso : source_color = vec3(0.941, 0.902, 0.784);
uniform vec3 claro : source_color = vec3(0.910, 0.698, 0.353);
uniform vec3 ocre : source_color = vec3(0.722, 0.408, 0.122);
uniform vec3 almagre : source_color = vec3(0.478, 0.247, 0.110);
uniform vec3 carbon : source_color = vec3(0.243, 0.157, 0.125);

varying flat float se_ve;

void vertex() {
	se_ve = COLOR.a;
}

float grano(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 centro = (pixel + 0.5) * TEXTURE_PIXEL_SIZE;
	vec4 c = textureLod(TEXTURE, centro, 0.0);
	vec2 q = mod(pixel, 4.0);
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q / 2.0);
	float trama = (4.0 * mod(2.0 * a.x + 3.0 * a.y, 4.0) + mod(2.0 * b.x + 3.0 * b.y, 4.0) + 0.5) / 16.0;
	if (c.a < 0.5 || se_ve < trama) {
		discard;
	}
	// Lo que falta alrededor: 1 en el borde de la figura.
	float borde = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 lado = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
		borde = max(borde, 1.0 - step(0.5, textureLod(TEXTURE, centro + lado * 2.0 * TEXTURE_PIXEL_SIZE, 0.0).a));
	}
	float luz = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	// Lo azul de la tribu va de almagre: es una pintura, no una tropa.
	bool tela = c.b > c.r + 0.08;
	float duda = (trama - 0.5) * 0.12;
	vec3 color = luz + duda > 0.62 ? hueso : luz + duda > 0.36 ? claro : luz + duda > 0.2 ? ocre : almagre;
	if (tela) {
		color = luz + duda > 0.5 ? ocre : almagre;
	}
	if (borde > 0.5) {
		color = hueso;
	} else if (grano(floor(mod(pixel, celda) / 2.0)) > 0.95) {
		// Donde la piedra no cogio pintura: siempre en el mismo sitio, aunque el animal ande.
		color = carbon;
	}
	COLOR = vec4(color, 1.0);
}
