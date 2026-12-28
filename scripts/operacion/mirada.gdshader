shader_type canvas_item;
render_mode blend_add, unshaded;
// Lo que alcanza a ver el tanque: alrededor siempre y más lejos donde apunta la torreta.
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform vec2 frente = vec2(1.0, 0.0);
uniform float alcance = 1000.0;
uniform float cerca = 600.0;
uniform float corriente = 1.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float d = length(local);
	float lado = dot(local / max(d, 1.0), rumbo);
	float cono = smoothstep(0.76, 0.93, lado) * smoothstep(alcance, alcance * 0.62, d);
	float casco = smoothstep(0.66, 0.88, dot(local / max(d, 1.0), frente)) * smoothstep(1100.0, 780.0, d) * corriente;
	float alrededor = smoothstep(cerca * 1.12, cerca * 0.50, d);
	float asoma = smoothstep(alcance * 1.02, alcance * 0.62, d);
	COLOR = vec4(max(max(cono, casco), alrededor) * COLOR.a, asoma * COLOR.a, 0.0, 1.0);
}
