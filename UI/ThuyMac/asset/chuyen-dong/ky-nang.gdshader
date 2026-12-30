shader_type canvas_item;
// Lớp phủ một nút kỹ năng (KiemTheMobile#416). Ô vẽ rộng gấp đôi đĩa nên mép đĩa ở bán kính 0.5. Đứng yên thì lớp này ẩn hẳn.
uniform sampler2D vet : repeat_enable, filter_linear;    // vet-muc.png
uniform float con = 0.0;                                 // phần còn phải chờ, 1 là vừa ra chiêu
uniform float giu = 0.0;                                 // 1 là đang giữ
uniform float khi = 1.0;                                 // vòng chân khí lúc ra chiêu: 0 vừa bung, 1 đã tan
uniform float chem = 1.0;                                // vệt kiếm: 0 bắt đầu, 1 đã tan
uniform float loe = 1.0;                                 // hồi xong: 0 vừa sáng, 1 đã tắt
uniform float loi = 0.0;                                 // 1 là vừa bị từ chối
uniform float bat = 0.0;                                 // 1 là đang chọn, chân khí chạy quanh vòng
uniform vec4 mau : source_color = vec4(0.62,0.95,0.82,1.0);  // chân khí, a là cường độ
uniform vec4 kim : source_color = vec4(1.0,0.87,0.55,1.0);

vec4 phu(vec4 duoi,vec3 tren,float dam) {
	float a = duoi.a+dam-duoi.a*dam;
	return vec4(mix(duoi.rgb*duoi.a,tren,dam)/max(a,0.001),a);
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float r = length(p);
	float goc = fract(atan(p.x,-p.y)/TAU);
	float dia = smoothstep(0.51,0.49,r);
	float tho = texture(vet,vec2(goc*2.0,r*0.7-khi*0.35-loe*0.35-TIME*0.05*bat)).r-0.5;
	// Hồi chiêu: lớp mực khô dần theo chiều kim đồng hồ, mép xơ như nét chổi.
	float cho = step(0.001,con);
	float lech = goc-1.0+con+(texture(vet,p*0.9).r-0.5)*0.035*smoothstep(0.05,0.3,r);
	vec4 ra = vec4(0.035,0.05,0.065,dia*cho*smoothstep(0.0,0.012,lech)*0.76);
	ra = phu(ra,kim.rgb,dia*cho*smoothstep(0.03,0.0,abs(lech))*smoothstep(0.04,0.45,r)*0.8);
	// Đang giữ: khí tụ ở vành. Bị từ chối: mực son thấm từ vành vào.
	ra = phu(ra,mau.rgb,dia*giu*mau.a*(0.08+0.62*smoothstep(0.24,0.5,r)));
	ra = phu(ra,vec3(0.72,0.1,0.07),dia*loi*smoothstep(0.14,0.54,r+tho*0.22)*0.75);
	// Ra chiêu: một vòng chân khí bung khỏi vành, xé theo nhiễu.
	float vong = 0.46+0.46*khi*(2.0-khi);
	float xa = abs(r-vong+tho*0.2);
	float khoi = (smoothstep(0.17,0.0,xa)*smoothstep(-0.32,0.22,tho)*0.8+smoothstep(0.045,0.0,xa)*0.7)*(1.0-khi);
	ra = phu(ra,vec3(0.05,0.12,0.12),smoothstep(0.26,0.0,abs(r-vong+tho*0.26))*(1.0-khi)*0.45*mau.a*step(0.48,r)*step(khi,0.999));   // bóng mực để khí nổi trên nền sáng
	ra = phu(ra,mix(mau.rgb,vec3(1.0),0.25),min(1.0,khoi*1.25+dia*0.35*smoothstep(0.35,0.0,khi)*step(khi,0.999))*mau.a);
	// Vệt kiếm: hình trăng khuyết quét theo vành từ trên trái sang dưới phải, đuôi tan dần.
	float doc = (fract(goc+0.38)-0.5)/0.3;
	float dau = chem*3.0-1.0-doc;                           // khoảng cách sau mũi kiếm
	float khuyet = smoothstep(0.63,0.6,r)*smoothstep(0.0,0.05,length(p-vec2(-0.17,0.18))-0.62);
	float qua = smoothstep(0.0,0.1,dau)*smoothstep(1.5,0.0,dau)*step(chem,0.999)*(1.0-chem*chem*chem);
	ra = phu(ra,mix(kim.rgb,vec3(1.0),0.6),khuyet*qua);
	// Hồi xong: ánh ngọc lướt qua đĩa và chạy sáng vành.
	float dai = smoothstep(0.3,0.0,abs(p.x*0.7+p.y*0.5-loe*1.8+0.9));
	float vanh = smoothstep(0.07,0.0,abs(r-0.5));
	ra = phu(ra,mix(mau.rgb,vec3(1.0,1.0,0.94),0.6),step(loe,0.999)*(1.0-loe)*min(1.0,dia*dai*0.85+vanh*0.9)*mau.a);
	// Đang chọn: hai dòng khí chậm quanh vành.
	float dong = smoothstep(0.35,1.0,fract(goc*2.0-TIME*0.25));
	ra = phu(ra,kim.rgb,bat*smoothstep(0.1,0.0,abs(r-0.53+tho*0.08))*dong*0.75*kim.a);
	COLOR = ra*vec4(1.0,1.0,1.0,COLOR.a);
}
