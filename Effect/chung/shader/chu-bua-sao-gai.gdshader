shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói đen cuộn vòng dưới đất, khí lục ở lòng, chùm sao trắng lấp lánh, vòng gai sẫm ánh lam quấn quanh, chữ bùa lục bay lên trên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 68.0; // Vòng khói rộng
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float khi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí lục
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao
uniform float vong_gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gai
uniform float chu_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Chữ bùa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.10, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.62, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.60, 1.0, 0.52); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.08, 0.40, 0.56); // Màu ánh gai
uniform vec3 mau_dom : source_color = vec3(0.16, 0.16, 0.66); // Màu đốm
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

// chữ bùa kiểu phạn, e trong khoảng -1..1
float chu_bua(vec2 e){float d=doan(e,vec2(-0.55,-0.85),vec2(0.55,-0.85));d=min(d,doan(e,vec2(0.12,-0.85),vec2(0.05,-0.30)));vec2 a=e-vec2(-0.12,-0.12),b=e-vec2(0.02,0.36);d=min(d,max(abs(length(a)-0.30),-a.x-0.10));d=min(d,max(abs(length(b)-0.34),-b.x-0.16));return min(d,doan(e,vec2(-0.30,0.62),vec2(-0.52,0.95)));}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,38.0),d=c/vec2(1.0,0.72);float r=length(d),hien=smoothstep(0.02,0.18,t),tat=1.0-smoothstep(0.66,0.98,t),n=may(p/9.0+vec2(t*1.4,2.0)),h=min_hat(p/1.8),R=ban_kinh*mix(0.80,1.0,ra(t/0.6)),s=r/R,cuoi_=smoothstep(0.62,0.80,t);vec4 o=vec4(0.0);
	o=vec4(0.05,0.06,0.05,0.95)*(1.0-smoothstep(0.30,1.15,s+(0.5-n)*0.5))*smoothstep(0.0,0.55,s+0.25)*(0.40+0.75*smoothstep(0.35,0.65,n*0.7+h*0.35))*0.84*hien*tat*khoi_den;
	o=tren(vec4(mix(toi,giua*0.62,n),0.92)*(1.0-smoothstep(0.30,0.80,s+(0.5-n)*0.5))*0.86*smoothstep(0.12,0.30,t)*(1.0-0.7*cuoi_)*tat*khi_luc,o);
	float dd=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float g=i*0.698+0.5;vec2 e=c-vec2(cos(g),sin(g)*0.72)*R*(0.70+0.16*z.x);dd+=exp(-dot(e,e)/(14.0+34.0*z.y));}o=tren(vec4(mau_dom,0.82)*min(dd,1.0)*0.55*smoothstep(0.06,0.24,t)*tat*khi_luc,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.4))/max(o.a,0.002));o=vec4(0.0);
	// vòng gai: đai cong hai lớp có mấu nhọn, ngả nghiêng
	float g0=smoothstep(0.08,0.30,t)*(1.0-smoothstep(0.66,0.84,t))*vong_gai;for(float i=0.0;i<2.0;i+=1.0){vec2 q=xoay(i<1.0?-0.20:0.62)*(p-vec2(4.0,-6.0+6.0*i))/vec2(1.0,0.86-0.16*i);float l=length(q),g=atan(q.y,q.x),b=mod(g-1.2*t-1.9*i+2.2,PI2)/PI2,vo=smoothstep(0.04,0.16,b)*(1.0-smoothstep(0.56,0.74,b)),Rg=ban_kinh*0.74,W=6.2*sin(clamp((b-0.02)/0.72,0.0,1.0)*3.14),m=mod(b*9.0,1.0),gai=max(0.0,1.0-m*2.6)*11.0*step(0.10,b)*step(b,0.66),x=l-Rg;float bd=(1.0-smoothstep(-0.7,0.7,max(-x-W*0.5,x-W*0.5-gai)))*step(0.02,b)*step(b,0.74),an=smoothstep(0.44,0.66,(0.6*min_hat(vec2(b*30.0+i*20.0,l/2.2))+0.4*min_hat(p/1.8+3.0)));
		o=tren(vec4(mix(mix(vec3(0.03,0.05,0.06),mau_lam,an*0.95),giua,smoothstep(0.42,0.60,t)*an*0.8),0.78)*bd*g0*(0.4+0.6*vo),o);}
	// chùm sao trắng
	float f=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+4.0),z2=bam(i*4.3+2.0);float g=i*2.39996;vec2 e=p-vec2(cos(g)*30.0*sqrt(z.x),-4.0+sin(g)*38.0*sqrt(z.x));f+=sao4(e,0.9,1.4+8.5*z2.y*z2.y)*(0.2+0.8*abs(sin(t*9.0+z2.x*6.3)));}o=cong(o,vec4(1.0,1.0,1.0,0.95)*min(f,1.0)*smoothstep(0.03,0.16,t)*(1.0-smoothstep(0.62,0.80,t))*sao);
	// chữ bùa bay lên, trắng rồi tan thành khói lục
	float k=clamp((t-0.12)/0.56,0.0,1.0),co=mix(6.0,15.0,k);vec2 e=p-vec2(-6.0+7.0*k,mix(0.0,-96.0,ra(k)*0.8+0.2*k));float dc=chu_bua(e/co)*co,tc=smoothstep(0.74,0.96,k);o=cong(o,vec4(giua,0.7)*exp(-dc*dc/12.0)*(1.0-smoothstep(0.9,1.4,length(e)/co/1.0))*0.72*smoothstep(0.0,0.12,k)*(1.0-smoothstep(0.74,0.90,t))*chu_bay);o=tren(vec4(mix(giua*1.3,vec3(0.94,1.0,0.96),smoothstep(0.45,0.70,k)),0.96)*(1.0-smoothstep(1.0,2.0,dc))*smoothstep(0.0,0.12,k)*(1.0-tc)*chu_bay,o);COLOR=cuoi(tren(net_chung(o,0.0,1.0,1.0),mem))*COLOR.a;
}
