shader_type canvas_item;
uniform sampler2D vision : filter_linear;

void fragment() {
	COLOR.a *= smoothstep(0.08, 0.42, texture(vision, SCREEN_UV).r);
}
