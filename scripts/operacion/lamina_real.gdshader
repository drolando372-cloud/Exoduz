shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix, unshaded;
// Igual que lamina.gdshader, con la hoja de cuatro por cuatro y un apagado más suave.
// Eje X = velocidad, eje Y = (nacimiento, duración), origen = punto de salida.
// Datos propios = (medio lado, cuánto crece, giro, dibujo).
uniform float ahora;
uniform sampler2D ruido : repeat_enable, filter_linear;
varying flat vec3 dato;
varying vec2 local;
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
	dato = vec3(dibujo, k, fract(INSTANCE_CUSTOM.b * 3.7 + MODEL_MATRIX[3].x * 0.0031));
	local = UV * 2.0 - 1.0;
	UV = (mix(vec2(0.006), vec2(0.994), UV) + vec2(mod(dibujo, REJA.x), floor(dibujo / REJA.x))) / REJA;
	COLOR.a *= smoothstep(0.0, mix(0.04, 0.09, humo), k) * (1.0 - smoothstep(mix(0.45, 0.22, humo), 1.0, k));
}

// La onda de polvo: un rodillo que corre pegado al suelo, se rompe en volutas y se deshace.
// Todo el ruido va en el plano, nunca en ángulo: así no salen rayos ni pétalos.
void fragment() {
	if (dato.x > 12.5 && dato.x < 13.5) {
		float s = dato.z;
		float k = dato.y;
		float r = length(local);
		vec2 afuera = local / max(r, 0.001);
		vec2 corre = local * 0.34 - afuera * k * 0.07;
		float a = texture(ruido, corre + s).r;
		float b = texture(ruido, local * 0.95 + s * 3.1 + a * 0.16).r;
		float c = texture(ruido, local * 2.3 - s * 5.3 + b * 0.10).r;
		float bulto = (a - 0.5) * 0.42 + (b - 0.5) * 0.22;
		float x = r - 0.70 - bulto;
		// Frente redondo y seco por fuera, falda larga por dentro.
		float banda = x > 0.0 ? exp(-x * x / 0.012) : exp(-x * x / mix(0.035, 0.13, k));
		float roto = smoothstep(0.16, 0.78, b * 0.62 + c * 0.38 + banda * 0.34 - k * 0.20);
		float alfa = banda * roto * smoothstep(1.0, 0.86, r);
		// Abombado: el lomo recibe el sol y la base queda en sombra.
		float lomo = clamp(0.70 + (b - 0.5) * 0.95 + (c - 0.5) * 0.50 - x * 0.9 - afuera.x * 0.10 - afuera.y * 0.12, 0.35, 1.22);
		COLOR = vec4(COLOR.rgb * lomo, COLOR.a * alfa);
	} else {
		COLOR *= texture(TEXTURE, UV);
	}
}
