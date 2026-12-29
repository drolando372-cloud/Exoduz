// Grieta como agujero negro: curva y tuerce el suelo que tenga debajo, sea arena, calle o playa.
// Va en un cuadrado centrado en ella, encima del suelo y debajo de criaturas y vehículos.
shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform float radio = 0.16; // agujero, en partes del cuadrado
uniform float fuerza = 1.0; // 0 cerrada, 1 abierta, 1.6 al reventar o al soltar criaturas
uniform vec2 lado = vec2(0.5); // cuánto de la pantalla ocupa el cuadrado
void fragment() {
	vec2 d = UV - 0.5;
	float r = length(d) / radio + 0.0001;
	float k = pow(clamp(1.0 - (r - 1.0) / 2.0, 0.0, 1.0), 2.0) * fuerza;
	float g = 1.15 * k;
	vec2 q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * d * (1.0 + 0.55 * k);
	// Pegada al borde de la pantalla no hay suelo que torcer: se refleja el que sí se ve.
	vec2 de = 0.998 - abs(0.998 - abs(SCREEN_UV + (q - d) * lado));
	vec3 c = texture(pantalla, de).rgb;
	c *= 1.0 + 0.6 * exp(-pow((r - 1.13) / 0.055, 2.0)) * min(fuerza, 1.3);
	float a = atan(d.y, d.x);
	float v = 0.5 + 0.5 * sin(9.0 * (a + 4.6 * log(max(r, 0.05)) + TIME * 0.25) + 1.3 * sin(3.0 * a));
	float fuera = pow(clamp(1.0 - (r - 1.0) / 0.62, 0.0, 1.0), 1.7) * (0.30 + 0.65 * v);
	float negro = max(clamp((1.0 - r) / 0.05 + 0.5, 0.0, 1.0), fuera) * min(fuerza, 1.0);
	COLOR = vec4(mix(c, vec3(0.012), negro), smoothstep(0.5, 0.46, length(d)));
}
