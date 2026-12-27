shader_type canvas_item;
// El daño oscurece los bordes y deja limpio el centro.
void fragment() {
	COLOR.a *= smoothstep(0.22, 0.72, length(UV - 0.5));
}
