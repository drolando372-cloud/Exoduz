shader_type canvas_item;
render_mode blend_add, unshaded;
// Reflector largo en la torreta, dos faros cortos en el frente del casco y un resplandor alrededor.
uniform vec2 frente = vec2(1.0, 0.0);
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float alcance = 1000.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float haz(vec2 p, vec2 eje, float abre, float cierra, float largo) {
	float d = max(length(p), 1.0);
	return smoothstep(abre, cierra, dot(p / d, eje)) * smoothstep(largo, largo * 0.12, d);
}

void fragment() {
	float d = length(local);
	float reflector = haz(local - rumbo * 34.0, rumbo, 0.885, 0.985, alcance);
	vec2 costado = vec2(-frente.y, frente.x);
	float faros = haz(local - frente * 70.0 - costado * 27.0, normalize(frente + costado * 0.10), 0.70, 0.97, 560.0)
		+ haz(local - frente * 70.0 + costado * 27.0, normalize(frente - costado * 0.10), 0.70, 0.97, 560.0);
	float casco = pow(max(0.0, 1.0 - d / 760.0), 1.4);
	vec3 color = vec3(0.90, 0.82, 0.66) * reflector * 0.74 + vec3(0.50, 0.36, 0.20) * faros * 0.62 + vec3(0.40, 0.42, 0.40) * casco;
	COLOR = vec4(color * 0.588, COLOR.a);
}
