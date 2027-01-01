shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp lục xuyên cầu đen, khói đen lấm tấm tụ lại hiện đầu lâu mờ há miệng, vành khí lục nghiêng quét quanh rồi tất cả nhạt đi.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_so : hint_range(40.0, 140.0, 1) = 102.0; // Sọ cao
uniform float ban_kinh : hint_range(25.0, 80.0, 1) = 47.0; // Cầu rộng
uniform float tia_chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia chớp
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float vanh_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lục
uniform float so_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Sọ mờ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.10, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.62, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.60, 1.0, 0.52); // Màu sáng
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
	vec2 p=diem(UV);float r=length(p),R=ban_kinh*mix(0.72,1.14,t),hien=smoothstep(-0.05,0.05,t),tat=1.0-smoothstep(0.60,0.96,t),n=may(p/9.0+vec2(t*1.5,1.0)),n2=min_hat(p/2.0+4.0),k=ra(t/0.6),g=atan(p.y,p.x);vec4 o=vec4(0.0);
	float Rk=ban_kinh*mix(0.78,1.75,k);o=vec4(mix(vec3(0.02,0.03,0.02),toi*2.0,n),0.95)*(1.0-smoothstep(0.35,1.0,r/Rk+(0.5-n)*mix(0.3,1.1,k)))*mix(0.94,0.46,smoothstep(0.24,0.54,t))*(0.78+0.35*n2)*hien*tat*khoi_den;
	float f=0.0;for(float i=0.0;i<90.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float gg=i*2.39996;f+=1.0-smoothstep(0.5,1.2,length(p-vec2(cos(gg),sin(gg))*Rk*(0.15+0.80*sqrt(z.x)))/(0.7+2.0*z2.x*z2.x));}o=tren(vec4(0.02,0.03,0.02,0.90)*min(f,1.0)*0.82*smoothstep(0.02,0.14,t)*(1.0-smoothstep(0.46,0.74,t))*khoi_den,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.4))/max(o.a,0.002));o=vec4(0.0);
	// sọ hiện dần
	vec2 cv=vec2(cao_so*0.6,cao_so);vec3 v=vat_e(p-vec2(0.0,4.0),cv);float hs=smoothstep(0.18,0.42,t)*(1.0-smoothstep(0.66,1.0,t))*so_mo;o=tren(vec4(0.03,0.05,0.03,0.85)*smoothstep(-2.6,0.0,v.z)*0.66*hs,o);o=tren(vec4(mix(vec3(0.05,0.07,0.05),mix(vec3(0.20,0.26,0.20),giua*0.6,smoothstep(0.1,0.5,p.y/cao_so+0.2)),smoothstep(0.35,0.9,v.x)),0.92)*v.y*0.90*hs,o);
	// cầu viền lục, sáng ở đỉnh
	float dn=0.30+0.70*smoothstep(0.5,-0.9,p.y/R+0.25*p.x/R);o=cong(o,vec4(mix(giua,sang,0.12),0.86)*(exp(-pow((r-R)/1.2,2.0))+0.30*exp(-pow((r-R+3.0)/3.4,2.0)))*dn*hien*(1.0-smoothstep(0.50,1.0,t))*vanh_luc);
	vec2 q=xoay(0.52)*p/vec2(1.0,0.26);float l=(length(q)-R*1.36)*0.5,b=0.35+0.65*smoothstep(-0.8,0.6,cos(atan(q.y,q.x)-t*9.0+1.0));float che=q.y<0.0?1.0-0.7*(1.0-smoothstep(R*0.95,R,r)):1.0;o=cong(o,vec4(mix(giua,sang,0.15),0.90)*exp(-pow(l/0.95,2.0))*b*che*smoothstep(0.14,0.28,t)*(1.0-smoothstep(0.48,0.62,t))*vanh_luc);
	// tia chớp lúc đầu
	float ti=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float gg=(i+0.5*z.x)/7.0*PI2+0.2,L=ban_kinh*(0.62+1.15*step(0.55,z.y)*z.y+0.3*z.x);vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x)));ti+=(1.0-smoothstep(0.2,1.0,y/(1.9*(1.0-x/L)+0.12)))*step(0.0,x)*step(x,L);}o=cong(o,vec4(mix(giua,sang,0.35),0.94)*min(ti+exp(-r*r/16.0),1.0)*hien*(1.0-smoothstep(0.08,0.20,t))*tia_chop);COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
