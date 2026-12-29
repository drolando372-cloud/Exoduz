// Una foto del mundo con una grieta abierta: la foto misma se dobla hacia el agujero.
shader_type canvas_item;
render_mode unshaded;
uniform vec2 boca;
uniform float ancho = 100.0;
uniform float tira = 0.0;
varying vec2 sitio;

// Cómo dobla el espacio un agujero: lo arrastra en espiral hacia dentro y suelta ondas que se alejan.
// `q` va del centro al punto, en la medida de `radio`; devuelve cuánto se corre lo que se ve ahí.
vec2 traga(vec2 q, float radio, float fuerza, float t) {
	float r = length(q) / radio;
	if (r > 5.0 || fuerza < 0.01) {
		return vec2(0.0);
	}
	float cerca = smoothstep(0.86, 1.22, r) * (1.0 - r / 5.0);
	float k = cerca * cerca * fuerza;
	float a = atan(q.y, q.x);
	float brazos = sin(2.0 * a + 6.5 * log(max(r, 0.1)) + t * 2.6);
	float ondas = sin(r * 5.2 - t * 5.5) * exp(-(r - 1.0) * 0.42);
	float g = 1.45 * k * (1.0 + 0.16 * brazos);
	float c = cos(g);
	float s = sin(g);
	return vec2(c * q.x - s * q.y, s * q.x + c * q.y) * (1.0 + 0.72 * k + (0.10 * brazos + 0.11 * ondas) * cerca * fuerza) - q;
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
