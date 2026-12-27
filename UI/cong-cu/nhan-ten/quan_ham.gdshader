shader_type canvas_item;
render_mode blend_premul_alpha;
// Quan hàm: ánh nền, khí, chữ, vật trang trí và hạt nằm chung một lưới tĩnh, mỗi người một lệnh vẽ.
// Lưới do quan_ham.gd dựng một lần cho mỗi bậc; mọi chuyển động tính ở đây theo TIME, lặp đúng 6 giây.
// Màu vẽ (modulate): r tiến độ màn xuất hiện 0..1, g pha riêng của người, b số bậc / 16, a độ mờ.
// CUSTOM0.w là loại mảnh: 0 nền, 1 nét khí, 2 lưỡi khí nhỏ, 3 chữ, 4 vật trang trí, 5 sao, 6 hạt, 7 hạt bắn ra lúc xuất hiện.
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
const float HIEN = 1.3;      // màn xuất hiện dài mấy giây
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
	float t = fract(TIME / 6.0 + COLOR.g) * 6.0;
	float te = COLOR.r >= 0.999 ? 99.0 : COLOR.r * HIEN;
	float bung = clamp(1.0 - abs(te - 0.42) / 0.35, 0.0, 1.0);
	ti = vec4(t, te, bung, COLOR.a);
	loai = int(CUSTOM0.w + 0.5);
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
	} else if (loai == 4) {     // CUSTOM0.xy: lệch từ tâm; CUSTOM1.x: giây hiện
		float e = clamp((te - so.x) / 0.35, 0.0, 1.0);
		p += CUSTOM0.xy * (1.0 + (1.0 - e) * (1.0 - e) * 0.55 - sin(e * PI) * 0.05);
		p.y += -70.0 * (1.0 - e) * (1.0 - e) + 2.0 * sin(t * TAU / 3.0 + hg * TAU);
		do_sang = smoothstep(0.0, 0.09, te - so.x);
	} else if (loai == 5) {     // CUSTOM1: cỡ, trễ, lệch pha trôi của vật mang
		float u = fract((t - so.y) / 3.0) * 3.0 / 0.55;
		u = u < 1.0 ? u : 0.0;
		p += xoay(CUSTOM0.xy, u * 0.5) * so.x * (0.5 + 0.5 * sin(u * PI));
		p.y += 2.0 * sin(t * TAU / 3.0 + so.z * TAU);
		do_sang = pow(max(sin(u * PI), 0.0), 1.5) * step(1.1, te);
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
	if (do_sang <= 0.002) p = vec2(0.0);   // mảnh đang tắt thì gập lại, khỏi tô điểm ảnh
	VERTEX = p;
	cho = p;
	COLOR = vec4(1.0);
}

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
		float ro = smoothstep(k.g - 0.02, k.g + 0.05, hien);
		float rm = smoothstep(k.b - 0.03, k.b + 0.10, hien - 0.02);
		float nong = ro * (1.0 - smoothstep(0.03, 0.30, hien - k.g));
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
		c = mix(c, vec3(1.0, 1.0, 0.97), clamp(max(tia * 0.9, nong), 0.0, 1.0));
		float ng = -d;
		float v = smoothstep(-w, w, 6.0 - ng);
		float tt = smoothstep(-w - 2.0, w + 2.0, 14.0 - ng);
		float h = exp(-max(ng - 5.0, 0.0) / 17.0) * (0.95 + 0.14 * sin(t * TAU / 3.0)) * smoothstep(92.0, 55.0, ng) * (0.35 + 0.45 * hao[bac].a);
		ra = vec4(hao[bac].rgb * h * (1.0 + nong), h * 0.45);
		ra = mix(ra, vec4(toi[bac].rgb, 1.0), tt * 0.85);
		ra = mix(ra, vec4(mix(vien[bac].rgb, chu_tren[bac].rgb, clamp(tia + nong, 0.0, 1.0)), 1.0), v);
		ra = mix(ra, vec4(clamp(c, 0.0, 1.0), 1.0), trong_net);
		ra *= mix(rm, ro, smoothstep(-14.0, -4.0, d));
	} else if (loai == 4) {
		ra = texture(TEXTURE, UV);
		float quet = fract((t - 1.2) / 3.0) * 3.0 / 0.9 * 3.0 - 0.6;
		float x = (cho.x - so.y) / so.z + 0.6 - (cho.y - so.w) / so.z * 0.4;
		float tia = exp(-pow((x - quet) * 7.0, 2.0)) * 0.7 * step(1.2, ti.y);
		float loe = 0.8 * (1.0 - smoothstep(0.15, 0.5, ti.y - so.x));
		ra.rgb = mix(ra.rgb, mix(chu_tren[bac].rgb, chu_giua[bac].rgb, 0.35), smoothstep(0.93, 1.0, ra.a) * max(tia, loe) * smoothstep(0.2, 0.8, max(ra.r, max(ra.g, ra.b))));
	} else if (loai == 0) {
		vec2 p = UV * 2.0 - 1.0;
		float n = texture(nhieu, p * vec2(0.55, 0.22) + vec2(-t / 6.0, t / 3.0)).b;
		float l = length(p);
		float r = l + (n - 0.5) * 0.35;
		float ngoai = exp(-r * r * 4.2) * (1.0 - smoothstep(0.55, 1.0, l)) * (0.85 + 0.15 * sin(t * TAU / 3.0));
		vec2 q = p * vec2(1.75, 2.7);
		float sat = exp(-pow(dot(q, q), 1.4)) * 0.6;
		ra = vec4(hao[bac].rgb * ngoai * 0.42 + toi[bac].rgb * 0.6 * sat, min(1.0, ngoai * 0.14 + sat)) * hao[bac].a * smoothstep(0.0, 0.35, ti.y);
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
