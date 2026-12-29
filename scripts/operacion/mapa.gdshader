shader_type canvas_item;
// Tinta sobre el papel: las vías se conocen desde el principio; lo recorrido se marca más
// y la horda solo aparece donde la viste. Lo claro del plano se imprime oscuro.
uniform sampler2D terreno : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform vec2 desde;
uniform vec2 tramo = vec2(1.0);
uniform vec2 lado = vec2(216.0);
const vec3 TINTA = vec3(0.11, 0.09, 0.07);
const vec3 VIA = vec3(0.24, 0.19, 0.12);
const vec3 HORDA = vec3(0.86, 0.24, 0.14);

void fragment() {
	vec2 uv = desde + UV * tramo;
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 m = texture(memoria, uv).rgb;
	vec3 raw = texture(terreno, uv).rgb;
	float claro = dot(raw, vec3(0.3, 0.5, 0.2));
	// Contraste nítido entre caminos, muros, relieve y terreno despejado.
	vec2 px = vec2(1.0) / max(lado, vec2(64.0));
	float gx = dot(texture(terreno, uv + vec2(px.x, 0.0)).rgb, vec3(0.3, 0.5, 0.2)) - dot(texture(terreno, uv - vec2(px.x, 0.0)).rgb, vec3(0.3, 0.5, 0.2));
	float gy = dot(texture(terreno, uv + vec2(0.0, px.y)).rgb, vec3(0.3, 0.5, 0.2)) - dot(texture(terreno, uv - vec2(0.0, px.y)).rgb, vec3(0.3, 0.5, 0.2));
	float borde = smoothstep(0.06, 0.18, length(vec2(gx, gy)));
	float tinta = 0.08 * smoothstep(0.12, 0.24, claro) + 0.34 * smoothstep(0.26, 0.40, claro) + 0.48 * smoothstep(0.46, 0.62, claro) + borde * 0.28;
	tinta *= mix(0.88, 1.20, smoothstep(0.08, 0.65, m.r));
	vec3 base_col = mix(VIA, TINTA, smoothstep(0.36, 0.62, claro) + borde * 0.35);
	// Fuera del sector no hay nada dibujado: rayado de margen.
	vec2 q = UV * lado;
	float raya = smoothstep(0.80, 1.0, abs(sin((q.x + q.y) * 0.42))) * 0.28 + 0.14;
	tinta = mix(raya, clamp(tinta, 0.0, 0.94), dentro);
	float bicho = smoothstep(0.03, 0.38, m.b) * 0.95 * dentro;
	// Hacia el borde la tinta se pierde: el papel está gastado.
	vec2 canto = min(q, lado - q);
	float gasto = smoothstep(0.0, 7.0, min(canto.x, canto.y));
	COLOR = vec4(mix(base_col, HORDA, bicho), max(tinta, bicho) * gasto);
}
