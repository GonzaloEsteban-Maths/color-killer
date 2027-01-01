shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// Mueve todas las particulas en la tarjeta grafica: el codigo solo apunta donde y cuando nace cada una.
// La matriz de cada una no es una posicion normal. Lleva:
//   [0] cuando nace y cuanto dura   [1] velocidad   [3] donde nace
// INSTANCE_CUSTOM: dibujo, tamano al nacer, tamano al morir y gravedad.
// El dibujo es la casilla de la hoja (0 a 127) + 128 por cada fotograma + 1024 si apunta hacia donde vuela.
//
// Todo cae en los mismos pixeles que las tropas, aunque gire o se mueva: cada punto mira en que pixel del mapa esta y pinta
// ese pixel entero. Al apagarse no se vuelve transparente: pierde pixeles, como el humo.

uniform float ahora;
uniform vec2 hoja = vec2(1.0); // columnas y filas

const float PIXEL = 0.5; // lo que mide un pixel del juego en unidades del mapa
const float PASOS = 24.0; // posturas por segundo: a saltos, como los dibujos
const float GIROS = 16.0; // direcciones en que puede apuntar

varying vec2 punto;
varying flat vec4 pieza; // centro, y hacia donde mira
varying flat vec3 trozo; // tamano, casilla y cuanto queda de ella
varying flat vec3 tinte;

void vertex() {
	float edad = ahora - MODEL_MATRIX[0].x;
	float dura = max(MODEL_MATRIX[0].y, 0.001);
	float dibujo = INSTANCE_CUSTOM.x;
	tinte = COLOR.rgb;
	bool apunta = dibujo >= 1024.0;
	dibujo -= apunta ? 1024.0 : 0.0;
	float fotogramas = floor(dibujo / 128.0);
	float casilla = mod(dibujo, 128.0);
	if (edad < 0.0 || edad >= dura) {
		VERTEX = vec2(-100000.0);
		punto = VERTEX;
		pieza = vec4(0.0);
		trozo = vec3(1.0, 0.0, 0.0);
	} else {
		edad = floor(edad * PASOS) / PASOS;
		float vida = edad / dura;
		vec2 velocidad = MODEL_MATRIX[1].xy;
		vec2 caida = vec2(0.0, INSTANCE_CUSTOM.w * edad);
		float tamano = mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, vida);
		vec2 rumbo = vec2(1.0, 0.0);
		if (apunta) {
			vec2 va = velocidad * (1.0 - vida) + caida + vec2(0.0001, 0.0);
			float angulo = floor(atan(va.y, va.x) / TAU * GIROS + 0.5) / GIROS * TAU;
			rumbo = vec2(cos(angulo), sin(angulo));
		}
		// Salen deprisa y frenan hasta pararse.
		vec2 centro = MODEL_MATRIX[3].xy + velocidad * edad * (1.0 - 0.5 * vida) + 0.5 * caida * edad;
		centro = floor(centro / PIXEL + 0.5) * PIXEL;
		// Un pixel de sobra por cada lado, para que quepan enteros los del borde.
		vec2 esquina = VERTEX * (tamano + PIXEL * 3.0);
		VERTEX = centro + rumbo * esquina.x + vec2(-rumbo.y, rumbo.x) * esquina.y;
		punto = VERTEX;
		float queda = COLOR.a;
		if (fotogramas > 1.0) {
			casilla += min(floor(vida * fotogramas), fotogramas - 1.0);
		} else {
			queda *= clamp((1.0 - vida) * 3.0, 0.0, 1.0);
		}
		pieza = vec4(centro, rumbo);
		trozo = vec3(tamano, casilla, queda);
	}
}

void fragment() {
	vec2 pixel = floor(punto / PIXEL);
	vec2 d = (pixel + 0.5) * PIXEL - pieza.xy;
	vec2 uv = vec2(dot(d, pieza.zw), dot(d, vec2(-pieza.w, pieza.z))) / trozo.x + 0.5;
	// Orden en que se van los pixeles: la trama de 4 x 4 de siempre.
	vec2 q = mod(pixel, 4.0);
	vec2 a = mod(q, 2.0);
	vec2 b = floor(q / 2.0);
	float trama = (4.0 * mod(2.0 * a.x + 3.0 * a.y, 4.0) + mod(2.0 * b.x + 3.0 * b.y, 4.0) + 0.5) / 16.0;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0))) || trozo.z < trama) {
		discard;
	}
	vec4 color = textureLod(TEXTURE, (uv + vec2(mod(trozo.y, hoja.x), floor(trozo.y / hoja.x))) / hoja, 0.0);
	if (color.a < 0.5) {
		discard;
	}
	COLOR = vec4(color.rgb * tinte, 1.0);
}
