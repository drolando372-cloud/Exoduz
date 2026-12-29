shader_type canvas_item;
render_mode blend_mix, unshaded;
// Columna de humo negro que se lleva el viento. Nace estrecha sobre el fuego y se abre.
// Datos propios = (semilla, fuerza, 0, 0).
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float ahora;
varying vec2 dato;

void vertex() {
	dato = INSTANCE_CUSTOM.rg;
	float v = 1.0 - UV.y;
	// El viento la tumba hacia el este cuanto más arriba.
	VERTEX.x += (0.95 * v * v + 0.12 * sin(ahora * 0.35 + dato.x * 30.0) * v) * 1.0;
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float v = 1.0 - UV.y;
	float s = dato.x;
	float t = ahora * 0.16;
	float a = texture(ruido, vec2(u * 0.26 + s, v * 0.72 - t + s * 2.3)).r;
	float b = texture(ruido, vec2(u * 0.70 - s, v * 1.90 - t * 2.3 + a * 0.16)).r;
	float c = texture(ruido, vec2(u * 1.60 + s * 5.0, v * 4.20 - t * 4.4)).r;
	float ancho = mix(0.16, 0.86, pow(v, 0.62));
	float borde = 1.0 - abs(u + (a - 0.5) * 0.55) / ancho;
	float d = smoothstep(0.0, 0.55, borde + (b - 0.5) * 0.85 + (c - 0.5) * 0.35);
	float alfa = d * smoothstep(0.0, 0.05, v) * pow(1.0 - v, 0.85) * dato.y;
	// Abombado: la cara que mira al sol es más clara.
	float luz = clamp(0.42 + (b - 0.5) * 1.1 + (c - 0.5) * 0.6 - u * 0.22, 0.0, 1.0);
	vec3 color = mix(vec3(0.035, 0.032, 0.030), vec3(0.235, 0.215, 0.195), luz * mix(0.45, 1.0, v));
	color += vec3(0.85, 0.30, 0.05) * exp(-v * 13.0) * dato.y * b;
	COLOR = vec4(color, clamp(alfa * 0.93, 0.0, 0.93));
}
