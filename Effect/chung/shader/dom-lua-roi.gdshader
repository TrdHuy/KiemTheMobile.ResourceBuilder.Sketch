shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm lửa ma trơi nhỏ trên đầu: bừng lên, rơi xuống, mờ rồi tắt, chỉ còn quầng mờ. Lặp được.

group_uniforms Hinh;
uniform float cao_lua : hint_range(8.0, 40.0, 1) = 16.0; // Lửa cao
uniform float be_lua : hint_range(0.12, 0.60, 0.01) = 0.25; // Bề ngang lửa
uniform float quang_rong : hint_range(6.0, 50.0, 1) = 19.0; // Quầng rộng
uniform float quang_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng sáng
uniform float roi : hint_range(0.0, 50.0, 1) = 22.0; // Quãng rơi
uniform float tat : hint_range(0.3, 1.0, 0.01) = 0.52; // Lúc tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.52, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.94, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(0.84, 1.0, 0.66); // Màu sáng
group_uniforms;

void fragment(){
	float k=clamp(t/tat,0.0,1.0),con=smoothstep(-0.10,0.10,k)*(1.0-smoothstep(0.55,1.0,k));vec2 p=diem(UV)-vec2(0.0,-6.0+roi*k*k);float H=cao_lua*(1.0-0.20*k),r=length(p);
	vec4 o=vec4(giua*0.75,0.40)*(exp(-pow(r/(quang_rong*0.95),4.0))*0.20+exp(-pow(r/(quang_rong*0.55),2.0))*0.34)*quang_sang*max(con,0.30);
	// giọt lửa: đáy tròn, ngọn nhọn, hơi lay
	float y=clamp(0.5-p.y/H,0.0,1.0),x=p.x+sin(t*25.0+y*3.0)*0.9*y*y,w=H*be_lua*sqrt(max(y,0.0))*pow(1.0-y,0.85)*1.75,d=w-abs(x),a=smoothstep(-0.55,0.65,d)*step(abs(p.y),H*0.5);
	float e=clamp(d/max(H*be_lua*0.9,0.5),0.0,1.0)*(1.15-y*0.7);vec3 c=mix(mix(toi,giua,smoothstep(0.0,0.35,e)),sang,smoothstep(0.45,0.95,e));
	o=tren(net_chung(vec4(c,0.96)*a*con,1.0,1.0,1.0),o);COLOR=cuoi(o)*COLOR.a;
}
