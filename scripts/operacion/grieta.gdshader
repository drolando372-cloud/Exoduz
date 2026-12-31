// La garganta de una grieta: efecto agujero de gusano legible en el interior y leve ondulación
// exterior, para no tapar el terreno cuando varias grietas están abiertas a la vez.
shader_type canvas_item;
render_mode unshaded;
uniform float radio = 0.16; // agujero, en partes del cuadrado
uniform float fuerza = 1.0; // 0 cerrada, 1 abierta, >1 al abrir o reventar
void fragment() {
	vec2 d = UV - 0.5;
	float dist = length(d);
	float r = dist / max(radio, 0.001) + 0.0001;
	float a = atan(d.y, d.x);
	float f = clamp(fuerza, 0.0, 1.35);

	// Interior: vórtice en espiral (túnel del agujero de gusano) que se abre en profundidad.
	float interior = smoothstep(1.03, 0.78, r);
	float giro = a + 2.6 * log(max(r, 0.08)) - TIME * 1.45;
	float espiral = 0.5 + 0.5 * sin(3.0 * giro + 0.8 * sin(r * 6.5 - TIME * 2.4));
	float anillos = 0.5 + 0.5 * sin(12.0 * log(max(r, 0.06)) + TIME * 3.1);
	float profundidad = smoothstep(0.0, 0.92, r);
	vec3 col_fondo = vec3(0.020, 0.028, 0.044);
	vec3 col_tunel = vec3(0.11, 0.16, 0.24);
	vec3 col_veta = vec3(0.38, 0.48, 0.58);
	vec3 col_ambar = vec3(0.76, 0.56, 0.34);
	vec3 col_dentro = mix(col_fondo, col_tunel, profundidad * (0.45 + 0.55 * espiral));
	col_dentro = mix(col_dentro, col_veta, smoothstep(0.55, 0.98, anillos * espiral) * profundidad * 0.55);
	col_dentro = mix(col_dentro, col_ambar, smoothstep(0.72, 1.0, r) * (0.35 + 0.35 * espiral) * 0.55);
	float alfa_dentro = interior * (0.46 + 0.38 * smoothstep(0.12, 0.85, r)) * clamp(f, 0.0, 1.0);

	// Borde luminoso sobrio del horizonte del gusano.
	float onda_borde = 1.0 + 0.035 * sin(a * 5.0 + TIME * 2.2) + 0.02 * sin(r * 10.0 - TIME * 4.0);
	float filo = exp(-pow((r - 1.02 * onda_borde) / 0.075, 2.0)) * clamp(f, 0.0, 1.15) * (0.48 + 0.32 * espiral);

	// Exterior: solo una leve ondulación que muere rápido cerca del borde (no oscurece el mapa).
	float onda_fuera = 0.5 + 0.5 * sin(r * 9.0 - TIME * 3.8 + sin(a * 4.0) * 0.6);
	float halo = smoothstep(1.92, 1.0, r) * (1.0 - interior) * (0.08 + 0.16 * onda_fuera) * clamp(f, 0.0, 1.0);
	vec3 col_fuera = mix(vec3(0.14, 0.17, 0.22), col_ambar, clamp(filo * 1.15, 0.0, 1.0));

	vec3 col = mix(col_fuera, col_dentro, interior) + col_ambar * filo * 0.62;
	float alfa = max(alfa_dentro, max(halo, filo * 0.72)) * smoothstep(0.5, 0.43, dist);
	COLOR = vec4(col, clamp(alfa, 0.0, 0.92));
}
