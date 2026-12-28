shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// Mueve todas las particulas en la tarjeta grafica: el codigo solo apunta donde y cuando nace cada una.
// La matriz de cada una no es una posicion normal. Lleva:
//   [0] cuando nace y cuanto dura   [1] velocidad   [3] donde nace
// INSTANCE_CUSTOM: dibujo, tamano al nacer, tamano al morir y gravedad.
// El dibujo es la casilla de la hoja (0 a 63) + 64 por cada fotograma + 512 si apunta hacia donde vuela.

uniform float ahora;
uniform vec2 hoja = vec2(1.0); // columnas y filas

void vertex() {
	float edad = ahora - MODEL_MATRIX[0].x;
	float vida = edad / max(MODEL_MATRIX[0].y, 0.001);
	float dibujo = INSTANCE_CUSTOM.x;
	bool apunta = dibujo >= 512.0;
	dibujo -= apunta ? 512.0 : 0.0;
	float fotogramas = floor(dibujo / 64.0);
	float casilla = mod(dibujo, 64.0);
	if (vida < 0.0 || vida >= 1.0) {
		VERTEX = vec2(-100000.0);
	} else {
		vec2 velocidad = MODEL_MATRIX[1].xy;
		vec2 caida = vec2(0.0, INSTANCE_CUSTOM.w * edad);
		vec2 esquina = VERTEX * mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, vida);
		if (apunta) {
			vec2 rumbo = normalize(velocidad * (1.0 - vida) + caida + vec2(0.0001, 0.0));
			esquina = rumbo * esquina.x + vec2(-rumbo.y, rumbo.x) * esquina.y;
		}
		// Salen deprisa y frenan hasta pararse.
		VERTEX = MODEL_MATRIX[3].xy + velocidad * edad * (1.0 - 0.5 * vida) + 0.5 * caida * edad + esquina;
		if (fotogramas > 1.0) {
			casilla += floor(vida * fotogramas);
		} else {
			COLOR.a *= clamp((1.0 - vida) * 3.0, 0.0, 1.0);
		}
	}
	// La pieza cuadrada de Godot tiene el dibujo boca abajo en 2D.
	UV = (vec2(UV.x, 1.0 - UV.y) + vec2(mod(casilla, hoja.x), floor(casilla / hoja.x))) / hoja;
}
