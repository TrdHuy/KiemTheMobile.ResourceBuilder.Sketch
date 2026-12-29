shader_type canvas_item;
render_mode blend_premul_alpha;
// Chữ tài phú: mỗi bậc một hiệu ứng trên chính nét chữ, không khung, không mảng nền. Mỗi người một lệnh vẽ.
// Đơn vị: cỡ chữ là 100, chữ hoa cao khoảng 70. Mọi chuyển động lặp đúng 6 giây, trừ điện của Vô Song là ngẫu nhiên không lặp.
// Màu vẽ (modulate): r tiến độ xuất hiện, g pha riêng của người, b số bậc / 16, a độ mờ.
// CUSTOM0.w là loại mảnh: 0 chữ, 1 bụi bay lên, 2 sao lóe, 7 tia điện tóe từ viền chữ.
// TEXTURE: r khoảng cách tới mép nét, g thứ tự đi bút từ đầu tới cuối chữ.
uniform sampler2D nhieu : repeat_enable, filter_linear;
uniform vec4 tren[10];       // rgb; a nửa bề rộng chữ
uniform vec4 giua[10];       // rgb; a tung độ chân chữ
uniform vec4 duoi[10];
uniform vec4 vien[10];       // rgb; a bề dày viền
uniform vec4 sang[10];
uniform vec4 goc_dien[64];   // điểm trên mép viền chữ Vô Song: x, y, góc hướng ra ngoài, số của điểm bắc cầu sang (-1 là phóng ra ngoài); 44 điểm đầu là phóng ra ngoài
const float KY = 6.0;
const int KHE = 8;           // số khe điện, khớp với "dien" trong cau-hinh/tai-phu.json
varying flat int bac;
varying flat int loai;
varying flat vec4 so;
varying flat vec4 ti;        // x giờ trong vòng lặp, y tiến độ xuất hiện, z độ lóe theo cú điện lớn, w độ mờ
varying vec2 cho;
varying float hat;
varying vec4 men;            // tia điện: nửa bề dày lõi, độ sáng, phần, vị trí dọc tia

// Số ngẫu nhiên 0..1 từ ba số nguyên, dùng số nguyên để mọi GPU ra như nhau.
uint bam(uint a, uint b, uint c) {
	uint h = a * 374761393u + b * 668265263u + c * 2246822519u + 97u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return h ^ (h >> 16u);
}
float rd(uint a, uint b) { return float(bam(a, b, 11u) & 0xffffffu) / 16777215.0; }

// Cú điện đang sống ở một khe: x tuổi 0..1 (âm là không có), y đời (giây), z 1 nếu là cú lớn. ma: mã riêng của cú.
// Mỗi khe có nhịp dài khác nhau; lúc dồn lúc lặng do mật độ đổi ngẫu nhiên từng 0,42 giây.
// Khe 0 nhịp ngắn và cú nào cũng tóe, nên không khi nào lặng quá 0,5 giây.
vec3 cu_dien(int khe, float g, uint hat_giong, out uint ma) {
	float dai = khe == 0 ? 0.28 : 0.43 + 0.053 * float(khe);
	float k = floor(g / dai);
	ma = bam(uint(k), uint(khe) + 5u, hat_giong);
	float lon = step(rd(ma, 1u), 0.08);
	float doi = mix(mix(0.08, 0.21, rd(ma, 2u)), 0.25, lon);
	float dau = k * dai + rd(ma, 3u) * (dai - doi);
	float nhip = floor(dau / 0.42);
	float cum = rd(bam(uint(nhip), 91u, hat_giong), 4u);
	float day_ = khe == 0 ? 1.0 : cum < 0.45 ? 0.0 : cum < 0.75 ? 0.3 : 0.9;
	float tuoi = (g - dau) / doi;
	return vec3(rd(ma, 5u) < day_ && tuoi >= 0.0 && tuoi < 1.0 ? tuoi : -1.0, doi, lon);
}

// Nút thứ i trên n của một đường gãy khúc từ a tới b. cong: độ võng, bien: biên độ gãy, neo: 1 nếu đầu cuối cũng phải đứng yên.
vec2 nut(float i, float n, vec2 a, vec2 b, vec2 cong, float bien, float neo, uint h, vec4 gioi) {
	float u = i / n;
	vec2 v = normalize(b - a + vec2(0.001, 0.0));
	float lech = (rd(h, uint(i + 20.5)) * 2.0 - 1.0) * bien * (i < 0.5 ? 0.0 : i > n - 0.5 ? 1.0 - neo : 1.0);
	vec2 q = mix(a, b, u) + cong * 4.0 * u * (1.0 - u) + vec2(-v.y, v.x) * lech;
	return clamp(q, gioi.xy, gioi.zw);
}

