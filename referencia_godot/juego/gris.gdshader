shader_type canvas_item;
// Deja en blanco y negro el boton de un escuadron que no esta en el mapa.

void fragment() {
	COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)) * 0.85);
}
