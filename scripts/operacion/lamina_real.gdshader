shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix, unshaded;
// Igual que lamina.gdshader, con la hoja de cuatro por cuatro y un apagado más suave.
// Eje X = velocidad, eje Y = (nacimiento, duración), origen = punto de salida.
// Datos propios = (medio lado, cuánto crece, giro, dibujo).
uniform float ahora;
const vec2 REJA = vec2(4.0, 4.0);

void vertex() {
	vec2 v = MODEL_MATRIX[0].xy;
	vec2 tiempo = MODEL_MATRIX[1].xy;
	float t = ahora - tiempo.x;
	float k = clamp(t / max(tiempo.y, 0.001), 0.0, 1.0);
	float dibujo = floor(INSTANCE_CUSTOM.a + 0.5);
	// El humo sigue abriéndose y se lo lleva el viento; lo demás se clava.
	float humo = dibujo < 3.5 ? 1.0 : 0.0;
	float frena = 1.0 - exp(-mix(5.5, 2.2, humo) * max(t, 0.0));
	float lado = t < 0.0 || k >= 1.0 ? 0.0 : INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.g * frena;
	float giro = INSTANCE_CUSTOM.b + humo * t * 0.16 * (fract(INSTANCE_CUSTOM.b * 7.0) - 0.5);
	float c = cos(giro);
	float s = sin(giro);
	vec2 q = VERTEX * lado;
	vec2 viento = humo * vec2(20.0, -9.0) * t * t * 0.7;
	VERTEX = MODEL_MATRIX[3].xy + v * frena / mix(5.5, 2.2, humo) + viento + vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	UV = (mix(vec2(0.006), vec2(0.994), UV) + vec2(mod(dibujo, REJA.x), floor(dibujo / REJA.x))) / REJA;
	COLOR.a *= smoothstep(0.0, mix(0.04, 0.09, humo), k) * (1.0 - smoothstep(mix(0.45, 0.22, humo), 1.0, k));
}
