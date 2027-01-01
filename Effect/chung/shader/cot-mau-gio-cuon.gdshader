shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột sáng nhiều dải màu dựng thẳng, gió lam cuộn thành bầu quanh cột, sao vàng hóa sao ngọc, cột nhòe dần rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 86.0; // Bầu gió rộng
uniform float cao_cot : hint_range(30.0, 100.0, 1) = 62.0; // Cột cao
uniform float dai_mau : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải màu
uniform float to_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ dựng
uniform float gio_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Gió cuộn
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.24, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.56, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.95, 1.0); // Màu sáng
uniform vec3 mau_vang : source_color = vec3(0.72, 0.70, 0.12); // Màu dải ngoài
uniform vec3 mau_ngoc : source_color = vec3(0.16, 0.84, 0.80); // Màu ngọc
uniform vec3 mau_tim : source_color = vec3(0.46, 0.34, 0.92); // Màu tím
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(-0.05,0.07,t),tat=1.0-smoothstep(0.70,0.97,t),H=cao_cot,x=abs(p.x)/(ban_kinh*0.44),k=smoothstep(0.10,0.34,t);vec4 o=vec4(0.0);
	// quầng gió nền
	float r=length(p/vec2(1.0,1.05)),n=may(p/16.0+vec2(t*2.0,3.0));o=vec4(mix(toi,giua,0.4),0.46)*(1.0-smoothstep(0.55,1.0,r/ban_kinh+(n-0.5)*0.4))*0.34*smoothstep(0.10,0.30,t)*tat*gio_cuon;
	// dải màu: vàng, ngọc, tím, lam từ ngoài vào
	float doc=smoothstep(H,H*0.62,abs(p.y))*(0.72+0.28*smoothstep(-H,H*0.5,p.y));vec3 c=x>0.76?mau_vang:(x>0.52?mau_ngoc:(x>0.26?mau_tim*1.05:giua));float sg=x>0.76?1.0-smoothstep(0.02,0.24,t):(x>0.52?1.0-smoothstep(0.14,0.34,t):1.0-smoothstep(0.45,0.88,t));o=tren(vec4(c,0.80)*(1.0-smoothstep(0.97,1.0,x))*doc*sg*mix(0.86,0.52,smoothstep(0.1,0.5,t))*hien*dai_mau,o);
	// tơ dựng dài quá cột
	float f=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float xx=(z.x-0.5)*ban_kinh*0.62+3.0*sin(t*5.0+i),w=1.2+4.5*z2.x*z2.x,y0=ban_kinh*(0.95+0.40*z2.y);f+=exp(-pow((p.x-xx)/w,2.0))*(1.0-smoothstep(0.35,1.0,abs(p.y+(z.y-0.5)*24.0)/y0))*(0.30+0.5*z.y);}o=cong(o,vec4(mix(giua,sang,0.38*min(f,1.0)),0.80)*min(f,1.0)*0.56*hien*mix(0.75,1.0,k)*tat*to_dung);
	// gió: cung elip nghiêng nhiều hướng
	float g0=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+5.0),z2=bam(i*5.3+1.0);float cg=(z.x-0.5)*1.6+t*(z2.x-0.5)*1.4;vec2 q=xoay(cg)*(p-vec2((z2.y-0.5)*12.0,(z.y-0.5)*26.0))/vec2(1.0,0.30+0.55*z.y);float l=length(q)-ban_kinh*(0.62+0.34*z2.x)*mix(0.82,1.05,t),b=mod(atan(q.y,q.x)-t*7.0*(z.x<0.5?-1.0:1.0)-i*1.7,PI2)/PI2;g0+=exp(-l*l/(0.5+1.5*z2.y))*smoothstep(0.30,0.75,b)*(1.0-smoothstep(0.90,1.0,b))*(0.45+0.55*z.x);}o=cong(o,vec4(mix(giua,sang,0.30),0.84)*min(g0,1.0)*0.66*smoothstep(0.02,0.24,t)*tat*gio_cuon);
	float s=0.0,sq=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+9.0),z2=bam(i*4.1+2.0);float g=i*2.39996;vec2 c1=p-vec2(cos(g),sin(g))*ban_kinh*(0.30+0.66*sqrt(z.x))*mix(0.86,1.0,t)+vec2(0.0,8.0*t);float nh=0.35+0.65*abs(sin(t*9.0+z2.x*6.3));c1=xoay(0.7854*step(0.5,t))*c1;s+=sao4(c1,1.0,1.6+6.5*z2.y*smoothstep(0.12,0.34,t))*nh;sq+=exp(-dot(c1,c1)/22.0)*nh;}
	o=cong(o,vec4(mix(mau_vang*1.2,mau_ngoc,k),0.7)*min(sq,1.0)*0.60*hien*tat*sao);o=cong(o,vec4(mix(vec3(1.0,0.98,0.80),vec3(0.62,1.0,0.96),k),0.95)*min(s,1.0)*hien*tat*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
