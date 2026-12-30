shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu lâu hiện ra trong quả cầu khói độc, có vòng khí nghiêng, tia sét và mắt đỏ, rồi tan theo khói. "Còn lại" giữ mờ ở khung cuối.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 56.0; // Bán kính cầu
uniform float cao_vat : hint_range(0.0, 160.0, 1) = 84.0; // Chiều cao vật
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.8; // Độ rõ của vật
uniform float vo_cau : hint_range(0.0, 1.5, 0.01) = 0.8; // Vỏ cầu
uniform float so_vong : hint_range(0.0, 4.0, 1) = 1.0; // Số vòng nghiêng
uniform float khoi : hint_range(0.0, 1.5, 0.01) = 1.0; // Khói
uniform float khoi_boc : hint_range(0.0, 120.0, 1) = 0.0; // Khói bốc lên
uniform float tia_set : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia sét
uniform float chop_dau : hint_range(0.0, 1.5, 0.01) = 0.8; // Chớp sao mở đầu
uniform float mat_do : hint_range(0.0, 1.5, 0.01) = 0.0; // Mắt đỏ
uniform float dia_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Đĩa sáng dưới chân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float doi_mau : hint_range(0.0, 1.0, 0.01) = 0.0; // Đổi màu lúc tan
uniform float con_lai : hint_range(0.0, 1.0, 0.01) = 0.0; // Còn lại ở khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.24, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.70, 0.32); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.74); // Màu sáng
uniform vec3 mau_cuoi : source_color = vec3(0.20, 0.44, 0.78); // Màu lúc tan
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh*(0.62+0.38*ra(t/0.45)),r=length(p),env=muot(0.0,0.08,t)*mix(1.0,con_lai,muot(0.58,0.98,t)),dm=doi_mau*muot(0.45,0.85,t);vec4 o=vec4(0.0),truoc=vec4(0.0);vec3 A=mix(toi,mau_cuoi*0.4,dm),B=mix(giua,mau_cuoi,dm),C=mix(sang,mix(mau_cuoi,vec3(1.0),0.65),dm);
	vec2 q0=p+vec2(0.0,khoi_boc*0.5*t);float n=texture(nhieu,q0*0.0095+vec2(hat_giong,t*0.18)).r*0.6+texture(nhieu,q0*0.024+vec2(0.3,t*0.25)).r*0.4,tan=muot(0.48,1.0,t)*(1.0-con_lai);
	if(dia_dat>0.0){vec2 d=(p-vec2(0.0,cao_vat*0.42))/vec2(1.0,0.60);float rd=length(d),Rd=ban_kinh*1.10*(0.6+0.4*ra(t/0.4)),x=rd/Rd;o=mem((0.30+0.55*x*x*x)*(1.0-smoothstep(0.96,1.03,x))*dia_dat*(0.6+0.7*n),A,B,C,0.72);float b=abs(rd-Rd);o=tren(mem(exp(-b*b*0.06)*dia_dat*0.9,A,B,C,0.85),o);}
	// khói ôm quanh cầu, bốc lên khi bật
	float ry=length(p/vec2(1.0,1.0+khoi_boc*0.006)+vec2(0.0,khoi_boc*0.35)),e=(1.0-smoothstep(R*0.55,R*1.30,ry+(n-0.5)*R*0.75))*(0.30+1.0*n)*khoi;e*=mix(1.0,smoothstep(tan*0.75-0.2,tan*0.75+0.15,n),step(0.001,tan));o=tren(mem(e*0.95,A*0.55,mix(A,B,0.55),B,0.80),o);
	if(vo_cau>0.0){float x=r/R,a=(0.06+0.70*x*x*x*x)*(1.0-smoothstep(0.97,1.03,x))*vo_cau;o=tren(mem(a*(1.0-0.4*tan),A,B,C,0.62),o);float b=abs(r-R),sg=0.45+0.55*smoothstep(0.6,-0.9,p.y/R);o=tren(mem(exp(-b*b*0.16)*vo_cau*sg*(1.0-0.5*tan),A,B,C,0.90),o);}
	for(float i=0.0;i<4.0;i+=1.0){if(i>=so_vong)break;vec2 w=xoay(0.45-1.05*i+t*0.5)*(p-vec2(0.0,R*0.05*i))/vec2(1.0,0.34);float rw=length(w),g=atan(w.y,w.x),s=0.5+0.5*sin(g+t*PI2+i*2.0),b=(rw-R*(1.12-0.05*i))/(0.9+2.0*s);vec4 c=mem(exp(-b*b)*(0.35+0.85*s)*1.1,A,B,C,0.92)*(1.0-0.6*tan);if(w.y<0.0)o=tren(c*0.6,o);else truoc=tren(c,truoc);}
	if(cao_vat>0.0){vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_vat*ts.x/ts.y,cao_vat),w=p/co_+0.5;float hien=muot(0.12,0.34,t),nt=texture(nhieu,p*0.014+0.2).r,k=mix(1.0,smoothstep(tan*1.1-0.14,tan*1.1,nt+0.02),step(0.001,tan))*hien*do_ro;
		float hq=exp(-r*r/(cao_vat*cao_vat*0.22))*hien*(1.0-tan);o=tren(mem(hq*0.65,A,B,C,0.60),o);
		if(w.x>0.0&&w.x<1.0&&w.y>0.0&&w.y<1.0){vec4 v=texture(vat,w);float d=(v.g-0.5)*48.0*co_.y/ts.y,a=smoothstep(-0.6,0.9,d)*k;vec3 c=mix(mix(A*0.7,B,smoothstep(0.12,0.60,v.r)),C,smoothstep(0.60,1.0,v.r)*0.85);o=tren(vec4(c*a,a*0.92),o);}
		if(mat_do>0.0){vec2 m=(vec2(abs(p.x),p.y)-vec2(co_.x*0.20,cao_vat*0.01))/(cao_vat*0.055);float g=dot(m,m),l=(exp(-g*1.2)*1.2+exp(-g*0.16)*0.55)*mat_do*hien*(1.0-muot(0.55,0.85,t));l=min(l,1.0);o=tren(vec4(mix(vec3(0.95,0.10,0.04),vec3(1.0,0.85,0.55),smoothstep(0.75,1.0,l))*l,l*0.9),o);}}
	o=tren(truoc,o);
	if(tia_set>0.0){float ph=floor(t*8.0),dd=99.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.9+ph*2.3+hat_giong);dd=min(dd,tia_set_d(p,vec2((i-1.5)*R*0.55+(z.x-0.5)*R*0.4,-R*(1.75+0.35*z.y)),vec2((i-1.5)*R*0.34,-R*0.30+R*0.6*z.y),i+ph*3.0,12.0));}o=tren(net_sang(dd,0.9,A,B,C,1.0)*min(tia_set,1.0)*bien(0.10,0.42),o);}
	if(chop_dau>0.0){float k=muot(0.0,0.08,t)*(1.0-muot(0.12,0.40,t))*chop_dau,m=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+1.0);float g=(i+0.6*z.x)/5.0*PI2;vec2 u=vec2(cos(g),sin(g));float l=dot(p,u),L=R*(0.7+0.8*z.y),h=clamp(l/L,0.0,1.0),ng=abs(dot(p,vec2(-u.y,u.x))),w=1.8*(1.0-h)+0.1;m=max(m,(1.0-smoothstep(w-0.4,w+0.8,ng))*step(0.0,l)*step(l,L));}m=min((m+exp(-r*r/(R*R*0.03)))*k,1.0);o=tren(vec4(mix(C,vec3(1.0),0.45)*m,m*0.88),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*5.0),z2=bam(i*4.3+6.0);float k=clamp((t-0.10-0.2*z2.x)/0.70,0.0,1.0),g=i*2.39996;vec2 c=vec2(cos(g),sin(g))*R*(0.35+0.90*z.y*ra(k))-vec2(0.0,k*(8.0+khoi_boc*0.8)*z2.y);vec2 a=abs(p-c);s+=(exp(-dot(a,a)*0.45)+0.45*exp(-a.x*1.1-a.y*0.35)+0.45*exp(-a.y*1.1-a.x*0.35))*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(C,vec3(1.0),0.35)*s,s*0.72));}
	COLOR=cuoi(o*env)*COLOR.a;
}
