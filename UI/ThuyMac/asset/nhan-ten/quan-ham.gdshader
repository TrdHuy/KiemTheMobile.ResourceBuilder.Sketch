shader_type canvas_item;
render_mode blend_premul_alpha;
// Quan hàm: ánh nền, khí, chữ, vật trang trí và hạt nằm chung một lưới tĩnh, mỗi người một lệnh vẽ.
// Lưới do dung_hieu_ung.gd dựng sẵn cho mỗi bậc; mọi chuyển động tính ở đây theo TIME, lặp đúng 6 giây.
// Màu vẽ (modulate): r tiến độ màn xuất hiện 0..1, g pha riêng của người, b số bậc / 16, a độ mờ.
// CUSTOM0.w là loại mảnh: 0 nền, 1 nét khí, 2 lưỡi khí nhỏ, 3 chữ, 4 vật trang trí, 5 sao, 6 hạt, 7 hạt bắn ra lúc xuất hiện.
// DAY_DU bật mức đầy đủ của Hoàng Đế: vòng lặp 12 giây, thêm 8 thân rồng, 9 hình rồng, 10 râu, 11 lửa chữ, 12 hào quang,
// 13 cột sáng, 14 sóng xung kích, 15 mực văng. Bảng kê gói ghi biến thể này cho mức đầy đủ, mức nhẹ không biên dịch phần này.
uniform sampler2D nhieu : repeat_enable, filter_linear;
uniform vec4 loi[8];         // màu lõi khí; a độ gợn mép
uniform vec4 than[8];        // màu thân khí; a độ xé
uniform vec4 mep[8];         // màu mép khí; a tốc độ trôi
uniform vec4 hao[8];         // màu ánh sáng; a độ đậm ánh nền
uniform vec4 chu_tren[8];    // rgb; a loại hạt: 0 tàn lửa, 1 lá, 2 cánh hoa
uniform vec4 chu_giua[8];    // rgb; a nửa bề rộng chữ
uniform vec4 chu_duoi[8];
uniform vec4 vien[8];
uniform vec4 toi[8];         // màu tối sát chữ
const float DAY = 3.4;       // dải rộng gấp mấy lần nửa bề dày nét
#ifdef DAY_DU
const float HIEN = 2.4;
const float NEN_TRE = 0.75;  // ánh nền đợi chữ đóng gần xong
const float MIEN = 1.62;     // giây vương miện bắt đầu rơi
uniform float gio;           // đồng hồ do script phát đặt, 0..12
uniform vec4 duong[64];      // đường rồng bay, cách đều; z là độ sâu, dương là trước chữ
uniform vec4 bay;            // vị trí đầu, số vòng, độ dồn nhịp, giây cao trào
uniform vec4 than_rong;      // bề dài, nửa bề dày, chu vi đường bay, độ mờ khí
uniform float lop_0;         // vàng chảy
uniform float lop_1;         // lửa
uniform float lop_2;         // rồng
uniform float lop_3;         // hào quang
uniform float lop_4;         // màn xuất hiện
uniform float lop_5;         // cao trào
varying flat vec4 du;        // x giờ trong 12 giây, y độ bừng cao trào, z hoành độ đầu rồng, w đầu rồng ở trước chữ
varying flat float goc_luot;  // lượt vẽ rồng: -1 sau chữ, 1 trước chữ
varying vec4 ro;             // rồng: x cách đầu, y ngang thân, z hướng mặt, w độ sâu

vec3 tren_duong(float u) {
	u = fract(u) * 64.0;
	int i = int(u);
	float f = u - float(i);
	vec3 a = duong[(i + 63) % 64].xyz; vec3 b = duong[i % 64].xyz; vec3 c = duong[(i + 1) % 64].xyz; vec3 d = duong[(i + 2) % 64].xyz;
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

// Điểm trên thân, cách gáy s đơn vị. Lúc xuất hiện rồng bay thêm một vòng rồi hoà vào vòng lặp.
vec3 tren_rong(float s, float t, float te) {
	float e = 1.0 - clamp((te - 0.72) / 1.45, 0.0, 1.0);
	float u = bay.x + bay.y * t / 12.0 + bay.z * lop_5 / TAU * sin(TAU * (t - bay.w) / 12.0) - e * e * 0.95;
	vec3 p = tren_duong(u - s / than_rong.z);
	p.y += 21.0 * smoothstep(-150.0, 420.0, s) * sin(TAU * (s / 460.0 - t * 0.5));
	return p;
}

// Hệ trục tại một điểm trên thân: xy hướng tới, z hướng mặt (-1..1), w độ co khi bay vào chiều sâu.
vec4 truc_rong(float s, float t, float te) {
	vec3 d = tren_rong(s - 14.0, t, te) - tren_rong(s + 14.0, t, te);
	return vec4(normalize(d.xy), clamp(d.x / length(d) * 4.5, -1.0, 1.0), length(d.xy) / length(d));
}

vec2 dat_rong(vec2 v, float s, float t, float te, out float sau) {
	vec3 p = tren_rong(s, t, te);
	vec4 k = truc_rong(s, t, te);
	sau = p.z / 260.0;
	float co = 1.0 + 0.10 * sau;
	return p.xy + (k.xy * v.x * mix(0.6, 1.0, k.w) + vec2(-k.y, k.x) * v.y * k.z) * co;
}
#else
const float HIEN = 1.3;      // màn xuất hiện dài mấy giây
const float NEN_TRE = 0.0;
#endif
varying flat int bac;
varying flat int loai;
varying flat vec4 so;        // số liệu riêng của mảnh
varying flat vec4 ti;        // x giờ trong vòng lặp, y giờ từ lúc xuất hiện, z độ bùng, w độ mờ
varying flat float hg;       // hạt giống
varying vec2 cho;            // toạ độ theo đơn vị của quan hàm
varying float do_sang;

vec2 xoay(vec2 v, float a) { return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a)); }

