shader_type canvas_item;
render_mode blend_add, unshaded;
// Rojo de la textura: el espinazo. Verde: todas las grietas del cuerpo.
// Rojo del color: hasta dónde ha subido la savia, de la cola (0) a la cabeza (1).
varying vec4 dato;

void vertex() {
	dato = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float x = fract(UV.x * 4.0);
	float frente = dato.r * 1.15;
	float llena = smoothstep(x - 0.02, x + 0.10, frente);
	float ola = smoothstep(0.12, 0.0, abs(x - frente)) * step(0.01, dato.r) * step(dato.r, 0.99);
	float m = max(t.r * 0.75, t.g * llena * (1.0 + ola));
	COLOR = vec4(mix(vec3(0.30, 0.78, 0.05), vec3(0.62, 1.0, 0.20), clamp(m + ola * 0.4, 0.0, 1.0)), clamp(m, 0.0, 1.0) * dato.a);
}
