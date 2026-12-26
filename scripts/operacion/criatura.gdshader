shader_type canvas_item;
// Elige el cuadro de animación de cada criatura con un solo dibujo.
uniform float columnas = 4.0;
uniform float filas = 4.0;

void vertex() {
	float cuadro = floor(INSTANCE_CUSTOM.r + 0.5);
	vec2 celda = vec2(mod(cuadro, columnas), floor(cuadro / columnas));
	UV = (UV + celda) / vec2(columnas, filas);
	COLOR.rgb *= INSTANCE_CUSTOM.g;
}
