// PS1-style lit surface:
//   - vertices snap to a coarse screen grid (the PS1 had no sub-pixel precision), so edges wobble
//   - textures are mapped affinely (no perspective correction), so big faces warp as they turn
//   - lighting is per vertex (Gouraud), never per pixel
//   - textures are sampled nearest-neighbour
// The snap grid is the global shader uniform psx_snap_res (Project Settings > Shader Globals).
shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back, diffuse_lambert;

global uniform vec2 psx_snap_res;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform vec2 uv_scale = vec2(1.0);
uniform float affine : hint_range(0.0, 1.0) = 0.75;
uniform bool snap_vertices = true;

varying vec3 affine_uv;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (snap_vertices && clip.w > 0.0) {
		vec2 grid = psx_snap_res * 0.5;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
	affine_uv = vec3(UV * uv_scale * clip.w, clip.w);
}

void fragment() {
	vec2 uv = mix(UV * uv_scale, affine_uv.xy / affine_uv.z, affine);
	vec4 tex = texture(albedo_tex, uv);
	ALBEDO = tex.rgb * albedo.rgb;
	EMISSION = emission_color;
}
