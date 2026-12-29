// Pinta un vehículo: solo donde la máscara dice que hay pintura, y con la luz del dibujo original.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D mascara : filter_linear;
uniform sampler2D tinta : repeat_enable, filter_linear;
uniform float medio = 0.4;
uniform vec2 vueltas = vec2(1.0);
uniform vec2 corrida;
void fragment() {
	vec4 a = texture(TEXTURE, UV);
	vec3 c = textureLod(tinta, UV * vueltas + corrida, 0.0).rgb;
	c = mix(vec3(dot(c, vec3(0.333))), c, 0.82);
	float k = dot(a.rgb, vec3(0.30, 0.59, 0.11)) / medio;
	vec3 n = k < 1.0 ? c * 0.9 * pow(max(k, 0.001), 0.95) : c * 0.9 + (1.0 - c) * min((k - 1.0) * 0.38, 1.0);
	COLOR = vec4(mix(a.rgb, n, texture(mascara, UV).r * 0.93), a.a);
}
