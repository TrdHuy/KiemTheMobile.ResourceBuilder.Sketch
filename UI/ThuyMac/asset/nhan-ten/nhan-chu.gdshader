shader_type canvas_item;
// Chữ có hiệu ứng, dùng chung một material. Tham số gửi qua màu vẽ:
// r = số bậc / 32, g = pha của vệt sáng, b = (đường chân chữ + 512) / 1024 tính từ gốc nhãn, a = độ mờ.
uniform vec4 sang[32];
uniform vec4 nhip[32];      // x số vòng mỗi giây
uniform vec4 tren[32];      // rgb màu đầu chữ
uniform vec4 duoi[32];
uniform float dai = 420.0;
uniform float co_chu = 27.0;
varying flat vec4 mau;
varying flat vec3 mau_tren;
varying flat vec3 mau_duoi;
varying flat float vong;
varying float pha;
varying float cao;
varying float mo;

void vertex() {
	int i = clamp(int(COLOR.r * 32.0 + 0.5), 0, 31);
	mau = sang[i];
	mau_tren = tren[i].rgb;
	mau_duoi = duoi[i].rgb;
	vong = nhip[i].x;
	pha = (VERTEX.x + VERTEX.y * 0.45) / dai + COLOR.g;
	cao = (COLOR.b * 1024.0 - 512.0 - VERTEX.y) / (co_chu * 0.72);
	mo = COLOR.a;
	COLOR = vec4(1.0);
}

void fragment() {
	float a = COLOR.a;
	vec3 c = mix(mau_duoi, mau_tren, smoothstep(0.1, 0.9, cao));
	float vet = max(0.0, 1.0 - abs(fract(pha - TIME * vong) - 0.5) * 9.0);
	c += (vec3(1.0) - c) * (vet * vet * mau.a);
	COLOR = vec4(c, a * mo);
}
