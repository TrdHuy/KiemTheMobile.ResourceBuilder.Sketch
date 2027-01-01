shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa màu bừng từ vàng sang đỏ rồi tím, chùm sao chéo đan lưới ở tâm, bong bóng khí tung ra quanh, cụm hồng lấp lánh tản dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 78.0; // Tung rộng
uniform float dia_mau : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa màu
uniform float bong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng
uniform float sao_cheo : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao chéo
uniform float cum_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Cụm hồng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.16, 0.86); // Màu đậm
uniform vec3 giua : source_color = vec3(0.22, 0.70, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.92, 0.30, 0.94); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float s=ra(t/0.60),tat=1.0-smoothstep(0.70,0.98,t),n=may(p/9.0+4.0);vec4 o=vec4(0.0);float r=length(p+vec2(0.0,8.0));
	vec3 cd=mix(mix(vec3(0.50,0.50,0.04),vec3(0.46,0.20,0.20),smoothstep(0.03,0.13,t)),vec3(0.44,0.18,0.50),smoothstep(0.15,0.27,t));float Rd=ban_kinh*mix(0.44,0.84,ra(t/0.32));o=vec4(cd*0.86,0.72)*(1.0-smoothstep(0.98,1.01,r/Rd))*(0.62+0.38*pow(min(r/Rd,1.0),3.0))*(1.0-smoothstep(0.20,0.36,t))*dia_mau;
	float x=1.0-smoothstep(0.30,0.60,t);o=cong(o,vec4(mix(giua,toi,smoothstep(0.10,0.34,t)),0.88)*exp(-r*r/(ban_kinh*ban_kinh*mix(0.12,0.26,s)))*(0.6+0.6*n)*x*sao_cheo);
	// bong bóng
	for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+2.0);float g=i*2.39996,s2=ra((t+0.03)/(0.5+0.35*z2.x));vec2 c=p-vec2(cos(g),sin(g)*0.92)*ban_kinh*(0.12+0.62*z.x)*s2;float Rb=ban_kinh*(0.12+0.13*z.y)*mix(0.8,1.25,s2),l=length(c)/Rb,a=atan(c.y,c.x),b=exp(-pow((l-1.0)*Rb/1.2,2.0))*(0.55+0.45*step(0.4,min_hat(vec2(a*7.0+30.0,i*9.0))))+0.35*pow(min(l,1.0),4.0)*step(l,1.0);o=cong(o,vec4(mix(vec3(0.74,0.90,0.94),giua,smoothstep(0.14,0.36,t)),0.80)*b*0.82*(1.0-smoothstep(0.52+0.2*z2.y,0.74+0.2*z2.y,t))*bong_khi);}
	float hg=0.0,hq=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0),z2=bam(i*4.1+4.0);float cu=floor(i/9.0),g=cu*1.7+0.5;vec2 c=p-vec2(cos(g),sin(g)*0.8)*ban_kinh*0.56*s-(z-0.5)*ban_kinh*mix(0.3,0.62,t);hg+=dom(c,0.8+1.2*z2.x);hq+=exp(-dot(c,c)/20.0);}float th=smoothstep(0.16,0.32,t)*tat;o=cong(o,vec4(mix(toi*0.9,mau_hong,smoothstep(0.7,0.4,t)),0.80)*min(hq,1.0)*0.74*th*cum_hong);o=cong(o,vec4(mix(mau_hong,vec3(1.0),0.55),0.95)*min(hg,1.0)*th*(1.0-smoothstep(0.55,0.80,t))*cum_hong);
	// sao chéo: ban đầu đan dày ở tâm, sau tản ra
	float f=0.0;for(float i=0.0;i<38.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+7.0),z2=bam(i*4.7+1.0);float g=i*2.39996,s2=mix(0.30,1.0,ra((t-0.08)/0.7));vec2 c=xoay(0.7854)*(p+vec2(0.0,6.0*(1.0-s))-vec2(cos(g),sin(g))*ban_kinh*0.98*sqrt(z.x)*s2);float L=mix(8.5,3.4+4.6*z2.x,smoothstep(0.05,0.4,t));f+=sao4(c,0.9,L)*(1.0-smoothstep(0.40+0.55*z2.y,0.52+0.48*z2.y,t));}o=cong(o,vec4(mix(sang,mix(giua,sang,0.6),smoothstep(0.4,0.8,t)),0.95)*min(f,1.0)*smoothstep(-0.05,0.03,t)*sao_cheo);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
