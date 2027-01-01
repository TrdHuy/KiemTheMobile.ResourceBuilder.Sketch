shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm sáng bung ra đôi cánh bằng ánh sáng: cánh khép, xòe nửa rồi dang rộng trước vầng vàng, sau đó tan thành vòng hạt sáng và lông vũ bay ra.
// Dưới chân là vành lửa vàng nằm nghiêng xoay rộng dần, hai vòng dây xanh bện đôi quét từ dưới lên.
// Khuôn là ba thế cánh xếp ngang: khép, xòe nửa, dang rộng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float rong_canh : hint_range(80.0, 320.0, 1) = 280.0; // Cánh rộng
uniform float cao_canh : hint_range(40.0, 160.0, 1) = 104.0; // Cánh cao
uniform float canh_sang : hint_range(0.2, 2.0, 0.01) = 1.0; // Cánh sáng
uniform float canh_mem : hint_range(0.0, 6.0, 0.1) = 1.2; // Cánh mềm
uniform float ban_kinh : hint_range(40.0, 180.0, 1) = 128.0; // Vành rộng
uniform float nghieng : hint_range(0.25, 0.9, 0.01) = 0.50; // Vành nghiêng
uniform float dia_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lửa
uniform float day_xanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Dây xanh
uniform float vang_cam : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng vàng
uniform float vong_long : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt và lông vũ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.50, 0.38); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.92, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.95, 1.0, 0.74); // Màu sáng
uniform vec3 mau_dia : source_color = vec3(0.52, 0.11, 0.01); // Màu vành
uniform vec3 mau_vang : source_color = vec3(1.0, 0.74, 0.16); // Màu vàng
group_uniforms;

// độ sáng của thế cánh `k` (0 khép, 1 xòe nửa, 2 dang rộng); q tính theo điểm của khuôn, gốc là vai
float the_(vec2 q,float k){
	vec2 v=k<0.5?vec2(64.0,98.0):(k<1.5?vec2(448.5,100.0):vec2(830.0,108.0));float nua=k<0.5?84.0:(k<1.5?178.0:193.0);
	if(abs(q.x)>nua)return 0.0;return texture(vat,(v+q)/vec2(textureSize(vat,0))).r;}
// cánh ở độ mở mo 0..1: hai thế gần nhất co giãn cho bằng bề ngang rồi hòa vào nhau
float canh(vec2 q,float mo){
	float w=mo<0.5?mix(62.0,150.0,mo*2.0):mix(150.0,193.0,mo*2.0-1.0),k=mo<0.5?0.0:1.0,f=smoothstep(0.46,0.54,fract(min(mo,0.999)*2.0));
	float wa=k<0.5?62.0:150.0,wb=k<0.5?150.0:193.0;
	return the_(vec2(q.x*wa/w,q.y),k)*(1.0-f)+the_(vec2(q.x*wb/w,q.y),k+1.0)*f;}

