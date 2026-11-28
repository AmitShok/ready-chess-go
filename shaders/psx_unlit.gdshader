// PS1-style unlit surface: candle flames, lamp heads, promotion gold, the abyss floor.
// Same vertex snapping and affine texturing as psx_lit, but full-bright.
shader_type spatial;
render_mode unshaded, cull_back;

global uniform vec2 psx_snap_res;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_scroll = vec2(0.0);
uniform float affine : hint_range(0.0, 1.0) = 0.75;
uniform float pulse = 0.0;          // brightness wobble amount
uniform float pulse_speed = 3.0;

varying vec3 affine_uv;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 grid = psx_snap_res * 0.5;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
	vec2 uv = UV * uv_scale + uv_scroll * TIME;
	affine_uv = vec3(uv * clip.w, clip.w);
}

void fragment() {
	vec2 uv = mix(UV * uv_scale + uv_scroll * TIME, affine_uv.xy / affine_uv.z, affine);
	float k = 1.0 + pulse * sin(TIME * pulse_speed);
	ALBEDO = texture(albedo_tex, uv).rgb * albedo.rgb * k;
}
