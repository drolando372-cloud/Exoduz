shader_type canvas_item;
render_mode blend_add, unshaded;
// Reflector en la torreta, dos faros en el frente, dos pilotos detrás y un resplandor.
// La neblina se los come: pierden fuerza con la distancia y llegan a jirones.
uniform vec2 frente = vec2(1.0, 0.0);
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float alcance = 1000.0;
uniform vec2 lugar;
uniform float tiempo;
uniform float pulso = 1.0;
uniform float corriente = 1.0;
uniform float cerca = 1000.0;
// Las lámparas de este vehículo, ya giradas con el casco.
uniform vec2 faro[2];
uniform vec2 piloto[2];
uniform vec3 tras = vec3(1.0, 0.10, 0.05);
uniform sampler2D ruido : repeat_enable, filter_linear;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float haz(vec2 p, vec2 eje, float abre, float cierra, float largo) {
	float d = max(length(p), 1.0);
	return smoothstep(abre, cierra, dot(p / d, eje)) * smoothstep(largo, largo * 0.12, d);
}

// El haz pasa por encima de la proa: no la quema junto a la lámpara.
float lampara(vec2 p, vec2 eje) {
	return haz(p, eje, 0.68, 0.98, 620.0) * mix(0.30, 1.0, smoothstep(6.0, 75.0, length(p)));
}

float rescoldo(vec2 p) {
	return exp(-dot(p, p) / 620.0) * smoothstep(8.0, -10.0, dot(p, frente));
}

void fragment() {
	float d = length(local);
	vec2 mundo = lugar + local;
	float n = texture(ruido, mundo / 1050.0 - vec2(tiempo * 0.020, tiempo * 0.007)).r * 0.6
		+ texture(ruido, mundo / 390.0 + vec2(tiempo * 0.034, -tiempo * 0.012)).r * 0.4;
	// Cuanto más lejos, más manda la neblina sobre lo que llega de luz.
	float come = mix(1.0, smoothstep(0.28, 0.66, n), smoothstep(200.0, 1000.0, d) * 0.62);
	float reflector = haz(local - rumbo * 34.0, rumbo, 0.875, 0.985, alcance * 1.02) * exp(-d / 1500.0) * come;
	vec2 costado = vec2(-frente.y, frente.x);
	float faros = lampara(local - faro[0], normalize(frente - costado * 0.10)) + lampara(local - faro[1], normalize(frente + costado * 0.10));
	float casco = pow(max(0.0, 1.0 - d / (cerca * 1.25)), 1.5);
	vec3 color = (vec3(0.90, 0.89, 0.83) * reflector * 1.02 + vec3(0.90, 0.88, 0.80) * faros * (0.45 + 0.55 * come) * 0.62 + tras * (rescoldo(local - piloto[0]) + rescoldo(local - piloto[1])) * 0.22) * pulso * corriente + vec3(0.52, 0.55, 0.54) * casco * mix(1.15, 0.88, corriente);
	COLOR = vec4(color * 0.588, COLOR.a);
}
