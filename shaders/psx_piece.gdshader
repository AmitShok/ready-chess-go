// Chess pieces: psx_lit plus the piece-set effects (set by Looks for the chosen set).
//   0 none     plain carved piece
//   1 sheen    a bright band of light sweeps up and across the piece (gold, obsidian)
//   2 pulse    an inner glow breathes in and out (jade)
//   3 ghost    PS1 screen-door transparency: the piece dithers in and out of being (ghost)
//   4 lava     the texture's orange cracks glow and flow (infernal)
//   5 stars    a starfield fixed to the screen shows through the piece, like a window (starlight)
//   6 frost    an icy shimmer and pixels that glint on and off (frost)
// Plus a rim light: the edges of the piece facing away from the camera glow in
// rim_color, so a dark piece stands out from dark squares (the black pieces use it).
shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back, diffuse_lambert;

global uniform vec2 psx_snap_res;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float affine : hint_range(0.0, 1.0) = 0.75;
uniform int effect = 0;
uniform vec3 effect_color : source_color = vec3(1.0);
uniform float effect_speed = 1.0;
uniform float effect_strength = 1.0;
uniform vec3 rim_color : source_color = vec3(0.0);
uniform float rim_power = 2.2;

varying vec3 affine_uv;
varying vec3 world_pos;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 grid = psx_snap_res * 0.5;
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
	affine_uv = vec3(UV * clip.w, clip.w);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, affine);
	vec4 tex = texture(albedo_tex, uv);
	vec3 alb = tex.rgb * albedo.rgb;
	vec3 emi = emission_color;
	float t = TIME * effect_speed;
	// local height on the piece, so effects run up it wherever it stands
	float h = world_pos.y;
	if (effect == 1 || effect == 6) {
		float s = fract(h * 0.9 + (world_pos.x + world_pos.z) * 0.35 - t * 0.5);
		float glint = smoothstep(0.0, 0.05, s) * (1.0 - smoothstep(0.05, 0.13, s));
		emi += effect_color * glint * effect_strength * (effect == 6 ? 0.35 : 1.0);
	}
	if (effect == 2) {
		emi += effect_color * (0.55 + 0.45 * sin(t * 2.0 - h * 3.0)) * effect_strength;
	}
	if (effect == 3) {
		float a = 0.6 + 0.32 * sin(t * 2.3 + h * 6.0);
		if (bayer4(FRAGCOORD.xy) > a) {
			discard;
		}
		emi += effect_color * effect_strength * (0.6 + 0.4 * sin(t * 3.1));
	}
	if (effect == 4) {
		float crack = clamp((tex.r - tex.b) * 3.0 - 0.4, 0.0, 1.0);
		float flow = 0.6 + 0.4 * sin(t * 2.0 + h * 8.0 + world_pos.x * 3.0);
		emi += effect_color * crack * flow * effect_strength;
	}
	if (effect == 5) {
		vec2 cell = floor(FRAGCOORD.xy / 2.0);
		float n = hash(cell);
		float star = step(0.93, n) * (0.55 + 0.45 * sin(t * 3.0 + n * 50.0));
		alb = mix(alb, vec3(0.08, 0.05, 0.18), 0.85);
		emi += effect_color * star * effect_strength + vec3(0.12, 0.05, 0.28) * (0.6 + 0.4 * sin(h * 4.0 + t));
	}
	if (effect == 6) {
		vec2 cell = floor(vec2(world_pos.x + world_pos.z, h) * 22.0);
		float g = hash(cell + floor(t * 4.0));
		emi += effect_color * step(0.965, g) * effect_strength;
	}
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	emi += rim_color * rim;
	ALBEDO = alb;
	EMISSION = emi;
}
