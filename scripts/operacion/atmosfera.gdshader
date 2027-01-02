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
// La escuadra; los que faltan están muy lejos.
uniform vec2 vehiculos[4];
// Cuánta niebla hay ahora: sube antes de cada oleada.
uniform float espesor = 1.0;
uniform float brillo = 1.0;
// Bocas que echan neblina: lugar, alcance y fuerza de cada una.
uniform vec4 bocas[4];
// Ondas del estallido: lugar, radio del frente y fuerza. Y grietas a punto de reventar.
uniform vec4 pulsos[4];
uniform vec4 tragos[2];
// Donde ya se cerró una grieta: lugar, radio y cuánto se aclaró.
uniform vec4 despejes[4];
// Pleno día al este del muro de niebla que avanza.
uniform float dia = 0.0;
uniform float muro = -1000000.0;

float latido(float t) {
	float f = mod(t, 1.7);
	return clamp(exp(-pow((f - 0.16) / 0.10, 2.0)) + 0.62 * exp(-pow((f - 0.48) / 0.13, 2.0)), 0.0, 1.0);
}

void fragment() {
	vec2 mundo = camara + (UV - 0.5) * pantalla / zoom;
	// Cada latido dobla la luz: una onda sale de la boca y arrastra la imagen consigo.
	vec2 dobla = vec2(0.0);
	float golpe[4];
	for (int i = 0; i < 4; i++) {
		vec4 b = bocas[i];
		golpe[i] = 0.0;
		if (b.w > 0.01) {
			float fase = mod(tiempo + b.x * 0.01, 1.7);
			golpe[i] = latido(tiempo + b.x * 0.01) * b.w;
			vec2 q = mundo - b.xy;
			float r = length(q) / b.z;
			if (r < 1.1) {
				vec2 radial = q / max(length(q), 1.0);
				float onda = exp(-pow((r - 0.08 - fase * 0.80) / 0.085, 2.0)) * max(0.0, 1.0 - fase * 0.85);
				float lente = exp(-pow((r - 0.20) / 0.11, 2.0));
				dobla -= radial * b.z * b.w * (0.072 * onda + (0.020 + 0.050 * golpe[i]) * lente);
				dobla += vec2(-radial.y, radial.x) * b.z * b.w * (0.030 + 0.045 * golpe[i]) * lente;
			}
		}
	}
	// El estallido no pinta nada: aprieta el espacio en el frente, lo estira detrás y deja
	// todo temblando un momento.
	float filo = 0.0;
	vec2 parte = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 p = pulsos[i];
		if (p.w > 0.01) {
			vec2 q = mundo - p.xy;
			float d = max(length(q), 1.0);
			vec2 radial = q / d;
			float ancho = 170.0 + 0.10 * p.z;
			float x = (d - p.z) / ancho;
			float frente = exp(-x * x);
			float detras = exp(-pow((d - p.z * 0.74) / (ancho * 1.5), 2.0));
			float dentro = smoothstep(p.z, p.z * 0.35, d) * exp(-p.z / 900.0);
			dobla += radial * p.w * (-190.0 * frente + 105.0 * detras + 46.0 * dentro * sin(d * 0.022 - tiempo * 17.0));
			parte += radial * p.w * frente * 8.0;
			filo = max(filo, frente * p.w);
		}
	}
	for (int i = 0; i < 2; i++) {
		vec4 p = tragos[i];
		if (p.w > 0.01) {
			// Traga: todo se encoge y gira hacia la boca, a tirones cada vez más rápidos.
			vec2 q = mundo - p.xy;
			float r = length(q) / p.z;
			if (r < 1.6) {
				vec2 radial = q / max(length(q), 1.0);
				float k = p.w * p.w * (0.85 + 0.15 * sin(tiempo * 38.0));
				float falda = r * exp(-r * r * 2.2) * 2.3;
				float corre = fract(1.0 - tiempo * (1.2 + p.w * 1.6));
				float aro = exp(-pow((r - corre * 1.25) / 0.10, 2.0)) * corre * p.w;
				dobla += radial * p.z * (0.42 * k * falda + 0.085 * aro);
				dobla += vec2(-radial.y, radial.x) * p.z * 0.26 * k * falda;
				filo = max(filo, aro * 0.55);
			}
		}
	}
	vec2 uv = clamp(UV + dobla * zoom / pantalla, vec2(0.001), vec2(0.999));
	vec3 base = texture(escena, uv).rgb;
	if (filo > 0.03) {
		// En el frente la luz se separa como en el borde de un cristal grueso.
		vec2 corre = parte * zoom / pantalla;
		base.r = texture(escena, clamp(uv + corre, vec2(0.001), vec2(0.999))).r;
		base.b = texture(escena, clamp(uv - corre, vec2(0.001), vec2(0.999))).b;
	}
	vec3 l = texture(luz, uv).rgb * 3.4 + vec3(0.52, 0.56, 0.57) * filo;
	// Dos luces juntas no hacen de día: la suma se aplana y conserva su color.
	l /= 1.0 + 0.40 * max(l.r, max(l.g, l.b));
	// Donde se juntan muchas luces el rojo llega antes al tope: se evita que vire a verde, sin
	// bajar tanto los otros dos que el haz propio parezca rojo.
	float lleno = smoothstep(1.2, 1.44, l.r);
	l.gb = mix(l.gb, min(l.gb, l.r * vec2(0.97, 0.88)), lleno);
	float ve = max(smoothstep(0.0, 0.95, texture(vision, UV).r), min(0.85, filo * 1.1));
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
	float cerca = min(distance(mundo, vehiculos[0]), min(distance(mundo, vehiculos[1]), min(distance(mundo, vehiculos[2]), distance(mundo, vehiculos[3]))));
	float lejos = smoothstep(150.0, 620.0, cerca);
	float claro = 0.0;
	for (int i = 0; i < 4; i++) {
		if (despejes[i].z > 1.0) {
			claro = max(claro, despejes[i].w * (1.0 - smoothstep(0.55, 1.0, distance(mundo, despejes[i].xy) / despejes[i].z + 0.25 * (0.5 - n))));
		}
	}
	// Cerrada de punta a punta y siempre en movimiento: sin luz no se distingue nada.
	float densa = espesor * (0.66 + 0.36 * jirones + 0.22 * bancos) * mix(0.42, 1.0, lejos);
	densa = clamp(densa * (1.0 - m.g * 0.72) * (1.0 - 0.75 * claro), 0.0, 0.97);
	// Solo la luz la abre: el haz de un faro, un fuego, una lámpara. Y aun ahí pasan jirones.
	densa *= 1.0 - 0.80 * smoothstep(0.05, 0.42, dot(l, vec3(0.33))) * (1.0 - 0.42 * jirones);
	// La luz se queda en la niebla: el haz del reflector se ve como un cuerpo.
	vec3 aire = vec3(0.56, 0.62, 0.64) * ((0.10 + 0.17 * jirones + 0.10 * bancos) * vec3(0.86, 1.0, 1.04) * (ambiente.r / 0.09) + min(l, vec3(1.1)) * 0.55);
	// Cerca de la grieta la niebla se aparta: el verde no se lava en blanco.
	float brecha = smoothstep(0.25, 0.9, l.g - l.r * 1.4) * smoothstep(0.35, 0.65, 1.0 - l.r / max(l.g, 0.01));
	densa *= 1.0 - 0.6 * brecha;
	// Sobre la garganta la bruma común cede el sitio a la que sale de dentro.
	float garganta = 0.0;
	for (int i = 0; i < 4; i++) {
		if (bocas[i].z > 500.0) {
			garganta = max(garganta, 1.0 - smoothstep(0.12, 0.27, distance(mundo, bocas[i].xy) / bocas[i].z));
		}
	}
	densa *= 1.0 - 0.88 * garganta;
	vivo = mix(vivo, aire, densa);
	// La neblina brota de la boca y se arrastra hacia fuera: lo que nace dentro no se
	// distingue hasta que la cruza. Desde el fondo, cada latido la enciende.
	float banco = 0.0;
	float hondo = 0.0;
	float brasa = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 b = bocas[i];
		if (b.w > 0.01) {
			vec2 q = (mundo - b.xy) / b.z;
			float r = length(q);
			if (r < 1.0) {
				// El ruido se ensancha desde el centro en dos fases que se relevan: parece brotar.
				float f1 = fract(tiempo * 0.21);
				float f2 = fract(tiempo * 0.21 + 0.5);
				vec2 semilla = b.xy * 0.0007;
				float a = texture(ruido, semilla + q * mix(1.35, 0.42, f1)).r;
				float c = texture(ruido, semilla.yx + 0.37 + q * mix(1.35, 0.42, f2)).r;
				float nube = mix(a, c, abs(f1 * 2.0 - 1.0));
				float fina = mix(texture(ruido, semilla + 0.61 + q * mix(3.4, 1.3, f1)).r, texture(ruido, semilla + 0.13 + q * mix(3.4, 1.3, f2)).r, abs(f1 * 2.0 - 1.0));
				float cuerpo = smoothstep(0.30, 0.66, nube * 0.72 + fina * 0.28);
				float borde = 1.0 - smoothstep(0.40, 1.0, r + (0.5 - nube) * 0.80);
				// Justo en la boca quedan claros por los que se adivina el fondo.
				float denso = mix(0.12 + 0.66 * cuerpo, 0.62 + 0.42 * cuerpo, smoothstep(0.12, 0.34, r));
				// El destello atraviesa la neblina: por un instante se ve la boca entera.
				denso *= 1.0 - 0.50 * golpe[i] * exp(-r * r * 14.0);
				banco = max(banco, b.w * borde * denso);
				hondo = max(hondo, b.w * (1.0 - smoothstep(0.0, 0.55, r)));
				brasa = max(brasa, b.w * exp(-r * r * 26.0) * (0.12 + 0.42 * golpe[i]) * (0.15 + 1.05 * cuerpo) + golpe[i] * exp(-r * 4.2) * 0.34 * cuerpo);
			}
		}
	}
	// El tanque y las explosiones abren un hueco en el banco, pero no lo borran.
	banco = clamp(banco, 0.0, 0.95) * (1.0 - m.g * 0.50) * mix(0.35, 1.0, smoothstep(110.0, 330.0, cerca));
	vec3 vaho = vec3(0.50, 0.57, 0.54) * (ambiente * 1.35 + min(l, vec3(1.2)) * 0.36) * (0.70 + 0.55 * jirones);
	vivo = mix(vivo, vaho, banco);
	vivo += vec3(0.20, 0.62, 0.05) * brasa;

	// Ya explorado: terreno apagado bajo la niebla. Nunca visto: solo niebla cerrada.
	float gris = dot(base, vec3(0.3, 0.59, 0.11));
	vec3 cerrada = vec3(0.098, 0.114, 0.118) * (0.58 + 0.78 * jirones + 0.50 * bancos);
	vec3 recuerdo = mix(mix(vec3(gris), base, 0.3) * vec3(0.165, 0.190, 0.208), cerrada * 1.25, clamp((0.74 + 0.30 * jirones) * espesor, 0.0, 0.95) * (1.0 - 0.7 * claro));
	vec3 nada = cerrada * (1.0 + 0.5 * hondo);
	vec3 color = mix(mix(nada, recuerdo, visto) + vec3(0.20, 0.62, 0.05) * brasa * 0.45, vivo, ve);

	// La niebla deja pasar resplandores aunque no se vea de dónde vienen.
	color += l * (0.11 + 0.24 * jirones) * (1.0 - ve);
	// Lo que no es luz de lámpara (grieta, neón) tiñe la niebla con su propio color.
	float vivo_color = (max(l.r, max(l.g, l.b)) - min(l.r, min(l.g, l.b))) / max(max(l.r, max(l.g, l.b)), 0.01);
	color += l * smoothstep(0.70, 0.95, vivo_color) * (0.04 + 0.08 * jirones) * (1.0 - garganta);
	color += l * l * 0.028 * (1.0 - garganta);
	if (dia > 0.001) {
		// El muro llega rodando: arriba le da el sol, al pie es de noche.
		float rueda = texture(ruido, mundo / vec2(1500.0, 900.0) + vec2(-tiempo * 0.05, tiempo * 0.012)).r * 0.62
			+ texture(ruido, mundo / 420.0 + vec2(-tiempo * 0.09, -tiempo * 0.02)).r * 0.38;
		float fuera = mundo.x - muro + (rueda - 0.5) * 1500.0;
		float sol = smoothstep(0.0, 260.0, fuera) * dia;
		vec3 abierto = base * vec3(1.16, 1.08, 0.94) + base * l * 0.25;
		// Sombra que el muro echa por delante.
		abierto *= mix(0.45, 1.0, smoothstep(150.0, 1500.0, fuera));
		vec3 cresta = vec3(0.42, 0.40, 0.36) * (0.45 + 0.9 * rueda) * smoothstep(-900.0, 60.0, fuera);
		color = mix(mix(color, max(color, cresta), dia), abierto, sol);
	}
	if (agua > 0.5 && dia < 0.5) {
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
	// El contraste va sobre el brillo, no canal por canal: así lo cálido no vira a rojo al oscurecer.
	float fuerte = clamp(max(color.r, max(color.g, color.b)), 0.0, 1.0);
	color *= mix(1.0, fuerte * (3.0 - 2.0 * fuerte), 0.35);
	vec2 c = UV - 0.5;
	color *= 1.0 - dot(c, c) * 0.55;
	color += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.012;
	COLOR = vec4(color, 1.0);
}
