shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm vàng bừng thành chớp lớn, lưỡi khí trắng lục quét vòng quanh, sét lam nhạt viền ngoài, sau cùng còn ngôi sao vàng tắt dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 62.0; // Quét rộng
uniform float chop_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp vàng
uniform float luoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi khí
uniform float set_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Sét lam

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.34, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.98, 0.88, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.86); // Màu sáng
uniform vec3 mau_luoi : source_color = vec3(0.76, 0.92, 0.66); // Màu lưỡi
uniform vec3 mau_set : source_color = vec3(0.72, 0.74, 0.96); // Màu sét
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),R=ban_kinh,b=smoothstep(0.06,0.26,t)*(1.0-smoothstep(0.62,0.98,t)),n=min_hat(p/2.4+t*5.0);vec4 o=vec4(0.0);
	o=vec4(toi,0.5)*exp(-r*r/(R*R*mix(0.30,0.85,smoothstep(0.1,0.6,t))))*0.80*b*chop_vang;
	// lưỡi khí quét
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float g0=i*i*0.9+i*1.3+z.x*0.7-t*3.2;vec2 q=xoay(-g0)*p-vec2(R*0.30,0.0);float Rr=R*(0.50+0.20*z.y),l=length(q/vec2(1.0,0.82))-Rr,g=atan(q.y,q.x),x=clamp((g+1.7)/2.7,0.0,1.0),w=(9.0+7.0*z.x)*sin(x*3.1416);f+=(1.0-smoothstep(0.2,1.0,abs(l+w*0.3)/(w+0.2)))*(0.35+0.65*smoothstep(0.30,0.65,min_hat(vec2(l/1.1+30.0,x*3.0+i*5.0))))*step(0.001,x)*step(x,0.999)*(0.55+0.45*z.y);}
	float tl=smoothstep(0.10,0.28,t)*(1.0-smoothstep(0.52,0.70,t));o=cong(o,vec4(mix(mau_luoi*0.7,mau_luoi,min(f,1.0)),0.80)*min(f,1.0)*0.86*tl*luoi_khi);o=cong(o,vec4(mau_luoi,0.5)*f*0.32*smoothstep(0.0,0.08,t)*(1.0-smoothstep(0.10,0.22,t))*luoi_khi);
	// sét: mạng gân ở vành ngoài
	float m=may(p/7.0+floor(t*9.0)*3.0),s=exp(-pow(abs(m-0.5)/0.022,1.3))*exp(-pow((r-R*0.62)/(R*0.24),2.0))*smoothstep(0.40,0.62,may(p/21.0+floor(t*9.0)*1.7));o=cong(o,vec4(mau_set,0.5)*exp(-pow((r-R*0.62)/(R*0.20),2.0))*smoothstep(0.42,0.62,may(p/21.0+floor(t*9.0)*1.7))*0.55*tl*set_lam);o=cong(o,vec4(mix(mau_set,vec3(1.0),0.55),0.93)*s*0.95*smoothstep(-0.05,0.12,t)*(1.0-smoothstep(0.52,0.66,t))*set_lam);
	float st=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+6.0);float g=(i+z.x)/9.0*PI2;vec2 u=vec2(cos(g),sin(g));st=max(st,(1.0-smoothstep(0.0,0.9,abs(tia_set_d(p,u*R*0.25,u*R*(0.75+0.45*z.y),i+floor(t*9.0),5.0))))*step(0.4,z.y));}o=cong(o,vec4(giua,0.85)*st*0.72*tl*set_lam);
	// chớp vàng: tia dày rồi sao bốn cánh
	float k=min_hat(vec2(abs(a)*12.0+30.0,t*4.0)),Rc=R*mix(0.10,0.34,smoothstep(0.04,0.32,t)),c=exp(-r/(Rc*(0.85+0.25*k)));o=cong(o,vec4(giua,0.92)*min(c*1.35,1.0)*(0.75+0.35*n)*smoothstep(-0.05,0.04,t)*(1.0-smoothstep(0.70,1.0,t))*chop_vang);o=cong(o,vec4(mix(sang,vec3(1.0),0.85),0.99)*exp(-r*r/(Rc*Rc*(0.85+1.3*k)))*smoothstep(-0.04,0.05,t)*(1.0-smoothstep(0.72,0.98,t))*chop_vang);
	o=cong(o,vec4(mix(giua,vec3(0.60,0.90,0.80),0.35),0.8)*sao4(p,3.0,20.0)*0.90*smoothstep(0.55,0.70,t)*(1.0-smoothstep(0.80,1.0,t))*chop_vang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
