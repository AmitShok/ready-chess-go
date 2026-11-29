// Whole-screen PS1 finish, drawn over the 3D view (under the HUD):
//   - 15-bit-ish colour: the picture is crushed to a few levels per channel
//   - 4x4 ordered (Bayer) dithering hides the banding, exactly like the PS1's dither hardware
//   - a cold, slightly drained grade and a heavy vignette for the gloom
//   - `danger` bleeds red in from the edges while the Hand closes in
//   - `flash` fills the screen with a colour for a moment (captures, promotions)
//   - `brightness` is the player's Options setting: a gamma lift (1 = as designed), so the
//     shadows open up without washing out the blacks of the fog
// The viewport is 480 x 270, so every FRAGCOORD here is one console pixel.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float levels = 22.0;
uniform float dither_amount : hint_range(0.0, 1.5) = 1.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.22;
uniform float vignette : hint_range(0.0, 2.0) = 0.9;
uniform float danger : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash : source_color = vec4(0.0);
uniform bool enabled = true;
uniform float brightness : hint_range(0.5, 2.0) = 1.0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	c = pow(max(c, vec3(0.0)), vec3(1.0 / brightness));
	vec2 q = SCREEN_UV - 0.5;
	if (enabled) {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, vec3(l), desaturate);
		c *= vec3(0.95, 0.97, 1.06);
		c *= clamp(1.0 - dot(q, q) * vignette * 2.0, 0.0, 1.0);
	}
	float edge = clamp(length(q) * 1.8, 0.0, 1.0);
	c = mix(c, c * vec3(1.5, 0.32, 0.28) + vec3(0.07, 0.0, 0.0), danger * (0.25 + 0.75 * edge));
	c = mix(c, flash.rgb, flash.a);
	if (enabled) {
		float d = (bayer4(FRAGCOORD.xy) - 0.5) * dither_amount;
		c = floor(c * levels + 0.5 + d) / levels;
	}
	COLOR = vec4(c, 1.0);
}
