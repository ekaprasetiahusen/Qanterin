// Garis tepi gelap tipis ala kartun untuk karakter (dipasang sebagai material_overlay).
// Cara kerja: gambar ulang mesh sedikit membesar dengan sisi depan disembunyikan.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float thickness = 0.012;
uniform vec4 line_color : source_color = vec4(0.16, 0.09, 0.05, 1.0);

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = line_color.rgb;
}