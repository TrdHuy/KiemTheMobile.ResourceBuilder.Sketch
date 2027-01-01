shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vũng tím sẫm loang trên đất, mảng lục nhòe, bong bóng nước nổi lên rồi vỡ thành vòng lam lan rộng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 115.0, 1) = 54.0; // Vũng rộng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.68; // Độ nghiêng
uniform float so_bong : hint_range(3.0, 16.0, 1) = 14.0; // Số bong bóng
uniform float vung : hint_range(0.0, 2.0, 0.01) = 1.0; // Vũng tối
uniform float mang_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảng lục
uniform float bong_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng
uniform float vong_lan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lan

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.05, 0.13); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.14, 0.62); // Màu chính
uniform vec3 sang : source_color = vec3(0.74, 0.84, 1.0); // Màu sáng
uniform vec3 mau_luc : source_color = vec3(0.02, 0.32, 0.14); // Màu lục
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),y=r/ban_kinh,n=may(p/11.0+4.0),h=min_hat(p/1.6);vec4 o=vec4(0.0);o=vec4(mix(toi,toi*1.7,n),0.92)*exp(-pow(y,2.4))*0.56*vung;
	float m=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*4.3+hat_giong);float g=i*2.1+0.4+t*PI2/3.0;m+=exp(-pow(length((p-vec2(cos(g),sin(g)*nghieng)*ban_kinh*0.52)/vec2(1.8,0.8))/15.0,2.0));}o=cong(o,vec4(mau_luc,0.62)*min(m,1.0)*(0.55+0.6*h)*0.80*mang_luc);
	float f=0.0,v=0.0,q=0.0;for(float i=0.0;i<16.0;i+=1.0){if(i>=so_bong)break;vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*4.7+6.0);float g=i*2.39996,x=fract(t+z2.x);vec2 c=p-vec2(cos(g),sin(g)*nghieng)*ban_kinh*0.74*sqrt(z.x);float Rb=(4.0+5.0*z2.y)*ra(x/0.42),l=length(c/vec2(1.0,0.86)),b=step(c.y,1.5)*exp(-pow((l-Rb)/1.0,2.0))*(0.40+0.60*step(0.42,min_hat(vec2(atan(c.y,c.x)*5.0+30.0+i*7.0,2.0)))),tb=smoothstep(0.0,0.08,x)*(1.0-smoothstep(0.40,0.52,x));f+=b*tb;q+=(1.0-smoothstep(0.8,1.0,l/Rb))*step(c.y,1.5)*tb;float x2=clamp((x-0.42)/0.55,0.0,1.0),Rv=mix(8.0,21.0,ra(x2)),l2=length(c/vec2(1.0,0.46))-Rv;v+=exp(-l2*l2/1.5)*step(0.001,x2)*(1.0-smoothstep(0.55,1.0,x2));}
	o=cong(o,vec4(giua,0.5)*min(q,1.0)*0.26*bong_nuoc);o=cong(o,vec4(mix(giua,vec3(0.18,0.20,0.86),0.5),0.80)*min(v,1.0)*(0.55+0.55*h)*0.90*vong_lan);o=cong(o,vec4(mix(giua,sang,0.82),0.90)*min(f,1.0)*0.90*bong_nuoc);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
