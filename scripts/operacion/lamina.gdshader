shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix, unshaded;
// Dibujos de explosión: cada uno espera su turno, se abre de golpe y se deshace.
// Se escribe una vez al nacer, igual que las partículas.
// Eje X = velocidad, eje Y = (nacimiento, duración), origen = punto de salida.
// Datos propios = (medio lado, cuánto crece, giro, dibujo).
uniform float ahora;
const vec2 REJA = vec2(4.0, 5.0);

void vertex() {
	vec2 v = MODEL_MATRIX[0].xy;
	vec2 tiempo = MODEL_MATRIX[1].xy;
	float t = ahora - tiempo.x;
	float k = clamp(t / max(tiempo.y, 0.001), 0.0, 1.0);
	float frena = 1.0 - exp(-5.0 * max(t, 0.0));
	float lado = t < 0.0 || k >= 1.0 ? 0.0 : INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.g * frena;
	float c = cos(INSTANCE_CUSTOM.b);
	float s = sin(INSTANCE_CUSTOM.b);
	vec2 q = VERTEX * lado;
	VERTEX = MODEL_MATRIX[3].xy + v * frena / 5.0 + vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	float dibujo = floor(INSTANCE_CUSTOM.a + 0.5);
	// Un pelo hacia dentro: la casilla vecina no debe asomar.
	UV = (mix(vec2(0.008), vec2(0.992), UV) + vec2(mod(dibujo, REJA.x), floor(dibujo / REJA.x))) / REJA;
	COLOR.a *= smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(0.45, 1.0, k));
}
