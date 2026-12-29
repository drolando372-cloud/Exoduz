shader_type canvas_item;
render_mode unshaded;
// Sombra de contacto: una mancha bajo el tronco y la silueta emborronada pegada a las manos.
uniform sampler2D vision : filter_linear;
uniform float oculta = 1.0;
uniform float columnas = 4.0;
uniform float filas = 4.0;
// Hacia dónde cae la silueta.
uniform vec2 cae = vec2(2.0, 3.5);
varying vec2 lugar;

void vertex() {
	float cuadro = floor(INSTANCE_CUSTOM.r + 0.5);
	vec2 celda = vec2(mod(cuadro, columnas), floor(cuadro / columnas));
	lugar = UV - 0.5;
	UV = (UV + celda) / vec2(columnas, filas);
	// Apenas asoma por abajo: el cuerpo va a ras de suelo. En pantalla, igual para todas.
	VERTEX = (inverse(mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy)) * cae) + VERTEX;
}

void fragment() {
	float tronco = 1.0 - smoothstep(0.35, 1.0, length(lugar / vec2(0.40, 0.27)));
	float silueta = texture(TEXTURE, UV, 1.6).a;
	COLOR = vec4(0.0, 0.0, 0.0, max(tronco * 0.55, silueta * 0.62));
	if (oculta > 0.5) {
		COLOR.a *= smoothstep(0.08, 0.42, texture(vision, SCREEN_UV).r);
	}
}
