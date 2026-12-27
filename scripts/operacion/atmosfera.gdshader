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
uniform vec3 ambiente = vec3(0.34, 0.385, 0.405);
uniform float agua = 1.0;
uniform float tiempo;

void fragment() {
	vec2 mundo = camara + (UV - 0.5) * pantalla / zoom;
	vec3 base = texture(escena, UV).rgb;
	vec3 l = texture(luz, UV).rgb * 3.4;
	// Donde se juntan muchas luces el rojo llega antes al tope: se evita que vire a verde.
	float lleno = smoothstep(2.5, 3.35, l.r);
	l.gb = mix(l.gb, min(l.gb, l.r * vec2(0.78, 0.56)), lleno);
	float brillo = dot(l, vec3(0.35, 0.45, 0.2));
	float ve = smoothstep(0.0, 0.95, texture(vision, UV).r);
	vec3 m = texture(memoria, (mundo - zona_origen) / zona_tamano).rgb;
	float visto = smoothstep(0.10, 0.80, m.r);

	float n = texture(ruido, mundo / 1500.0 + vec2(tiempo * 0.012, tiempo * 0.005)).r * 0.6
		+ texture(ruido, mundo / 560.0 - vec2(tiempo * 0.022, tiempo * 0.004)).r * 0.4;
	float jirones = smoothstep(0.30, 0.78, n);

	// A la vista: el mundo con su luz y la bruma por delante.
	vec3 vivo = base * (ambiente + l);
	float densa = (0.10 + 0.52 * jirones) * (1.0 - m.g * 0.90) * mix(1.0, 0.50, clamp(brillo, 0.0, 1.0));
	vec3 aire = vec3(0.60, 0.67, 0.68) * (ambiente * 0.85 + l * 0.52);
	vivo = mix(vivo, aire, densa);

	// Ya explorado: terreno apagado y frío. Nunca visto: negro azulado.
	float gris = dot(base, vec3(0.3, 0.59, 0.11));
	vec3 recuerdo = mix(vec3(gris), base, 0.3) * vec3(0.34, 0.40, 0.45) + vec3(0.030, 0.040, 0.047) * (0.3 + jirones);
	vec3 nada = vec3(0.016, 0.023, 0.028) * (0.5 + 1.1 * jirones);
	vec3 color = mix(mix(nada, recuerdo, visto), vivo, ve);

	// La niebla deja pasar resplandores aunque no se vea de dónde vienen.
	color += l * (0.055 + 0.10 * jirones) * (1.0 - ve);
	color += l * l * 0.028;
	if (agua > 0.5) {
		float gota = texture(lluvia, mundo / 620.0 + vec2(tiempo * 0.45, -tiempo * 2.3)).r;
		color += (l * 0.16 + ambiente * 0.10) * gota * ve;
	}
	// Corrección común: menos color, algo de contraste, bordes caídos y grano contra las bandas.
	float luma = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(luma), color, 0.90);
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
