shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành khói hồng loang dưới đất, khói tím dâng rồi hóa lam, cánh mai trắng rơi lả tả, đôi lông vũ xoáy từ trên cao đáp xuống.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 50.0; // Vành đất rộng
uniform float cao_roi : hint_range(60.0, 126.0, 1) = 122.0; // Rơi từ độ cao
uniform float vanh_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khói
uniform float khoi_dang : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói dâng
uniform float canh_mai : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh mai
uniform float long_vu : hint_range(0.0, 2.0, 0.01) = 1.0; // Lông vũ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.18, 0.44); // Màu đậm
uniform vec3 giua : source_color = vec3(0.62, 0.34, 0.66); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.18, 0.42, 0.78); // Màu khói sau
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),g0=p-vec2(0.0,82.0),d=g0/vec2(1.0,0.68);float r=length(d),R=ban_kinh*mix(0.72,1.40,ra(t/0.9)),n=may(p/11.0+vec2(0.0,t*2.2)),n2=may(p/6.0+vec2(7.0,t*3.0));vec4 o=vec4(0.0);
	o=vec4(giua,0.72)*(exp(-pow((r-R)/(ban_kinh*0.17),2.0))+0.42*(1.0-smoothstep(0.8,1.0,r/R))*smoothstep(0.05,0.2,t)*(0.4+0.9*n))*smoothstep(-0.06,0.05,t)*(1.0-smoothstep(0.34,0.70,t))*0.66*vanh_khoi;
	// khói dâng từ vành, đổi tím sang lam
	vec2 q=p-vec2(0.0,mix(46.0,34.0,t));float w=mix(1.06,1.18,t),kh=1.0-smoothstep(0.30,1.0,length(q/vec2(w,1.18))/(ban_kinh*1.42)+(0.5-n)*0.8);o=cong(o,vec4(mix(giua*0.85,mau_lam,smoothstep(0.20,0.46,t)),0.80)*kh*(0.35+0.85*smoothstep(0.10,0.90,n2))*0.88*smoothstep(0.05,0.24,t)*(1.0-smoothstep(0.62,0.90,t))*khoi_dang);
	// cánh mai: hạt dẹt xoay, rơi và trôi ngang
	float f=0.0;for(float i=0.0;i<190.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float x0=(z.x-0.5)*2.0,s=t*(0.55+0.5*z2.y)+z.y*1.45-0.62;vec2 c=vec2(x0*cao_roi*mix(0.30,0.66,z2.x)+4.0*sin(t*7.0+i),mix(-cao_roi,cao_roi*0.86,s)),u=xoay(z2.x*6.0+t*5.0*(z.x-0.5))*(p-c);float co=0.8+1.5*z2.y*z2.y;f+=(1.0-smoothstep(0.65,1.15,length(u/vec2(co*1.3,co*0.8))))*step(0.02,s)*smoothstep(0.0,0.05,s)*(1.0-smoothstep(0.92,1.02,s))*step(z2.x,0.45+1.6*t);}
	o=tren(vec4(sang,0.96)*min(f,1.0)*(1.0-smoothstep(0.84,1.0,t))*canh_mai,o);
	// đôi lông vũ xoáy xuống
	float x=clamp((t-0.04)/0.52,0.0,1.0),v=0.0;for(float i=0.0;i<2.0;i+=1.0){float g=x*9.0+i*2.2;vec2 c=vec2(sin(g)*16.0*(1.0-0.6*x)+(i-0.5)*10.0,mix(-cao_roi*0.88,34.0,x)+i*7.0);float ng=1.1*cos(g)+0.5;vec2 u=xoay(ng)*(p-c);u.y+=u.x*u.x*0.018;float xx=u.x/13.0,rg=4.6*sqrt(max(1.0-xx*xx,0.0))*(0.6+0.4*xx),so=0.55+0.45*sin((u.x+abs(u.y)*1.4)*2.6);v+=(1.0-smoothstep(rg-0.8,rg+0.5,abs(u.y)))*step(abs(xx),1.0)*so+exp(-u.y*u.y*2.5)*step(abs(xx),1.05);}o=tren(vec4(sang,0.95)*min(v,1.0)*smoothstep(0.02,0.10,t)*(1.0-smoothstep(0.50,0.60,t))*long_vu,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
