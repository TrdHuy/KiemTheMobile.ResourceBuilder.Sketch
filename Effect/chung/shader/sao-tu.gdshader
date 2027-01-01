shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm sáng tụ về tâm, lóe thành ngôi sao bốn cánh rồi mở ra một vòng mỏng. Lặp được.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(10.0, 120.0, 1) = 30.0; // Tầm tụ
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 1.0; // Độ nghiêng
uniform float so_dom : hint_range(6.0, 40.0, 1) = 26.0; // Số đốm
uniform float co_sao : hint_range(2.0, 40.0, 0.5) = 7.0; // Cỡ ngôi sao
uniform float xoan : hint_range(0.0, 4.0, 0.1) = 1.0; // Đường tụ xoắn
uniform float vong_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng mở ra
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.36, 0.45); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.83, 0.88); // Màu chính
uniform vec3 sang : source_color = vec3(0.89, 1.00, 1.00); // Màu sáng
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(q),s=0.0;vec4 o=vec4(0.0);
	for(float i=0.0;i<40.0;i+=1.0){if(i>=so_dom)break;vec2 z=bam(i*2.9+hat_giong+1.0),z2=bam(i*4.7+3.0);float k=fract(t+0.18+0.14*z2.x)/0.66;if(k>=1.0)continue;float xa=R*(0.55+0.43*z.y)*(1.0-k*k),g=(i+0.7*z.x)/so_dom*PI2+xoan*k;vec2 c=vec2(cos(g),sin(g)*nghieng)*xa;s+=dom(p-c,1.1+1.3*z2.y)*muot(0.0,0.20,k)*(1.0-muot(0.90,1.0,k));}
	s=min(s,1.0);o=vec4(mix(giua,sang,0.35+0.5*s)*s,s*0.85);
	float l=muot(0.30,0.52,t)*(1.0-muot(0.60,0.86,t)),hq=exp(-r*r/(co_sao*co_sao*2.6))*hao_quang*l;o=tren(quang(hq*0.85,toi,giua,sang,0.62),o);
	float v=clamp((t-0.46)/0.50,0.0,1.0),b=abs(r-R*0.90*ra(v)),vm=(1.0-muot(0.30,1.0,v))*step(0.001,v)*vong_mo;o=tren(net_sang(b,0.8,toi,giua,sang,1.0)*min(vm,1.0),o);
	float d=sao4(p,co_sao*0.42*(0.4+0.6*l))*(1.0-smoothstep(R*0.7,R*1.1,length(p)));d=min(d*1.1,1.0)*l;o=tren(vec4(mix(sang,vec3(1.0),0.5)*d,d*0.92),o);
	COLOR=cuoi(o)*COLOR.a;
}
