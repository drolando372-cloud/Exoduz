// La garganta de una grieta: lo negro y los brazos en espiral que caen hacia ella. El espacio que se
// dobla alrededor lo hace cielo.gdshader (en las fotos, grieta_foto.gdshader). Sin copiar la pantalla.
shader_type canvas_item;
render_mode unshaded;
uniform float radio = 0.16; // agujero, en partes del cuadrado
uniform float fuerza = 1.0; // 0 cerrada, 1 abierta, 1.6 al reventar o al soltar criaturas
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d) / radio + 0.0001;
	float a = atan(d.y, d.x);
	float v = 0.5 + 0.5 * sin(5.0 * (a + 3.4 * log(max(r, 0.05)) + TIME * 0.55) + 1.3 * sin(3.0 * a));
	float fuera = pow(clamp(1.0 - (r - 1.0) / 2.1, 0.0, 1.0), 1.25) * (0.18 + 0.78 * v);
	float nucleo = smoothstep(1.04, 0.88, r);
	float negro = max(nucleo, fuera) * clamp(fuerza, 0.0, 1.0);
	// El borde: distorsión tenue ámbar oscuro solo fuera del núcleo para nunca blanquear el interior.
	float filo = exp(-pow((r - 1.12) / 0.042, 2.0)) * (1.0 - nucleo) * clamp(fuerza, 0.0, 1.15) * (0.18 + 0.16 * v);
	vec3 col = mix(vec3(0.008, 0.008, 0.010), vec3(0.56, 0.42, 0.28), filo);
	COLOR = vec4(col, max(negro, filo * 0.75) * smoothstep(0.5, 0.46, length(d)));
}