void vertex() {
	bac = int(COLOR.b * 16.0 + 0.5);
	float te = COLOR.r >= 0.999 ? 99.0 : COLOR.r * HIEN;
	loai = int(CUSTOM0.w + 0.5);
#ifdef DAY_DU
	float t12 = fract(gio / 12.0 + COLOR.g) * 12.0;
	float t = mod(t12, 6.0);
	if (lop_4 < 0.5) te = 99.0;
	float tg = te;                                        // giờ thật của màn xuất hiện
	if (loai == 1 || loai == 2 || loai == 6 || loai == 7) te -= 0.92;   // khí và tàn lửa bùng ở chữ cuối
	float tc = t12 - bay.w;
	du = vec4(t12, lop_5 * (tc < 0.0 ? exp(tc * 5.0) : exp(-tc * 1.5)), 0.0, 0.0);
	if (tg < 90.0) du.y = max(du.y, exp(-abs(tg - 1.36) * (tg < 1.36 ? 30.0 : 3.5)));
	vec3 dau = tren_rong(-60.0, t12, tg);
	du.zw = vec2(dau.x, lop_2 * smoothstep(-0.1, 0.5, dau.z / 260.0) * smoothstep(0.7, 1.0, tg));
	ro = vec4(0.0);
	goc_luot = CUSTOM0.x;
#else
	float t = fract(TIME / 6.0 + COLOR.g) * 6.0;
#endif
	float bung = clamp(1.0 - abs(te - 0.42) / 0.35, 0.0, 1.0);
	ti = vec4(t, te, bung, COLOR.a);
	so = CUSTOM1;
	hg = CUSTOM0.z;
	do_sang = 1.0;
	vec2 p = VERTEX;
	if (loai == 1) {            // CUSTOM0.xy: độ lệch ngang; CUSTOM1: chỗ dày nhất, độ sáng, bề dài / 1000, giây bắt đầu
		float cat = smoothstep(so.w, so.w + 0.42, te);
		float s = UV.x;
		float song = sin(TAU * (s * 1.3 - t / 1.5) + hg * 31.0) + 0.5 * sin(TAU * (s * 2.4 - t) + hg * 17.0);
		vec2 n = normalize(CUSTOM0.xy) * sign(UV.y);
		float day = (0.35 + 0.65 * cat) * (1.0 + 0.75 * bung);
		p += n * song * 7.0 * (0.25 + 0.75 * abs(2.0 * s - 1.0)) + CUSTOM0.xy * day;
		UV.x = min(s / max(cat, 0.01), 1.0);
		do_sang = so.y * step(0.001, cat);
	} else if (loai == 2) {     // CUSTOM0.xy: hướng nhân bề dài; CUSTOM1: độ vút lên, nửa bề dày, lệch giờ, giây bắt đầu
		float doi = fract(t / 1.5 + so.z);
		float u = UV.x;
		float dai = 0.45 + 0.55 * sin(doi * PI);
		vec2 h = CUSTOM0.xy * dai;
		float L = length(h);
		vec2 cong = vec2(0.0, -so.x * L * 0.8);
		p += h * (u + doi * 0.45) + cong * u * u + vec2(0.0, -14.0 * doi + sin(u * PI) * L * 0.10);
		vec2 d = h + cong * 2.0 * u + vec2(0.0, cos(u * PI) * PI * L * 0.10);
		vec2 n = normalize(vec2(-d.y, d.x));
		p += n * (UV.y * so.y * sin(doi * PI) * DAY + 5.0 * sin(TAU * (u * 1.3 - t / 1.5) + hg * 31.0) * u);
		do_sang = smoothstep(0.0, 0.2, doi) * smoothstep(1.0, 0.75, doi) * step(so.w, te);
#ifdef DAY_DU
	} else if (loai == 3) {     // CUSTOM1: giây đóng, tâm chữ, độ mạnh
		float e = clamp((te - so.x + 0.15) / 0.15, 0.0, 1.0);
		float sau = te - so.x;
		float k = 1.0 + (0.9 + 0.35 * so.w) * (1.0 - e * e);
		if (sau > 0.0) k -= 0.075 * so.w * exp(-sau * 13.0) * cos(sau * 34.0);
		p = so.yz + (p - so.yz) * k;
		p.y -= 46.0 * so.w * (1.0 - e * e);
		do_sang = smoothstep(0.0, 0.7, e);
	} else if (loai == 8) {     // UV: cách đầu, bên; CUSTOM0.x: lượt sau -1, trước 1
		vec3 q = tren_rong(UV.x, t12, te);
		vec4 k = truc_rong(UV.x, t12, te);
		float s = UV.x / than_rong.x;
		float r = than_rong.y * (0.70 + 0.30 * smoothstep(0.0, 0.25, s)) * (1.0 - 0.80 * smoothstep(0.30, 1.0, s)) * (1.0 + 0.10 * q.z / 260.0);
		p = q.xy + vec2(k.y, -k.x) * UV.y * 2.5 * r;
		ro = vec4(UV.x, UV.y * 2.5, k.z, q.z / 260.0);
	} else if (loai == 9) {     // CUSTOM0: lượt, chỗ bám trên thân, lệch pha chân (0 là không đung đưa)
		float a = hg > 0.5 ? 0.24 * sin(TAU * (t12 * 0.5 + hg)) : 0.0;
		vec2 v = xoay(VERTEX, a);
		if (hg < 0.5 && CUSTOM0.y > 1.0) v.y += 0.10 * abs(v.x) * sin(TAU * t12 * 0.5 - v.x * 0.03);
		p = dat_rong(v, CUSTOM0.y, t12, te, ro.w);
	} else if (loai == 10) {    // VERTEX: gốc râu; CUSTOM0: lượt, bên trên hay dưới, bề dài
		float q = UV.x;
		vec2 v[2];
		for (int i = 0; i < 2; i++) {
			float g = q + float(i) * 0.03;
			float ben = CUSTOM0.y;
			v[i] = VERTEX + CUSTOM0.z * vec2(0.42 * g - 1.15 * g * g, ben * 0.62 * sin(g * 2.3) * (0.35 + g * 0.6) + 0.10 * g * sin(TAU * (g * 1.15 - t12 * 0.75) + ben));
		}
		vec2 h = normalize(v[1] - v[0]);
		p = dat_rong(v[0] + vec2(-h.y, h.x) * UV.y * (2.2 + 5.0 * (1.0 - q)), 0.0, t12, te, ro.w);
		ro.xy = UV;
	} else if (loai == 11) {
		do_sang = lop_1 * smoothstep(1.25, 1.75, te);
	} else if (loai == 12) {
		do_sang = lop_3 * smoothstep(MIEN + 0.2, MIEN + 0.6, te) * (0.62 + 0.38 * du.y);
	} else if (loai == 13) {
		do_sang = te < 0.75 ? 1.0 : 0.0;
	} else if (loai == 14) {    // CUSTOM1: giây nổ (âm là theo cao trào), dài mấy giây, độ sáng
		float u = (so.x < 0.0 ? tc : te - so.x) / so.y;
		float mo = 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 2.5);
		p += CUSTOM0.xy * (0.2 + 1.15 * mo);
		do_sang = (u > 0.0 && u < 1.0) ? so.z * (1.0 - u) * (so.x < 0.0 ? lop_5 : 1.0) : 0.0;
	} else if (loai == 15) {    // CUSTOM1: giây văng, góc, tầm xa, cỡ
		float u = (te - so.x) / (0.38 + 0.3 * hg);
		float x = 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 3.0);
		vec2 h = vec2(cos(so.y), sin(so.y) * 0.62);
		p += h * so.z * x + vec2(0.0, 70.0 * u * u) + xoay(CUSTOM0.xy * so.w * vec2(1.0 + 3.0 * (1.0 - x), 1.0 - 0.35 * u), atan(h.y, h.x));
		do_sang = (u > 0.0 && u < 1.0) ? 1.0 - u * u : 0.0;