void vertex() {
	bac = int(COLOR.b * 16.0 + 0.5);
	loai = int(CUSTOM0.w + 0.5);
	so = CUSTOM1;
	float t = fract(TIME / KY + COLOR.g) * KY;
	float g_dien = TIME + COLOR.g * 613.0;            // giờ riêng của từng người, không lặp
	uint hat_giong = uint(COLOR.g * 4096.0 + 0.5);
	float loe = 0.0;
	if (bac == 9 && loai != 7) for (int i = 0; i < KHE; i++) {
		uint ma;
		vec3 c = cu_dien(i, g_dien, hat_giong, ma);
		if (c.x >= 0.0 && c.z > 0.5) loe = max(loe, 1.0 - c.x);
	}
	ti = vec4(t, COLOR.r, loe, COLOR.a);
	vec2 p = VERTEX;
	hat = 1.0;
	cho = p;
	if (loai == 1) {            // CUSTOM1: lệch giờ, cỡ, tầm bay, trôi ngang
		float u = fract(t / 2.0 + so.x);
		p += vec2(so.w * u + 3.0 * sin(TAU * (u + so.x)), -so.z * u) + CUSTOM0.xy * (bac == 1 ? vec2(0.85) : vec2(0.62, 1.35)) * so.y * (1.0 - 0.5 * u);   // hạt thuôn theo chiều bay để không lẫn với dấu chữ
		hat = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.55, 1.0, u));
	} else if (loai == 2) {     // CUSTOM1: lệch giờ, cỡ, số tia đôi, lệch góc
		float u = fract(t / 3.0 + so.x) / 0.36;
		hat = u < 1.0 ? sin(u * PI) : 0.0;
		float g = so.w + 0.5 * u;
		p += mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * CUSTOM0.xy * so.y * (0.35 + 0.65 * hat);
	}
	if (loai > 0) cho = CUSTOM0.xy;
	men = CUSTOM1;
	if (loai == 7) {     // tia điện: chọn ngẫu nhiên điểm gốc, hướng, độ dài rồi dựng đường gãy khúc
		uint ma;
		vec3 c = cu_dien(int(CUSTOM1.x + 0.5), g_dien, hat_giong, ma);
		hat = 0.0;
		if (c.x >= 0.0 && COLOR.r > 0.95) {
			bool ngoai_ = c.z > 0.5 || rd(ma, 14u) < 0.75;        // ba phần tư số cú phóng ra ngoài, còn lại bắc cầu sang nét bên cạnh
			vec4 D = goc_dien[ngoai_ ? int(rd(ma, 10u) * 43.99) : 44 + int(rd(ma, 10u) * 19.99)];
			vec2 N = vec2(cos(D.z), sin(D.z));
			vec4 gioi = vec4(-tren[bac].a - 80.0, giua[bac].a - 101.0, tren[bac].a + 34.0, giua[bac].a + 54.0);     // không chạm thanh máu và tên
			vec2 dau = D.xy - N * 2.0;
			float goc = 0.0;
			float cho_trong = -1.0;
			for (uint j = 0u; j < 3u; j++) {        // bốc ba hướng, lấy hướng còn nhiều chỗ nhất để tia vươn dài
				float g3 = D.z + (rd(ma, 40u + j) - 0.5) * 1.5;
				vec2 toi = vec2(cos(g3), sin(g3));
				vec2 con = (mix(gioi.xy, gioi.zw, step(0.0, toi)) - dau) / (toi + (step(0.0, toi) * 2.0 - 1.0) * 0.001);
				float x = min(min(con.x, con.y), 70.0) * mix(0.7, 1.0, rd(ma, 44u + j));
				if (x > cho_trong) {
					cho_trong = x;
					goc = g3;
				}
			}
			float dai = min(c.z > 0.5 ? mix(74.0, 94.0, rd(ma, 12u)) : mix(34.0, 68.0, rd(ma, 12u)), max(cho_trong * (c.z > 0.5 ? 1.3 : 1.0), 14.0));
			vec2 cuoi = dau + dai * vec2(cos(goc), sin(goc));
			vec2 cong = vec2(-sin(goc), cos(goc)) * (rd(ma, 13u) - 0.5) * 10.0;
			float neo = 0.0;
			if (!ngoai_) {
				vec4 D2 = goc_dien[int(D.w + 0.5)];
				cuoi = D2.xy;
				cong = (N + vec2(cos(D2.z), sin(D2.z))) * mix(6.0, 12.0, rd(ma, 15u));
				neo = 1.0;
			}
			uint doi_dang = bam(ma, uint(c.x * mix(2.0, 3.99, rd(ma, 16u))), 3u);     // đổi dạng 2 tới 3 lần trong đời
			float phan = CUSTOM0.z;
			float i = CUSTOM0.x;
			float n = CUSTOM1.y;
			float bien = length(cuoi - dau) * mix(0.11, 0.18, rd(doi_dang, 17u));
			float nho = 1.0;
			uint h = doi_dang;
			float co = 1.0;
			if (phan > 0.5 && phan < 2.5) {        // nhánh mọc từ giữa thân, chĩa lệch hướng
				float cho_ = phan < 1.5 ? 2.0 : 4.0;
				vec2 a = nut(cho_, 6.0, dau, cuoi, cong, bien, neo, doi_dang, gioi);
				float g2 = atan(cuoi.y - dau.y, cuoi.x - dau.x) + (phan < 1.5 ? 1.0 : -1.0) * (rd(ma, 18u) < 0.5 ? 1.0 : -1.0) * mix(0.40, 0.80, rd(doi_dang, 19u + uint(phan)));
				co = step(rd(ma, 21u + uint(phan)), phan < 1.5 ? 0.85 : 0.4);
				cuoi = a + vec2(cos(g2), sin(g2)) * (length(cuoi - dau) * mix(0.32, 0.50, rd(ma, 24u + uint(phan)))) * (c.z > 0.5 ? 1.3 : 1.0);
				dau = a;
				cong = vec2(0.0);
				bien = 3.6;
				neo = 0.0;
				nho = 0.68;
				h = bam(doi_dang, uint(phan), 9u);
			}
			float sang_ = mix(0.75, 1.0, rd(doi_dang, 30u)) * (1.0 - smoothstep(0.6, 1.0, c.x));
			float loi = (c.z > 0.5 ? 6.0 : mix(4.0, 4.9, rd(ma, 31u))) * nho * mix(1.0, 0.30, pow(i / n, 2.0)) * (0.55 + 0.45 * sang_);
			if (phan > 2.5) {
				p = D.xy + CUSTOM0.xy * (c.z > 0.5 ? 22.0 : 14.0) * (0.6 + 0.4 * sang_);
				cho = CUSTOM0.xy;
			} else {
				vec2 q = nut(i, n, dau, cuoi, cong, bien, neo, h, gioi);
				vec2 v = nut(min(i + 1.0, n), n, dau, cuoi, cong, bien, neo, h, gioi) - nut(max(i - 1.0, 0.0), n, dau, cuoi, cong, bien, neo, h, gioi);
				v = normalize(v + vec2(0.001, 0.0));
				cho = vec2(CUSTOM0.y * (loi + 7.0), i / n);
				if (i > n - 0.5 && neo < 0.5) cho.x *= 0.12;        // đầu tia nhọn
				p = q + vec2(-v.y, v.x) * cho.x;
			}
			men = vec4(loi, sang_, phan, max(nho < 1.0 ? 0.45 : 0.0, i / n));
			hat = co;
		}
	}
	VERTEX = hat > 0.0 ? p : vec2(0.0);
	COLOR = vec4(1.0);
}

