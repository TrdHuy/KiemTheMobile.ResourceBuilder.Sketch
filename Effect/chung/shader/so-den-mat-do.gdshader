shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu lâu đen viền lục há miệng hiện lên giữa vành khí lục, mắt đỏ rực lóe sáng, khói đen và mảnh vụn bốc lên rồi sọ vỡ thành cụm khí.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_so : hint_range(50.0, 180.0, 1) = 132.0; // Sọ cao
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 64.0; // Vành khí rộng
uniform float vanh_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float mat_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Mắt đỏ
uniform float manh_vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh vụn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.05, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.04, 0.56, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.44, 1.0, 0.36); // Màu sáng
uniform vec3 mau_mat : source_color = vec3(1.0, 0.10, 0.04); // Màu mắt
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}
// khuôn cỡ `co_` đặt giữa gốc q: trả về sáng tối, độ phủ, khoảng cách tới mép (dương là bên trong)
vec3 vat_e(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec3(0.0,0.0,-24.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y);return vec3(k.r,smoothstep(-0.6,0.7,d),d);
}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,50.0),d=c/vec2(1.0,0.72);float r=length(d),hien=smoothstep(0.02,0.18,t),tat=1.0-smoothstep(0.80,1.0,t),n=may(p/9.0+vec2(0.0,t*4.0)),n2=min_hat(p/3.4+vec2(3.0,t*5.0)),vo=smoothstep(0.46,0.70,t);vec4 o=vec4(0.0);
	// vành khí lục trên đất, sáng ở mép trước
	float s=r/ban_kinh,mt=0.35+0.65*smoothstep(-0.6,0.8,(c.y-c.x*0.35)/ban_kinh);o=vec4(0.03,0.05,0.03,0.8)*exp(-pow(max(s-0.95,0.0)/0.16,2.0))*0.46*hien*(1.0-smoothstep(0.62,0.90,t))*vanh_khi;o=tren(vec4(mix(toi,giua,0.55*mt+0.3*n),0.86)*(1.0-smoothstep(0.96,1.0,s))*(0.42+0.52*smoothstep(0.55,1.0,s)*mt)*hien*(1.0-smoothstep(0.62,0.90,t))*vanh_khi,o);o=tren(vec4(mix(giua,sang,0.6*mt),0.94)*exp(-pow((r-ban_kinh*0.985)/1.3,2.0))*mt*hien*(1.0-smoothstep(0.62,0.90,t))*vanh_khi,o);
	// khói đen sau sọ
	vec2 q=p-vec2(0.0,mix(2.0,-10.0,t));float kh=1.0-smoothstep(0.35,1.0,length(q/vec2(0.72,1.05))/(cao_so*0.66)+(0.5-n)*0.95);o=tren(vec4(mix(vec3(0.02,0.025,0.02),toi*2.4,n2*0.5),0.96)*kh*smoothstep(0.30,0.52,n*0.7+n2*0.34)*0.92*hien*tat*khoi_den,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.4))/max(o.a,0.002));o=vec4(0.0);
	// sọ
	vec2 e=p-vec2(0.0,18.0),cv=vec2(cao_so*0.6,cao_so)*mix(0.90,1.0,ra(t/0.3));vec3 v=vat_e(e,cv);float con=smoothstep(vo-0.2,vo,min_hat(p/4.0+11.0)*0.85+0.1),hs=smoothstep(0.04,0.22,t)*con;float lop1=v.x*(0.62+0.38*smoothstep(-0.2,0.5,e.y/cv.y+0.2));
	o=tren(vec4(0.01,0.02,0.01,0.94)*smoothstep(-3.6,0.0,v.z)*(1.0-smoothstep(0.42,0.52,length(e/cv)))*hs,o);o=tren(vec4(0.005,0.02,0.01,0.90)*(1.0-smoothstep(0.8,1.0,length((e-vec2(0.0,cv.y*0.16))/(cv*vec2(0.24,0.26)))))*hs,o);o=tren(vec4(mix(mix(vec3(0.015,0.03,0.02),toi*2.2+giua*0.30,smoothstep(0.35,0.72,lop1)),mix(giua,sang,0.35),smoothstep(0.76,0.98,lop1)*0.85+0.45*(1.0-smoothstep(0.0,1.8,v.z))),0.97)*v.y*hs,o);
	// mắt đỏ lóe
	float lo=0.65+0.35*sin(t*24.0),m=0.0,m2=0.0;for(float i=-1.0;i<2.0;i+=2.0){vec2 a=e-vec2(i*cv.x*0.150,-cv.y*0.130);m+=exp(-dot(a,a)/26.0)+0.7*sao4(xoay(0.7854)*a,1.6,6.0);m2+=exp(-dot(a,a)/4.0);}float hm=smoothstep(0.06,0.20,t)*(1.0-smoothstep(0.60,0.80,t))*mat_do;o=cong(o,vec4(mau_mat,0.90)*min(m,1.0)*(0.7+0.3*lo)*hm);o=cong(o,vec4(1.0,0.90,0.40,0.95)*min(m2,1.0)*lo*smoothstep(0.16,0.32,t)*(1.0-smoothstep(0.46,0.60,t))*mat_do);
	// cụm khí lục và mảnh vụn đen bốc lên
	float kl=(1.0-smoothstep(0.3,1.0,length((p-vec2(0.0,34.0))/vec2(1.2,1.0))/(ban_kinh*0.80)+(0.5-n)*0.8))*smoothstep(0.54,0.72,n2*0.7+n*0.36);o=cong(o,vec4(mix(giua,sang,smoothstep(0.70,0.85,n2)),0.84)*kl*mix(0.22,0.95,vo)*smoothstep(0.10,0.24,t)*tat*vanh_khi);
	float f=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float s1=fract(z2.x+t*0.9);vec2 a=xoay(z2.x*6.0+t*3.0)*(p-vec2((z.x-0.5)*cao_so*0.86*(1.0-0.45*s1),mix(20.0,-112.0,s1*(0.6+0.4*z.y)+0.1)));float co=1.6+3.2*z2.y*(1.0-s1*0.5);f=max(f,(1.0-smoothstep(-0.6,0.8,max(abs(a.x)*0.7+abs(a.y)*0.7,abs(a.y)*1.2)-co))*smoothstep(0.0,0.15,s1)*(1.0-smoothstep(0.75,1.0,s1)));}o=tren(vec4(0.03,0.035,0.03,0.92)*f*0.88*hien*tat*manh_vun,o);COLOR=cuoi(tren(net_chung(o,0.0,1.0,1.0),mem))*COLOR.a;
}
