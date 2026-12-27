shader_type canvas_item;
render_mode unshaded;
// Une el mundo, la luz, lo que se ve y lo que se recuerda en una sola imagen.
uniform sampler2D escena : filter_linear;
uniform sampler2D luz : filter_linear;
uniform sampler2D vision : filter_linear;
uniform sampler2D memoria : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform sampler2D lluvia : repeat_enable, filter_linear;
uniform vec2 pantalla = vec2(1280.0, 720.0);
uniform vec2 camara;
uniform float zoom = 0.7;
uniform vec2 zona_origen;
uniform vec2 zona_tamano = vec2(1.0);
uniform vec3 ambiente = vec3(0.235, 0.262, 0.270);
uniform float agua = 1.0;
uniform float tiempo;
uniform vec2 tanque;
// Cuánta niebla hay ahora: sube antes de cada oleada.
uniform float espesor = 1.0;
uniform float brillo = 1.0;
// Bocas que echan neblina: lugar, alcance y fuerza de cada una.
uniform vec4 bocas[4];

void fragment() {
	vec2 mundo = camara + (UV - 0.5) * pantalla / zoom;
	vec3 base = texture(escena, UV).rgb;
	vec3 l = texture(luz, UV).rgb * 3.4;
	// Donde se juntan muchas luces el rojo llega antes al tope: se evita que vire a verde.
	float lleno = smoothstep(2.5, 3.35, l.r);
	l.gb = mix(l.gb, min(l.gb, l.r * vec2(0.78, 0.56)), lleno);
	float ve = smoothstep(0.0, 0.95, texture(vision, UV).r);
	vec3 m = texture(memoria, (mundo - zona_origen) / zona_tamano).rgb;
	float visto = smoothstep(0.10, 0.80, m.r);

	// Bancos grandes que cruzan despacio y jirones finos por encima, con algo de paralaje.
	vec2 alto = mundo + camara * 0.16;
	float bancos = smoothstep(0.40, 0.72, texture(ruido, mundo / 3100.0 + vec2(tiempo * 0.0065, tiempo * 0.0022)).r);
	float n = texture(ruido, alto / 1250.0 + vec2(tiempo * 0.016, tiempo * 0.006)).r * 0.58
		+ texture(ruido, alto / 430.0 - vec2(tiempo * 0.026, tiempo * 0.005)).r * 0.42;
	float jirones = smoothstep(0.30, 0.74, n);

	// A la vista: el mundo con su luz y la bruma por delante.
	vec3 vivo = base * (ambiente + l);
	float lejos = smoothstep(190.0, 820.0, distance(mundo, tanque));
	float densa = espesor * (0.10 + 0.46 * jirones + 0.56 * bancos * (0.40 + 0.60 * jirones)) * mix(0.40, 1.0, lejos);
	densa = clamp(densa * (1.0 - m.g * 0.88), 0.0, 0.80);
	// La luz se queda en la niebla: el haz del reflector se ve como un cuerpo.
	vec3 aire = vec3(0.60, 0.66, 0.67) * (ambiente * 1.55 + min(l, vec3(1.7)) * 0.86);
	// Cerca de la grieta la niebla se aparta: el verde no se lava en blanco.
	float brecha = smoothstep(0.25, 0.9, l.g - l.r * 1.4) * smoothstep(0.35, 0.65, 1.0 - l.r / max(l.g, 0.01));
	densa *= 1.0 - 0.6 * brecha;
	// Sobre la garganta no hay bruma: ese negro es lo único sin neblina.
	float garganta = 0.0;
	for (int i = 0; i < 4; i++) {
		if (bocas[i].z > 500.0) {
			garganta = max(garganta, 1.0 - smoothstep(0.12, 0.27, distance(mundo, bocas[i].xy) / bocas[i].z));
		}
	}
	densa *= 1.0 - 0.88 * garganta;
	vivo = mix(vivo, aire, densa);
	// De cada grieta sale un banco espeso que se arrastra hacia fuera: lo que nace
	// dentro no se distingue hasta que lo cruza.
	float banco = 0.0;
	float hondo = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 b = bocas[i];
		if (b.w > 0.01) {
			vec2 q = (mundo - b.xy) / b.z;
			float r = length(q);
			if (r < 1.0) {
				vec2 radial = q / max(r, 0.04);
				// El ruido viaja desde el centro hacia el borde en dos fases que se relevan.
				float f1 = fract(tiempo * 0.10);
				float f2 = fract(tiempo * 0.10 + 0.5);
				float a = texture(ruido, b.xy * 0.0007 + q * 0.85 - radial * f1 * 0.34).r;
				float c = texture(ruido, b.yx * 0.0009 + q * 0.85 - radial * f2 * 0.34).r;
				float nube = mix(a, c, abs(f1 * 2.0 - 1.0));
				float borde = 1.0 - smoothstep(0.42, 1.0, r + (0.5 - nube) * 0.75);
				// Ojo de tormenta: la boca queda despejada y late; el muro de neblina la rodea.
				float anillo = mix(0.10, 1.0, smoothstep(0.15, 0.33, r + (nube - 0.5) * 0.16));
				banco = max(banco, b.w * borde * anillo * (0.42 + 0.85 * smoothstep(0.25, 0.70, nube)));
				hondo = max(hondo, b.w * (1.0 - smoothstep(0.0, 0.55, r)));
			}
		}
	}
	// El tanque y las explosiones abren un hueco en el banco, pero no lo borran.
	banco = clamp(banco, 0.0, 0.95) * (1.0 - m.g * 0.55) * mix(0.35, 1.0, smoothstep(110.0, 330.0, distance(mundo, tanque)));
	vec3 vaho = vec3(0.50, 0.57, 0.54) * (ambiente * 1.35 + min(l, vec3(1.2)) * 0.40) * (0.70 + 0.55 * jirones);
	vivo = mix(vivo, vaho, banco);

	// Ya explorado: terreno apagado bajo la niebla. Nunca visto: solo niebla cerrada.
	float gris = dot(base, vec3(0.3, 0.59, 0.11));
	vec3 cerrada = vec3(0.115, 0.134, 0.140) * (0.28 + 1.05 * jirones + 0.75 * bancos);
	vec3 recuerdo = mix(mix(vec3(gris), base, 0.3) * vec3(0.24, 0.275, 0.30), cerrada * 1.25, clamp((0.30 + 0.45 * jirones * bancos) * espesor, 0.0, 0.8));
	vec3 nada = cerrada * (1.0 + 0.5 * hondo);
	vec3 color = mix(mix(nada, recuerdo, visto), vivo, ve);

	// La niebla deja pasar resplandores aunque no se vea de dónde vienen.
	color += l * (0.07 + 0.17 * jirones) * (1.0 - ve);
	// Lo que no es luz de lámpara (grieta, neón) tiñe la niebla con su propio color.
	float vivo_color = (max(l.r, max(l.g, l.b)) - min(l.r, min(l.g, l.b))) / max(max(l.r, max(l.g, l.b)), 0.01);
	color += l * smoothstep(0.70, 0.95, vivo_color) * (0.04 + 0.08 * jirones) * (1.0 - garganta);
	color += l * l * 0.028 * (1.0 - garganta);
	if (agua > 0.5) {
		float gota = texture(lluvia, mundo / 620.0 + vec2(tiempo * 0.45, -tiempo * 2.3)).r;
		color += (l * 0.16 + ambiente * 0.10) * gota * ve;
	}
	// Corrección común: menos color, algo de contraste, bordes caídos y grano contra las bandas.
	float luma = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(luma), color, 0.90) * brillo;
	// Hombro suave: el fuego conserva su color en vez de quemarse en blanco.
	float tope = max(max(color.r, color.g), max(color.b, 0.001));
	float nuevo = min(tope, 0.55) + 0.45 * (1.0 - exp(-max(tope - 0.55, 0.0) / 0.70));
	vec3 tono = color * (nuevo / tope);
	color = mix(tono, vec3(nuevo), clamp((tope - 1.6) * 0.16, 0.0, 0.55));
	color = mix(color, color * color * (3.0 - 2.0 * color), 0.35);
	vec2 c = UV - 0.5;
	color *= 1.0 - dot(c, c) * 0.55;
	color += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.012;
	COLOR = vec4(color, 1.0);
}
