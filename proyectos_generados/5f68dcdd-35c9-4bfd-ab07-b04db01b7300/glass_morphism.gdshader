shader_type canvas_item;

uniform float blur_amount : hint_range(0.0, 5.0) = 2.5;
uniform vec4 mix_color : source_color = vec4(0.08, 0.09, 0.12, 0.5);
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	// Obtenemos la textura de la pantalla detrás del panel aplicando el nivel de desenfoque
	vec4 blurred = textureLod(SCREEN_TEXTURE, SCREEN_UV, blur_amount);
	// Mezclamos con nuestro color de interfaz oscuro traslúcido para dar profundidad cyberpunk
	COLOR = mix(blurred, mix_color, mix_color.a);
}