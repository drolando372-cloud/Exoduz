shader_type canvas_item;
// Elige el cuadro de animación y esconde a la criatura si nadie la está viendo.
uniform sampler2D vision : filter_linear;
uniform float columnas = 4.0;
uniform float filas = 4.0;
uniform float oculta = 1.0;

void vertex() {
	float cuadro = floor(INSTANCE_CUSTOM.r + 0.5);
	vec2 celda = vec2(mod(cuadro, columnas), floor(cuadro / columnas));
	UV = (UV + celda) / vec2(columnas, filas);
	COLOR.rgb *= INSTANCE_CUSTOM.g;
}

void fragment() {
	if (oculta > 0.5) {
		COLOR.a *= smoothstep(0.08, 0.42, texture(vision, SCREEN_UV).r);
	}
}
