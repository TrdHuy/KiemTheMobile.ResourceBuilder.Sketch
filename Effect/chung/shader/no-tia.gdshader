shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nổ tung thành tia sáng quanh tâm: chớp trắng, tia nhọn, vòng sóng, mảnh sáng văng và sét lẻ.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 62.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 1.0; // Độ nghiêng
uniform float so_tia : hint_range(8.0, 30.0, 1) = 18.0; // Số tia
uniform float tia_nhon : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia nhọn
uniform float vong_song : hint_range(0.0, 2.0, 0.01) = 0.7; // Vòng sóng
uniform float khi_mau : hint_range(0.0, 2.0, 0.01) = 0.8; // Khí màu
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp ở tâm
uniform float manh_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh văng
uniform float set_le : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia sét lẻ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV)/vec2(1.0,nghieng);float r=length(p),g=atan(p.y,p.x),no=ra(t/0.45),R=ban_kinh;vec4 o=vec4(0.0);
	float n=texture(nhieu,p*0.0085+vec2(hat_giong,-t*0.2)).r,n2=texture(nhieu,vec2(g*0.4775+hat_giong,0.4+r*0.002)).g;
	float bien_=R*(0.42+0.46*no)*(0.72+0.55*n2),kh=(1.0-smoothstep(bien_*0.35,bien_,r))*(0.45+0.9*n)*(1.0-muot(0.30,0.92,t)*(0.55+0.7*n));
	o=lop(clamp(kh,0.0,1.0)*khi_mau*0.88,toi,giua,sang,0.62);
	float sr=R*mix(0.25,0.90,no),sg=exp(-pow((r-sr)/(R*0.07),2.0))*(1.0-muot(0.25,0.75,t));o=tren(quang(sg*vong_song,toi,giua,sang,0.70),o);
	if(tia_nhon>0.0){float d=0.0,bo=0.0;for(float k=-1.0;k<2.0;k+=1.0){float o_=floor((g/PI2+0.5)*so_tia)+k;o_=mod(o_+so_tia,so_tia);vec2 z=bam(o_*4.7+hat_giong*3.0+1.0);float gg=((o_+0.2+0.6*z.x)/so_tia-0.5)*PI2;
			vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x))),den=R*(0.50+0.48*z.y)*no,tu=den*mix(0.02,0.92,muot(0.12,0.80,t)),h=clamp((x-tu)/max(den-tu,1.0),0.0,1.0);
			float day=(0.7+R*0.030)*sin(3.1416*pow(h,0.55))*step(tu,x)*step(x,den);d=max(d,(1.0-smoothstep(day-0.6,day+0.6,y))*step(0.01,day));bo=max(bo,exp(-pow(y/(day+2.4),2.0))*step(0.01,day));}
		float mo=1.0-muot(0.45,0.88,t);o=tren(vec4(giua*bo*0.42,bo*0.24)*mo*min(tia_nhon,1.0),o);o=tren(vec4(mix(sang,vec3(1.0),0.55)*d,d*0.95)*mo*min(tia_nhon,1.0),o);}
	if(set_le>0.0){float pha=floor(t*7.0),d=99.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.9+pha*2.3+hat_giong);float gg=(i+z.x)/4.0*PI2;vec2 u=vec2(cos(gg),sin(gg));d=min(d,tia_set_d(p,u*R*0.15,u*R*(0.6+0.32*z.y),i+pha*3.0,12.0));}
		o=tren(net_sang(d,0.9,toi,giua,sang,1.0)*min(set_le,1.0)*(1.0-muot(0.55,0.80,t)),o);}
	if(manh_vang>0.0){float s=0.0;for(float i=0.0;i<32.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*11.0),z2=bam(i*4.3+6.0);float gg=z.x*PI2,xa=R*(0.25+0.68*z.y)*ra(t/0.75);vec2 u=vec2(cos(gg),sin(gg)),e=p-u*xa;float x=dot(e,u),y=dot(e,vec2(-u.y,u.x));s+=exp(-(x*x/(4.0+16.0*(1.0-t))+y*y)/(1.0+1.4*z2.x))*(1.0-muot(0.45+0.35*z2.y,1.0,t));}
		s=min(s*manh_vang,1.0)*muot(0.04,0.16,t);o=cong(o,vec4(mix(sang,vec3(1.0),0.45)*s,s*0.75));}
	float ch=min(exp(-r*r/(R*R*0.045*(0.4+no)))*1.25,1.0)*chop*(1.0-muot(0.16,0.60,t));ch=min(ch,1.0);o=tren(vec4(mix(giua,vec3(1.0),0.85)*ch,ch*0.88),o);
	COLOR=cuoi(o*muot(-0.04,0.05,t)*(1.0-muot(0.80,1.0,t)))*COLOR.a;
}
