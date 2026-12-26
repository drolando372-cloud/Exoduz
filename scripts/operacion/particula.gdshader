shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix, unshaded;
// Cada partícula se escribe una vez al nacer; la tarjeta gráfica calcula el resto.
// Eje X = velocidad, eje Y = (nacimiento, duración), origen = punto de salida.
// Datos propios = (tamaño, crecimiento, giro, dibujo).
uniform float ahora;

void vertex() {
	vec2 v = MODEL_MATRIX[0].xy;
	vec2 tiempo = MODEL_MATRIX[1].xy;
	vec2 p = MODEL_MATRIX[3].xy;
	float t = max(ahora - tiempo.x, 0.0);
	float k = tiempo.y > 0.0 ? t / tiempo.y : 1.0;
	int dibujo = int(INSTANCE_CUSTOM.a + 0.5);
	float roce = dibujo == 4 ? 1.6 : (dibujo >= 5 ? 5.0 : 3.0);
	float gasto = exp(-roce * t);
	float lado = k >= 1.0 ? 0.0 : INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.g * t;
	float giro = INSTANCE_CUSTOM.b;
	vec2 q = VERTEX * lado;
	float opaco = min(1.0, (1.0 - k) * 1.6);
	if (dibujo == 4) {
		giro = atan(v.y, v.x);
		q = VERTEX * vec2(lado * (1.0 + length(v) * gasto * 0.0016), lado * 0.34);
	} else if (dibujo == 5 || dibujo == 6) {
		giro += length(v) * (1.0 - gasto) * 0.05;
		opaco = min(1.0, (1.0 - k) * 8.0);
	}
	float c = cos(giro);
	float s = sin(giro);
	VERTEX = p + v * (1.0 - gasto) / roce + vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	UV = (UV + vec2(float(dibujo % 4), float(dibujo / 4))) / vec2(4.0, 2.0);
	COLOR.a *= opaco;
}
