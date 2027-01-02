shader_type canvas_item;
render_mode blend_add, unshaded;
// Brasa verde de los Huecos: las cuencas al escuchar; boca y costillas al atacar.
// Se ve a través de la niebla, pero no a través de los muros.
uniform sampler2D vision : filter_linear;
uniform float tiempo;
uniform vec2 vehiculos[4];
// Dentro del banco de una grieta las cuencas casi no se ven.
uniform vec4 bocas[4];
varying float fuerza;
varying float nucleo;

// Dónde está la cabeza en los cuadros que la mueven: cuánto se corre y cuánto se ladea.
// En pantalla la hoja sale volteada de arriba abajo: el signo va al revés que en el dibujo.
vec3 cabeza(float cuadro) {
	if (cuadro < 15.5) { return vec3(0.0); }
	if (cuadro < 16.5) { return vec3(-3.2, 1.2, 0.0); }
	if (cuadro < 17.5) { return vec3(0.0); }
	if (cuadro < 18.5) { return vec3(2.0, -1.2, -0.30); }
	if (cuadro < 19.5) { return vec3(0.0); }
	return vec3(-1.8, -1.5, -0.50);
}

void vertex() {
	if (COLOR.b < 0.5) {
		vec3 va = cabeza(floor(INSTANCE_CUSTOM.r + 0.5));
		vec2 centro = vec2(23.0, 0.0);
		vec2 brazo = VERTEX - centro;
		VERTEX = centro + va.xy + vec2(brazo.x * cos(va.z) - brazo.y * sin(va.z), brazo.x * sin(va.z) + brazo.y * cos(va.z));
	}
	float brasa = INSTANCE_CUSTOM.b;
	float titila = 0.88 + 0.12 * sin(tiempo * 5.0 + INSTANCE_CUSTOM.a * 7.0);
	float ataque = smoothstep(0.62, 1.0, brasa);
	fuerza = (COLOR.r * (0.11 * smoothstep(0.02, 0.5, brasa) + 0.69 * ataque) + COLOR.g * ataque * 0.16 + COLOR.b * ataque * 0.07) * titila;
	// Las que ya están bajo el casco no brillan a través de él.
	vec2 aqui = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	for (int i = 0; i < 4; i++) {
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
