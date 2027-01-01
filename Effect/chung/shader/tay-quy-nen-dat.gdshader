shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tay quỷ móng dài từ trên cao chụp xuống, kéo theo cột khói và các vành gió; chạm đất thì đất nứt toác, bột sáng nổ tung,
// gió lục cuộn vòng quanh hố rồi bột sáng bốc lên, tất cả mờ dần.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_tay : hint_range(40.0, 110.0, 1) = 68.0; // Tay lớn
uniform float roi_cao : hint_range(50.0, 200.0, 1) = 112.0; // Rơi từ độ cao
uniform float ban_kinh : hint_range(50.0, 130.0, 1) = 96.0; // Hố rộng
uniform float vet_nut : hint_range(0.5, 1.6, 0.01) = 1.0; // Vết nứt dài
uniform float khe_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Khe ánh đỏ
uniform float gio_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Gió cuộn
uniform float bot_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bột sáng
uniform float khi_phun : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí phun

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.17, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.07, 0.72, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.56); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.20, 0.155, 0.14); // Màu đất
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
// s: tọa độ trên tấm vẽ 1536 x 1024; co: số điểm tấm vẽ cho một điểm hình. Trả về sáng tối và khoảng cách tới mép (dương là trong)
vec2 lay_vat(vec2 s,float co){
	const float T=0.52551;vec2 w=(vec2(-27.21,2.03)+s*T)/vec2(768.0,512.0),e=vec2(0.25*co*T)/vec2(768.0,512.0);
	vec4 k=(texture(vat,w+e)+texture(vat,w-e)+texture(vat,w+vec2(e.x,-e.y))+texture(vat,w+vec2(-e.x,e.y)))*0.25;float n=length(max(abs(w-0.5)-0.498,vec2(0.0))*vec2(768.0,512.0));return vec2(k.r,((k.g-0.5)*48.0-n)/(co*T));
}

