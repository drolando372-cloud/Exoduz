shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Una grieta que estalla, dibujada en el suelo: el fogonazo se aplasta hasta donde hace daño,
// del borde de la boca salen fisuras que corren con la onda, y todo se enfría detrás.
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
	// Rayas que van de dentro afuera: dicen de dónde viene el golpe.
	float abre = giro + ancho * 0.05;
	float rayas = smoothstep(0.34, 0.68, texture(ruido, vec2(abre * 9.0, d / 2100.0 + dato.b)).r * 0.55 + texture(ruido, vec2(abre * 23.0, d / 900.0 - dato.b)).r * 0.45);
	rayas = mix(0.55, rayas, smoothstep(0.10, 0.45, d / max(dano, 1.0)));
	vec2 raja = rajas(d, giro, 13.0, dano * 0.16, max(dato.r * 0.75, dano), tuerce);
	if (!carga) {
		raja = max(raja, rajas(d, giro, 29.0, dano * 0.8, dato.r * 0.8, tuerce));
		raja = max(raja, rajas(d, giro, 61.0, dano * 2.2, dato.r, tuerce));
	}
	vec3 verde = vec3(0.16, 0.72, 0.03);
	vec3 claro = vec3(0.66, 1.0, 0.36);
	vec3 brilla = vec3(0.0);
	float quemado = 0.0;
	if (carga) {
		// La energía corre por las rajas hacia la boca; el borde marca hasta dónde dolerá.
		float k = dato.a;
		float corre = fract(d / dano * 1.6 + k * k * 5.0 + fino * 0.3);
		float viva = smoothstep(1.02 - k, 1.10 - k * 0.8, 1.0 - d / dano * 0.55) * (0.25 + 0.75 * pow(corre, 4.0));
		brilla = mix(verde, claro, raja.x * corre) * (raja.x * viva + raja.y * viva * 0.35) * (0.35 + 0.65 * k);
		float filo = abs(d + fino * 14.0 - dano);
		brilla += claro * (1.0 - smoothstep(2.0, 9.0, filo)) * (0.30 + 0.45 * k);
		brilla += verde * smoothstep(dano * 0.55, dano, d) * step(d, dano) * 0.10 * k;
	} else {
		float queda = 1.0 - smoothstep(dato.r * 0.55, dato.r, d);
		// El frente: un golpe de presión a ras de suelo, roto en rayas.
		float frente = paso + ancho * 0.10 + fino * 0.05;
		float golpe = smoothstep(0.0, 0.016, frente) * exp(-max(frente, 0.0) * 13.0) * (0.22 + 0.95 * rayas) * (0.25 + 0.75 * queda);
		float calor = step(0.0, paso) * (exp(-max(paso, 0.0) / 1.5) + 1.2 * exp(-max(paso, 0.0) * 7.0));
		brilla = claro * golpe * 0.95 + mix(verde, claro, clamp(calor * 0.6, 0.0, 1.0)) * (raja.x * 1.1 + raja.y * 0.34) * calor;
		// Dentro del círculo del daño, el fuego se aplasta contra el suelo y lo deja negro.
		float dentro = 1.0 - smoothstep(dano * 0.86, dano * 1.04, d + ancho * 150.0 + fino * 60.0);
		float llega = smoothstep(0.0, 0.03, paso);
		float fuego = dentro * llega * (exp(-dato.a * 5.0) * 0.35 + exp(-max(paso, 0.0) * 5.5) * 0.75) * (0.55 + 0.9 * (fino + 0.5));
		brilla += mix(verde, claro, fuego * rayas) * fuego * (0.16 + 1.15 * rayas * rayas);
		quemado = dentro * llega * (0.45 + 0.35 * rayas) * (1.0 - smoothstep(4.0, 7.5, dato.a));
		quemado = max(quemado, raja.x * step(0.0, paso) * 0.75 * (1.0 - smoothstep(3.5, 7.5, dato.a)));
	}
	if (capa == 1) {
		COLOR = vec4(brilla * 0.50, 0.0);
	} else if (capa == 2) {
		COLOR = vec4(brilla * 0.30, 0.0);
	} else {
		COLOR = vec4(brilla, quemado);
	}
}
