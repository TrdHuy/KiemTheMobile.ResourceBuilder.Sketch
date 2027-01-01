shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Con mắt thần mở ra rồi khép lại, tỏa tia sáng. Lặp được.

group_uniforms Hinh;
uniform float rong_mat : hint_range(8.0, 50.0, 1) = 19.0; // Nửa bề rộng mắt
uniform float do_mo : hint_range(0.2, 1.0, 0.01) = 0.62; // Độ mở
uniform float tia_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia sáng
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float W=rong_mat,mo=pow(0.5-0.5*cos(t*PI2),0.8),x=p.x/W,cao=W*do_mo*max(mo,0.05)*pow(max(1.0-x*x,0.0),0.85);vec4 o=vec4(0.0);
	float hq=exp(-dot(p/vec2(1.5,1.0),p/vec2(1.5,1.0))/(W*W*0.42))*hao_quang*(0.25+0.65*mo);o=vec4(giua*hq*0.8,hq*0.42);
	vec2 e=abs(p);float tia=(exp(-e.x*0.55-e.y*(1.9/W))+exp(-e.y*0.55-e.x*(1.5/W)))*tia_sang*smoothstep(0.35,1.0,mo);tia=min(tia,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*tia,tia*0.45));
	float d=abs(p.y)-cao,trong_=(1.0-smoothstep(-0.7,0.7,d))*step(abs(x),1.0);
	float ri=length(p)/(W*0.44),e2=0.25+0.45*(1.0-smoothstep(0.55,1.0,ri))+0.55*(1.0-smoothstep(0.0,0.5,ri));vec3 trang=mix(sang,vec3(1.0),0.5),tr=mix(tong(e2,toi,giua,sang),trang,smoothstep(0.96,1.08,ri));tr=mix(tr,toi*0.35,(1.0-smoothstep(0.30,0.38,ri)));
	float lo=1.0-smoothstep(0.10,0.17,length(p-vec2(W*0.12,-W*0.12))/W);tr=mix(tr,vec3(1.0),lo);o=tren(vec4(tr,1.0)*trong_*0.96,o);
	float mi=abs(x)<1.0?abs(d):length(vec2(abs(p.x)-W,p.y));o=tren(net_sang(mi,1.0,toi,giua,sang,1.0),o);
	COLOR=cuoi(net_chung(o,0.0,0.0,1.0))*COLOR.a;
}
