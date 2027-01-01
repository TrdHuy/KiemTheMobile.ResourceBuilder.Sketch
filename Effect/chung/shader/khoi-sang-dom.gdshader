shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp trắng mềm bùng lên thành cụm khói ngà, tách ra nhiều đốm sáng tản quanh rồi tắt.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 60.0, 1) = 46.0; // Khói rộng
uniform float chop_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp trắng
uniform float khoi_nga : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói ngà
uniform float dom_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.40, 0.28); // Màu đậm
uniform vec3 giua : source_color = vec3(0.66, 0.66, 0.50); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.86); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.72, 0.88, 1.0); // Màu đốm lạnh
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),q=xoay(0.7)*p;float n=may(p/11.0+vec2(3.0,t)),k=ra(t/0.7),l=length(q/vec2(1.12,0.86));vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.15+0.5*n),0.54)*(1.0-smoothstep(0.30,1.0,l/(ban_kinh*mix(0.62,1.02,k))+(0.5-n)*0.65))*0.86*smoothstep(0.04,0.18,t)*(1.0-smoothstep(0.45,0.80,t))*khoi_nga;
	o=cong(o,vec4(vec3(1.0),0.97)*exp(-pow(length((q-vec2(3.0,-1.0))/vec2(1.25,0.9))/(ban_kinh*0.36),2.6))*smoothstep(0.04,0.16,t)*(1.0-smoothstep(0.22,0.42,t))*chop_trang);
	float f=0.0,b=0.0,w=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+5.0);float g=i*2.39996,co=0.7+1.5*z2.x*z2.x;vec2 c=p-vec2(cos(g),sin(g))*ban_kinh*mix(0.20,0.12+0.86*z.x,k);float e=exp(-dot(c*vec2(0.8,1.0),c*vec2(0.8,1.0))/(co*4.5))*(1.0-smoothstep(0.70+0.25*z2.y,0.80+0.2*z2.y,t));if(z.y<0.4)b+=e;else f+=e;w+=exp(-dot(c,c)/(co*1.0))*(1.0-smoothstep(0.70+0.25*z2.y,0.80+0.2*z2.y,t));}
	float h=smoothstep(0.18,0.36,t)*dom_sang;o=cong(o,vec4(mix(giua,sang,0.4),0.8)*min(f,1.0)*0.84*h);o=cong(o,vec4(mau_lam,0.84)*min(b,1.0)*0.86*h);o=cong(o,vec4(1.0,1.0,0.96,0.96)*min(w,1.0)*h);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
