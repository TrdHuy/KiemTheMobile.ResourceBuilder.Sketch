shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gậy đập đất: các vòng gợn đồng tâm loang trên mặt đất, một vòng vàng dựng nghiêng, khói bụi và mảnh văng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 125.0, 1) = 84.0; // Bán kính vòng đất
uniform float so_vong : hint_range(1.0, 7.0, 1) = 5.0; // Số vòng gợn
uniform float net_vong : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gợn đậm
uniform float vong_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng dựng nghiêng
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi
uniform float manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.32, 0.17); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.42); // Màu vòng gợn
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.86); // Màu sáng
uniform vec3 mau_vong : source_color = vec3(0.92, 0.84, 0.36); // Màu vòng dựng
uniform vec3 mau_khoi : source_color = vec3(0.66, 0.62, 0.56); // Màu khói
group_uniforms;

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,22.0);float lon=0.24+0.76*smoothstep(0.0,0.62,t),R=ban_kinh*lon,tat=1.0-smoothstep(0.74,1.0,t),hien=smoothstep(0.0,0.08,t);vec4 o=vec4(0.0);vec2 e=p/vec2(1.0,0.46);float r=length(e)/R;
	vec2 k=p+vec2(0.0,18.0*lon);float n1=texture(nhieu,k*0.0085+vec2(0.0,t*0.18)).r,n2=texture(nhieu,k*0.022+vec2(t*0.1,t*0.24)).r,nx=0.5+(n1*0.6+n2*0.4-0.5)*0.9;
	float m=length(k/vec2(1.0,0.72))/(R*1.22)+(0.5-nx)*0.65,kh=(1.0-smoothstep(0.42,0.98,m))*(1.0-smoothstep(0.55,0.84,t))*khoi;o=vec4(mau_khoi*mix(0.70,1.15,nx),0.95)*kh*0.42;
	float nong=exp(-r*r*2.6)*(1.0-smoothstep(0.45,0.80,t));o=cong(o,vec4(mix(toi,giua,0.6),0.6)*nong*(0.45+0.6*nx));
	float g=0.0;for(float i=0.0;i<so_vong;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float u=(i+0.7)/so_vong,c=length(e+vec2((z.x-0.5)*6.0,(z.y-0.5)*8.0))-R*u,day=1.0+2.4*u;g+=exp(-c*c/(day*day))*(0.55+0.45*sin(atan(e.y,e.x)*2.0+i*2.1+t*3.0))*(0.5+0.5*u);}
	g=min(g*net_vong,1.0)*tat;o=cong(o,vec4(mix(giua,sang,g*0.45)*g,g*0.75)*0.88);
	vec2 q=xoay(-1.18)*(p+vec2(0.0,12.0));float vd=length(q/vec2(1.0,0.26))-R*0.95,a1=exp(-vd*vd/30.0),v2=length(q/vec2(1.0,0.26))-R*0.80,a2=exp(-v2*v2/12.0)*0.45,vv=min((a1+a2)*vong_dung,1.0)*smoothstep(0.06,0.16,t)*tat;o=cong(o,vec4(mau_vong*vv,vv*0.7)*0.50);
	float l=exp(-dot(p,p)/90.0)*(1.0-smoothstep(0.12,0.50,t));o=cong(o,vec4(sang,0.9)*l);
	float f=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.7+2.0);float gg=z.x*PI2,b=(0.25+0.85*z.y)*R*1.08;vec2 c=vec2(cos(gg),sin(gg)*0.72)*b-vec2(0.0,14.0*sin(min(t*1.4,1.0)*3.1416)),d=xoay(-(gg+z2.x*2.0))*(p-c);float co=1.3+2.2*z2.y;f+=1.0-smoothstep(0.7,1.3,abs(d.x)/co+abs(d.y)/(co*0.42));}
	f=min(f,1.0)*manh*smoothstep(0.10,0.22,t)*(1.0-smoothstep(0.52,0.80,t));o=tren(vec4(mix(sang,vec3(1.0),0.5),0.95)*f,o);
	COLOR=cuoi(net_chung(o*hien,1.0,1.0,1.0))*COLOR.a;
}
