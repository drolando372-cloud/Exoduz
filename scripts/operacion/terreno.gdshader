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
	// Dos copias giradas de la misma arena: no se nota la repetición.
	float zona = smoothstep(0.45, 0.57, texture(ruido, mundo / 1900.0 + 0.13).r);
	arena = mix(arena, texture(TEXTURE, vec2(UV.y, -UV.x) * 0.83 + 0.37).rgb, zona);
	arena = mix(arena, texture(lago, mundo / lado_lago).rgb * 1.04, r.b);
	vec3 roca = mix(texture(monte, mundo / lado_monte).rgb, arena * vec3(0.64, 0.59, 0.56), 0.45);
	vec3 c = mix(arena, roca, smoothstep(0.05, 0.6, r.g));
	// Dentro del macizo la luz cae: se lee como pared, no como otro suelo.
	c *= r.r * 1.5 * mix(1.0, 0.72, smoothstep(0.5, 1.0, r.g));
	COLOR = vec4(c * (0.84 + 0.32 * texture(ruido, mundo / 2300.0 + 0.61).r), 1.0);
}
