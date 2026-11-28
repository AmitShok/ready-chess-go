// Flat see-through overlays lying on the board: blob shadows, move markers, the Hand's shadow.
// Texture alpha is used as-is (the art is already dithered); `color` tints and fades it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

global uniform vec2 psx_snap_res;

uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform vec4 color : source_color = vec4(1.0);
uniform float pulse = 0.0;
uniform float pulse_speed = 6.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 grid = psx_snap_res * 0.5;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	float k = 1.0 - pulse * (0.5 + 0.5 * sin(TIME * pulse_speed));
	ALBEDO = t.rgb * color.rgb;
	ALPHA = t.a * color.a * k;
}
