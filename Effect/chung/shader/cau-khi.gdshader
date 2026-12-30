shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu khí nở ra: thân cầu, vỏ, dải khí quấn quanh, mây, nan sáng, cột khói. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 120.0, 1) = 56.0; // Bán kính
uniform float det : hint_range(0.4, 1.6, 0.01) = 1.0; // Tỉ lệ cao trên rộng
uniform float than_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân cầu
uniform float vo_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ cầu
uniform float loi_chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi chớp
uniform float so_dai : hint_range(0.0, 5.0, 1) = 3.0; // Số dải khí
uniform float nga_dai : hint_range(0.15, 1.0, 0.01) = 0.36; // Độ dẹt dải khí
uniform float may : hint_range(0.0, 2.0, 0.01) = 0.8; // Mây khí
uniform float so_nan : hint_range(0.0, 24.0, 1) = 0.0; // Số nan sáng
uniform float vanh_rong : hint_range(0.0, 2.0, 0.01) = 0.0; // Vành rộng
uniform float net_day : hint_range(0.0, 2.0, 0.01) = 0.0; // Nét chổi dưới đáy
uniform float cot_khoi : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột khói
uniform float manh_vang : hint_range(0.0, 2.0, 0.01) = 0.8; // Mảnh văng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.26, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
group_uniforms;

uniform vec3 mau_dai : source_color = vec3(1.0, 0.90, 0.46); // Màu dải khí
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.08,0.62),vao_ra),no=mix(1.0,0.30+0.70*ra(t/0.42),vao_ra),R=ban_kinh*no,tan=mix(0.0,muot(0.45,0.95,t),vao_ra);
	vec2 q=p/vec2(1.0,det);float r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,q*0.0062+vong(0.05)).r*0.62+texture(nhieu,q*0.015-vong(0.06)+0.4).r*0.38;
	// mây khí quanh cầu, tan theo nhiễu
	float m=(1.0-smoothstep(R*0.75,R*1.45,r+(n-0.5)*R*0.95))*(0.35+0.85*n)*may,mt=smoothstep(tan*0.95-0.12,tan*0.95+0.10,n);o=tren(quang(m*0.80*mt,toi,mix(toi,giua,0.55),giua,0.55),o);
	if(so_nan>0.0){float a=abs(fract(g/PI2*so_nan+0.5)-0.5)/so_nan*PI2*r,dn=smoothstep(R*0.5,R*0.85,r)*(1.0-smoothstep(R*1.05,R*1.42,r)),e=exp(-a*a/(3.0+0.0008*R*R))*dn*(1.0-tan);o=tren(quang(e*1.1,toi,giua,sang,0.86),o);}
	if(vanh_rong>0.0){float b=(r-R*0.86)/(R*0.17),e=exp(-b*b*b*b)*(0.45+0.5*texture(nhieu,vec2(g*0.4775+t,r*0.012)).r)*vanh_rong;o=tren(lop(e*(1.0-0.5*tan),toi,giua,sang,0.70),o);o=tren(net_sang(abs(r-R*0.68),0.9,toi,giua,sang,0.9)*min(vanh_rong,1.0),o);}
	if(cot_khoi>0.0){float h=clamp((R*0.62-p.y)/(R*1.5),0.0,1.0),w=R*mix(0.24,0.52,h*h),nk=texture(nhieu,vec2(p.x*0.013,p.y*0.010+t)).r*0.55+texture(nhieu,vec2(p.x*0.030+0.2,p.y*0.022+t*2.0)).r*0.45,x=(p.x+(nk-0.5)*22.0)/w;
		float e=exp(-x*x*x*x)*smoothstep(R*0.72,R*0.50,p.y)*smoothstep(-R*0.98,-R*0.55,p.y)*(0.25+0.95*smoothstep(0.36,0.70,nk))*cot_khoi;o=tren(quang(e*1.05*(1.0-tan),toi,mix(giua,mau_dai,0.6),sang,0.78),o);}
	// thân cầu: tối ở giữa, sáng dần ra rìa, nhạt dần theo thời gian
	float tr=1.0-smoothstep(R-1.0,R+1.0,r),x=r/R;
	float e=0.22+0.34*x*x*x+0.16*(n-0.5)+0.62*exp(-x*x*4.5)*(1.0-0.8*tan);o=tren(vec4(tong(clamp(e,0.0,1.0),toi,giua,sang),0.90)*tr*min(than_cau,1.0)*0.74*(1.0-0.75*tan),o);
	o=tren(net_sang(abs(r-R),1.2,toi,giua,sang,1.0)*min(vo_cau,1.0)*(1.0-tan),o);
	float gl=exp(-pow(max(r-R,0.0)/(R*0.16+3.0),2.0))*step(R,r)*0.5*vo_cau;o=tren(vec4(giua*gl,gl*0.35)*(1.0-tan),o);
	if(net_day>0.0){for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*2.7+3.0);float Ri=R*(1.0+0.02*i),y0=R*(0.02+0.055*i);vec2 w=(p-vec2(0.0,y0))/vec2(1.0,0.60);float rw=length(w),gw=atan(w.y,w.x),s=(gw-0.10-0.25*z.x)/(2.7-0.3*z.y),b=(rw-Ri)/(1.6+4.2*z.y);
		float nt=texture(nhieu,vec2(gw*0.30-t,i*0.23)).r,e2=exp(-b*b)*smoothstep(0.0,0.30,s)*(1.0-smoothstep(0.70,1.0,s))*(0.55+0.7*nt);truoc=tren(lop(e2*net_day,toi,giua,sang,0.90),truoc);}}
	for(float i=0.0;i<5.0;i+=1.0){if(i>=so_dai)break;
		vec2 w=xoay(-0.5+i*1.15)*p/vec2(1.0,nga_dai);float Ri=ban_kinh*mix(1.0,1.18,tan)*(1.04+0.06*i)*mix(0.7,1.0,no),rw=length(w),gw=atan(w.y,w.x),s=fract(-gw/PI2+t*(1.0+mod(i,2.0))+i*0.37),dd=smoothstep(0.25,0.85,s)*(1.0-smoothstep(0.86,1.0,s)),b=(rw-Ri)/(1.0+3.4*dd);
		vec4 v=lop(exp(-b*b)*(0.15+dd)*1.05,toi,mau_dai,mix(sang,vec3(1.0),0.4),0.92);if(w.y<0.0)o=tren(v*0.55,o);else truoc=tren(v,truoc);}
	o=tren(truoc,o);
	float ch=exp(-r*r/(R*R*0.16))*loi_chop*mix(0.75+0.1*sin(PI2*t),1.0-muot(0.12,0.50,t),vao_ra);ch=min(ch,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.7)*ch,ch*0.80),o);
	if(manh_vang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=vec2(fract(i*0.618+0.13*bam(i*5.7+hat_giong*3.0).x),bam(i*7.3+1.0).y),z2=bam(i*9.1+2.0);float k=mix(fract(z2.x+t),clamp((t-0.05)/0.80,0.0,1.0),vao_ra),gg=z.x*PI2,xa=ban_kinh*mix(0.6,1.55,ra(k))*(0.7+0.5*z.y);vec2 e2=p-vec2(cos(gg),sin(gg)*det)*xa,uu=vec2(cos(gg),sin(gg));e2=vec2(dot(e2,uu)*0.55,dot(e2,vec2(-uu.y,uu.x)));s+=dom(e2,1.1+1.6*z2.y)*sin(min(k,1.0)*3.1416);}
		s=min(s*manh_vang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
