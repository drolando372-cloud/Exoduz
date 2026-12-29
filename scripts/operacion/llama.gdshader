shader_type canvas_item;
render_mode blend_mix, unshaded;
// Fuego visto desde arriba. Tres dibujos que se funden uno en otro mientras el ruido los hace
// subir y los rompe por el borde: nunca se ve dos veces la misma llama.
// Datos propios = (semilla, fuerza, 0, 0). TEXTURE es fuego_real.png, de dos por dos.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform float ahora;
varying vec2 dato;

void vertex() {
	dato = INSTANCE_CUSTOM.rg;
}

vec4 cuadro(sampler2D hoja, vec2 p, float cual, float giro) {
	float c = cos(giro);
	float s = sin(giro);
	p = vec2(p.x * c - p.y * s, p.x * s + p.y * c) + 0.5;
	float dentro = step(0.01, p.x) * step(p.x, 0.99) * step(0.01, p.y) * step(p.y, 0.99);
	return texture(hoja, (clamp(p, vec2(0.01), vec2(0.99)) + vec2(mod(cual, 2.0), floor(cual / 2.0))) * 0.5) * dentro;
}

void fragment() {
	float s = dato.x;
	vec2 p = UV - 0.5;
	float t = ahora * 1.05;
	float a = texture(ruido, p * vec2(0.55, 0.40) + vec2(s, t * 0.55 + s * 3.0)).r - 0.5;
	float b = texture(ruido, p * vec2(1.25, 0.85) + vec2(s * 2.0, t * 1.15)).r - 0.5;
	// Las puntas de arriba se estiran y bailan; la base se queda.
	float alto = clamp(0.5 - p.y, 0.0, 1.0);
	vec2 q = p + vec2(a * 0.30 + b * 0.12, abs(a) * 0.22 + b * 0.10) * (0.25 + alto);
	float paso = ahora * 2.6 + s * 17.0;
	float n = floor(paso);
	float k = smoothstep(0.15, 0.85, fract(paso));
	vec4 uno = cuadro(TEXTURE, q, mod(n, 3.0), n * 2.4 + s * 6.0);
	vec4 dos = cuadro(TEXTURE, q, mod(n + 1.0, 3.0), (n + 1.0) * 2.4 + s * 6.0);
	vec4 c = mix(uno, dos, k);
	c.rgb = mix(uno.rgb * uno.a, dos.rgb * dos.a, k) / max(c.a, 0.01);
	c.a *= smoothstep(-0.42, 0.10, b + 0.55 * dato.y - 0.30) * smoothstep(0.0, 0.35, dato.y);
	// Alumbra con luz propia: más claro que el dibujo donde más arde.
	float calor = dot(c.rgb, vec3(0.4, 0.5, 0.1));
	COLOR = vec4(c.rgb * (1.05 + 1.1 * calor), c.a * 0.96);
}