#endif
	} else if (loai == 4) {     // CUSTOM0.xy: lệch từ tâm; CUSTOM1.x: giây hiện
#ifdef DAY_DU
		so.x = MIEN + 0.24;
		float e = clamp((te - MIEN) / 0.24, 0.0, 1.0);
		float sau = te - so.x;
		p += CUSTOM0.xy * (1.0 + 0.5 * (1.0 - e * e));
		p.y -= 190.0 * (1.0 - e * e);
		if (sau > 0.0) p.y += 9.0 * exp(-sau * 9.0) * cos(sau * 26.0);
		p.y += 2.0 * sin(t * TAU / 3.0 + hg * TAU);
		do_sang = smoothstep(0.0, 0.5, e);
#else
		float e = clamp((te - so.x) / 0.35, 0.0, 1.0);
		p += CUSTOM0.xy * (1.0 + (1.0 - e) * (1.0 - e) * 0.55 - sin(e * PI) * 0.05);
		p.y += -70.0 * (1.0 - e) * (1.0 - e) + 2.0 * sin(t * TAU / 3.0 + hg * TAU);
		do_sang = smoothstep(0.0, 0.09, te - so.x);
#endif
	} else if (loai == 5) {     // CUSTOM1: cỡ, trễ, lệch pha trôi của vật mang
		float u = fract((t - so.y) / 3.0) * 3.0 / 0.55;
		u = u < 1.0 ? u : 0.0;
		p += xoay(CUSTOM0.xy, u * 0.5) * so.x * (0.5 + 0.5 * sin(u * PI));
		p.y += 2.0 * sin(t * TAU / 3.0 + so.z * TAU);
		do_sang = pow(max(sin(u * PI), 0.0), 1.5) * step(HIEN - 0.2, te);
#ifdef DAY_DU
		p = mix(VERTEX, p, 1.0 + 0.2 * du.y);
#endif
	} else if (loai == 6) {     // CUSTOM1: cỡ, độ bay lên, lệch giờ, số vòng trong 6 giây
		float doi = fract(t * so.w / 6.0 + so.z);
		float kieu = chu_tren[bac].a;
		float goc = kieu > 0.5 ? doi * 6.0 + hg * 9.0 : 0.5 * sin(doi * 5.0 + hg * 40.0);
		vec2 g = CUSTOM0.xy * vec2(1.0, kieu > 0.5 ? 1.0 : 1.5);
		p += xoay(g, goc) * so.x * (1.0 - 0.45 * doi);
		p += vec2(26.0 * sin(doi * 5.0 + hg * 40.0) + (kieu > 0.5 ? 150.0 : 40.0) * doi * sign(p.x), kieu > 0.5 ? 70.0 * doi - 40.0 * sin(doi * PI) : -so.y * doi);
		do_sang = smoothstep(0.0, 0.12, doi) * (1.0 - smoothstep(0.55, 1.0, doi)) * (0.6 + 0.4 * sin(t * TAU + hg * 90.0)) * step(0.45, te);
	} else if (loai == 7) {     // VERTEX: chỗ bay tới; CUSTOM1: cỡ, tốc độ, góc
		float u = clamp((te - 0.25) / so.y, 0.0, 1.0);
		p = p * sqrt(u) + vec2(0.0, 60.0 * u * u) + xoay(CUSTOM0.xy * vec2(2.2, 1.0), so.z) * so.x;
		do_sang = te > 90.0 ? 0.0 : sin(u * PI);
	}
