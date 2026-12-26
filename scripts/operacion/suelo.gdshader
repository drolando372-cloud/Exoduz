shader_type canvas_item;
// Suelo mojado: los charcos son oscuros y devuelven la luz que les llega.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform sampler2D luz : filter_linear;
uniform float tiempo;
varying vec2 mundo;

void vertex() {
	mundo = VERTEX;
}

void fragment() {
	float relieve = texture(ruido, mundo / 1300.0).r * 0.68 + texture(ruido, mundo / 310.0 + 0.37).r * 0.32;
	float charco = smoothstep(0.60, 0.70, relieve);
	float onda = texture(ruido, mundo / 95.0 + vec2(tiempo * 0.11, tiempo * 0.07)).r;
	vec3 l = texture(luz, SCREEN_UV).rgb;
	vec3 base = COLOR.rgb * (0.80 + 0.40 * texture(ruido, mundo / 2300.0 + 0.61).r);
	base = mix(base, base * vec3(0.50, 0.54, 0.58), charco);
	base += min(l * 1.7, vec3(0.75)) * charco * (0.03 + 0.10 * smoothstep(0.45, 0.8, onda));
	COLOR = vec4(base, COLOR.a);
}
