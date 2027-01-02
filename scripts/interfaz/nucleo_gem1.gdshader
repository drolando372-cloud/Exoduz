// BUG-36: la esfera no gira en el plano (parecía una rueda). Se queda fija y su superficie corre de
// lado a lado, como un globo que rota sobre su eje vertical visto de frente: la textura se desplaza
// por dentro, comprimida en los bordes, y el brillo se suma.
shader_type canvas_item;
render_mode blend_add;

uniform float giro = 0.0;
uniform float deriva = 0.0;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r2 = dot(q, q);
	if (r2 > 1.0) {
		COLOR = vec4(0.0);
	} else {
		// Longitud sobre la esfera: arcsin del ancho en esa fila, más el giro.
		float fila = sqrt(max(1.0 - q.y * q.y, 0.0001));
		float lon = asin(clamp(q.x / fila, -1.0, 1.0)) / 3.14159265 + giro;
		vec2 uv = vec2(fract(lon * 0.5 + 0.5) , UV.y + sin(deriva) * 0.012);
		// La hoja ya trae la esfera: se muestrea su mitad central, que corre y vuelve a entrar.
		vec2 dentro = vec2(0.5 + (uv.x - 0.5) * fila, uv.y);
		vec4 base = texture(TEXTURE, UV);
		vec4 corre = texture(TEXTURE, dentro);
		// El contorno queda quieto; lo de dentro se mueve. Borde suave para que no se vea el corte.
		float interior = smoothstep(1.0, 0.55, r2);
		COLOR = mix(base, vec4(corre.rgb, base.a), interior * 0.85) * COLOR;
	}
}
