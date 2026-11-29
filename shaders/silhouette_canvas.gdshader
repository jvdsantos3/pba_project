shader_type canvas_item;
// Flat-colour silhouette of whatever texture is drawn: rgb = the draw colour, alpha = the
// texture's alpha x the draw alpha. Replaces the per-sheet white/red copies of the sprite sheets
// that the thunder / fire blast / live wire / heat wave / revenge tell overlays used to draw.
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	COLOR = vec4(vcol.rgb, texture(TEXTURE, UV).a * vcol.a);
}
