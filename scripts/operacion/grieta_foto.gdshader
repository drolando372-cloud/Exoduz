// Una foto del mundo con una grieta abierta: la foto misma se dobla hacia el agujero.
shader_type canvas_item;
render_mode unshaded;
uniform vec2 boca;
uniform float ancho = 100.0;
uniform float tira = 0.0;
varying vec2 sitio;

// Efecto agujero de gusano contenido: vórtice suave dentro y ondas sutiles hacia fuera.
vec2 traga(vec2 q, float radio, float fuerza, float t) {
	float r = length(q) / max(radio, 1.0);
	if (r > 2.6 || fuerza < 0.01) {
		return vec2(0.0);
	}
	float borde = (1.0 - smoothstep(0.95, 2.6, r));
	float dentro = smoothstep(0.18, 0.92, r) * (1.0 - smoothstep(0.92, 1.35, r));
	float k = (dentro * 0.85 + borde * 0.45) * min(fuerza, 1.15);
	float a = atan(q.y, q.x);
	float ondas = sin(r * 7.2 - t * 5.2 + 0.6 * sin(a * 3.0)) * exp(-max(0.0, r - 0.8) * 1.15);
	float g = 0.34 * k * dentro - 0.04 * ondas * borde * min(fuerza, 1.15);
	float c = cos(g);
	float s = sin(g);
	float escala = 1.0 + 0.14 * dentro * min(fuerza, 1.15) + 0.045 * ondas * borde * min(fuerza, 1.15);
	return vec2(c * q.x - s * q.y, s * q.x + c * q.y) * escala - q;
}

void vertex() {
	sitio = VERTEX;
}

void fragment() {
	vec2 uv = UV;
	// El polvo se dibuja con una textura chica: solo se dobla la foto.
	if (tira > 0.01 && TEXTURE_PIXEL_SIZE.x < 0.0015) {
		uv = 0.999 - abs(0.999 - abs(UV + traga(sitio - boca, ancho, tira, TIME) * TEXTURE_PIXEL_SIZE));
	}
	COLOR = texture(TEXTURE, uv) * COLOR;
}
