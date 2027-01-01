shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành dây xoắn sáng viền ngoài, bên trong các vòng nước mảnh lan ra, quầng lục nhòe quanh mép, bụi lam rải quanh. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 43.0; // Bán kính vành
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float so_xoan : hint_range(20.0, 80.0, 1) = 52.0; // Số vấu dây
uniform float vanh_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành dây
uniform float vong_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng nước
uniform float quang_mep : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng mép
uniform float bui_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi lam

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.36, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.78, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.82, 1.0, 0.80); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),R=ban_kinh,n=min_hat(p/1.5);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.42),0.40)*(1.0-smoothstep(0.96,1.0,r/R))*0.34*vong_nuoc;o=cong(o,vec4(giua,0.35)*(1.0-smoothstep(0.24,0.27,r/R))*0.10*vong_nuoc);
	o=cong(o,vec4(mix(toi,giua,0.72),0.72)*exp(-pow((r-R*1.02)/(R*(r<R?0.07:0.17)),2.0))*(0.62+0.5*n)*0.82*quang_mep);
	float f=0.0;for(float i=0.0;i<5.0;i+=1.0){float x=fract((i+t)/5.0),Rr=R*mix(0.14,0.95,x),l=(r-Rr)/0.85,s=0.35+0.65*smoothstep(-0.6,0.6,sin(a*2.0+x*7.0));f+=exp(-l*l)*s*smoothstep(0.0,0.15,x)*(1.0-smoothstep(0.88,1.0,x));}o=cong(o,vec4(mix(giua,vec3(0.80,0.94,0.78),0.70),0.78)*min(f,1.0)*0.92*vong_nuoc);
	float u=abs(fract(a/PI2*so_xoan+t*2.0)-0.5)*2.0,e=(r-R-0.55*sin((a*so_xoan+t*2.0*PI2)))/0.95;o=cong(o,vec4(giua,0.8)*exp(-pow((r-R)/2.6,2.0))*0.45*vanh_day);o=cong(o,vec4(mix(giua,sang,0.88+0.12*(1.0-u)),0.95)*exp(-e*e)*(0.52+0.48*(1.0-u))*vanh_day);
	float b=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+7.0);float g=i*2.39996,s=sin(fract(z2.x+t)*3.1416);b+=dom(p-vec2(cos(g),sin(g)*nghieng)*R*(0.35+1.05*z.y),0.9+0.9*z2.y)*s;}o=cong(o,vec4(0.62,0.95,0.80,0.88)*min(b,1.0)*0.85*bui_lam);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