// dải gió cong: đầu ở góc g, kéo dài l, mảnh ở đầu và loang mềm ở đuôi
float gio_(vec2 q,float R,float dep,float g,float l,float w){
	vec2 d=q/vec2(1.0,dep);float r=length(d),x=mod(g-atan(d.y,d.x),PI2)/l;if(x>1.0)return 0.0;
	float y=r-R*(1.0-0.10*x),m=exp(-pow(y/(0.9+w*x*x),2.0))*(1.0-0.55*x);return m*smoothstep(0.0,0.10,x)*(1.0-smoothstep(0.72,1.0,x))*(0.55+0.65*min_hat(vec2(x*7.0+g,y*0.35+w)));
}
void fragment(){
	vec2 p=diem(UV)-vec2(0.0,45.0),d=p/vec2(1.0,0.73);const float C=0.24;float k=clamp((t-C)/(1.0-C),0.0,1.0),r=length(d),tat=1.0-smoothstep(0.50,0.98,k),cham=smoothstep(C-0.02,C+0.04,t);vec4 o=vec4(0.0);
	// mặt đất lõm: đĩa sẫm rất nhẹ với vài vành sóng đất lan ra
	float R=ban_kinh*mix(0.60,1.0,ra(k*2.0)),y=r/R,n=may(p/9.0),v=0.0;for(float i=0.0;i<4.0;i+=1.0){float l=(y-0.97+0.135*i+0.02*(n-0.5))*R/(3.2-0.5*i);v+=exp(-l*l)*(1.0-0.18*i);}
	o=vec4(mau_dat*(0.7+0.5*n),0.85)*(1.0-smoothstep(0.93,1.02,y))*(0.34+0.26*v)*cham*tat;o=tren(vec4(mau_dat*0.35,0.8)*exp(-pow(r/(ban_kinh*0.55),2.0))*0.42*cham*tat,o);
	// vết nứt toác từ tâm
	float co=7.6/vet_nut,lan=mix(10.0,92.0,ra(k*4.0))*vet_nut;vec2 s=vec2(985.0,500.0)+p*co+(vec2(min_hat(p/3.0),min_hat(p/3.0+40.0))-0.5)*5.0;vec2 m=lay_vat(s,co);float f=m.y+0.35-99.0*step(s.x,462.0)-max(r-lan,0.0)*0.5,nu=smoothstep(-0.65,0.45,f);
	float do_=smoothstep(0.30,0.62,may(p/17.0+3.0))*smoothstep(0.02,0.22,k)*khe_do;vec3 mn=mix(vec3(0.035,0.02,0.02),vec3(0.40,0.03,0.04),min(do_,1.0)*smoothstep(8.0,34.0,r));
	vec4 nut=vec4(mn,1.0)*nu*0.92*smoothstep(-0.04,0.03,t-C)*tat;nut=tren(nut,vec4(mau_dat*0.30,0.8)*exp(min(f,0.0)/2.2)*0.34*cham*tat);
	// khí phun và lòng sáng lúc chạm đất
	float ph=smoothstep(C+0.02,C+0.14,t)*(1.0-smoothstep(0.34,0.86,k)),len=14.0*ra(k)+4.0;vec2 pb=p+vec2(0.0,len);
	// gió cuộn: trước khi nổ thì quanh cổ tay, sau đó hạ xuống ôm quanh hố
	float ro=clamp(t/C,0.0,1.0),hy=-roi_cao*(1.0-ro*ro),gt=smoothstep(-0.05,0.05,t)*(1.0-smoothstep(C+0.10,C+0.24,t));
	float g1=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+3.0);g1+=gio_(p-vec2(0.0,hy-cao_tay*(0.52+0.13*i)),cao_tay*(0.34+0.13*z.x+0.10*k*4.0),0.42,t*15.0+i*2.4,2.6+1.2*z.y,4.0);}
	float g2=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*4.9+hat_giong+17.0),z2=bam(i*6.3+29.0);float to_=mix(20.0,26.0+34.0*z.x,ra(k*1.6));g2+=gio_(p+vec2(16.0*(z2.x-0.5),4.0+22.0*(z2.y-0.35)+10.0*z.y*k),to_*ban_kinh/96.0,0.62+0.22*z2.x,t*(8.0+3.0*z2.y)+i*2.5,1.1+1.9*z.y*z.y,i<3.5?9.0:2.5);}
	// tay quỷ
	float tt=1.0-smoothstep(C+0.03,C+0.17,t),ht=smoothstep(-0.06,0.02,t)*tt,ct=775.0/cao_tay;vec2 q=p-vec2(0.0,hy),st=vec2(262.0,862.0)+q*ct;
	float kt=exp(-pow((q.x-1.5*sin(q.y*0.11+t*9.0))/(cao_tay*0.13*(1.0+0.006*max(-q.y-cao_tay,0.0))),2.0))*smoothstep(-cao_tay*2.0,-cao_tay*1.05,q.y)*(1.0-smoothstep(-cao_tay*0.85,-cao_tay*0.45,q.y));
	float con=smoothstep(-0.05,0.05,t)*(1.0-smoothstep(C+0.08,C+0.42,t));
	o=tren(net_chung(nut,1.0,0.0,1.0),o);o=cong(o,vec4(mix(toi,giua,0.45),0.80)*kt*(0.35+0.95*may(q/vec2(6.0,11.0)+vec2(0.0,t*9.0)))*con*khi_phun);
	float vh=exp(-dot(pb,pb*vec2(1.0,1.3))/(ban_kinh*ban_kinh*0.125));o=tren(vec4(mix(mix(toi*1.4,giua,0.55),mix(giua,sang,0.45),smoothstep(0.55,1.0,vh)),0.80)*vh*(0.55+0.75*may(pb/7.0))*ph*0.95*min(khi_phun,1.3),o);
	o=cong(o,vec4(mix(giua,sang,0.18),0.72)*min(g1,1.0)*0.85*gt*gio_cuon);o=cong(o,vec4(mix(giua,sang,0.10),0.74)*min(g2,1.0)*0.95*smoothstep(0.02,0.16,k)*(1.0-smoothstep(0.55,1.0,k))*gio_cuon);
	if(st.x>30.0&&st.x<448.0&&st.y>60.0&&st.y<900.0){vec2 h=lay_vat(st,ct);float a=smoothstep(-0.5,0.5,h.y),mong=smoothstep(0.0,10.0,st.y-(st.x<135.0?560.0:(st.x<205.0?695.0:(st.x<325.0?738.0:(st.x<392.0?700.0:652.0))))),e=h.x,cd=smoothstep(C-0.02,C+0.06,t);
		vec3 c=mix(mix(toi*0.6,giua*0.92,smoothstep(0.10,0.58,e)),sang,smoothstep(0.55,0.98,e)*0.70);c=mix(c,mix(giua,sang,0.45)*(0.55+0.65*e),0.75*cd);c=mix(c,mix(vec3(0.02,0.035,0.02),vec3(0.62,0.78,0.60),smoothstep(0.30,0.85,e)),mong);
		float tan_=smoothstep(95.0,330.0,st.y);o=cong(o,vec4(giua,0.5)*exp(-dot(q+vec2(0.0,cao_tay*0.42),q+vec2(0.0,cao_tay*0.42))/(cao_tay*cao_tay*0.10))*0.22*ht);o=tren(net_chung(vec4(c,1.0)*a*mix(0.25,0.98,tan_)*ht,1.0,1.0,1.0),o);}
	// chớp tâm và bột sáng nổ, hạt dày ở giữa, thưa dần ra ngoài rồi bốc lên
	o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.9)*exp(-dot(pb,pb)/(ban_kinh*ban_kinh*0.018))*ph*(1.0-smoothstep(0.20,0.55,k))*0.85*khi_phun);
	float b=0.0,mb=0.0;for(float j=0.0;j<3.0;j+=1.0){float ex=mix(0.42,1.0+0.28*j,ra(k*1.5));vec2 u=(p+vec2(0.0,len+(10.0+13.0*j)*k*k*2.0))/ex,ce=floor(u/1.9+j*31.0),z=vec2(o_bam(ce),o_bam(ce+71.0));vec2 w=(fract(u/1.9+j*31.0)-0.5-(vec2(z.y,fract(z.y*7.0))-0.5)*0.5)*1.9*ex;
		float md=0.46*exp(-dot(u,u*vec2(1.0,1.15))/(ban_kinh*ban_kinh*0.050))+0.035*exp(-dot(u,u)/(ban_kinh*ban_kinh*0.20));float h=step(1.0-md,z.x-0.002)*(1.0-smoothstep(0.55,1.15,length(w)));b=max(b,h*(0.6+0.4*z.y));}
	float tb=smoothstep(C+0.02,C+0.09,t)*(1.0-smoothstep(0.42,1.0,k));o=tren(vec4(mix(mix(giua,sang,0.68+0.32*exp(-r/26.0)),vec3(1.0),0.55*exp(-r/22.0)+0.25*k),0.96)*min(b*tb*bot_sang,1.0),o);
	COLOR=cuoi(o)*COLOR.a;
}