float cach(sampler2D a, vec2 uv) { return (texture(a, uv).r - 0.5) * 64.0; }

// Như trên cho ô đã nới lên trên: quá mép ảnh thì giữ giá trị ở mép rồi trừ thêm quãng vượt. o: uv mỗi đơn vị, mép trên.
float cach_noi(sampler2D a, vec2 uv, vec3 o) { return cach(a, vec2(uv.x, max(uv.y, o.z))) - max(o.z - uv.y, 0.0) / o.y; }

// Vệt sáng ngang nghiêng theo dáng chữ, đi từ trái sang phải. x, rong theo đơn vị chữ.
float vet(vec2 p, float x, float rong) { float d = (p.x + p.y * 0.35 - x) / rong; return exp(-d * d); }

// Lòng chữ kiểu dải sao xoáy quanh tâm chữ, bậc 6 và 7 dùng chung. x dải sáng, y mảng tối, z sao nhấp nháy. n: nhiễu tại điểm đang tô.
vec3 dai_sao(vec2 p, float chan, float t, vec2 n) {
	vec2 q = (p - vec2(0.0, chan - 35.0)) / vec2(150.0, 90.0);
	float a = atan(q.y, q.x) / TAU + 0.35 * length(q) - t / 3.0;
	float dai = 0.5 + 0.5 * sin(TAU * (2.0 * a + (n.r - 0.5) * 0.8));
	vec2 o = (p + vec2(t * 60.0 / KY, 0.0)) / 20.0;       // mỗi ô lưới một ngôi sao, trôi chậm và nhấp nháy
	vec2 so_o = fract(sin(vec2(dot(mod(floor(o), vec2(3.0, 64.0)), vec2(12.7, 31.1)), dot(mod(floor(o), vec2(3.0, 64.0)), vec2(26.9, 18.3)))) * 4375.5);
	float nhay = 0.5 + 0.5 * sin(TAU * (t / 1.5 + so_o.x));
	float ss = smoothstep(0.30, 0.08, length(fract(o) - 0.25 - 0.5 * so_o));
	return vec3(smoothstep(0.45, 0.95, dai), smoothstep(0.52, 0.66, n.g) * (1.0 - smoothstep(0.3, 0.7, dai)), ss * nhay);
}

