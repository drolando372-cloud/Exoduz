shader_type canvas_item;
render_mode blend_add, unshaded;
// La onda verde de una grieta que estalla: un filo irregular que corre por el suelo y deja
// detrás venas encendidas que se van apagando. Todas las ondas usan este mismo dibujo.
// Color del vértice: r, por dónde va el filo (1 = borde del cuadro); g, fuerza; b, semilla;
// a, cuánto suelo queda encendido detrás.
uniform sampler2D ruido : repeat_enable, filter_linear;
varying vec4 dato;
varying vec2 lugar;
varying vec2 mundo;

void vertex() {
	dato = COLOR;
	lugar = UV * 2.0 - 1.0;
	mundo = VERTEX / 900.0;
}

void fragment() {
	float d = length(lugar);
	// Lejos del filo no hay nada que calcular.
	if (d > dato.r * 1.10 + 0.01 || d < dato.r * (1.0 - dato.a) - 0.12) {
		discard;
	}
	vec2 u = mundo + dato.b * 7.0;
	float grano = smoothstep(0.30, 0.70, texture(ruido, u * 0.55).r);
	float fino = smoothstep(0.30, 0.70, texture(ruido, u * 2.1 + 0.4).r);
	// El filo se adelanta y se atrasa: corre por el suelo, no es un aro dibujado.
	float filo = dato.r * (0.87 + 0.15 * grano + 0.06 * fino);
	float lejos = (filo - d) / max(dato.r, 0.001);
	float borde = smoothstep(-0.022, 0.0, lejos) * exp(-max(lejos, 0.0) * 30.0) * (0.35 + 0.65 * fino);
	float cuerpo = smoothstep(-0.01, 0.03, lejos) * exp(-max(lejos, 0.0) * 7.0);
	float estela = smoothstep(0.0, 0.05, lejos) * (1.0 - smoothstep(dato.a * 0.30, dato.a, lejos));
	// Venas: las crestas finas de dos ruidos cruzados.
	float a = abs(texture(ruido, u * 0.8 + 0.31).r - 0.5);
	float b = abs(texture(ruido, u.yx * 1.5 + 0.12).r - 0.48);
	float vena = smoothstep(0.022, 0.0, a) + 0.7 * smoothstep(0.020, 0.0, b);
	float fuerza = borde * 0.95 + cuerpo * (0.10 + 0.55 * grano * fino) + estela * (vena * 0.95 + 0.03);
	vec3 tinta = mix(vec3(0.13, 0.60, 0.02), vec3(0.62, 1.0, 0.34), clamp(borde * 0.9 + vena * estela * 0.45, 0.0, 1.0));
	COLOR = vec4(tinta, clamp(fuerza, 0.0, 1.2) * dato.g);
}
