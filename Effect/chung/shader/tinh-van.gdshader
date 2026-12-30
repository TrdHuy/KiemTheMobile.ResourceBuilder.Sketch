shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tinh vân xoáy: các cánh sao xoắn quanh tâm, có viền tia mảnh, lõi sáng và bụi sao. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 60.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float so_canh : hint_range(2.0, 16.0, 1) = 7.0; // Số cánh
uniform float do_xoan : hint_range(0.0, 8.0, 0.1) = 3.4; // Độ xoắn
uniform float canh_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh sáng
uniform float nen_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí nền
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Lõi sáng
uniform float rong_giua : hint_range(0.0, 0.8, 0.01) = 0.0; // Rỗng giữa
uniform float vien_tia : hint_range(0.0, 2.0, 0.01) = 0.0; // Viền tia mảnh
uniform float sao_nhon : hint_range(0.0, 2.0, 0.01) = 0.0; // Chớp sao ở tâm
uniform float bui_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.23, 0.10, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.61, 0.36, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.88, 1.00); // Màu sáng
uniform vec3 mau_ngoai : source_color = vec3(0.29, 0.24, 0.94); // Màu rìa
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.08,0.58),vao_ra),no=mix(1.0,0.35+0.65*ra(t/0.45),vao_ra),R=ban_kinh*no,r=length(q),g=atan(q.y,q.x),x=r/R;vec4 o=vec4(0.0);
	float gx=g+do_xoan*pow(x+0.02,0.6)-t*PI2/so_canh*mix(1.0,2.0,vao_ra),n=texture(nhieu,q/R*0.30+vong(0.05)).r*0.62+texture(nhieu,q/R*0.78-vong(0.05)+0.3).r*0.38,giu=smoothstep(rong_giua*0.75,rong_giua+0.04,x+0.04);
	float nen=(1.0-smoothstep(0.62,1.06,x+(n-0.5)*0.22))*(0.38+0.75*n)*giu;o=lop(clamp(nen*nen_khi,0.0,1.0),mau_ngoai*0.42,mix(giua,mau_ngoai,smoothstep(0.25,0.85,x)),sang,0.52);
	float c1=0.5+0.5*cos(gx*so_canh),c2=0.5+0.5*cos((gx+0.35*x)*so_canh*2.0+1.3),v=texture(nhieu,vec2(gx*0.4775*1.0,x*0.30)).r;float e=(pow(c1,2.6)*0.95+pow(c2,5.0)*0.40)*(0.45+1.0*v)*(1.0-smoothstep(0.62,1.0,x))*smoothstep(0.05,0.28,x)*giu;
	o=tren(lop(clamp(e*canh_sang,0.0,1.0),toi,giua,mix(sang,vec3(1.0),0.4),0.86),o);
	if(vien_tia>0.0){float s=abs(fract((g+0.9*x-t*PI2/36.0)/PI2*72.0)-0.5)*2.0,e2=(1.0-smoothstep(0.16,0.42,s))*smoothstep(0.55,0.72,x)*(1.0-smoothstep(0.86,1.12,x));o=tren(quang(e2*vien_tia,mau_ngoai*0.5,mix(mau_ngoai,giua,0.4),sang,0.70),o);o=tren(net_sang(abs(x-0.72-0.10*sin(g+t*PI2))*R*nghieng,0.5,toi,giua,sang,0.7)*min(vien_tia,1.0),o);}
	float l=min(exp(-x*x*16.0)*1.2*loi_sang,1.0)*mix(0.88+0.12*sin(PI2*t),1.0-muot(0.35,0.80,t),vao_ra)*(rong_giua>0.0?0.5:1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*l,l*0.80),o);
	if(sao_nhon>0.0){float d=sao4(p,R*0.115)*0.9+0.7*sao4(xoay(0.6)*p,R*0.075)+0.5*sao4(xoay(-0.75)*p,R*0.06);d*=1.0-smoothstep(R*0.70,R*1.05,length(p));d=min(d*sao_nhon,1.0)*mix(0.8+0.2*sin(PI2*t),1.0-muot(0.40,0.80,t),vao_ra);o=tren(vec4(mix(sang,vec3(1.0),0.6)*d,d*0.88),o);}
	if(bui_sao>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+1.0),z2=bam(i*4.1+6.0);float gg=z.x*PI2+t*PI2/so_canh*0.0,nh=pow(0.5+0.5*sin(PI2*(t+z2.x)),2.0);s+=sao4(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.15+0.85*z.y),0.55+0.75*z2.y)*nh;}
		s=min(s*bui_sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
