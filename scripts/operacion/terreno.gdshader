shader_type canvas_item;
// Terreno de un mapa con relieve: arena, lago seco y roca, con la luz del relieve ya calculada.
uniform sampler2D monte : repeat_enable, filter_linear_mipmap;
uniform sampler2D lago : repeat_enable, filter_linear_mipmap;
// R: luz del relieve · G: cuánta roca · B: lago seco.
uniform sampler2D relieve : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec2 tamano;
uniform float lado_monte = 1504.0;
uniform float lado_lago = 1128.0;
varying vec2 mundo;

void vertex() {
	mundo = VERTEX;
}

void fragment() {
	vec3 r = texture(relieve, mundo / tamano).rgb;
	vec3 arena = COLOR.rgb;
	// Cada textura solo se lee donde se va a ver: el suelo llena la pantalla y era lo más caro.
	vec2 dx = dFdx(mundo);
	vec2 dy = dFdy(mundo);
	// Dos copias giradas de la misma arena: no se nota la repetición.
	float zona = smoothstep(0.45, 0.57, texture(ruido, mundo / 1900.0 + 0.13).r);
	vec2 ux = dFdx(UV) * 0.83;
	vec2 uy = dFdy(UV) * 0.83;
	if (zona > 0.01 && r.b < 0.99) {
		arena = mix(arena, textureGrad(TEXTURE, vec2(UV.y, -UV.x) * 0.83 + 0.37, vec2(ux.y, -ux.x), vec2(uy.y, -uy.x)).rgb, zona);
	}
	if (r.b > 0.01) {
		arena = mix(arena, textureGrad(lago, mundo / lado_lago, dx / lado_lago, dy / lado_lago).rgb * 1.04, r.b);
	}
	vec3 c = arena;
	if (r.g > 0.05) {
		vec3 roca = mix(textureGrad(monte, mundo / lado_monte, dx / lado_monte, dy / lado_monte).rgb, arena * vec3(0.64, 0.59, 0.56), 0.45);
		c = mix(arena, roca, smoothstep(0.05, 0.6, r.g));
	}
	// Dentro del macizo la luz cae: se lee como pared, no como otro suelo.
	c *= r.r * 1.5 * mix(1.0, 0.72, smoothstep(0.5, 1.0, r.g));
	COLOR = vec4(c * (0.84 + 0.32 * texture(ruido, mundo / 2300.0 + 0.61).r), 1.0);
}
