shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bộ xương đen lần lượt trồi lên khỏi đất trong vành khói đen ngả lục, nét chém trắng và lục lướt chéo qua rồi khói tan.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 120.0, 1) = 104.0; // Vành khói rộng
uniform float cao_xuong : hint_range(30.0, 140.0, 1) = 84.0; // Bộ xương cao
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float bo_xuong : hint_range(0.0, 2.0, 0.01) = 1.0; // Bộ xương
uniform float net_chem : hint_range(0.0, 2.0, 0.01) = 1.0; // Nét chém

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.03, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.12, 0.22, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 0.94, 0.88); // Màu sáng
uniform vec3 mau_luc : source_color = vec3(0.10, 0.74, 0.14); // Nét chém lục
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// khuôn cỡ `co_` đặt giữa gốc q: trả về sáng tối, độ phủ, khoảng cách tới mép (dương là bên trong)
vec3 vat_e(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec3(0.0,0.0,-24.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y);return vec3(k.r,smoothstep(-0.6,0.7,d),d);
}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,30.0),d=c/vec2(1.0,0.72);float r=length(d),R=ban_kinh*mix(0.56,1.0,ra(t/0.7)),hien=smoothstep(-0.04,0.08,t),tat=1.0-smoothstep(0.62,0.98,t),n=may(p/12.0+vec2(t*0.8,2.0)),h=min_hat(p/1.6),s=r/R,to=smoothstep(0.30,0.60,t);vec4 o=vec4(0.0);
	o=vec4(0.15,0.23,0.13,0.55)*(1.0-smoothstep(0.90,1.0,s))*0.46*hien*(1.0-smoothstep(0.24,0.52,t))*khoi_den;
	float mk=(1.0-smoothstep(mix(0.94,0.72,to),1.04,s+(0.5-n)*0.55*to))*smoothstep(-0.05,0.62,s+(n-0.5)*0.4);o=tren(vec4(mix(toi,giua,(0.35+0.65*h)*(1.0-0.6*to)),0.95)*mk*smoothstep(0.26,0.72,n*0.8+h*0.22)*0.90*smoothstep(0.02,0.26,t)*tat*khoi_den,o);
	vec2 kc=p-vec2(-4.0,-62.0);o=tren(vec4(0.07,0.08,0.07,0.6)*(1.0-smoothstep(0.2,1.0,length(kc/vec2(1.2,0.8))/48.0+(0.5-n)*0.8))*0.34*smoothstep(0.10,0.3,t)*tat*khoi_den,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.6))/max(o.a,0.002));o=vec4(0.0);
	// bộ xương trồi lên: phần dưới mặt đất bị che
	for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0);float x0=(i-2.0)*30.0+(z.x-0.5)*10.0,y0=mod(i,2.0)<1.0?66.0:46.0,s1=ra((t-0.02-0.09*mod(i*2.0,5.0))/0.34),H=cao_xuong*(0.78+0.24*z.y);if(s1<=0.0)continue;vec2 q=xoay((z.y-0.5)*0.24)*(p-vec2(x0,y0+H*0.5-H*s1));vec3 v=vat_e(q,vec2(H*0.5,H));float che=1.0-smoothstep(y0-4.0,y0+1.0,p.y);o=tren(vec4(mix(vec3(0.02),vec3(0.24,0.27,0.24),smoothstep(0.45,0.95,v.x)),0.92)*v.y*che*0.86*(1.0-smoothstep(0.62,0.92,t))*bo_xuong,o);}
	// nét chém: cung elip nghiêng mảnh
	for(float i=0.0;i<4.0;i+=1.0){float s2=(t-0.02-0.13*i)/0.34;if(s2<=0.0||s2>=1.0)continue;float ng=i<1.0?0.62:(i<2.0?0.42:(i<3.0?-0.80:0.62));vec2 q=xoay(-ng)*(p-vec2(0.0,6.0));float L=ban_kinh*0.98,x=q.x/L,y=q.y-16.0*(1.0-x*x)*(i<2.0?1.0:0.4),dx=x*(i==2.0?-1.0:1.0)-mix(-1.0,1.3,s2);float f=exp(-pow(y/(0.5+1.1*max(1.0-x*x,0.0)),2.0))*(1.0-smoothstep(-0.02,0.02,dx))*smoothstep(-1.5,-0.1,dx)*smoothstep(1.0,0.86,abs(x));vec3 m=mod(i,2.0)<1.0?sang:mau_luc;o=cong(o,vec4(m,0.94)*f*(1.0-smoothstep(0.7,1.0,s2))*net_chem);o=cong(o,vec4(m,0.4)*f*0.0);}
	COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
