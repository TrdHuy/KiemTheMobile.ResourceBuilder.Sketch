shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp trắng bật thành mây lam, tơ trắng rối đan chéo, mảnh tinh thể vuông quanh tâm, khói tím loang rồi chỉ còn sợi tơ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 78.0; // Loang rộng
uniform float may_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây lam
uniform float to_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ rối
uniform float manh_vuong : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh vuông

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.12, 0.90); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.52, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.99, 1.0); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.48, 0.42, 0.90); // Màu khói tím
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),s=ra(t/0.50),R=ban_kinh*mix(0.24,1.0,s),n=may(p/9.0+vec2(3.0,t)),h=min_hat(p/1.3),tat=1.0-smoothstep(0.60,0.82,t),k=smoothstep(0.30,0.52,t);vec4 o=vec4(0.0);
	float m=1.0-smoothstep(0.34,1.0,r/R+(0.5-n)*0.95);o=vec4(mix(toi,mau_tim,k*smoothstep(0.3,0.8,r/R)),0.80)*m*(0.42+0.8*n)*0.74*smoothstep(0.03,0.16,t)*tat*may_lam;o=cong(o,vec4(giua,0.82)*exp(-r*r/(R*R*0.22))*(0.35+0.9*h)*smoothstep(0.08,0.24,t)*tat*may_lam);
	// lớp tơ hạt mịn trắng phủ giữa chừng
	float g1=exp(-pow(abs(may(p/5.0+vec2(20.0,2.0))-0.5)/0.045,1.4))+exp(-pow(abs(may(xoay(1.0)*p/4.0+40.0)-0.5)/0.045,1.4));o=cong(o,vec4(mix(mau_tim,sang,0.85),0.92)*min(g1,1.0)*(0.30+0.9*h)*(1.0-smoothstep(0.50,0.98,r/R+(0.5-n)*0.5))*1.0*smoothstep(0.20,0.38,t)*(1.0-smoothstep(0.58,0.76,t))*to_roi);
	// sợi cong dài
	float f=0.0;for(float i=0.0;i<17.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+2.0);vec2 c=(z-0.5)*R*0.62,q=xoay(i*1.13+t*0.5)*(p-c);float L=R*(0.30+0.46*z2.x),yy=(z2.y-0.5)*0.030*q.x*q.x*(60.0/ban_kinh);f+=exp(-pow((q.y-yy)/0.62,2.0))*(1.0-smoothstep(0.45,1.0,abs(q.x)/L))*(0.45+0.55*z.x);}o=cong(o,vec4(mix(giua,sang,0.62),0.92)*min(f,1.0)*smoothstep(0.08,0.20,t)*(1.0-smoothstep(0.82,0.97,t))*to_roi);
	float v=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+5.0),z2=bam(i*4.1+4.0);float g=i*2.39996;vec2 w=xoay(0.4*(z2.x-0.5))*(p-vec2(cos(g),sin(g))*R*(i<30.0?0.42:1.02)*sqrt(z.x)*s);float co=0.7+2.4*z2.y*z2.y;v+=(1.0-smoothstep(0.8,1.15,max(abs(w.x),abs(w.y))/co))*(1.0-smoothstep(0.60+0.36*z2.x,0.70+0.30*z2.x,t));}o=tren(vec4(mix(giua,sang,0.72),0.93)*min(v,1.0)*0.92*smoothstep(0.04,0.12,t)*manh_vuong,o);
	o=tren(vec4(sang,0.97)*(1.0-smoothstep(0.55,1.0,r/(ban_kinh*0.17)+(0.5-h)*0.7))*smoothstep(-0.03,0.04,t)*(1.0-smoothstep(0.08,0.20,t))*may_lam,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
