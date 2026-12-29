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
	float fuera = pow(clamp(1.0 - (r - 1.0) / 2.1, 0.0, 1.0), 1.25) * (0.16 + 0.80 * v);
	float negro = max(clamp((1.0 - r) / 0.05 + 0.5, 0.0, 1.0), fuera) * min(fuerza, 1.0);
	// El borde: la poca luz que da la vuelta sin caer.
	float filo = exp(-pow((r - 1.07) / 0.045, 2.0)) * min(fuerza, 1.3) * (0.30 + 0.25 * v);
	COLOR = vec4(mix(vec3(0.012), vec3(0.95, 0.88, 0.76), filo), max(negro, filo) * smoothstep(0.5, 0.46, length(d)));
}
