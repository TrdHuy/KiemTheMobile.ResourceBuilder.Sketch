shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đôi cánh hạc bằng ánh sáng dang ra rồi cụp lên, dưới chân là quầng lửa tỏa tia.

group_uniforms Hinh;
uniform float sai_canh : hint_range(40.0, 150.0, 1) = 96.0; // Sải cánh
uniform float long_canh : hint_range(5.0, 14.0, 1) = 10.0; // Số lông mỗi cánh
uniform float canh : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh
uniform float quang_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng lửa
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí dâng lên
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.22, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.62, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.66); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float env=bien(0.10,0.70),mo=ra(t/0.45),L=sai_canh;vec4 o=vec4(0.0);
	// quầng lửa tỏa tia
	float r=length(p/vec2(1.0,0.72)),g=atan(p.y/0.72,p.x),n=texture(nhieu,vec2(g*2.8648,r*0.006-t*0.5)).r,R=L*0.72*(0.5+0.5*mo),q=(1.0-smoothstep(R*0.25,R*(0.75+0.65*n),r))*(0.30+0.75*n)*(1.0-muot(0.50,0.85,t));
	o=quang(q*quang_lua,toi,giua,sang,0.62);
	// vòng khí tròn dâng lên giữa hai cánh
	for(float i=0.0;i<4.0;i+=1.0){float k=clamp((t-0.12-0.09*i)/0.65,0.0,1.0),d=abs(length(p-vec2(0.0,-ra(k)*L*(0.72-0.17*i)))-L*(0.17-0.018*i));o=tren(net_sang(d,1.2,toi,giua,sang,1.0)*sin(k*3.1416)*min(vong_khi,1.0),o);}
	// cánh: lông thứ i xòe từ gần ngang tới gần đứng
	vec2 a=vec2(abs(p.x),p.y)-vec2(L*0.05,-L*0.02);float nang=mix(0.55,-0.35,mo)-0.55*muot(0.35,0.80,t),nhap=0.05*sin(t*PI2*2.0);
	for(float i=13.0;i>=0.0;i-=1.0){if(i>=long_canh)continue;
		float x=i/(long_canh-1.0),goc=nang+nhap-mix(-0.62,0.62,x)*(0.35+0.65*mo),dai_=L*(0.52+0.48*sin(1.1+x*1.55))*(0.45+0.55*mo);vec2 e=xoay(-goc)*a;
		float h=e.x/dai_,cong_=e.y+L*0.16*h*h,day_=L*0.052*pow(max(sin(clamp(h,0.0,1.0)*3.1416),0.0),0.55)*(1.15-0.35*x),d=max(abs(cong_)-day_,max(-e.x,e.x-dai_)),al=1.0-smoothstep(-0.8,0.7,d);
		float sg=0.30+0.55*h+0.30*smoothstep(day_,-day_,cong_),bo=(1.0-smoothstep(0.4,1.8,d))*dam()*0.5,qg=exp(-max(d,0.0)/5.0)*0.10;
		vec4 v=tren(vec4(tong(clamp(sg,0.0,1.0),toi,giua,sang)*al,al*0.88),vec4(toi*0.5*bo,bo));v=tren(v,vec4(giua*qg,qg*0.4));float s=1.0-smoothstep(0.0,1.0,abs(cong_));v.rgb+=sang*s*al*0.35;o=tren(v*min(canh,1.0)*0.92,o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*7.3+hat_giong),z2=bam(i*4.1+2.0);float k=fract(z2.x+t);s+=dom(p-vec2((fract(i*0.618)-0.5)*L*1.9,(z.y-0.55)*L*0.9-k*30.0),1.1+1.6*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
