shader_type canvas_item;
render_mode blend_add, unshaded;
// Brasa verde de los Huecos: las cuencas al escuchar; boca y costillas al atacar.
// Se ve a través de la niebla, pero no a través de los muros.
uniform sampler2D vision : filter_linear;
uniform float tiempo;
uniform vec2 vehiculos[3];
// Dentro del banco de una grieta las cuencas casi no se ven.
uniform vec4 bocas[4];
varying float fuerza;
varying float nucleo;

void vertex() {
	float brasa = INSTANCE_CUSTOM.b;
	float titila = 0.88 + 0.12 * sin(tiempo * 5.0 + INSTANCE_CUSTOM.a * 7.0);
	float ataque = smoothstep(0.62, 1.0, brasa);
	fuerza = (COLOR.r * 0.60 * smoothstep(0.02, 0.5, brasa) + COLOR.g * ataque * 0.16 + COLOR.b * ataque * 0.07) * titila;
	// Las que ya están bajo el casco no brillan a través de él.
	vec2 aqui = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	for (int i = 0; i < 3; i++) {
		fuerza *= smoothstep(48.0, 78.0, distance(aqui, vehiculos[i]));
	}
	for (int i = 0; i < 4; i++) {
		if (bocas[i].w > 0.01) {
			fuerza *= 1.0 - 0.80 * bocas[i].w * (1.0 - smoothstep(0.30, 0.85, distance(aqui, bocas[i].xy) / bocas[i].z));
		}
	}
	nucleo = COLOR.r;
	if (fuerza < 0.01) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	float a = texture(TEXTURE, UV).a * fuerza * smoothstep(0.30, 0.75, texture(vision, SCREEN_UV).g);
	float centro = smoothstep(0.55, 0.95, texture(TEXTURE, UV).a) * nucleo;
	COLOR = vec4(mix(vec3(0.30, 0.80, 0.05), vec3(0.66, 0.95, 0.32), centro), a);
}
