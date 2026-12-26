shader_type canvas_item;
// Niebla en pantalla completa con faros y luces puntuales.
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec2 pantalla = vec2(1280.0, 720.0);
uniform vec2 camara;
uniform float zoom = 0.8;
uniform vec2 tanque;
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float alcance = 800.0;
uniform float densidad = 1.0;
uniform float tiempo;
uniform vec4 luces[12];
uniform int total = 0;

void fragment() {
	vec2 mundo = camara + (UV - 0.5) * pantalla / zoom;
	vec2 d = mundo - tanque;
	float lejos = length(d);
	float lado = dot(d / max(lejos, 1.0), rumbo);
	float cono = smoothstep(0.86, 0.965, lado) * smoothstep(alcance, alcance * 0.45, lejos);
	float cerca = smoothstep(430.0, 110.0, lejos) * 0.88;
	float luz = max(cono, cerca);
	for (int i = 0; i < total; i++) {
		luz = max(luz, smoothstep(luces[i].z, luces[i].z * 0.25, distance(mundo, luces[i].xy)) * luces[i].w);
	}
	float n = texture(ruido, mundo / 1500.0 + vec2(tiempo * 0.012, tiempo * 0.005)).r * 0.6
		+ texture(ruido, mundo / 620.0 - vec2(tiempo * 0.02, 0.0)).r * 0.4;
	float niebla = clamp((1.0 - luz) * (0.80 + 0.34 * (n - 0.35)) * densidad + n * 0.05, 0.0, 0.965);
	vec3 color = mix(vec3(0.105, 0.125, 0.13), vec3(0.23, 0.26, 0.265), n);
	color = mix(color, vec3(0.70, 0.58, 0.36), cono * 0.75);
	niebla = max(niebla, cono * 0.12);
	COLOR = vec4(color, niebla);
}
