shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khí độc tụ: nhân tối nở thành khối khí sáng, vành tối nghiêng quay quanh, hơi mờ tỏa lên xuống.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 90.0, 1) = 42.0; // Bán kính vành
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khối khí
uniform float vanh_toi : hint_range(0.0, 1.5, 0.01) = 1.0; // Vành tối
uniform float hoi_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Hơi mờ
uniform float goc_vanh : hint_range(-1.2, 1.2, 0.01) = -0.36; // Độ nghiêng vành

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.13, 0.03); // Màu tối
uniform vec3 giua : source_color = vec3(0.02, 0.62, 0.06); // Màu khí
uniform vec3 sang : source_color = vec3(0.36, 0.95, 0.34); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float len_=ra((t-0.10)/0.50),hien=smoothstep(0.08,0.26,t),tat=1.0-smoothstep(0.74,1.0,t),n1=texture(nhieu,p*0.014+vec2(0.0,t*0.30)).r,n2=texture(nhieu,p*0.036+vec2(0.0,t*0.50)).r,nx=n1*0.6+n2*0.4;vec4 o=vec4(0.0);
	float h=1.0-smoothstep(0.25,1.0,length(p/vec2(0.86,1.55))/(ban_kinh*(0.60+0.62*len_))+(0.5-nx)*0.75);o=vec4(mix(toi,giua,0.35+0.35*nx),0.80)*h*0.44*hoi_mo*hien*tat;
	vec2 q=xoay(-goc_vanh)*p;float r=length(q/vec2(1.0,0.66)),R=ban_kinh*(0.34+0.34*len_),e=1.0-smoothstep(0.30,1.05,r/R+(0.5-nx)*0.45);
	float nhan_=1.0-smoothstep(0.24,0.46,t);vec3 c=mix(mix(giua,sang,0.38*smoothstep(0.5,1.0,e)*smoothstep(0.42,0.7,nx)),toi*0.4,nhan_*0.85);
	vec2 v=q/vec2(1.0,0.40);float Rv=ban_kinh*(0.62+0.38*len_),d=(length(v)-Rv)/(3.4+1.2*sin(atan(v.y,v.x)*2.0+t*4.0)),k=exp(-d*d)*vanh_toi*hien*(1.0-smoothstep(0.60,0.96,t)),sau=step(q.y,0.0);
	o=tren(vec4(toi*0.75,1.0)*k*0.78*sau,o);o=tren(vec4(c,0.88)*e*0.86*khoi*hien*tat,o);o=tren(vec4(toi*0.75,1.0)*k*0.82*(1.0-sau),o);
	float s=exp(-pow((length(v)-Rv+2.6)/1.0,2.0))*(0.5+0.5*sin(atan(v.y,v.x)+t*5.0))*hien*(1.0-smoothstep(0.60,0.92,t));o=cong(o,vec4(sang,0.6)*s*0.42*vanh_toi);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
