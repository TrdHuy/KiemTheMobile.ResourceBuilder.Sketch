shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cổng khí hình trứng đứng quanh người: nhiều lớp vành mọc từ đất lên rồi thu về đỉnh, có tia phun, sao và khí dưới chân. Gốc tọa độ là tâm cổng.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 90.0, 1) = 40.0; // Nửa bề rộng
uniform float ti_le : hint_range(0.8, 2.4, 0.01) = 1.7; // Tỉ lệ cao trên rộng
uniform float so_lop : hint_range(1.0, 9.0, 1) = 7.0; // Số lớp vành
uniform float xep_doc : hint_range(0.0, 1.0, 0.01) = 1.0; // Xếp dọc (0 là đồng tâm)
uniform float cau_vong : hint_range(0.0, 1.0, 0.01) = 0.0; // Nhiều màu
uniform float ruot : hint_range(0.0, 1.5, 0.01) = 0.4; // Ruột cổng
uniform float tia_phun : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia phun từ chân
uniform float khi_dat : hint_range(0.0, 2.0, 0.01) = 0.0; // Khí dưới chân
uniform float sao : hint_range(0.0, 2.0, 0.01) = 0.0; // Hạt sáng
uniform float vong_quay : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòng quay quanh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.12, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.42, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.86, 0.56); // Màu sáng
group_uniforms;

vec3 sac(float x){vec3 c=0.5+0.5*cos(PI2*(x+vec3(0.02,0.36,0.68)));return mix(vec3(dot(c,vec3(0.333))),c,1.05);}
void fragment(){
	vec2 p=diem(UV);float A=ban_kinh*(0.70+0.30*ra(t/0.45)),B=ban_kinh*ti_le,env=muot(0.0,0.08,t)*(1.0-muot(0.86,1.0,t)),y=p.y/B/mix(1.0+0.13*so_lop,1.0,xep_doc);vec4 o=vec4(0.0);
	// cổng mọc từ dưới lên rồi rút dần về đỉnh
	float hien=smoothstep(-0.10,0.10,y+1.1-2.4*(1.0-muot(0.02,0.34,t)))*(1.0-smoothstep(-0.18,0.10,y-1.15+2.2*muot(0.58,0.96,t)));
	if(khi_dat>0.0){vec2 q=(p-vec2(0.0,B*0.80))/vec2(1.0,0.42);float r=length(q),n=texture(nhieu,q*0.0075+vec2(hat_giong,t*0.3)).r,Rk=ban_kinh*2.0*(0.45+0.55*ra(t/0.55));o=quang((1.0-smoothstep(Rk*0.25,Rk,r+(n-0.5)*Rk*0.6))*(0.4+0.8*n)*khi_dat*muot(0.12,0.38,t)*(1.0-muot(0.60,0.95,t)),toi,giua,sang,0.62);}
	float trong=1.0-smoothstep(0.80,1.02,length(p/vec2(A,B)));o=tren(quang(trong*ruot*(0.35+0.45*texture(nhieu,p*0.010+vec2(0.0,t*0.5)).r)*hien,toi,giua,sang,0.42),o);
	for(float i=8.0;i>=0.0;i-=1.0){if(i>=so_lop)continue;float k=i/max(so_lop,1.0);vec2 c=vec2(0.0,mix(0.0,-B*0.10+B*0.95*k,xep_doc*step(0.5,i))),ab=mix(vec2(A,B)*(1.0+0.13*i),vec2(A*(1.0-0.10*k),B*mix(1.0,0.34,step(0.5,i))),xep_doc);
		vec2 u=(p-c)/ab;float r=length(u),d=abs(r-1.0)*min(ab.x,ab.y)*mix(1.0,1.0/max(length(u/ab)*min(ab.x,ab.y),0.35)*1.0,0.6);
		float da=i<0.5?1.0:mix(0.75-0.05*i,0.62*(1.0-smoothstep(-0.15,0.35,u.y)),xep_doc),w=i<0.5?2.6:mix(2.4,1.2,xep_doc);vec3 mc=mix(giua,sac(0.10+i*0.17),cau_vong),ms=mix(sang,mix(mc,vec3(1.0),0.6),cau_vong),mt=mix(toi,mc*0.4,cau_vong);
		float hi=hien*muot(0.05+0.04*i,0.22+0.05*i,t),soi=0.70+0.50*texture(nhieu,vec2(atan(u.y,u.x)*0.4775+t,0.2+i*0.1)).r,b=d/w;o=tren(lop(min(exp(-b*b)*soi*1.05,1.0)*da,mt,mc,ms,0.86)*hi,o);}
	if(vong_quay>0.0){for(float i=0.0;i<2.0;i+=1.0){vec2 u=xoay(i*1.0-0.4+t*1.2)*(p-vec2(0.0,B*0.1))/vec2(1.0,0.80);float r=length(u),s=fract(-atan(u.y,u.x)/PI2+t*1.5+i*0.5),dd=smoothstep(0.15,0.85,s)*(1.0-smoothstep(0.88,1.0,s)),b=(r-ban_kinh*1.42)/(0.7+2.2*dd);o=tren(lop(exp(-b*b)*dd*1.1,mix(toi,vec3(0.6,0.4,0.1),0.7),mix(giua,vec3(1.0,0.86,0.4),0.75),mix(sang,vec3(1.0,1.0,0.86),0.7),0.90)*min(vong_quay,1.0)*muot(0.0,0.10,t)*(1.0-muot(0.8,1.0,t)),o);}}
	if(tia_phun>0.0){vec2 q=p-vec2(0.0,B*0.72);float s=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong*5.0),z2=bam(i*3.9+6.0);float k=clamp((t-0.12-0.25*z2.x)/0.50,0.0,1.0),g=-1.57+(z.x-0.5)*5.0,xa=ban_kinh*(0.5+1.2*z.y)*ra(k);vec2 u=vec2(cos(g),sin(g)*0.80+0.10*k),e=q-u*xa-vec2(0.0,k*k*14.0);float dx=dot(e,normalize(u)),dy=dot(e,vec2(-normalize(u).y,normalize(u).x));s+=exp(-(dx*dx*mix(0.02,0.16,k)+dy*dy*0.7)/(0.8+0.8*z2.y))*sin(k*3.1416);}
		s=min(s*tia_phun,1.0);o=tren(quang(s,toi,giua,sang,0.90),o);}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*3.1+2.0),z2=bam(i*5.9+5.0);float k=clamp((t-0.15-0.35*z2.x)/0.50,0.0,1.0),g=z.x*PI2;s+=dom(p-vec2(cos(g)*A*0.95,sin(g)*B*0.72)*(0.15+1.0*z.y*ra(k)),1.6+2.2*z2.y)*sin(k*3.1416);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.7)*s,s*0.85));}
	COLOR=cuoi(o*env)*COLOR.a;
}