#ifdef DAY_DU
	if (loai == 1 || loai == 2) do_sang *= than_rong.w;
	if (loai >= 8 && loai <= 10) do_sang = lop_2 * smoothstep(0.72, 0.95, tg);
#endif
	if (do_sang <= 0.002) p = vec2(0.0);   // mảnh đang tắt thì gập lại, khỏi tô điểm ảnh
	VERTEX = p;
	cho = p;
	COLOR = vec4(1.0);
}

#ifdef DAY_DU
// Vàng nóng chảy: pháp tuyến từ trường khoảng cách soi vào một bầu trời giả, nhiễu trôi dọc theo nét bút.
vec3 vang_chay(float doc, vec2 g, float d, float y) {
	float doc_canh = 1.0 - smoothstep(0.0, 17.0, d);
	vec2 n = -g * doc_canh;
	vec2 nh = texture(nhieu, vec2(doc * 1.9 - du.x / 4.0, y * 0.35 + doc * 0.5)).rg;
	float r = 0.55 - 0.40 * n.y - 0.16 * n.x + (nh.r - 0.5) * 1.25 * (1.0 - 0.6 * doc_canh) + (nh.g - 0.5) * 0.35 + (0.45 - y) * 0.22;
	vec3 c = mix(vec3(0.60, 0.20, 0.02), vec3(0.95, 0.50, 0.06), smoothstep(0.05, 0.32, r));
	c = mix(c, vec3(1.0, 0.76, 0.20), smoothstep(0.30, 0.50, r));
	c = mix(c, vec3(1.0, 0.96, 0.72), smoothstep(0.58, 0.76, r));
	c = mix(c, vec3(1.0, 0.72, 0.22), smoothstep(0.84, 1.05, r));
	c += vec3(0.30, 0.22, 0.10) * exp(-pow((d - 3.0) / 1.8, 2.0)) * clamp(-n.y - 0.3 * n.x, 0.0, 1.0);
	return clamp(c, 0.0, 1.0);
}

float cach_net(sampler2D chu_a, vec2 uv, vec4 o) {
	return all(greaterThan(uv, o.xy)) && all(lessThan(uv, o.zw)) ? (texture(chu_a, uv).r - 0.5) * 192.0 : -96.0;
}

vec3 mo_sau(vec3 c) { return c * mix(0.74, 1.0, smoothstep(-0.55, 0.15, ro.w)); }

