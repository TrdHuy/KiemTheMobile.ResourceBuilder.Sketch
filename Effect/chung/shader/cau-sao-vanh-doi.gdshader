shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng cam nở ra đổi sang lục rồi xanh ngọc, trong là cầu trắng mỏng chứa đầy sao vàng chéo, sao rơi dưới chân, hơi khói phía sau.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 62.0; // Vành rộng
uniform float vanh_mau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành màu
uniform float cau_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu trắng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.36, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.86, 0.80, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.70); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.86, 0.42, 0.04); // Màu vành đầu
uniform vec3 mau_luc : source_color = vec3(0.48, 0.74, 0.06); // Màu vành giữa
uniform vec3 mau_ngoc : source_color = vec3(0.10, 0.52, 0.50); // Màu vành cuối
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,34.0);float r=length(c),k=pow(clamp(t/0.88,0.0,1.0),0.85),R=ban_kinh*mix(0.12,1.06,k),Rt=R*mix(0.40,0.80,smoothstep(0.10,0.80,t)),hien=smoothstep(-0.05,0.06,t),tat=1.0-smoothstep(0.66,0.94,t),n=may(p/14.0+vec2(0.0,t*1.5));vec4 o=vec4(0.0);
	o=vec4(0.40,0.42,0.30,0.45)*(1.0-smoothstep(0.35,1.0,length((p-vec2(0.0,-20.0))/vec2(0.80,1.35))/(ban_kinh*1.05)+(0.5-n)*0.9))*0.30*smoothstep(0.15,0.35,t)*tat*khoi;
	vec3 mv=mix(mix(mau_cam,mau_luc,smoothstep(0.36,0.50,t)),mau_ngoc,smoothstep(0.60,0.76,t));float v=smoothstep(Rt*0.96,Rt,r)*(1.0-smoothstep(R-1.0,R+1.0,r));o=tren(vec4(mv,0.80)*v*(0.52+0.48*smoothstep(R*0.80,R,r))*0.88*hien*tat*vanh_mau,o);
	float tr=1.0-smoothstep(Rt-0.8,Rt+0.8,r),h2=smoothstep(0.10,0.24,t);o=cong(o,vec4(mix(toi,giua,0.45),0.62)*tr*0.50*h2*tat*cau_trang);o=tren(vec4(mix(giua,vec3(0.98,1.0,0.86),0.75),0.92)*(exp(-pow((r-Rt)/1.3,2.0))+0.36*tr*smoothstep(Rt*0.72,Rt,r))*0.86*h2*tat*cau_trang,o);
	float s=0.0,q=0.0;for(float i=0.0;i<54.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+3.0);float g=i*2.39996;vec2 a=i<30.0?vec2(cos(g),sin(g))*Rt*0.86*sqrt(z.x):vec2(cos(g)*(0.55+0.65*z.x),sin(g)*1.0+0.25)*ban_kinh*mix(0.35,1.12,k);vec2 e=c-a;float nh=0.25+0.75*abs(sin(t*8.0+z2.x*6.3))*(i<30.0?1.0:smoothstep(0.20,0.36,t));s+=sao4(xoay(0.7854)*e,0.9,1.6+6.5*z2.y*z2.y*smoothstep(0.1,0.4,t))*nh;q+=exp(-dot(e,e)/8.0)*nh;}
	o=cong(o,vec4(giua,0.75)*min(q,1.0)*0.66*h2*tat*sao);o=cong(o,vec4(mix(giua,sang,0.7),0.95)*min(s*1.3,1.0)*h2*tat*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
