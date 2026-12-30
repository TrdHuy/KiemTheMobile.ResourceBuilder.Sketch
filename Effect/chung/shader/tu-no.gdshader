shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ám khí tụ về tâm rồi nổ bung: tia sợi, cánh vụn bay ra, đổi sang màu cuối rồi tan. Tắt "Tụ vào" thì nổ ngay.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 90.0; // Bán kính
uniform float tu_vao : hint_range(0.0, 1.0, 1) = 1.0; // Tụ vào
uniform float so_tieu : hint_range(3.0, 16.0, 1) = 10.0; // Số ám khí
uniform float dai_tieu : hint_range(8.0, 50.0, 1) = 22.0; // Độ dài ám khí
uniform float soi_tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia sợi
uniform float so_manh : hint_range(0.0, 20.0, 1) = 10.0; // Số cánh vụn
uniform float co_manh : hint_range(2.0, 14.0, 0.1) = 6.0; // Cỡ cánh vụn
uniform float loi_chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi chớp
uniform float khi_mau : hint_range(0.0, 1.5, 0.01) = 0.7; // Khí màu

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
uniform vec3 mau_cuoi : source_color = vec3(0.22, 0.34, 0.78); // Màu lúc tan
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh,r=length(p),g=atan(p.y,p.x),tn=mix(-0.02,0.42,tu_vao),k=clamp((t-tn)/(1.0-tn),0.0,1.0),no=ra(k/0.55),doi=muot(0.30,0.75,k)*(1.0-0.6*tu_vao);vec4 o=vec4(0.0);
	vec3 A=mix(toi,mau_cuoi*0.4,doi),B=mix(giua,mau_cuoi,doi),C=mix(sang,mix(mau_cuoi,vec3(1.0),0.6),doi);float co=step(0.0001,k)*(1.0-muot(0.45,1.0,k));
	float n=texture(nhieu,p*0.0095+vec2(hat_giong,k*0.15)).r*0.6+texture(nhieu,p*0.024-vec2(k*0.2,0.3)).r*0.4,Rk=R*(0.25+0.70*no);
	o=mem((1.0-smoothstep(Rk*0.25,Rk,r+(n-0.5)*Rk*0.6))*(0.35+0.9*n)*khi_mau*co,A,B,C,0.62);
	// tia sợi: hai lớp tần số, đầu tia dài ngắn không đều
	if(soi_tia>0.0){float a1=texture(nhieu,vec2(g*0.4775+0.1,0.23+hat_giong)).r,a2=texture(nhieu,vec2(g*2.2282+0.5,0.71+r*0.0006)).r,den=R*(0.35+0.75*a1)*no,x=r/max(den,1.0),e=smoothstep(0.36,0.82,a2*0.72+a1*0.28)*smoothstep(k*0.85-0.15,k*0.85+0.10,x)*(1.0-smoothstep(0.55,1.0,x));o=tren(mem(e*soi_tia*1.35*co,A,B,C,0.90),o);
		float m=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+3.0);float gg=(i+0.8*z.x)/14.0*PI2;vec2 u=vec2(cos(gg),sin(gg));float l=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x))),den2=R*(0.45+0.52*z.y)*no,tu=den2*muot(0.10,0.85,k)*0.9,h=clamp((l-tu)/max(den2-tu,1.0),0.0,1.0),w=(0.5+R*0.012)*sin(3.1416*pow(h,0.6));m=max(m,(1.0-smoothstep(w-0.4,w+0.7,y))*step(tu,l)*step(l,den2)*step(0.01,w));}o=tren(vec4(mix(B,C,0.75),0.80)*m*co*min(soi_tia,1.0)*0.80,o);}
	for(float i=0.0;i<20.0;i+=1.0){if(i>=so_manh)break;vec2 z=bam(i*5.1+hat_giong*3.0+7.0),z2=bam(i*2.3+9.0);float gg=(i*0.618+0.1*z.x)*PI2,xa=R*(0.30+0.58*z.y)*no;vec2 q=xoay(-(gg+(z2.x-0.5)*1.6+k*2.0*(z2.y-0.5)))*(p-vec2(cos(gg),sin(gg))*xa)/(co_manh*(0.7+0.6*z2.x));q.y+=q.x*q.x*0.18;float e=length(q/vec2(1.35,0.75)),a=(1.0-smoothstep(0.82,1.05,e))*co;vec3 c=mix(mix(A,B,0.7),C,smoothstep(0.9,-0.6,q.y));o=tren(vec4(c*a,a*0.88),o);}
	float ch=exp(-r*r/(R*R*0.030*(0.5+no)))*loi_chop*step(0.0001,k)*(1.0-muot(0.10,0.60,k))+exp(-r*r/(R*R*0.008))*loi_chop*tu_vao*muot(0.20,tn,t)*(1.0-step(0.0001,k));ch=min(ch,1.0);o=tren(vec4(mix(B,vec3(1.0),0.75)*ch,ch*0.86),o);
	if(tu_vao>0.5){float kt=clamp(t/tn,0.0,1.0);for(float i=0.0;i<16.0;i+=1.0){if(i>=so_tieu)break;vec2 z=bam(i*4.1+hat_giong+5.0);float gg=(i+0.5*z.x)/so_tieu*PI2+0.3,xa=R*(1.0-kt*kt*(0.90+0.1*z.y))*(0.82+0.12*z.y);vec2 u=vec2(cos(gg),sin(gg));float x=(dot(p,u)-xa)/(dai_tieu*0.5),y=dot(p,vec2(-u.y,u.x)),w=dai_tieu*0.095*sin(3.1416*clamp(x*0.5+0.5,0.0,1.0)),a=(1.0-smoothstep(w-0.4,w+0.7,abs(y)))*step(abs(x),1.0),qg=exp(-y*y/(dai_tieu*0.5))*exp(-pow((x-0.8)/1.7,2.0));float v=muot(0.0,0.15,kt)*(1.0-step(1.0,kt));o=tren(mem(qg*0.8*v,toi,giua,sang,0.7),o);o=tren(vec4(mix(sang,vec3(1.0),0.5)*a,a*0.92)*v,o);}}
	COLOR=cuoi(o)*COLOR.a;
}