vec4 ve_day_du(float t, sampler2D anh, vec2 uv) {
	vec4 ra = vec4(0.0);
	float t12 = du.x;
	vec2 p = uv * 2.0 - 1.0;
	if (loai >= 8 && loai <= 10 && (ro.w > 0.0) != (goc_luot > 0.0)) return ra;
	if (loai == 8) {
		float s = ro.x / than_rong.x;
		float v = ro.y;
		float av = abs(v);
		float w = max(fwidth(v), 0.02);
		float lung = v * sign(ro.z);
		float vay_r = than_rong.y;
		// vệt sáng kéo sau đuôi
		if (s > 0.97) {
			float q = (s - 0.97) / 0.43;
			float h = exp(-v * v * 1.6) * pow(1.0 - q, 1.6) * smoothstep(0.06, 0.30, q) * 0.9;
			return vec4(mix(hao[bac].rgb, loi[bac].rgb, h) * h, h * 0.4);
		}
		float nz = sqrt(max(1.0 - v * v, 0.0));
		float sang = clamp(0.40 + 0.46 * lung + 0.26 * nz, 0.0, 1.0);
		vec3 c = mix(vec3(0.62, 0.18, 0.02), vec3(1.0, 0.63, 0.13), smoothstep(0.1, 0.66, sang));
		c = mix(c, vec3(1.0, 0.92, 0.56), smoothstep(0.66, 1.0, sang) * 0.8);
		// vảy: hai hàng cung tròn so le
		float min_vay = 1.0 - smoothstep(0.10, 0.28, w);
		vec2 q = vec2(ro.x / vay_r * 1.55, asin(clamp(v, -1.0, 1.0)) * 1.55);
		q.y += 0.5 * mod(floor(q.x), 2.0);
		vec2 f = vec2(fract(q.x), fract(q.y) - 0.5);
		float cung = length(vec2(1.0 - f.x, f.y * 1.25)) - 0.78;
		c *= 1.0 - 0.52 * min_vay * exp(-pow(cung * 9.0, 2.0)) * smoothstep(-0.45, -0.2, lung);
		c += vec3(0.24, 0.17, 0.05) * min_vay * exp(-pow((cung + 0.2) * 7.0, 2.0)) * smoothstep(-0.3, 0.2, lung);
		// bụng sáng có ngấn ngang
		float bung = smoothstep(-0.34, -0.46, lung) * abs(ro.z);
		vec3 cb = mix(vec3(0.90, 0.50, 0.14), vec3(1.0, 0.84, 0.48), nz) * (0.80 + 0.20 * smoothstep(0.15, 0.45, abs(fract(ro.x / vay_r * 1.05) - 0.5) * 2.0));
		c = mix(c, cb, bung);
		// ánh sáng chạy từ đầu xuống đuôi
		float chay = fract(ro.x / 750.0 - t12 / 3.0);
		c = mix(c, vec3(1.0, 0.98, 0.84), 0.45 * exp(-pow((chay - 0.5) * 7.0, 2.0)) * nz);
		c = mix(c, vec3(0.29, 0.08, 0.01), smoothstep(0.80 - w, 0.92, av));
		float dac = 1.0 - smoothstep(1.08 - w, 1.08 + w, av);
		// vây lưng nhọn ngả về sau
		float cao = lung - 1.0;
		float x = fract(ro.x / vay_r * 0.62 - cao * 0.50);
		float dinh = (1.05 * abs(ro.z)) * (0.12 + 0.88 * pow(1.0 - x, 0.8)) * smoothstep(0.0, 0.14, x) * smoothstep(1.0, 0.84, x) * (1.0 - 0.3 * s);
		float vay = (1.0 - smoothstep(dinh - w, dinh + w, cao)) * step(0.0, cao);
		vec3 cv = mix(vec3(0.90, 0.24, 0.04), vec3(1.0, 0.80, 0.28), clamp(cao / 0.9, 0.0, 1.0));
		cv = mix(cv, vec3(0.29, 0.08, 0.01), smoothstep(dinh - 0.26, dinh - 0.10, cao));
		c = mix(c, cv, vay * (1.0 - dac));
		dac = max(dac, vay);
		float h = exp(-max(av - 1.0, 0.0) * 1.9) * smoothstep(2.5, 1.7, av) * (0.55 + 0.14 * du.y);
		ra = vec4(mo_sau(c) * dac + hao[bac].rgb * h * (1.0 - dac), dac + h * 0.4 * (1.0 - dac));
	} else if (loai == 9) {
		ra = texture(anh, uv);
		ra.rgb = mo_sau(ra.rgb) * (1.0 + 0.10 * du.y);
	} else if (loai == 10) {
		float a = abs(ro.y);
		float w = fwidth(ro.y);
		vec3 c = mix(vec3(1.0, 0.90, 0.50), vec3(0.42, 0.12, 0.01), smoothstep(0.42, 0.62, a));
		float dac = 1.0 - smoothstep(1.0 - w * 1.5, 1.0, a);
		ra = vec4(mo_sau(c), 1.0) * dac * smoothstep(1.0, 0.9, ro.x);
	} else if (loai == 11) {
		// lửa liếm lên: tìm mép nét ở phía dưới điểm đang tô
		vec2 dv = vec2(1.0, 1.0) * 0.371 / vec2(textureSize(anh, 0));
		vec3 n = texture(nhieu, vec2(cho.x * 0.0031, cho.y * 0.0016 + t12 / 3.0)).rgb;
		vec3 n2 = texture(nhieu, vec2(cho.x * 0.0105 + 0.3, cho.y * 0.0030 + t12 / 2.0)).rgb;
		// kẹp giữa hai chữ hoặc nằm dưới một nét khác thì gần như tắt, chỉ để lửa ở mép trên cùng; cỡ nhỏ thì thấp và nhạt hơn
		float hai_ben = max(-cach_net(anh, uv + vec2(38.0, -6.0) * dv, so), -cach_net(anh, uv - vec2(38.0, 6.0) * dv, so));
		float thoang = smoothstep(16.0, 44.0, hai_ben) * smoothstep(8.0, 34.0, -cach_net(anh, uv - vec2(0.0, 46.0) * dv, so));
		float nho = smoothstep(1.8, 3.6, fwidth(cho.x));
		float cao = 74.0 * (1.0 + 0.40 * du.y) * mix(1.0, 0.62, nho) * mix(0.35, 1.0, thoang);
		float h_net = 0.0;
		float d = 0.0;
		for (int i = 0; i < 7; i++) {   // mỗi bước đi xuống đúng khoảng cách tới nét nên hội tụ nhanh và liền mạch
			d = cach_net(anh, uv + vec2((n.b - 0.5) * 0.9 * h_net + (n2.b - 0.5) * 44.0, h_net) * dv, so);
			h_net += max(-d - 3.0, 0.0) * 0.9;
		}
		float f = clamp(1.0 - h_net / cao, 0.0, 1.0) * smoothstep(-20.0, -4.0, d);
		float soi = f * 1.15 - (n.r * 0.35 + n2.r * 1.05 - 0.22);
		float dac = smoothstep(0.0, 0.10, soi) * smoothstep(0.04, 0.16, f);
		vec3 c = mix(vec3(0.95, 0.22, 0.02), vec3(1.0, 0.56, 0.08), smoothstep(0.02, 0.22, soi));
		c = mix(c, vec3(1.0, 0.80, 0.34), smoothstep(0.22, 0.60, soi) * 0.85);
		float h = f * f * 0.30 * thoang;
		dac *= mix(0.12, 1.0, thoang) * mix(1.0, 0.72, nho);
		ra = vec4(c * dac + hao[bac].rgb * h * (1.0 - dac), dac * 0.92 + h * 0.4 * (1.0 - dac));
	} else if (loai == 12) {
		vec2 q = p * vec2(430.0, 300.0);
		float r = length(q);
		float a = atan(q.y, q.x);
		float g1 = pow(0.5 + 0.5 * cos(a * 18.0 + TAU * t12 / 6.0), 26.0) * (0.6 + 0.4 * cos(a * 6.0 + TAU * t12 / 12.0));
		float g2 = pow(0.5 + 0.5 * cos(a * 26.0 - TAU * t12 / 6.0 + 1.0), 40.0) * 0.55;
		float mo = smoothstep(70.0, 150.0, r) * smoothstep(300.0, 130.0, r);
		float vong = exp(-pow((r - 196.0) / 3.5, 2.0)) * 0.32 * (0.6 + 0.4 * cos(a * 2.0 - TAU * t12 / 6.0));
		float quang = exp(-r * r / 14000.0) * 0.40;
		float g = ((g1 + g2) * mo * 0.62 + vong) * smoothstep(0.55, -0.35, p.y) + quang;
		ra = vec4(mix(hao[bac].rgb, vec3(1.0, 0.86, 0.48), clamp(g * 1.4 + 0.25, 0.0, 1.0)) * g, g * 0.35);
	} else if (loai == 13) {
		float te = ti.y;
		float roi = smoothstep(0.0, 0.20, te);
		float y = uv.y;
		float x = abs(p.x);
		float rong_c = mix(0.05, 0.30, smoothstep(0.16, 0.42, te)) * (1.0 - 0.75 * smoothstep(0.42, 0.75, te));
		float loi_c = exp(-pow(x / rong_c, 2.0)) + 0.35 * exp(-pow(x / (rong_c * 2.4), 2.0));
		float soc = 0.75 + 0.5 * texture(nhieu, vec2(p.x * 1.4, y * 0.10 - te * 1.6)).r;
		float g = loi_c * soc * smoothstep(roi + 0.02, roi - 0.12, y) * smoothstep(0.0, 0.35, y) * smoothstep(1.0 - 0.10 * x, 0.72, y + 0.25 * x) * (1.0 - smoothstep(0.42, 0.75, te));
		g = min(g, 1.0) * smoothstep(1.0, 0.6, x);
		ra = vec4(mix(hao[bac].rgb, vec3(1.0, 0.93, 0.68), smoothstep(0.25, 0.85, g)) * g, g * 0.6);
	} else if (loai == 14) {
		float r = length(p);
		float n = texture(nhieu, vec2(atan(p.y, p.x) / TAU * 2.0, r * 0.3)).r;
		float g = exp(-pow((r - 0.80 + (n - 0.5) * 0.12) * 17.0, 2.0)) + 0.30 * smoothstep(0.35, 0.8, r) * smoothstep(0.86, 0.78, r);
		g *= smoothstep(1.0, 0.92, r);
		ra = vec4(mix(hao[bac].rgb, vec3(1.0, 0.90, 0.58), g) * g, g * 0.5);
	} else if (loai == 15) {
		float n = texture(nhieu, p * 0.16 + hg * 5.0).r;
		float r = length(p) + (n - 0.5) * 0.9;
		float w = fwidth(r) + 0.03;
		float dac = 1.0 - smoothstep(0.72 - w, 0.72 + w, r);
		vec3 c = mix(vec3(0.09, 0.035, 0.015), vec3(1.0, 0.55, 0.10), smoothstep(0.50, 0.70, r) * 0.8);
		ra = vec4(c * dac, dac);
	}
	return ra;
}
#endif

