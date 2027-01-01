shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thảm rễ gai lục sẫm bò trên đất: vân nổi đậm nhạt, đốm xanh lập lòe, khói lục mỏng bốc phía sau.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 100.0, 1) = 40.0; // Thảm rộng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.74; // Độ nghiêng
uniform float re_gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Rễ gai
uniform float dom_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm lục
uniform float khoi_mong : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói mỏng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.07, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.34, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.10, 0.92, 0.16); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float re_(vec2 q){q=xoay(0.45)*q+vec2(min_hat(q/3.0)-0.5,min_hat(q/3.0+9.0)-0.5)*3.4;float a=may(q/vec2(17.0,8.0)+vec2(30.0,8.0)),b=may(q/vec2(10.0,6.0)+vec2(70.0,41.0));return exp(-pow(abs(a-0.5)/0.055,1.5))+0.8*exp(-pow(abs(b-0.5)/0.060,1.5));}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),k=0.5-0.5*cos(t*PI2),n=may(p/9.0),mep=r/ban_kinh+(may(p/6.0+20.0)-0.5)*0.55,m=1.0-smoothstep(0.80,1.04,mep);vec4 o=vec4(0.0);
	vec2 q=p-vec2(0.0,-ban_kinh*0.40);o=vec4(giua,0.55)*(1.0-smoothstep(0.55,1.0,length(q/vec2(0.95,0.70))/ban_kinh+(may(p/9.0+vec2(0.0,t*1.5))-0.5)*0.9))*0.46*khoi_mong;
	o=tren(vec4(mix(giua*0.75,giua*1.15,n),0.66)*(1.0-smoothstep(0.45,1.0,mep))*0.74*khoi_mong,o);
	float e=re_(p),e2=re_(p+vec2(0.9,1.3)),noi=e-e2;o=tren(vec4(toi,0.92)*smoothstep(0.35,0.95,e2)*m*0.62*re_gai,o);o=tren(vec4(mix(giua*1.3,sang*0.72,smoothstep(0.35,1.0,noi+0.3*k)),0.92)*smoothstep(0.18,0.62,noi)*m*0.62*re_gai,o);
	float f=0.0,g0=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+4.0);float g=i*2.39996,s=0.45+0.55*sin(t*PI2+z2.x*6.3);vec2 c=p-vec2(cos(g),sin(g)*nghieng)*ban_kinh*0.96*sqrt(z.x);f+=(exp(-dot(c,c)/0.9)+0.5*exp(-abs(c.x)*1.5-abs(c.y)*0.35)*step(0.7,z2.y))*s;g0+=exp(-dot(c,c)/7.0)*s;}o=cong(o,vec4(sang*0.6,0.6)*min(g0,1.0)*0.55*dom_luc);o=cong(o,vec4(mix(sang,vec3(0.80,1.0,0.80),0.35),0.95)*min(f,1.0)*dom_luc);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
