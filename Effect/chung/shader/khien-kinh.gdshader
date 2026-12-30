shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vỏ kén trong suốt có các đường kinh tuyến sáng chạy từ đỉnh xuống, sao lấp lánh bên trong. Lặp được.

group_uniforms Hinh;
uniform float nua_rong : hint_range(15.0, 100.0, 1) = 56.0; // Nửa bề rộng
uniform float nua_cao : hint_range(15.0, 130.0, 1) = 72.0; // Nửa chiều cao
uniform float so_mui : hint_range(3.0, 14.0, 1) = 8.0; // Số đường kinh tuyến
uniform float day_net : hint_range(0.3, 4.0, 0.1) = 1.6; // Nét dày
uniform float vo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ
uniform float song_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Sóng sáng chạy xuống
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.11, 0.17, 0.75); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.66, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.91, 0.98, 1.00); // Màu sáng
uniform vec3 mau_vo : source_color = vec3(0.29, 0.31, 0.94); // Màu vỏ
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(nua_rong,nua_cao);float r=length(q),n=texture(nhieu,p*0.006+vong(0.05)).r;vec4 o=vec4(0.0);
	float tr=1.0-smoothstep(0.985,1.015,r);o=quang((0.20+0.16*n+0.62*pow(clamp(r,0.0,1.0),5.0))*vo*tr,mau_vo*0.5,mau_vo,mix(mau_vo,vec3(1.0),0.55),0.52);float ng=exp(-pow(max(r-1.0,0.0)*nua_rong/5.0,2.0))*step(1.0,r)*0.42*vo;o=tren(vec4(mau_vo*ng,ng*0.4),o);
	// kinh tuyến: x trên vỏ cầu theo vĩ tuyến
	float cosv=sqrt(max(1.0-q.y*q.y,0.0001)),x=clamp(q.x/cosv,-1.0,1.0),kt=asin(x)/3.1416+0.5,a=fract(kt*so_mui+t)-0.5,mep=sqrt(max(1.0-x*x,0.0)),d=abs(a)/so_mui*3.1416*cosv*mep*nua_rong;
	float s1=0.5+0.5*cos((q.y*0.55-t)*PI2),e=(0.30+0.85*pow(s1,1.5)*min(song_sang,1.5));vec4 v=net_sang(d,day_net*(0.25+0.75*cosv)*(0.5+0.5*s1),toi,giua,sang,1.0)*e*tr*smoothstep(0.0,0.35,mep);o=tren(v*min(1.0,0.95),o);
	o=tren(net_sang(abs(r-1.0)*nua_rong*0.9,0.8,toi,giua,sang,0.85)*min(vo,1.0),o);
	float dn=exp(-dot(p+vec2(0.0,nua_cao*0.90),(p+vec2(0.0,nua_cao*0.90))*vec2(0.25,1.0))/60.0)*tr*0.6;o=cong(o,vec4(sang*dn,dn*0.7));
	if(sao>0.0){float s=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*2.3+6.0);float k=fract(z.x+t);s+=sao4(p-vec2((z2.x-0.5)*nua_rong*1.35,(k-0.5)*nua_cao*1.35),0.7+0.9*z2.y)*sin(k*3.1416);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.7)*s,s*0.8));}
	COLOR=cuoi(o)*COLOR.a;
}
