shader_type canvas_item;
// Tinta sobre el papel: las vías se conocen desde el principio; lo recorrido se marca más
// y la horda solo aparece donde la viste. Lo claro del plano se imprime oscuro.
uniform sampler2D terreno : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform vec2 desde;
uniform vec2 tramo = vec2(1.0);
uniform vec2 lado = vec2(216.0);
const vec3 TINTA = vec3(0.16, 0.14, 0.10);
const vec3 HORDA = vec3(0.17, 0.30, 0.05);

void fragment() {
	vec2 uv = desde + UV * tramo;
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 m = texture(memoria, uv).rgb;
	float claro = dot(texture(terreno, uv).rgb, vec3(0.3, 0.5, 0.2));
	float tinta = 0.10 * smoothstep(0.18, 0.28, claro) + 0.34 * smoothstep(0.30, 0.44, claro) + 0.42 * smoothstep(0.50, 0.66, claro);
	tinta *= mix(0.80, 1.15, smoothstep(0.1, 0.7, m.r));
	// Fuera del sector no hay nada dibujado: rayado de margen.
	vec2 q = UV * lado;
	float raya = smoothstep(0.80, 1.0, abs(sin((q.x + q.y) * 0.42))) * 0.30 + 0.16;
	tinta = mix(raya, tinta, dentro);
	float bicho = smoothstep(0.05, 0.55, m.b) * 0.86 * dentro;
	// Hacia el borde la tinta se pierde: el papel está gastado.
	vec2 canto = min(q, lado - q);
	float gasto = smoothstep(0.0, 7.0, min(canto.x, canto.y));
	COLOR = vec4(mix(TINTA, HORDA, bicho), max(tinta, bicho) * gasto);
}
