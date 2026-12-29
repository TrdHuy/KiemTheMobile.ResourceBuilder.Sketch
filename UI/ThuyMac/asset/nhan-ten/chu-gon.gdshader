shader_type canvas_item;
render_mode blend_premul_alpha;
// Quan hàm mức gọn, dùng khi đông người: chữ màu bậc, viền và ánh sáng mỏng, đứng yên. Mỗi điểm ảnh lấy mẫu một lần.
// Không đọc CUSTOM0, CUSTOM1 nên hieu_ung.gd vẽ được bằng ô chữ nhật và gom nhiều người vào một lệnh.
// Màu vẽ (modulate): r tiến độ hiện ra, b số bậc / 16, a độ mờ.
uniform vec4 chu_tren[8];    // rgb màu đầu chữ; a, chu_giua.a: đổi UV.y ra độ cao trong chữ, 0 đầu chữ, 1 chân chữ
uniform vec4 chu_giua[8];
uniform vec4 chu_duoi[8];
uniform vec4 vien[8];
uniform vec4 toi[8];         // màu tối sát chữ
uniform vec4 hao[8];         // màu ánh sáng; a độ đậm
varying flat vec3 m_tren;
varying flat vec3 m_giua;
varying flat vec3 m_duoi;
varying flat vec3 m_vien;
varying flat vec3 m_toi;
varying flat vec4 m_hao;
varying float cao;
varying flat float mo;

void vertex() {
	int i = int(COLOR.b * 16.0 + 0.5);
	m_tren = chu_tren[i].rgb;
	m_giua = chu_giua[i].rgb;
	m_duoi = chu_duoi[i].rgb;
	m_vien = vien[i].rgb;
	m_toi = toi[i].rgb;
	float bong = 1.0 - smoothstep(0.15, 0.35, dot(hao[i].rgb, vec3(0.333)));   // ánh màu tối thì thành bóng đổ
	float dam = 0.35 + 0.45 * hao[i].a;
	m_hao = vec4(hao[i].rgb * dam, dam * mix(0.45, 1.5, bong));
	cao = UV.y * chu_tren[i].a + chu_giua[i].a;
	mo = COLOR.a * COLOR.r;
}

void fragment() {
	float d = (texture(TEXTURE, UV).r - 0.5) * 192.0;    // khoảng cách tới mép nét, dương là trong nét
	float w = max(fwidth(d) * 0.7, 0.6);
	float h = clamp((d + 24.0) / 19.0, 0.0, 1.0);        // ánh sáng tắt hẳn ở 24 đơn vị, bằng lề của lưới
	vec4 ra = m_hao * (h * h);
	ra = mix(ra, vec4(m_toi, 1.0), smoothstep(-w - 2.0, w + 2.0, 14.0 + d) * 0.85);
	ra = mix(ra, vec4(m_vien, 1.0), smoothstep(-w, w, 6.0 + d));
	vec3 c = mix(m_tren, m_giua, smoothstep(0.12, 0.62, cao));
	c = mix(c, m_duoi, smoothstep(0.62, 1.05, cao) * 0.8);
	ra = mix(ra, vec4(c, 1.0), smoothstep(-w, w, d));
	COLOR = ra * mo;
}
