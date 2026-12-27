shader_type canvas_item;
// Carta táctica: las vías se conocen desde el principio; lo recorrido se aclara
// y la horda solo aparece donde la viste.
uniform sampler2D terreno : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform vec2 desde;
uniform vec2 tramo = vec2(1.0);
uniform vec2 lado = vec2(216.0);
uniform float esquina = 12.0;

void fragment() {
	vec2 uv = desde + UV * tramo;
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 m = texture(memoria, uv).rgb;
	vec3 plano = texture(terreno, uv).rgb;
	vec3 c = mix(plano * vec3(0.50, 0.54, 0.58), plano, smoothstep(0.1, 0.7, m.r));
	c = mix(vec3(0.03, 0.038, 0.042), c, dentro);
	c = mix(c, vec3(0.38, 0.72, 0.10), smoothstep(0.05, 0.55, m.b) * 0.88 * dentro);
	vec2 q = abs(UV - 0.5) * lado - lado * 0.5 + esquina;
	float borde = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - esquina;
	COLOR = vec4(c, 0.93 * (1.0 - smoothstep(-0.6, 0.6, borde)));
}
