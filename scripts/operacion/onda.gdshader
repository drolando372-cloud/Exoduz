shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Una grieta que estalla: el suelo revienta y una ola de tierra opaca corre desde la boca.
// Debajo quedan fisuras con un hilo verde y el círculo del daño, negro.
// Color del vértice: r, hasta dónde llega (0 = todavía está cargando); g, radio del daño;
// b, semilla; a, segundos desde el estallido (o cuánto lleva cargado).
// `capa`: 0, sobre el suelo; 1, en la imagen de luz; 2, resplandor a través de la niebla.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform int capa = 0;
const float VUELTA = 6.2831853;
const float RAPIDEZ = 1100.0;
varying vec4 dato;
varying vec2 lugar;

void vertex() {
	dato = vec4(COLOR.r * 3000.0, COLOR.g * 1000.0, COLOR.b, COLOR.a * 8.0);
	lugar = VERTEX;
}

float azar(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Fisuras que salen del centro como radios torcidos. x: la raja; y: su resplandor.
vec2 rajas(float d, float giro, float cuantas, float desde, float hasta, float tuerce) {
	float x = giro * cuantas + tuerce * cuantas / (VUELTA * (d + 120.0));
	float cual = mod(floor(x), cuantas) + cuantas * 3.0 + dato.b * 50.0;
	float suerte = azar(cual);
	float aparte = abs(fract(x) - 0.5 - (suerte - 0.5) * 0.55) / cuantas * VUELTA * d;
	float largo = mix(desde, hasta, 0.18 + 0.82 * azar(cual + 7.0));
	float queda = smoothstep(desde, desde + 60.0, d) * (1.0 - smoothstep(largo * 0.55, largo, d));
	float grueso = mix(3.5, 13.0, queda * (1.0 - d / max(largo, 1.0)));
	return vec2(1.0 - smoothstep(grueso * 0.25, grueso, aparte), exp(-aparte / (grueso * 3.2))) * queda;
}

void fragment() {
	float d = length(lugar);
	bool carga = dato.r < 1.0;
	float paso = carga ? 1.0 : dato.a - d / RAPIDEZ;
	float dano = dato.g;
	if (paso < -0.09 && d > dano * 1.12 || d > max(dato.r, dano * 1.12)) {
		discard;
	}
	vec2 u = lugar / 650.0 + dato.b * 7.0;
	float ancho = texture(ruido, u).r - 0.5;
	float fino = texture(ruido, u * 3.7 + 0.4).r - 0.5;
	float giro = atan(lugar.y, lugar.x) / VUELTA + 0.5;
	// En unidades del mundo: así tuercen igual cerca que lejos.
	float tuerce = ancho * 330.0 + fino * 75.0;
	vec2 raja = rajas(d, giro, 13.0, dano * 0.16, max(dato.r * 0.75, dano), tuerce);
	if (!carga) {
		raja = max(raja, rajas(d, giro, 29.0, dano * 0.8, dato.r * 0.8, tuerce));
		raja = max(raja, rajas(d, giro, 61.0, dano * 2.2, dato.r, tuerce));
	}
	vec3 verde = vec3(0.16, 0.72, 0.03);
	vec3 claro = vec3(0.66, 1.0, 0.36);
	vec3 brilla = vec3(0.0);
	float quemado = 0.0;
	vec4 opaco = vec4(0.0);
	if (carga) {
		// La energía corre por las rajas hacia la boca; el borde marca hasta dónde dolerá.
		float k = dato.a;
		float corre = fract(d / dano * 1.6 + k * k * 5.0 + fino * 0.3);
		float viva = smoothstep(1.02 - k, 1.10 - k * 0.8, 1.0 - d / dano * 0.55) * (0.25 + 0.75 * pow(corre, 4.0));
		brilla = mix(verde, claro, raja.x * corre) * (raja.x * viva + raja.y * viva * 0.35) * (0.35 + 0.65 * k);
		float filo = abs(d + fino * 14.0 - dano);
		brilla += claro * (1.0 - smoothstep(2.0, 9.0, filo)) * (0.30 + 0.45 * k);
		brilla += verde * smoothstep(dano * 0.55, dano, d) * step(d, dano) * 0.10 * k;
		brilla *= 0.55;
	} else {
		float edad = max(paso, 0.0);
		float calor = step(0.0, paso) * exp(-edad / 1.3);
		float queda = 1.0 - smoothstep(dato.r * 0.45, dato.r, d);
		// Las grietas del suelo son negras; solo al fondo queda un hilo verde que se apaga.
		vec3 hilo = mix(verde, claro, calor * 0.35) * smoothstep(0.35, 1.0, raja.x) * calor * 0.60 + verde * raja.y * calor * 0.07;
		float negro = raja.x * step(0.0, paso) * 0.92;
		float dentro = 1.0 - smoothstep(dano * 0.80, dano * 1.02, d + ancho * 190.0 + fino * 90.0);
		float seca = 1.0 - smoothstep(4.5, 7.5, dato.a);
		// Un muro de tierra que rueda hacia fuera, espeso delante y deshilachado detrás.
		// Penachos que salen del centro, y dos muestras giradas: el ruido, derecho, hace columnas.
		vec2 sale = normalize(lugar + 0.01) * dato.a;
		vec2 gira = vec2(lugar.x * 0.62 - lugar.y * 0.78, lugar.x * 0.78 + lugar.y * 0.62);
		vec2 cruza = vec2(-lugar.y, lugar.x);
		float penacho = texture(ruido, vec2(giro * 7.0 + ancho * 0.12, d / 1500.0 - dato.a * 0.45 + dato.b)).r;
		float bulto = mix(texture(ruido, gira / 520.0 - sale * 0.35 + dato.b).r, penacho, smoothstep(120.0, 420.0, d) * 0.70);
		float menudo = texture(ruido, cruza / 610.0 - sale * 0.4).r * 0.40 + texture(ruido, gira.yx / 270.0 - sale * 0.7).r * 0.25;
		menudo += texture(ruido, vec2(giro * 17.0 + ancho * 0.3, d / 640.0 - dato.a * 0.9)).r * 0.35;
		float frente = paso + ancho * 0.10 + (penacho - 0.5) * 0.22 + fino * 0.04;
		float muro = smoothstep(0.0, 0.05, frente) * exp(-max(frente, 0.0) * mix(3.4, 4.8, clamp(d / dato.r, 0.0, 1.0)));
		float polvo = clamp(muro * (0.45 + 2.2 * smoothstep(0.38, 0.60, bulto * 0.5 + menudo * 0.5)), 0.0, 1.0) * (0.25 + 0.75 * queda);
		vec3 tierra = mix(vec3(0.045, 0.042, 0.034), vec3(0.250, 0.230, 0.185), smoothstep(0.38, 0.62, menudo * 0.7 + bulto * 0.3));
		tierra += verde * 0.10 * exp(-d / (dano * 0.9)) * exp(-dato.a * 1.6);
		opaco = vec4(tierra * polvo, polvo) * 0.94;
		quemado = max(dentro * step(0.0, paso) * (0.66 + 0.24 * bulto) * seca, negro * seca);
		brilla = hilo;
	}
	if (capa == 1) {
		COLOR = vec4(brilla * 0.30, 0.0);
	} else if (capa == 2) {
		// El polvo pasa por encima de todo; lo demás se queda en el suelo.
		COLOR = vec4(brilla * 0.12 + opaco.rgb * 0.80, opaco.a * 0.80);
	} else {
		COLOR = vec4(brilla, quemado) * (1.0 - opaco.a) + opaco;
	}
}
