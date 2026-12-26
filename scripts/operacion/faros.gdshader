shader_type canvas_item;
render_mode blend_add, unshaded;
// Dos faros cálidos sobre la torreta y un resplandor frío alrededor del casco.
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float alcance = 1000.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float haz(vec2 p, vec2 eje) {
	float d = max(length(p), 1.0);
	float lado = dot(p / d, eje);
	float borde = smoothstep(0.86, 0.985, lado);
	return borde * smoothstep(alcance, alcance * 0.15, d) * smoothstep(20.0, 120.0, d);
}

void fragment() {
	float d = length(local);
	vec2 costado = vec2(-rumbo.y, rumbo.x);
	float luz = haz(local - costado * 26.0, normalize(rumbo + costado * 0.10)) + haz(local + costado * 26.0, normalize(rumbo - costado * 0.10));
	float casco = pow(max(0.0, 1.0 - d / 620.0), 1.35);
	vec3 color = vec3(0.60, 0.50, 0.35) * luz + vec3(0.40, 0.43, 0.42) * casco;
	COLOR = vec4(color, COLOR.a);
}
