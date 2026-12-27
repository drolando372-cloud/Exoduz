shader_type canvas_item;
render_mode blend_add, unshaded;
// Brasa verde de los Huecos: las cuencas al escuchar; boca y costillas al atacar.
// Se ve a través de la niebla, pero no a través de los muros.
uniform sampler2D vision : filter_linear;
uniform float tiempo;
uniform vec2 tanque;
varying float fuerza;
varying float nucleo;

void vertex() {
	float brasa = INSTANCE_CUSTOM.b;
	float titila = 0.88 + 0.12 * sin(tiempo * 5.0 + INSTANCE_CUSTOM.a * 7.0);
	float ataque = smoothstep(0.62, 1.0, brasa);
	fuerza = (COLOR.r * smoothstep(0.02, 0.5, brasa) + COLOR.g * ataque * 0.30 + COLOR.b * ataque * 0.14) * titila;
	// Las que ya están bajo el casco no brillan a través de él.
	fuerza *= smoothstep(48.0, 78.0, distance((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy, tanque));
	nucleo = COLOR.r;
	if (fuerza < 0.01) {
		VERTEX = vec2(0.0);
	}
}

void fragment() {
	float a = texture(TEXTURE, UV).a * fuerza * smoothstep(0.30, 0.75, texture(vision, SCREEN_UV).g);
	float centro = smoothstep(0.55, 0.95, texture(TEXTURE, UV).a) * nucleo;
	COLOR = vec4(mix(vec3(0.40, 0.95, 0.08), vec3(0.86, 1.0, 0.55), centro), a);
}
