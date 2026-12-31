// Garganta de una grieta: núcleo negro opaco que traga la luz hacia adentro, sin halo amarillo.
shader_type canvas_item;
render_mode unshaded;
uniform float radio = 0.20; // agujero, en partes del cuadrado
uniform float fuerza = 1.0; // 0 cerrada, 1 abierta, >1 al abrir o reventar
void fragment() {
	vec2 d = UV - 0.5;
	float dist = length(d);
	float r = dist / max(radio, 0.001) + 0.0001;
	float a = atan(d.y, d.x);
	float f = clamp(fuerza, 0.0, 1.35);

	// Núcleo negro absoluto y opaco: no deja ver el terreno debajo.
	float nucleo = smoothstep(0.92, 0.62, r);
	float interior = smoothstep(1.06, 0.86, r);
	// Espiral gravitacional girando hacia adentro.
	float giro = a - 3.2 * log(max(r, 0.05)) + TIME * 1.85;
	float espiral = 0.5 + 0.5 * sin(3.0 * giro + 0.9 * sin(r * 7.0 + TIME * 2.6));
	float anillos = 0.5 + 0.5 * sin(14.0 * log(max(r, 0.05)) - TIME * 3.4);

	vec3 col_vacio = vec3(0.006, 0.008, 0.014);
	vec3 col_hondura = vec3(0.035, 0.048, 0.072);
	vec3 col_filo = vec3(0.32, 0.40, 0.52);

	vec3 col_dentro = mix(col_hondura * (0.45 + 0.55 * espiral), col_vacio, nucleo);
	float banda_succion = smoothstep(0.66, 0.96, r) * (1.0 - smoothstep(0.96, 1.08, r));
	col_dentro += col_filo * banda_succion * (0.28 + 0.36 * anillos * espiral);

	// Horizonte de sucesos fino y sobrio (sin halo amarillo).
	float onda_borde = 1.0 + 0.024 * sin(a * 5.0 - TIME * 2.6) + 0.014 * sin(a * 9.0 + TIME * 4.1);
	float filo = exp(-pow((r - 1.0 * onda_borde) / 0.055, 2.0)) * clamp(f, 0.0, 1.15) * (0.55 + 0.30 * espiral);

	// Sombra muy pegada al borde exterior para fundir con el suelo.
	float halo = smoothstep(1.38, 1.0, r) * (1.0 - interior) * 0.28 * clamp(f, 0.0, 1.0);
	vec3 col = mix(vec3(0.02, 0.025, 0.035), col_dentro, interior) + col_filo * filo * 0.58;
	float alfa_dentro = interior * mix(0.86, 1.0, nucleo) * clamp(f, 0.0, 1.0);
	float alfa = max(alfa_dentro, max(halo, filo * 0.65)) * smoothstep(0.5, 0.44, dist);
	COLOR = vec4(col, clamp(alfa, 0.0, 1.0));
}
