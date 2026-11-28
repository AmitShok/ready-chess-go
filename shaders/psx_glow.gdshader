// Things that shine through the fog: the black pieces' red eyes.
// Unlit and fog-free, so a patrol far up the board shows only as pairs of eyes in the dark.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

global uniform vec2 psx_snap_res;

uniform vec4 albedo : source_color = vec4(1.0, 0.18, 0.1, 1.0);
uniform float flicker = 0.15;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 grid = psx_snap_res * 0.5;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	float n = sin(TIME * 13.0 + NODE_POSITION_WORLD.x * 3.0) * 0.5 + 0.5;
	ALBEDO = albedo.rgb * (1.0 - flicker * n);
}
