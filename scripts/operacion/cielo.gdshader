shader_type canvas_item;
render_mode unshaded;
// El mundo a cielo abierto, sin niebla: luz de la tarde o de la luna, más la de cada lámpara,
// fuego y disparo. La onda del estallido y la succión de las grietas son las de atmosfera.gdshader.
uniform sampler2D escena : filter_linear;
uniform sampler2D luz : filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec2 pantalla = vec2(1280.0, 720.0);
uniform vec2 camara;
uniform float zoom = 0.7;
uniform float tiempo;
uniform float brillo = 1.0;
// 0: media tarde. 1: noche cerrada con luna.
uniform float noche = 0.0;
// 0: el sol se está poniendo. 1: está saliendo.
uniform float alba = 0.0;
uniform vec4 pulsos[4];
uniform vec4 tragos[2];
// Un instante en blanco: algo enorme estalló encima.
uniform float ciega = 0.0;
// Cuánto polvo hay en el aire; 0 no lo calcula.
uniform float aire = 0.0;
// Grietas abiertas a la vista: lugar, radio del agujero y fuerza.
uniform vec4 agujeros[6];
// La escuadra: a su alrededor el espacio se queda quieto, para que cada vehículo se vea donde está.
uniform vec2 vehiculos[4];
uniform int n_pulsos = 4;
uniform int n_tragos = 2;
uniform int n_agujeros = 6;

// Lente gravitacional hacia adentro: curva la luz y el suelo al interior del agujero negro.
vec2 traga(vec2 q, float radio, float fuerza, float t) {
	float r = length(q) / max(radio, 1.0);
	if (r > 1.55 || fuerza < 0.01) {
		return vec2(0.0);
	}
	float f = min(fuerza, 1.15);
	// Máximo tirón justo dentro del horizonte y caída limpia hacia afuera.
	float pozo = (1.0 - smoothstep(0.65, 1.55, r)) * smoothstep(0.06, 0.72, r);
	float ondas = sin(r * 9.0 + t * 5.0) * (1.0 - smoothstep(0.85, 1.5, r));
	// Giro inverso + escala > 1 al muestrear UV hace que el entorno se estire/caiga hacia el centro.
	float g = -0.42 * pozo * f + 0.03 * ondas * f;
	float c = cos(g);
	float s = sin(g);
	float succion = 1.0 + 0.55 * pozo * f + 0.04 * ondas * f;
	return vec2(c * q.x - s * q.y, s * q.x + c * q.y) * succion - q;
}