void fragment(){
	vec2 p=diem(UV),c=p+vec2(0.0,cao_canh);float l=length(c),tat=1.0-smoothstep(0.74,0.99,t);vec4 o=vec4(0.0);
	// vành lửa nằm nghiêng dưới chân: dải đỏ sẫm mềm, các nét vàng mảnh đan chéo chạy vòng
	float R=ban_kinh*mix(0.46,1.0,ra((t-0.06)/0.86)),hd=smoothstep(0.07,0.20,t)*tat;vec2 d=(p-vec2(0.0,14.0))/vec2(1.0,nghieng);float r=length(d)/R,a=atan(d.y,d.x);
	if(dia_xoay>0.0){
		float ngoai=1.0-smoothstep(0.955,1.0,r),dai_=smoothstep(0.54,0.86,r)*ngoai,chay=0.5+0.5*sin(a-t*8.0),tho=texture(nhieu,vec2(a/PI2*3.0-t*0.6,r*0.9)).r;
		float e=dai_*(0.26+0.46*chay+0.40*(tho-0.5));o=vec4(mix(mau_dia,mix(mau_dia,mau_vang,0.55),smoothstep(0.55,0.95,e))*e,e*0.72)*hd*min(dia_xoay,1.5);
		float n=0.0,q_=0.0;for(float i=0.0;i<5.0;i+=1.0){float g=(i-2.0)*0.085+0.10*sin(t*4.0+i);vec2 z=xoay(g)*(p-vec2(0.0,14.0));z/=vec2(1.0,nghieng*(1.0+0.05*(i-2.0)));float b=(length(z)-R*(0.985-0.065*i))*mix(0.62,1.0,abs(cos(a))),s=pow(0.5+0.5*sin(atan(z.y,z.x)-t*9.0+i*1.25),1.6);n+=exp(-b*b/0.9)*(0.10+0.95*s);q_+=exp(-b*b/22.0)*s;}
		o=cong(o,vec4(mau_vang*min(q_*0.20,0.5),min(q_*0.11,0.3))*hd*dia_xoay);o=cong(o,vec4(mix(mau_vang,vec3(1.0,0.97,0.80),smoothstep(0.55,1.2,n)),0.80)*min(n*0.95,1.0)*hd*dia_xoay);}
	// hai vòng dây xanh bện đôi dựng quanh người, quét từ dưới lên rồi khép phía trên
	if(day_xanh>0.0){float n=0.0,q_=0.0;vec2 e=p-vec2(0.0,2.0);float g=atan(e.y,e.x),le=length(e);for(float i=0.0;i<2.0;i+=1.0){float Rx=92.0-20.0*i,s=2.4*sin(g*17.0+t*7.0+i*2.0),b1=le-Rx-s,b2=le-Rx+s;n+=exp(-b1*b1/1.0)+exp(-b2*b2/1.0);q_+=exp(-(le-Rx)*(le-Rx)/46.0);}
		float y=e.y/92.0,duoi=smoothstep(-0.15,0.55,y)*(1.0-smoothstep(0.46,0.66,t)),hai=smoothstep(0.30,0.50,t)*(0.35+0.65*smoothstep(0.25,-0.70,y)),m=max(duoi,hai)*hd*day_xanh;
		o=cong(o,vec4(mix(toi,giua,0.8),0.35)*min(q_,1.0)*0.30*m);o=cong(o,vec4(mix(giua,sang,0.35),0.80)*min(n,1.0)*0.80*m);}
	float mo=smoothstep(0.24,0.49,t),tc=smoothstep(0.15,0.23,t)*(1.0-smoothstep(0.56,0.72,t)),co_=rong_canh/386.0*(1.0+0.03*sin(t*22.0));
	// vầng vàng sau lưng: trong ở giữa, sáng dần ra rìa, rìa tan mềm
	float Rv=rong_canh*0.245*(0.55+0.45*mo),lv=l/Rv,v=(0.16+0.84*pow(clamp(lv,0.0,1.0),3.5))*(1.0-smoothstep(0.96,1.12,lv)),xo=texture(nhieu,c*0.008+vec2(t*0.25,-t*0.2)).r;
	o=cong(o,vec4(mix(mau_dia,mau_vang,0.66),0.50)*v*(0.35+0.55*xo)*tc*vang_cam);
	// đôi cánh: lấy vài mẫu quanh cho mềm, quầng rộng phía ngoài
	vec2 q=c/co_;float e=canh(q,mo),qg=0.0;for(float i=0.0;i<10.0;i+=1.0){float g=i*2.39996,k=sqrt((i+0.5)/10.0);vec2 z=vec2(cos(g),sin(g))*k;e+=canh(q+z*canh_mem/co_,mo);qg+=canh(q+z*15.0/co_,mo);}
	e/=11.0;qg/=10.0;float xa=length(q)/193.0,song=0.88+0.24*sin(xa*9.0-t*26.0);
	o=cong(o,vec4(mix(giua,toi,smoothstep(0.25,0.85,xa)),0.55)*smoothstep(0.0,0.55,qg)*0.62*tc*canh_sang);
	float s_=e*song*canh_sang,ac=smoothstep(0.015,0.52,s_);vec3 mc=mix(mix(giua,toi,smoothstep(0.28,0.72,xa)),sang,smoothstep(0.42,0.95,s_));
	o=tren(vec4(mc*min(ac*1.10,1.0),ac*0.72)*tc,o);
	// cánh vỡ thành vòng hạt sáng xanh bạc nở ra, có sương mỏng
	float sn=ra((t-0.52)/0.44),Rl=rong_canh*mix(0.25,0.37,sn),tl=smoothstep(0.54,0.66,t)*(1.0-smoothstep(0.76,0.97,t));
	if(vong_long>0.0){
		float b=exp(-pow((l-Rl)/(rong_canh*0.070),2.0)),n1=texture(nhieu,c*0.011+vec2(0.0,t*0.3)).r,n2=texture(nhieu,c*0.027-vec2(t*0.2,0.0)).r;
		o=cong(o,vec4(vec3(0.50,0.68,0.70),0.34)*b*(0.55+0.45*n1)*0.34*tl*vong_long);
		float s=0.0;for(float i=0.0;i<230.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*3.7+11.0);float g=z.x*PI2+t*(0.4+z2.x*0.5),k=Rl+(z.y+bam(i*5.1+2.0).x-1.0)*rong_canh*0.15*(0.7+0.6*sn);vec2 x=c-vec2(cos(g),sin(g))*k;if(dot(x,x)<200.0)s+=dom(x,1.0+3.4*z2.y*z2.y*z2.y)*(0.45+0.55*sin(t*22.0+i*1.9));}
		o=cong(o,vec4(mix(vec3(0.52,0.84,0.92),vec3(1.0),smoothstep(0.35,0.9,s)),0.85)*min(s*1.35,1.0)*tl*vong_long);
		// lông vũ nhỏ cong mềm, xoay nhẹ khi bay
		float f=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+5.0);float g=i*2.39996+t*0.9,u=rong_canh*(0.10+0.17*z.y+0.15*sn);vec2 x=xoay(z2.x*6.28+t*3.5)*(c-vec2(cos(g),sin(g))*u);float da=3.6+2.6*z2.y;x.y+=x.x*x.x*0.05;f+=exp(-pow(length(x/vec2(da,da*0.36)),4.0))*(0.60+0.40*x.x/da);}
		o=tren(vec4(mix(vec3(1.0,0.86,0.70),vec3(1.0),0.35),0.80)*min(f,1.0)*smoothstep(0.24,0.36,t)*(1.0-smoothstep(0.74,0.93,t))*0.82*min(vong_long,1.2),o);}
	// đốm sáng ở ngực
	float x=(0.85+0.15*sin(t*24.0))*smoothstep(0.03,0.13,t)*(1.0-smoothstep(0.76,0.94,t)),tia=pow(0.5+0.5*cos(atan(c.y,c.x)*8.0+1.0),6.0)*exp(-l/11.0)*(1.0-smoothstep(0.16,0.34,t));
	o=cong(o,vec4(1.0,0.76,0.46,0.60)*(exp(-l*l/260.0)*0.70+tia*0.5)*x);o=cong(o,vec4(1.0,0.98,0.88,0.94)*exp(-l*l/48.0)*x);
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
