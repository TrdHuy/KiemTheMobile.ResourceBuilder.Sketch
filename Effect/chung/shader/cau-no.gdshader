shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu lửa phình ra giữa một đĩa khí nằm nghiêng, có hai vòng cung sáng quấn quanh và tia lửa văng. Phình dần rồi giữ nguyên, bật "Tan cuối lượt" nếu cần tắt.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 60.0; // Bán kính cầu lúc cuối
uniform float dia_khi : hint_range(0.0, 1.5, 0.01) = 1.0; // Đĩa khí
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.55; // Độ nghiêng đĩa
uniform float cung_sang : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng cung sáng
uniform float tia_vang : hint_range(0.0, 1.5, 0.01) = 1.0; // Tia lửa văng
uniform float do_dac : hint_range(0.2, 1.2, 0.01) = 0.8; // Độ đặc cầu lửa
uniform float tan_cuoi : hint_range(0.0, 1.0, 1) = 0.0; // Tan cuối lượt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.16, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.98, 0.66, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.50); // Màu sáng
group_uniforms;

uniform vec3 mau_dia : source_color = vec3(0.62, 0.76, 0.10); // Màu đĩa khí
void fragment(){
	vec2 p=diem(UV);float env=muot(0.0,0.12,t)*(1.0-tan_cuoi*muot(0.72,1.0,t)),k=ra(t/0.30),R=ban_kinh*(0.10+0.90*muot(0.02,0.92,t));vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),Rd=ban_kinh*1.55*(0.45+0.55*k),n=texture(nhieu,vec2(g*0.4775-t*0.5,r*0.010)).r,mo=1.0-0.55*muot(0.55,1.0,t);
	float dd=smoothstep(Rd*0.30,Rd*0.96,r)*(1.0-smoothstep(Rd*0.97,Rd*1.03,r))*(0.45+0.75*n);o=tren(quang(dd*dia_khi*0.85,mau_dia*0.36,mau_dia,mix(mau_dia,vec3(1.0),0.65),0.72)*mo,o);o=tren(net_sang(abs(r-Rd),0.8+0.9*n,mau_dia*0.36,mau_dia,mix(mau_dia,vec3(1.0),0.65),0.9)*mo*min(dia_khi,1.0),o);
	if(tia_vang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float gg=(i+z.x)/20.0*PI2,xa=ban_kinh*(0.55+1.10*z.y)*ra((t-0.15*z2.x)/0.85);vec2 u=vec2(cos(gg),sin(gg)*0.92),e=p-u*xa;float x=dot(e,u),y=dot(e,vec2(-u.y,u.x));s+=exp(-(x*x*0.045+y*y)*0.8)*(0.5+0.5*z2.y);}s=min(s*tia_vang,1.0)*muot(0.12,0.30,t);o=tren(quang(s,toi,mix(toi,giua,0.55),sang,0.90),o);}
	// cầu lửa: nhiễu cuộn, mép tơi, tâm nóng
	float a=texture(nhieu,p*0.0080+vec2(0.1,t*0.30)).r,b=texture(nhieu,p*0.0190+vec2(a*0.22,0.5-t*0.35)).r,c=texture(nhieu,p*0.0400+vec2(b*0.20,t*0.5)).r,nn=a*0.35+b*0.42+c*0.23,x=length(p)/max(R,1.0);
	float e=(1.0-smoothstep(0.62,1.18,x+(nn-0.5)*0.85))*do_dac,nong=0.98-0.70*x+(b*0.6+c*0.4-0.5)*1.7,al=e*(0.70+0.30*smoothstep(0.35,0.60,nn));o=tren(vec4(mix(mix(toi,giua,smoothstep(0.08,0.50,nong)),sang,smoothstep(0.58,1.0,nong))*al,al*0.90),o);
	if(cung_sang>0.0){for(float i=0.0;i<4.0;i+=1.0){float ng=(i<1.5?1.0:-1.0)*(0.95-0.5*t),Ri=ban_kinh*(0.98+0.08*mod(i,2.0))*(0.55+0.45*k);vec2 w=xoay(ng)*(p+vec2(0.0,ban_kinh*0.10))/vec2(1.0,0.60);float rw=length(w),s=(1.0-smoothstep(-0.75,0.25,w.y/Ri*0.55+p.y/Ri*0.55)),bb=(rw-Ri)/(1.0+1.2*s);vec4 v=quang(exp(-bb*bb)*s*1.05,mix(toi,giua,0.5),mix(giua,vec3(1.0),0.55),vec3(1.0),0.88)*min(cung_sang,1.0)*muot(0.10,0.28,t)*(1.0-0.55*muot(0.60,1.0,t));truoc=tren(v,truoc);}}
	o=tren(truoc,o);COLOR=cuoi(o*env)*COLOR.a;
}
