shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đám khói mềm gồm nhiều cụm trong mờ cuộn nở ra, có lõi sáng, hạt lấp lánh và vòng khí. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 64.0; // Bán kính
uniform float det : hint_range(0.35, 1.4, 0.01) = 0.75; // Tỉ lệ cao trên rộng
uniform float so_cum : hint_range(4.0, 18.0, 1) = 12.0; // Số cụm khói
uniform float co_cum : hint_range(0.2, 0.9, 0.01) = 0.48; // Cỡ cụm khói
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói
uniform float trong_rong : hint_range(0.0, 1.0, 0.01) = 0.0; // Rỗng giữa
uniform float no_ra : hint_range(0.0, 1.0, 0.01) = 0.6; // Nở ra
uniform float boc_len : hint_range(0.0, 80.0, 1) = 10.0; // Bốc lên
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Lõi sáng
uniform float tia_cheo : hint_range(0.0, 2.0, 0.01) = 0.0; // Tia chéo khi nổ
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 0.0; // Vòng khí nghiêng
uniform float sao_lap_lanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt lấp lánh
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.18, 0.66, 0.22); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 1.0, 0.66); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.10,0.50),vao_ra),k=mix(1.0,1.0-no_ra+no_ra*ra(t/0.85),vao_ra),R=ban_kinh*k,am=0.0,sg=0.0;vec4 o=vec4(0.0);
	// mỗi cụm là một khối mềm, mép bị nhiễu làm xơ
	vec2 nh=vec2(texture(nhieu,p*0.0068+vong(0.045)).r,texture(nhieu,p*0.0068+vec2(0.43,0.17)-vong(0.05)).r)-0.5;float n2=texture(nhieu,xoay(0.7)*p*0.0083+vong(0.05)+0.6).r*0.62+texture(nhieu,xoay(2.1)*p*0.0231-vong(0.06)+0.2).r*0.38;n2=clamp((n2-0.5)*1.35+0.5,0.0,1.0);
	for(float i=0.0;i<18.0;i+=1.0){if(i>=so_cum)break;
		vec2 z=bam(i*7.3+hat_giong),z2=bam(i*3.9+4.0);float g=i*2.39996+hat_giong+(z2.y-0.5)*0.5+sin(PI2*(t+z.x))*0.10,xa=mix(sqrt((i+0.5)/so_cum),0.80+0.2*z.y,trong_rong)*R*0.80,co_=ban_kinh*co_cum*(0.65+0.6*z.x)*mix(0.7,1.0,k)*0.85;
		vec2 c=vec2(cos(g),sin(g)*det)*xa-vec2(0.0,boc_len*mix(0.5+0.12*sin(PI2*(t+z.y)),t,vao_ra)*(0.4+z2.x)),d=(p-c+nh*co_*1.15)/co_;float e=exp(-dot(d,d)*1.9);
		am+=e*(0.55+0.5*z2.x);sg+=e*clamp(0.5-dot(d,normalize(vec2(-0.45,0.62)))*0.55,0.0,1.0)*0.75;}
	float mat=1.0-exp(-am*1.15*(0.35+1.15*n2)),tan=mix(0.0,muot(0.35,1.0,t),vao_ra);mat*=mix(1.0,smoothstep(tan*0.8-0.25,tan*0.8+0.15,n2),step(0.001,tan));
	float s0=clamp(sg/max(am,0.25)*0.95+(n2-0.5)*0.45,0.0,1.0);vec3 c=mix(mix(toi,giua,smoothstep(0.10,0.55,s0)),sang,smoothstep(0.55,1.0,s0)*0.75);float a=mat*khoi*0.72;a=min(a,0.86);o=vec4(c*a,a*0.92);
	float r=length(p/vec2(1.0,det)),l=min(exp(-r*r/(ban_kinh*ban_kinh*0.10))*loi_sang*(0.45+0.8*n2)*mix(0.85+0.15*sin(PI2*t),1.0-muot(0.15,0.55,t),vao_ra),1.0);o=tren(vec4(mix(giua,sang,0.75)*l,l*0.62),o);
	if(tia_cheo>0.0){vec2 q=abs(xoay(0.785)*p);float L=ban_kinh*(0.5+0.9*ra(t/0.35)),e=(exp(-q.x*0.35-q.y*2.6/L)+exp(-q.y*0.35-q.x*2.6/L))*tia_cheo*(1.0-muot(0.22,0.50,t))*muot(0.04,0.14,t);e=min(e,1.0);o=tren(vec4(mix(giua,sang,0.8)*e,e*0.6),o);}
	if(vong_khi>0.0){vec2 u=xoay(0.30)*p/vec2(1.0,0.34);float d=abs(length(u)-R*0.92),g=atan(u.y,u.x),dd=0.55+0.45*sin(g+t*PI2);o=tren(net_sang(d*0.6,1.1+1.2*dd,toi,giua,sang,0.9)*min(vong_khi,1.0)*dd,o);}
	if(sao_lap_lanh>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*7.3+2.0+hat_giong),z2=bam(i*4.1+6.0);float gg=i*2.39996;vec2 e=abs(p-vec2(cos(gg),sin(gg)*det)*R*(0.15+0.95*z.y));float nhay=pow(0.5+0.5*sin(PI2*(t*2.0+z.x)),2.0);s+=(exp(-dot(e,e)*0.35)+0.8*exp(-e.x*1.0-e.y*0.20)+0.8*exp(-e.y*1.0-e.x*0.20))*nhay*(0.35+0.7*z2.y);}
		s=min(s*sao_lap_lanh,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.7));}
	COLOR=cuoi(net_chung(o*env,0.0,0.0,1.0))*COLOR.a;
}
