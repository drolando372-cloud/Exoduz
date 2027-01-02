shader_type canvas_item;
// Carta táctica oscura: vías y construcciones claras sobre fondo verde negro, con cuadrícula.
// Lo recorrido se marca más y la horda solo aparece donde la viste.
uniform sampler2D terreno : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform vec2 desde;
uniform vec2 tramo = vec2(1.0);
uniform vec2 lado = vec2(216.0);
// Lado de la cuadrícula, en partes del mapa; 0 la apaga.
uniform vec2 cuadro = vec2(0.0);
const vec3 FONDO = vec3(0.055, 0.075, 0.068);
const vec3 VIA = vec3(0.34, 0.37, 0.31);
const vec3 MURO = vec3(0.64, 0.62, 0.50);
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
	vec3 color = mix(FONDO, mix(VIA, MURO, clamp(smoothstep(0.36, 0.62, claro) + borde * 0.35, 0.0, 1.0)), clamp(tinta * 1.25, 0.0, 1.0));
	vec2 q = UV * lado;
	if (cuadro.x > 0.0) {
		// Una línea de un punto de ancho a cualquier zoom.
		vec2 paso = tramo / lado / cuadro;
		vec2 lejos = abs(fract(uv / cuadro + 0.5) - 0.5) / paso;
		color = mix(color, VIA, 0.38 * (1.0 - smoothstep(0.5, 1.3, min(lejos.x, lejos.y))));
	}
	// Fuera del sector no hay nada dibujado: rayado de margen.
	float raya = smoothstep(0.80, 1.0, abs(sin((q.x + q.y) * 0.42))) * 0.16;
	color = mix(mix(FONDO * 0.55, VIA, raya), color, dentro);
	float bicho = smoothstep(0.03, 0.38, m.b) * 0.95 * dentro;
	COLOR = vec4(mix(color, HORDA, bicho), 1.0);
}
