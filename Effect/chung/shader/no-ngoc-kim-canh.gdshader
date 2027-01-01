shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp trắng vỡ thành mảnh ngọc văng, tám chùm lông tỏa theo tám hướng, kim nhọn trắng rồi đỏ, sau cùng chỉ còn cánh khí lam.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 95.0, 1) = 92.0; // Tỏa rộng
uniform float so_manh : hint_range(6.0, 34.0, 1) = 26.0; // Số mảnh ngọc
uniform float long_toa : hint_range(0.0, 2.0, 0.01) = 1.0; // Chùm lông
uniform float kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim nhọn
uniform float manh_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh ngọc
uniform float khoi_nen : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói nền

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.40, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.18, 0.80, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.86); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.25, 0.33, 0.58); // Màu cánh cuối
uniform vec3 mau_ngoc : source_color = vec3(0.34, 0.86, 0.68); // Màu mảnh ngọc
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),s=ra(t/0.52),R=ban_kinh*(0.45+0.55*s),n=may(p/12.0+4.0),x=smoothstep(0.26,0.56,t);vec4 o=vec4(0.0);vec3 c1=mix(mix(giua,mau_ngoc,smoothstep(0.22,0.40,t)*0.8),mau_lam,x);
	o=vec4(mix(vec3(0.62,0.70,0.62),toi,0.35),0.42)*(1.0-smoothstep(0.35,1.0,r/R+(n-0.5)*0.9))*0.52*smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.34,0.64,t))*khoi_nen;
	// tám chùm lông, hướng chính dài, hướng chéo rộng
	float g=PI2/8.0,id=floor(a/g+0.5),b=a-id*g,ch=mod(id+8.0,2.0),L=R*mix(0.98,0.86,ch),y=r/L,rong=mix(0.13,0.30,ch),e=abs(b)/rong,so=min_hat(vec2(b*r/1.5+40.0+id*17.0,r/16.0-t*3.0)),v=(1.0-smoothstep(0.35,1.0,e))*smoothstep(mix(0.10,0.26,x),mix(0.34,0.56,x),y)*(1.0-smoothstep(0.66+0.30*so,0.86+0.18*so,y));
	float tv=smoothstep(0.02,0.14,t)*(1.0-smoothstep(0.62,0.98,t));o=cong(o,vec4(mix(c1*0.6,mix(c1,sang,0.30*(1.0-x)),smoothstep(0.30,0.80,so)),0.80)*v*(0.30+0.80*smoothstep(0.22,0.74,so))*0.95*tv*long_toa);
	// kim nhọn
	float k=0.0,tk=smoothstep(0.12,0.24,t)*(1.0-smoothstep(0.50,0.60,t));for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float gg=(i+z.x*0.9)/13.0*PI2,L2=ban_kinh*(0.36+0.40*z.y)*(0.6+0.5*s);vec2 u=vec2(cos(gg),sin(gg));float xx=dot(p,u)-(4.0+12.0*z.x)*s,w=abs(dot(p,vec2(-u.y,u.x)));k=max(k,(1.0-smoothstep(0.1,1.0,w/(1.5*sin(clamp(xx/L2,0.0,1.0)*3.1416)+0.15)))*step(0.0,xx)*step(xx,L2));}
	o=tren(vec4(mix(mix(giua,vec3(1.0),smoothstep(0.18,0.32,t)),vec3(1.0,0.40,0.46),smoothstep(0.36,0.46,t)),0.95)*k*tk*kim,o);
	// mảnh ngọc bầu dục
	for(float i=0.0;i<34.0;i+=1.0){if(i>=so_manh)break;vec2 z=bam(i*3.7+hat_giong+2.0),z2=bam(i*5.1+6.0);float gg=i*2.39996,s2=ra((t+0.04)/0.60);vec2 q=xoay(z2.x*6.0+t*3.0*(z.x-0.5))*(p-vec2(cos(gg),sin(gg)-0.12)*ban_kinh*(0.16+0.78*z.y)*s2);float co=(3.4+4.6*z2.y)*(1.0-0.60*smoothstep(0.10,0.60,t)),l=length(q/vec2(1.0,0.60))/co,m=1.0-smoothstep(0.88,1.04,l);if(m>0.0)o=tren(vec4(mix(mix(giua,mau_ngoc,smoothstep(0.10,0.30,t))*0.72,mix(mau_ngoc,vec3(1.0),0.40),smoothstep(0.55,0.95,l)*0.6+0.4*smoothstep(0.3,-0.6,q.y/co)),0.92)*m*smoothstep(0.0,0.08,t)*(1.0-smoothstep(0.52+0.25*z2.x,0.66+0.25*z2.x,t))*manh_ngoc,o);}
	float l=length(p*vec2(1.0,1.45))/(15.0*(1.0-0.5*smoothstep(0.1,0.4,t)))+(0.5-min_hat(p/3.0+t*9.0))*0.7;o=tren(vec4(1.0,1.0,0.98,0.97)*(1.0-smoothstep(0.6,1.0,l))*(1.0-smoothstep(0.24,0.42,t))*smoothstep(-0.02,0.06,t),o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