void fragment() {
	vec2 pant = max(pantalla, vec2(1.0));
	float z_seguro = max(zoom, 0.001);
	vec2 mundo = camara + (UV - 0.5) * pant / z_seguro;
	vec2 dobla = vec2(0.0);
	float filo = 0.0;
	vec2 parte = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		if (i >= n_pulsos) break;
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
		if (i >= n_tragos) break;
		vec4 p = tragos[i];
		if (p.w > 0.01) {
			vec2 q = mundo - p.xy;
			float r = length(q) / max(p.z, 1.0);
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
	for (int i = 0; i < 6; i++) {
		if (i >= n_agujeros) break;
		if (agujeros[i].w > 0.01) {
			vec2 q = mundo - agujeros[i].xy;
			float lim = agujeros[i].z * 1.55;
			if (dot(q, q) < lim * lim) {
				vec2 d0 = mundo - vehiculos[0];
				vec2 d1 = mundo - vehiculos[1];
				vec2 d2 = mundo - vehiculos[2];
				vec2 d3 = mundo - vehiculos[3];
				float cerca2 = min(dot(d0, d0), min(dot(d1, d1), min(dot(d2, d2), dot(d3, d3))));
				dobla += traga(q, agujeros[i].z, agujeros[i].w, tiempo) * smoothstep(5625.0, 44100.0, cerca2);
			}
		}
	}
	// Pegada al borde de la pantalla no hay suelo que torcer: se refleja el que sí se ve.
	vec2 uv = 0.998 - abs(0.998 - abs(UV + dobla * z_seguro / pant));
	vec3 base = texture(escena, uv).rgb;
	if (filo > 0.03) {
		// Con el tiempo lento la onda se queda mirando: que no se vuelva un arcoíris.
		parte *= min(1.0, 7.0 / max(length(parte), 0.001));
		vec2 corre = parte * z_seguro / pant;
		base.r = texture(escena, clamp(uv + corre, vec2(0.001), vec2(0.999))).r;
		base.b = texture(escena, clamp(uv - corre, vec2(0.001), vec2(0.999))).b;
	}
	vec3 l = texture(luz, uv).rgb * 3.4;
	l /= 1.0 + 0.40 * max(l.r, max(l.g, l.b));
	// Nubes altas que pasan despacio: la luz del desierto no es un foco parejo.
	float nube = smoothstep(0.35, 0.75, texture(ruido, mundo / 5200.0 + vec2(tiempo * 0.0035, tiempo * 0.0016)).r);
	vec3 sol = vec3(1.05, 0.99, 0.90) * mix(1.0, 0.82, nube);
	vec3 luna = vec3(0.20, 0.255, 0.375) * mix(1.0, 0.78, nube);
	// De camino a la noche: primero la luz se vuelve cobre sobrio, después azul frío.
	vec3 ocaso = mix(vec3(1.02, 0.68, 0.46), vec3(0.92, 0.72, 0.60), alba) * mix(1.0, 0.86, nube);
	vec3 azul = mix(vec3(0.38, 0.39, 0.50), vec3(0.42, 0.45, 0.55), alba);
	vec3 cielo = noche < 0.34 ? mix(sol, ocaso, smoothstep(0.0, 0.34, noche)) : noche < 0.62 ? mix(ocaso, azul, smoothstep(0.34, 0.62, noche)) : mix(azul, luna, smoothstep(0.62, 1.0, noche));
	// De noche el ojo pierde el color antes que la forma; donde llega una lámpara, lo recupera.
	float gris = dot(base, vec3(0.30, 0.59, 0.11));
	float alumbrado = smoothstep(0.05, 0.55, max(l.r, max(l.g, l.b)));
	vec3 tenue = mix(base, vec3(gris), 0.55 * noche * (1.0 - alumbrado));
	vec3 color = tenue * cielo + base * l * mix(0.26, 0.78, noche);
	// Lo que arde se alumbra solo sin encandilar.
	float arde = smoothstep(0.34, 0.62, base.r - base.b) * smoothstep(0.55, 0.85, base.r);
	color = mix(color, base * vec3(1.06, 0.92, 0.78), arde * noche * 0.72);
	// El resplandor de lo que arde se queda en el polvo (65-75% más sobrio).
	color += l * l * mix(0.006, 0.030, noche);
	if (aire > 0.0) {
		// Polvo que cruza por encima del suelo: vela lo de abajo y se enciende donde hay luz.
		vec2 va = (camara + (UV - 0.5) * pant / (z_seguro * 0.86)) * vec2(0.00042, 0.00078) + vec2(-tiempo * 0.021, tiempo * 0.006);
		float velo = smoothstep(0.42, 0.86, texture(ruido, va).r) * aire;
		color = mix(color, cielo * vec3(0.60, 0.53, 0.43), velo * mix(0.26, 0.20, noche));
		color += l * velo * 0.075 * noche;
	}
	color += vec3(0.10, 0.11, 0.115) * filo;
	float luma = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(luma), color, 0.86) * brillo;
	float tope = max(max(color.r, color.g), max(color.b, 0.001));
	float nuevo = min(tope, 0.62) + 0.38 * (1.0 - exp(-max(tope - 0.62, 0.0) / 0.55));
	vec3 tono = color * (nuevo / tope);
	color = mix(tono, vec3(nuevo), clamp((tope - 1.6) * 0.16, 0.0, 0.55));
	float fuerte = clamp(max(color.r, max(color.g, color.b)), 0.0, 1.0);
	color *= mix(1.0, fuerte * (3.0 - 2.0 * fuerte), 0.30);
	color = mix(color, vec3(1.0, 0.95, 0.86), ciega);
	vec2 c = UV - 0.5;
	color *= 1.0 - dot(c, c) * mix(0.30, 0.55, noche);
	color += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.012;
	COLOR = vec4(color, 1.0);
}