void fragment() {
	float t = ti.x;
	vec4 ra = vec4(0.0);
	if (loai == 1 || loai == 2) {
		float dinh = loai == 1 ? so.x : 0.36;
		float dai = loai == 1 ? so.z * 1000.0 : 110.0;
		float s = clamp(UV.x, 0.0, 1.0);
		float v = UV.y;
		float day = pow(max(sin(PI * pow(s, log(0.5) / log(dinh))), 0.0), 1.25);
		float u = s * dai;
		float troi = t * mep[bac].a / 6.0;
		vec3 n = texture(nhieu, vec2(u * 0.0021 - troi * 2.0 + hg * 7.3, v * 0.7 + hg * 3.1)).rgb;
		vec3 m = texture(nhieu, vec2(u * 0.00085 - troi + hg * 2.7, v * 1.15 + (n.b - 0.5) * 0.45 + hg)).rgb;
		float gon = loi[bac].a;
		float a = abs(v + (n.b - 0.5) * 0.22 * day * gon) * DAY;
		float ria = day * (1.0 + (m.r - 0.5) * 1.15 * gon) - 0.03;
		float xe = smoothstep(0.66, 0.80, m.g) * smoothstep(0.35, 0.95, a / max(ria, 0.01)) * than[bac].a;
		float d = a - ria * (1.0 - 0.75 * xe);
		float w = fwidth(a) * 0.9 + 0.01;
		float dac = 1.0 - smoothstep(-w, w, d);
		float i = clamp(a / max(ria, 0.02), 0.0, 1.0);
		float soi = smoothstep(0.34, 0.66, m.g + (n.g - 0.5) * 0.35);
		vec3 c = mix(than[bac].rgb, loi[bac].rgb, soi * (1.0 - 0.45 * i));
		c = mix(c, mep[bac].rgb, smoothstep(0.35, 0.85, i + (0.5 - soi) * 0.6) * 0.7);
		c = mix(c, loi[bac].rgb, max(smoothstep(0.80, 0.95, i) * 0.7, ti.z * 0.6));
		float h = exp(-max(a - ria, 0.0) * 2.3) * day * pow(max(1.0 - v * v, 0.0), 2.0) * (0.55 + 0.5 * ti.z);
		float ho = xe * smoothstep(0.0, -0.15, a - ria);
		ra.rgb = c * dac + (hao[bac].rgb * h + mep[bac].rgb * 0.75 * ho) * (1.0 - dac);
		ra.a = dac + (h * 0.45 + ho * 0.55) * (1.0 - dac);
	} else if (loai == 3) {
		vec4 k = texture(TEXTURE, UV);
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec2 g = vec2(texture(TEXTURE, UV + vec2(px.x, 0.0)).r, texture(TEXTURE, UV + vec2(0.0, px.y)).r) - k.r;
		g *= 25.0;
		float d = (k.r - 0.5) * 192.0;
		float w = max(fwidth(d) * 0.7, 0.6);
		float hien = clamp((ti.y - 0.22) / 0.72, 0.0, 1.0) * 1.32 - 0.02;
		float rv = smoothstep(k.g - 0.02, k.g + 0.05, hien);
		float rm = smoothstep(k.b - 0.03, k.b + 0.10, hien - 0.02);
		float nong = rv * (1.0 - smoothstep(0.03, 0.30, hien - k.g));
#ifdef DAY_DU
		rm = rv = 1.0;
		nong = ti.y > so.x ? 0.85 * exp(-(ti.y - so.x) * 6.5) : 0.7;
#endif
		float trong_net = smoothstep(-w, w, d);
		float y = (cho.y + 122.0) / 237.0;
		vec3 c = mix(chu_tren[bac].rgb, chu_giua[bac].rgb, smoothstep(0.12, 0.62, y));
		c = mix(c, chu_duoi[bac].rgb, smoothstep(0.62, 1.05, y) * 0.8);
		float vat = clamp(1.0 - d / 13.0, 0.0, 1.0);
		float sg = dot(g, vec2(0.55, 0.83));
		c += (chu_tren[bac].rgb * 0.4) * clamp(sg, 0.0, 1.0) * vat;
		c -= (vec3(1.0) - chu_duoi[bac].rgb * 0.7) * clamp(-sg, 0.0, 1.0) * vat * 0.45;
		float quet = fract((t - 1.2) / 3.0) * 3.0 / 0.9 * 3.6 - 0.6;      // quét 0,9 giây mỗi 3 giây
		float x = (cho.x / (chu_giua[bac].a * 2.24) + 0.5) * 2.5 - cho.y * 0.0015;
		float tia = exp(-pow((x - quet) * 9.0, 2.0)) + 0.45 * exp(-pow((x - quet + 0.22) * 22.0, 2.0));
		tia = min(tia, 1.0) * step(1.2, ti.y);
#ifdef DAY_DU
		// ánh rồng hắt lên chữ khi bay ngang phía trước, và cả chữ ửng sáng ở cao trào
		float hat_sang = du.w * exp(-pow((cho.x - du.z) / 170.0, 2.0)) * smoothstep(-90.0, 110.0, cho.y);
		if (lop_0 > 0.5) {
			tia = 0.0;
			c = mix(vang_chay(k.g, g, d, y), c, 0.55 * smoothstep(2.5, 5.5, fwidth(d)));   // chữ nhỏ thì bớt dải tối cho dễ đọc
		}
		c *= 1.0 + 0.34 * du.y + 0.26 * hat_sang;                 // sáng lên mà vẫn giữ khối tối của vàng
		c = mix(min(c, vec3(1.0)), vec3(1.0, 0.93, 0.62), 0.16 * du.y);
#endif
		c = mix(c, vec3(1.0, 1.0, 0.97), clamp(max(tia * 0.9, nong), 0.0, 1.0));
		float ng = -d;
		float v = smoothstep(-w, w, 6.0 - ng);
		float tt = smoothstep(-w - 2.0, w + 2.0, 14.0 - ng);
		float h = exp(-max(ng - 5.0, 0.0) / 17.0) * (0.95 + 0.14 * sin(t * TAU / 3.0)) * smoothstep(92.0, 55.0, ng) * (0.35 + 0.45 * hao[bac].a);
#ifdef DAY_DU
		h *= (1.0 + 0.55 * du.y + 0.4 * hat_sang) * smoothstep(-0.02, 0.14, ti.y - so.x);   // chữ đang rơi chưa có quầng, kẻo lộ đường cắt
#endif
		float bong = 1.0 - smoothstep(0.15, 0.35, dot(hao[bac].rgb, vec3(0.333)));   // màu ánh tối thì thành bóng đổ, cho chữ trắng nổi trên nền sáng
		ra = vec4(hao[bac].rgb * h * (1.0 + nong), min(h * mix(0.45, 1.5, bong), 0.9));
		vec3 vien_c = vien[bac].rgb;
#ifdef DAY_DU
		// viền mực đậm và rộng hơn để chữ tách khỏi lửa
		tt = max(tt, 0.92 * smoothstep(24.0, 9.0, ng));
		vien_c = mix(vien_c, toi[bac].rgb * 0.75, 0.88 - 0.3 * nong);
#endif
		ra = mix(ra, vec4(toi[bac].rgb, 1.0), tt * 0.85);
		ra = mix(ra, vec4(mix(vien_c, chu_tren[bac].rgb, clamp(tia + nong, 0.0, 1.0)), 1.0), v);
#ifdef DAY_DU
		if (lop_0 > 0.5) {   // thành dày bên dưới nét, như khối vàng đúc
			float d2 = (texture(TEXTURE, UV - vec2(px.x * 1.0, px.y * 4.6)).r - 0.5) * 192.0;
			float day = smoothstep(-w, w, d2 + 1.0) * (1.0 - trong_net);
			ra = mix(ra, vec4(mix(vec3(0.36, 0.11, 0.01), vec3(0.93, 0.50, 0.08), clamp(d2 / 9.0, 0.0, 1.0)), 1.0), day);
		}
#endif
		ra = mix(ra, vec4(clamp(c, 0.0, 1.0), 1.0), trong_net);
		ra *= mix(rm, rv, smoothstep(-14.0, -4.0, d));
	} else if (loai == 4) {
		ra = texture(TEXTURE, UV);
		float quet = fract((t - 1.2) / 3.0) * 3.0 / 0.9 * 3.0 - 0.6;
		float x = (cho.x - so.y) / so.z + 0.6 - (cho.y - so.w) / so.z * 0.4;
		float tia = exp(-pow((x - quet) * 7.0, 2.0)) * 0.7 * step(1.2, ti.y);
		float loe = 0.8 * (1.0 - smoothstep(0.15, 0.5, ti.y - so.x));
#ifdef DAY_DU
		tia *= 0.55;
		// đá quý lóe lần lượt từ giữa ra
		float do_qui = smoothstep(0.25, 0.5, ra.r - max(ra.g, ra.b)) * step(ra.g, 0.5);
		float nhip = fract(t / 3.0 - abs(cho.x) / 420.0);
		float loe_da = lop_3 * do_qui * (exp(-pow((nhip - 0.35) * 9.0, 2.0)) + du.y);
		ra.rgb = min(ra.rgb + vec3(0.34, 0.16, 0.07) * loe_da, vec3(1.0));
		loe = max(loe, 0.35 * du.y);
#endif
		ra.rgb = mix(ra.rgb, mix(chu_tren[bac].rgb, chu_giua[bac].rgb, 0.35), smoothstep(0.93, 1.0, ra.a) * max(tia, loe) * smoothstep(0.2, 0.8, max(ra.r, max(ra.g, ra.b))));
	} else if (loai == 0) {
		vec2 p = UV * 2.0 - 1.0;
		float n = texture(nhieu, p * vec2(0.55, 0.22) + vec2(-t / 6.0, t / 3.0)).b;
		float l = length(p);
		float r = l + (n - 0.5) * 0.35;
		float ngoai = exp(-r * r * 4.2) * (1.0 - smoothstep(0.55, 1.0, l)) * (0.85 + 0.15 * sin(t * TAU / 3.0));
		vec2 q = p * vec2(1.75, 2.7);
		float sat = exp(-pow(dot(q, q), 1.4)) * 0.6;
		ra = vec4(hao[bac].rgb * ngoai * 0.42 + toi[bac].rgb * 0.6 * sat, min(1.0, ngoai * 0.14 + sat)) * hao[bac].a * smoothstep(0.0, HIEN * 0.27, ti.y - NEN_TRE);
#ifdef DAY_DU
	} else if (loai >= 8) {
		ra = ve_day_du(t, TEXTURE, UV);
#endif
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		float ria = smoothstep(1.0, 0.6, r);
		float g;
		vec3 c;
		if (loai == 5) {
			vec2 q = abs(p);
			g = (exp(-(q.x * 26.0 + q.y * 3.2)) + exp(-(q.y * 26.0 + q.x * 3.2)) + 0.9 * exp(-r * r * 60.0) + 0.25 * exp(-r * r * 9.0)) * ria;
			c = mix(hao[bac].rgb, vec3(1.0, 0.98, 0.9), clamp(g * 0.9, 0.0, 1.0));
		} else if (loai == 6 && chu_tren[bac].a > 0.5) {
			// lá mảnh hoặc cánh hoa bầu
			float x = p.x * 1.05;
			float be = chu_tren[bac].a > 1.5 ? 0.42 : 0.2;
			float d = abs(p.y) - be * pow(max(1.0 - x * x, 0.0), chu_tren[bac].a > 1.5 ? 0.6 : 1.0) * (1.0 + 0.35 * x);
			float w = fwidth(d) + 0.02;
			g = 1.0 - smoothstep(-w, w, d);
			c = mix(than[bac].rgb, loi[bac].rgb, clamp(0.45 + p.x * 0.5 - p.y, 0.0, 1.0));
		} else {
			g = smoothstep(0.34, 0.16, r) + 0.45 * exp(-r * r * 7.0) * ria;
			c = mix(hao[bac].rgb, loi[bac].rgb, clamp(g * 0.9, 0.0, 1.0));
		}
		g = min(g, 1.0);
		ra = vec4(c * g, g * 0.75);
	}
	COLOR = ra * do_sang * ti.w;
}