void fragment() {
	vec3 mau = sang[bac].rgb;
	if (bac == 7 || bac == 8) mau = fract(so.x * 7.0) < 0.5 ? vec3(1.0, 0.86, 0.32) : vec3(1.0, 0.40, 0.12);     // tàn lửa hai màu
	vec4 ra = vec4(0.0);
	float t = ti.x;
	if (loai == 1) {
		float r = length(cho);
		float a = smoothstep(1.0, 0.25, r) * hat;
		ra = vec4(mix(mau, vec3(1.0), smoothstep(0.6, 0.0, r) * 0.7) * a, a * 0.75);
	} else if (loai == 2) {
		vec2 v = abs(cho);
		float tia = max(0.0, 1.0 - length(v)) * max(0.08 / (v.x + 0.03), 0.08 / (v.y + 0.03));
		if (so.z > 2.5) {       // tinh thể sáu cánh
			vec2 w = abs(mat2(vec2(0.5, 0.866), vec2(-0.866, 0.5)) * cho);
			vec2 q = abs(mat2(vec2(0.5, -0.866), vec2(0.866, 0.5)) * cho);
			tia = max(0.0, 1.0 - length(v)) * 0.09 * (1.0 / (v.y + 0.03) + 1.0 / (w.y + 0.03) + 1.0 / (q.y + 0.03)) * 0.7;
		}
		float a = clamp(tia, 0.0, 1.0) * hat;
		ra = vec4(mix(mau, vec3(1.0), a) * a, a * 0.8);
	} else if (loai == 7) {     // tia điện: gốc trắng, ngọn vàng cam, mép sẫm để thấy trên nền sáng
		if (men.z > 2.5) {
			float a = max(0.0, 1.0 - length(cho)) * men.y;
			ra = vec4(mix(vec3(1.0, 0.80, 0.18), vec3(1.0), smoothstep(0.25, 0.7, a)), 0.85) * min(a * 1.7, 1.0);
		} else {
			float w = abs(cho.x);
			vec3 c = mix(vec3(1.0), vec3(1.0, 0.96, 0.74), smoothstep(0.5, 0.8, men.w));
			c = mix(c, vec3(1.0, 0.88, 0.30), smoothstep(0.7, 1.0, men.w));
			float loi = smoothstep(men.x + 0.7, men.x - 0.7, w);
			ra = vec4(0.42, 0.14, 0.0, 1.0) * smoothstep(men.x + 2.6, men.x + 0.2, w) * 0.5;
			ra += vec4(1.0, 0.76, 0.14, 0.45) * 0.85 * smoothstep(men.x + 7.0, men.x, w) * (1.0 - ra.a);
			ra = mix(ra, vec4(c, 1.0), loi) * smoothstep(0.0, 0.35, men.y);
		}
	} else {
		vec2 uv = UV;
		vec2 p = cho;
		float nua = tren[bac].a;
		float chan = giua[bac].a;
		if (bac == 4) {         // nét gợn theo gió
			float g = sin(TAU * (p.x / 150.0 - t / 1.5));
			uv += so.xy * vec2(1.6 * g * (chan - p.y) / 70.0, 2.4 * sin(TAU * (p.x / 190.0 - t / 2.0)));
		}
		vec4 h = texture(TEXTURE, vec2(uv.x, max(uv.y, so.z)));
		float d = cach_noi(TEXTURE, uv, so.xyz);
		float px = max(fwidth(p.y), 0.01);
		float trong = clamp(d / px + 0.5, 0.0, 1.0);
		float bo = clamp((d + vien[bac].a) / px + 0.5, 0.0, 1.0);
		float y = clamp((chan - p.y) / 72.0, 0.0, 1.0);     // 0 chân chữ, 1 đỉnh chữ hoa
		vec3 c = y > 0.5 ? mix(giua[bac].rgb, tren[bac].rgb, y * 2.0 - 1.0) : mix(duoi[bac].rgb, giua[bac].rgb, y * 2.0);
		vec3 v = vien[bac].rgb;
		vec4 e = vec4(0.0);     // phần nằm ngoài nét, vẽ đè lên viền
		float ria = smoothstep(5.0, 0.5, d);                // mép trong của nét
		vec3 n = texture(nhieu, p / 190.0 + vec2(0.0, t / KY)).rgb;
		if (bac == 0) {         // Siêu Phàm: ánh sáng lướt đều
			float x = mix(-nua - 80.0, nua + 80.0, fract(t / 2.0));
			float s = vet(p, x, 24.0);
			c = mix(c * mix(vec3(1.0), vec3(0.60, 0.62, 0.66), vet(p, x, 62.0)), vec3(1.0), s);   // vùng tối hai bên làm vệt sáng nổi lên
			v = mix(v, vec3(0.62, 0.65, 0.70), s * 0.55);
		} else if (bac == 1) {  // Xuất Trần: nét tan dần thành bụi ở phía trên
			float s = smoothstep(0.50, 0.72, n.g + 0.25 * (y - 0.5));
			c = mix(c, vec3(0.90, 1.0, 0.72), s * 0.8);
			e = vec4(mau, 1.0) * smoothstep(-13.0, 0.0, d) * smoothstep(0.62, 0.78, n.b) * 0.3;
		} else if (bac == 2) {  // Lăng Tuyệt: sương giá lan dọc nét rồi rút
			float f = smoothstep(0.0, 3.6, t) * 1.25 - 0.1;
			float k = texture(nhieu, p / 60.0).b;
			float s = smoothstep(f + 0.02, f - 0.10, h.g + (k - 0.5) * 0.25) * (1.0 - smoothstep(4.6, 6.0, t));
			float bien_ = smoothstep(0.10, 0.0, abs(h.g - f)) * step(0.02, t) * (1.0 - smoothstep(3.6, 4.0, t));
			c = mix(c, mix(vec3(0.42, 0.95, 0.70), vec3(0.88, 1.0, 0.95), smoothstep(0.46, 0.62, k)), s * 0.8);
			c = mix(c, vec3(1.0), bien_);
			e = vec4(0.78, 1.0, 0.90, 1.0) * s * smoothstep(-7.0 * k - 1.0, 0.0, d) * smoothstep(0.45, 0.60, k) * 0.7;
		} else if (bac == 3) {  // Kinh Thế: tia sét chạy giữa các nét, thỉnh thoảng chớp cả chữ
			float khung = floor(t * 10.0 + 0.01);
			float chop = 0.0;
			for (int i = 0; i < 2; i++) {
				float dot_ = floor(t / 0.6 + float(i) * 0.5);
				float tuoi = fract(t / 0.6 + float(i) * 0.5);
				float r = fract(sin(mod(dot_, 10.0) * 37.7 + float(i) * 11.3) * 4375.5);
				float x0 = mix(-nua, nua - 90.0, r);
				float s = (p.x - x0) / 90.0;
				float mep = smoothstep(0.0, 0.08, s) * smoothstep(1.0, 0.92, s);
				float k = floor(s * 8.0);                       // đường gấp khúc 8 đoạn, đổi hình 10 lần mỗi giây
				vec2 cao = fract(sin(vec2(k, k + 1.0) * 12.99 + khung * 7.31 + r * 40.0) * 4375.5) * 46.0 - 23.0;
				float ys = chan - 36.0 + (r - 0.5) * 24.0 + mix(cao.x, cao.y, fract(s * 8.0));
				float doc = (cao.y - cao.x) * 8.0 / 90.0;
				float q = abs(p.y - ys) / sqrt(1.0 + doc * doc);
				float sac = (1.0 - smoothstep(0.14, 0.38, tuoi));
				chop += sac * mep * (smoothstep(3.4, 1.2, q) + 0.22 * exp(-q / 5.0));
			}
			float nhay = exp(-6.0 * fract(t / 3.0) * 3.0) + 0.7 * exp(-6.0 * abs(fract(t / 3.0) * 3.0 - 0.22));
			c = mix(c, vec3(0.94, 1.0, 1.0), clamp(nhay + chop, 0.0, 1.0));
			v = mix(v, vec3(0.02, 0.26, 0.62), clamp(nhay, 0.0, 1.0));
			e = vec4(mix(vec3(0.35, 0.88, 1.0), vec3(1.0), clamp(chop, 0.0, 1.0)), 1.0) * clamp(chop, 0.0, 1.0) * smoothstep(-26.0, -14.0, d);
		} else if (bac == 4) {  // Ngự Không: vệt gió cuốn qua chữ
			float g = 0.0;
			for (int i = 0; i < 3; i++) {
				float u = fract(t / 2.0 + float(i) * 0.37);
				float x = mix(-nua - 20.0, nua + 130.0, u);
				float yy = chan - 14.0 - 24.0 * float(i) + 12.0 * sin(p.x / 34.0 + float(i) * 2.0);
				float duoi_ = (x - p.x) / 110.0;
				g = max(g, smoothstep(8.0, 3.0, abs(p.y - yy) / (0.35 + 0.65 * (1.0 - clamp(duoi_, 0.0, 1.0)))) * smoothstep(0.0, 0.12, duoi_) * (1.0 - smoothstep(0.2, 1.0, duoi_)));
			}
			c = mix(c, vec3(0.82, 0.92, 1.0), g * 0.5);
			e = vec4(mau, 1.0) * g * 0.6 * smoothstep(-13.0, -5.0, d);
			e += vec4(0.20, 0.52, 1.0, 0.6) * (0.50 + 0.15 * sin(TAU * t / 3.0)) * exp((d + 7.0) / 6.0) * smoothstep(-6.0, -8.5, d) * smoothstep(-26.0, -14.0, d) * (1.0 - e.a);
		} else if (bac == 5) {  // Hỗn Thiên: dải sao xoáy trong lòng chữ
			vec3 k = dai_sao(p, chan, t, n.rg);
			c = mix(c, vec3(0.84, 0.74, 1.0), k.x);
			c = mix(c, vec3(0.38, 0.18, 0.86), k.y * 0.8);
			c = mix(c, vec3(1.0), k.z);
			c = mix(c, vec3(0.76, 0.66, 1.0), ria * 0.4);
		} else {                // bốn bậc cuối: lửa ở mép trên, ánh nóng sát viền, lòng chữ mỗi bậc một kiểu
			float ngoai = mix(0.1, 1.0, smoothstep(0.4, 0.66, y));   // chừa lòng chữ cho dễ đọc
			if (bac == 7 || bac == 8) {   // Tiềm Long, Chí Tôn: lửa cao, lưỡi vàng lưỡi đỏ xen nhau
				float h_ = 99.0;   // quãng từ điểm này xuống tới mép trên của nét
				float lac = (texture(nhieu, vec2(p.x / 130.0, p.y / 120.0 + t * 2.0 / KY)).r - 0.5) * 1.1;
				for (float o = 0.0; o < 34.0; o += 6.5) h_ = min(h_, o + 2.0 * max(-cach_noi(TEXTURE, UV + so.xy * vec2(lac * o, o), so.xyz), 0.0));
				float qx = p.x + 5.0 * sin(TAU * (p.y / 75.0 + p.x / 210.0 + t / 1.5));      // lưỡi lửa uốn lượn
				float cot = texture(nhieu, vec2(qx / 120.0, p.y / 330.0 + t * 2.0 / KY)).g * 0.6 + texture(nhieu, vec2(qx / 85.0 + 0.4, p.y / 220.0 + t * 3.0 / KY)).r * 0.4;
				float k = h_ / (22.0 * smoothstep(0.36, 0.60, cot) + (bac == 8 ? 18.0 : 15.0));       // ngọn cao thấp theo từng lưỡi
				float l = smoothstep(1.0, 0.62, k) * (1.0 - 0.9 * bo) * smoothstep(0.42, 0.6, y);
				float xen = texture(nhieu, vec2(qx / 150.0 + 0.37, p.y / 400.0 + t / KY)).b;        // lưỡi nào màu nào
				float hai = smoothstep(0.36, 0.72, k + (xen - 0.5) * 1.6);
				vec3 lua = mix(vec3(1.0, 0.98, 0.62), vec3(1.0, 0.70, 0.08), smoothstep(0.15, 0.8, k));
				if (bac == 7) lua = mix(lua, mix(vec3(1.0, 0.66, 0.16), vec3(0.98, 0.26, 0.04), smoothstep(0.3, 0.95, k)), hai);
				else lua = mix(lua, mix(vec3(1.0, 0.34, 0.10), vec3(0.90, 0.03, 0.05), smoothstep(0.3, 0.95, k)), smoothstep(0.35, 0.6, k + (xen - 0.5) * 0.8));     // Chí Tôn: lõi vàng, vỏ đỏ thẫm
				e = vec4(lua, 1.0) * l * ngoai * 0.95;
			} else {               // Sồ Phượng, Vô Song: lửa thấp bám mép
				float q = (mix(-nua - 50.0, nua + 190.0, fract(t / 3.0)) - p.x) / 50.0;       // Sồ Phượng: đợt lửa sáng quét từ trái sang phải
				float dot_ = bac == 6 ? smoothstep(-0.5, 0.0, q) * exp(-max(q, 0.0)) : 0.0;
				float to = bac == 9 ? 0.86 : 0.98 + 0.16 * dot_;
				vec3 w = texture(nhieu, p / 80.0 + vec2(0.0, t * 4.0 / KY)).rgb;
				vec2 gio = (w.rb - 0.5) * vec2(34.0, bac == 6 ? 20.0 : 14.0);
				float duoi1 = cach(TEXTURE, UV + so.xy * (vec2(0.0, 8.0 * to) + gio * 0.5));
				float duoi2 = cach(TEXTURE, UV + so.xy * (vec2(0.0, (bac == 6 ? 18.0 : 15.0) * to) + gio));
				float luoi = texture(nhieu, vec2(p.x / 85.0, p.y / 150.0 + t * 4.0 / KY)).g;
				float l1 = smoothstep(-1.0, 4.0, duoi1) * smoothstep(0.32, 0.44, luoi * to);
				float l2 = smoothstep(-1.0, 4.0, duoi2) * smoothstep(0.44, 0.56, luoi * to);
				float l = max(l1, l2) * (1.0 - trong) * (bac == 9 ? 0.7 : 1.0);
				vec3 goc_lua = bac == 6 ? vec3(0.86, 0.18, 0.92) : vec3(1.0, 0.74, 0.05);
				vec3 ngon = bac == 6 ? vec3(1.0, 0.66, 0.94) : vec3(1.0, 0.96, 0.50);
				e = vec4(mix(goc_lua, ngon, l1 * clamp(smoothstep(0.42, 0.62, luoi) + dot_, 0.0, 1.0)), 1.0) * l * ngoai * 0.95 * smoothstep(-31.0, -25.0, d);
				if (bac == 6) {
					vec3 k = dai_sao(p, chan, t, n.rg);         // không vẽ sao, để khỏi lẫn với lửa
					c = mix(c, vec3(1.0, 0.76, 0.96), k.x);
					c = mix(c, vec3(0.66, 0.05, 0.62), k.y * 0.8);
					c = mix(c, vec3(1.0, 0.68, 0.96), ria * 0.35);
				}
			}
			vec4 am = bac == 7 ? vec4(1.0, 0.42, 0.08, 0.6) * 0.45 : bac == 8 ? vec4(1.0, 0.22, 0.10, 0.6) * 0.75 : vec4(1.0, 0.84, 0.12, 0.55) * (0.92 + 0.15 * ti.z);
			if (bac != 6) e += am * exp((d + 7.0) / (bac == 9 ? 9.0 : 4.5)) * smoothstep(-6.0, -8.5, d) * smoothstep(bac == 9 ? -30.0 : -22.0, -14.0, d) * (1.0 - e.a);   // ánh nóng sát viền
			if (bac == 7) {        // vảy rồng óng ánh, lợp hàng trên đè lên hàng dưới
				vec2 q = p / vec2(20.0, 11.0);
				float hang = floor(q.y);
				float ox = fract(q.x + 0.5 * mod(hang, 2.0)) - 0.5;
				float oy = fract(q.y);
				float vay = length(vec2(ox * 20.0, oy * 11.0)) / 11.0;
				if (vay > 1.0) vay = length(vec2((0.5 - abs(ox)) * 20.0, (1.0 - oy) * 11.0)) / 11.0;
				float ong = 0.5 + 0.5 * sin(TAU * (p.x / 130.0 + hang * 0.13 - t / 2.0));
				c *= mix(1.08, 0.76, smoothstep(0.62, 1.0, vay));
				c = mix(c, vec3(1.0, 0.92, 0.48), ong * ong * smoothstep(1.0, 0.3, vay) * 0.7);
			} else if (bac == 8) {  // dung nham vàng chảy trong hồng ngọc, từ trái sang phải và hơi xuống, còn lửa ngoài bốc lên
				float xa = smoothstep(0.8, 2.6, px);        // cỡ nhỏ: mảng sáng to và mềm thay cho gân mảnh
				float gi = t / KY;                          // mọi lớp trôi số nguyên lần cỡ nhiễu nên lặp liền
				vec2 uon = texture(nhieu, p / 240.0 + vec2(-1.0, 1.0) * gi).rb - 0.5;
				vec2 q = p / 270.0 + uon * 0.30;
				float a1 = texture(nhieu, q + vec2(-2.0, -1.0) * gi).r;
				float a2 = texture(nhieu, q * 1.2 + 0.31 + vec2(-3.0, 1.0) * gi).g;
				float g = abs(a1 + a2 - 1.0);               // hai lớp trôi lệch nhau nên gân tách ra rồi nhập lại
				float cuon = texture(nhieu, p / 170.0 + uon * 0.3 + vec2(-1.0, -1.0) * gi).b;
				float chay = 0.5 + 0.5 * sin(TAU * (p.x / 120.0 + a1 * 1.5 - t / 1.0));      // đốm sáng chạy dọc gân, nhanh hơn dòng chảy
				c = mix(c, vec3(0.52, 0.0, 0.07), smoothstep(0.54, 0.36, cuon) * (0.7 - 0.4 * xa));      // nền đỏ cuộn chỗ đậm chỗ sáng
				c = mix(c, vec3(1.0, 0.16, 0.12), smoothstep(0.52, 0.68, cuon) * 0.6);
				float am_ = smoothstep(0.30, 0.06, g);
				float gan = smoothstep(0.13, 0.05, g);
				vec3 to = mix(c, vec3(1.0, 0.30, 0.04), am_ * (0.45 + 0.4 * chay));
				to = mix(to, mix(vec3(1.0, 0.60, 0.06), vec3(1.0, 0.97, 0.66), chay), gan);
				float mang = 0.5 * (texture(nhieu, p / 330.0 + uon * 0.2 + vec2(-2.0, -1.0) * gi).g + texture(nhieu, p / 270.0 + 0.4 + vec2(-2.0, 0.0) * gi).r);
				vec3 be = mix(c, vec3(1.0, 0.36, 0.05), smoothstep(0.42, 0.54, mang) * 0.85);
				be = mix(be, vec3(1.0, 0.82, 0.30), smoothstep(0.51, 0.61, mang));
				c = mix(to, be, xa);
				c = mix(c, vec3(1.0, 0.62, 0.52), ria * smoothstep(0.55, 1.0, y) * 0.5);   // cạnh trên bắt sáng như đá mài
			} else if (bac == 9) {  // vàng nóng chảy
				float nong = texture(nhieu, vec2(p.x / 120.0 + t / KY, p.y / 170.0 - t / KY + n.r * 0.35)).r;
				c = mix(c, vec3(1.0, 0.70, 0.0), smoothstep(0.48, 0.32, nong) * 0.7);
				c = mix(c, vec3(1.0, 0.98, 0.60), smoothstep(0.54, 0.72, nong));      // chừa màu trắng cho tia điện
				c = mix(c, vec3(1.0, 1.0, 0.82), ti.z * 0.6);         // cú lớn làm cả chữ lóe nhẹ
				v = mix(v, vec3(0.62, 0.34, 0.0), ti.z * 0.5);
			}
		}
		float moc = clamp((ti.y * 1.2 - h.g) / 0.2, 0.0, 1.0);        // chữ hiện dần theo nét bút
		ra = vec4(v, 1.0) * bo * 0.92;
		ra = ra * (1.0 - e.a) + e;
		ra = mix(ra, vec4(c, 1.0), trong) * moc;
	}
	COLOR = ra * ti.w;
}
