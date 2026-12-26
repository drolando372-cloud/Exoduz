shader_type canvas_item;
// Minimapa: plano del sector, solo donde ya estuviste, con la horda vista en rojo.
uniform sampler2D terreno : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform vec2 desde;
uniform vec2 tramo = vec2(1.0);

void fragment() {
	vec2 uv = desde + UV * tramo;
	float dentro = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 m = texture(memoria, uv).rgb;
	vec3 c = mix(vec3(0.028, 0.036, 0.040), texture(terreno, uv).rgb, smoothstep(0.1, 0.7, m.r) * dentro);
	c = mix(c, vec3(0.88, 0.17, 0.10), smoothstep(0.05, 0.55, m.b) * 0.9 * dentro);
	COLOR = vec4(c, 0.94);
}
