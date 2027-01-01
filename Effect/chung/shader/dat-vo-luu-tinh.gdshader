shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thiên thạch nện vỡ đất: hố chính toác ra, vết nứt lan dần từ tâm, hai hố phụ vỡ tiếp hai bên; lửa phụt lên, các cụm lửa mềm có đuôi văng rồi nguội thành khói.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float rong_ho : hint_range(40.0, 150.0, 1) = 82.0; // Hố chính rộng
uniform float ho_phu : hint_range(0.0, 1.5, 0.01) = 1.0; // Hố phụ
uniform float vet_nut : hint_range(0.0, 1.5, 0.01) = 1.0; // Vết nứt dài
uniform float nong_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất rực nóng
uniform float bay_xa : hint_range(40.0, 180.0, 1) = 172.0; // Cụm lửa văng xa
uniform float cum_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Cụm lửa
uniform float khoi_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.07, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.46, 0.05); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.22); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.10, 0.02, 0.01); // Màu đất cháy
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float ngon(vec2 p,float w,float c,float th,float y0,float s){   // độ nóng của ngọn lửa, gốc ở p = 0, cháy lên trên
	float y=-p.y/c,x=p.x;vec2 q=vec2(x/s,p.y/(s*1.7));float n=mix(may(q+vec2(0.0,t*5.0)+hat_giong),may(q+vec2(0.0,(t-1.0)*5.0)+hat_giong),t),n2=mix(may(q*2.3+vec2(9.0,t*9.0)),may(q*2.3+vec2(9.0,(t-1.0)*9.0)),t);
	float rong=w*mix(1.0,th,clamp(y,0.0,1.0)),e=(x+(n-0.5)*w*0.7*clamp(y+0.2,0.0,1.0))/rong,doc=y>y0?(y-y0)*1.25:(y0-y)*0.9;
	return (1.28-doc-e*e*0.85+(n-0.5)*1.15+(n2-0.5)*0.75)*smoothstep(-0.16,0.10,y+(n2-0.5)*0.30);
}

// q: tọa độ trên tấm vẽ 1536 x 1024; co: số điểm tấm vẽ cho một điểm hình; trả về sáng tối và khoảng cách tới mép (dương là trong)
vec2 lay_vat(vec2 q,float co){
	const float T=0.51755;vec2 w=0.5+(q-vec2(767.5,513.5))*T/vec2(768.0,512.0),s=vec2(0.25*co*T)/vec2(768.0,512.0);
	vec4 k=(texture(vat,w+s)+texture(vat,w-s)+texture(vat,w+vec2(s.x,-s.y))+texture(vat,w+vec2(-s.x,s.y)))*0.25;return vec2(k.r,(k.g-0.5)*48.0/(co*T));
}
// một hố vỡ: s là tuổi của hố (0 lúc vừa nện, 1 lúc nguội), kieu 0 hoặc 1 là hình trên tấm vẽ
vec4 ho_vo(vec2 p,float rong,float s,float kieu,float lat,float tat_){
	if(s<=0.0)return vec4(0.0);float co=330.0/rong;vec2 q=vec2(p.x*lat,p.y)*co,g=kieu<0.5?vec2(385.0,238.0):vec2(1122.0,246.0),nua=kieu<0.5?vec2(168.0,98.0):vec2(126.0,82.0);
	if(abs(q.x)>372.0||q.y>236.0||q.y<-205.0)return vec4(0.0);vec2 k=lay_vat(g+q,co);float r=length(q/nua),lan=mix(0.8,2.6,ra(clamp(s*3.2,0.0,1.0)))*mix(0.55,1.0,vet_nut),h=smoothstep(-0.5,0.5,k.y-max(r-lan+0.5,0.0)*3.0)*step(r,lan+0.6);
	float ngoai=smoothstep(1.12,1.42,r),nong=exp(-s*2.6)*nong_dat,nh=min_hat(p/5.0+vec2(0.0,-t*7.0)),e=clamp(k.x,0.0,1.0);
	// lòng hố: đá sẫm đỏ, khe và đáy rực; môi hố ánh vàng ở mặt đón sáng
	vec3 long_=mix(mau_dat,mix(mau_dat,toi,0.62),smoothstep(0.14,0.46,e));long_=mix(long_,mix(toi,giua,0.50),smoothstep(0.52,0.84,e)*0.90);long_=mix(long_,mix(giua,sang,0.45),smoothstep(0.80,1.0,e)*0.80);long_*=mix(mix(0.42,1.0,smoothstep(0.35,1.05,r)),1.0,clamp(nong,0.0,1.0)*0.6);
	long_+=mix(toi,giua,nh)*(1.0-smoothstep(0.02,0.30,e))*(1.0-smoothstep(0.75,1.05,r))*(0.10+0.95*nong)*smoothstep(0.35,0.75,nh);
	// khe nứt: ruột đen, hai mép cháy vàng, lúc mới toác thì lửa trào đầy khe
	float mep=1.0-smoothstep(0.5,1.5,k.y);vec3 khe=mix(mau_dat*0.6,mix(giua,sang,0.35*nong),mep*(0.38+0.55*nong));khe=mix(khe,mix(giua,sang,nh),clamp(nong*1.25-0.32*r,0.0,0.85));
	vec3 m=mix(long_,khe,ngoai);float qg=exp(min(k.y,0.0)/2.6)*(1.0-h)*(0.16+0.50*nong)*step(r,lan+0.4)*(1.0-smoothstep(lan-0.2,lan+0.4,r));
	vec4 o=vec4(mix(toi,giua,0.45),0.55)*qg;o=tren(vec4(min(m,vec3(1.0)),1.0)*h*0.97,o);return o*tat_;
}

void fragment(){
	vec2 p=diem(UV),d=(p-vec2(-6.0,54.0))/vec2(1.0,0.66);float hien=smoothstep(-0.05,0.05,t),tat=1.0-smoothstep(0.70,0.96,t),td=1.0-smoothstep(0.60,0.92,t),tl=1.0-smoothstep(0.72,0.95,t);vec4 o=vec4(0.0);
	// khói lửa: đám xốp quanh hố, chừa mặt đất ở giữa cho thấy hố
	float r=length(d),n=may(p/21.0+vec2(3.0,t*1.6)),n2=may(p/7.5+vec2(5.0,t*3.0)),nong=smoothstep(0.24,0.62,t),Rk=mix(118.0,128.0,ra(t)),k=(1.0-smoothstep(0.52,1.0,r/Rk+(0.5-n)*0.62))*smoothstep(0.24,0.62,n*0.55+n2*0.45+0.10*nong);
	vec3 ck=mix(mix(toi,giua,0.50)*0.80,mix(toi*1.25,giua,smoothstep(0.40,0.72,n2)*0.70),nong);float kho=k*mix(0.46,0.66,nong)*khoi_lua*hien*tat;o=vec4(ck,0.72)*kho*mix(0.35,1.0,smoothstep(26.0,78.0,r));
	// ba hố vỡ nối nhau
	vec4 h2=ho_vo(p-vec2(48.0,58.0),rong_ho*0.70*ho_phu,(t-0.24)*1.5,1.0,1.0,td),h3=ho_vo(p-vec2(-54.0,80.0),rong_ho*0.62*ho_phu,(t-0.36)*1.6,1.0,-1.0,td);
	o=tren(ho_vo(p-vec2(-8.0,54.0),rong_ho,t*1.15+0.05,0.0,1.0,td)*hien,o);o=tren(h2,o);o=tren(h3,o);
	// khói mỏng lướt qua mặt hố khi đã nguội
	o=tren(vec4(ck,0.75)*kho*0.30*smoothstep(0.42,0.72,n)*nong,o);
	// lửa phụt: cột lớn lúc nện, hai ngọn nhỏ khi hố phụ vỡ
	float f1=ngon(p-vec2(-8.0,60.0),25.0,112.0,0.55,0.10,8.0)-smoothstep(0.06,0.36,t)*1.6,f2=ngon(p-vec2(46.0,64.0),17.0,62.0,0.45,0.12,7.0)-abs(t-0.36)*7.0,f3=ngon(p-vec2(-54.0,86.0),15.0,56.0,0.45,0.12,7.0)-abs(t-0.48)*7.0,h=max(f1,max(f2,f3)*min(ho_phu,1.0)),f=smoothstep(0.06,0.55,h)*hien;
	o=tren(vec4(mix(mix(toi*1.15,giua,smoothstep(0.18,0.58,h)),sang,smoothstep(0.52,0.98,h)),0.94)*f*0.94,o);
	// cụm lửa văng: vọt lên, đuôi kéo ngược hướng bay, nguội dần từ rìa vào rồi tan thành khói
	for(float i=0.0;i<30.0;i+=1.0){vec2 b=bam(i*3.7+hat_giong),b2=bam(i*5.3+4.0);float lo=step(0.5,fract(i*0.5)),s=clamp((t-0.02-0.34*b2.x*lo)/(0.62+0.26*b2.y),0.0,1.0);if(s<=0.0||s>=1.0)continue;
		float gx=(b.x-0.5)*2.0,cao_=bay_xa*(0.10+1.02*b.y*(0.45+0.55*b.y))*(1.0-0.38*abs(gx)),g=ra(s),g2=ra(min(s+0.04,1.0));vec2 goc_=vec2(gx*22.0-6.0+(lo>0.5?gx*34.0:0.0),50.0+b2.y*14.0),c=goc_+vec2(gx*62.0*g,-cao_*g+30.0*s*s),v=vec2(gx*62.0*(g2-g),-cao_*(g2-g)+2.4*s);
		float cx_=19.0+23.0*b2.x*b2.x+(i<5.0?20.0:0.0),co=205.0/(cx_*mix(0.75,1.12,smoothstep(0.0,0.5,s)));vec2 q=p-c;if(dot(q,q)>cx_*cx_*1.3)continue;
		// trục lửa trên tấm vẽ chếch 55 độ; xoay cho lưỡi lửa trôi ngược hướng bay, về sau thì bốc lên
		vec2 tr=normalize(mix(-v/max(length(v),0.01),vec2(0.0,-1.0),smoothstep(0.18,0.60,s))+vec2((b.y-0.5)*1.3,0.001));float xo=atan(tr.y,tr.x)+0.96+(b2.x-0.5)*0.7;q=xoay(-xo)*q;if(b2.y>0.5&&s>0.4)q=vec2(-q.y,-q.x);
		float o_=mod(i*5.0+floor(b.x*3.0),12.0),hg=floor(o_/6.0),ct=mod(o_,6.0);vec2 tq=vec2(137.0+252.0*ct,hg<0.5?628.0:872.0),qv=q*co;if(max(abs(qv.x),abs(qv.y))>121.0)continue;vec2 kv=lay_vat(tq+qv,co);
		float an=min_hat(q/4.5+i*7.0),ng=kv.x*1.08+(an-0.5)*0.42-smoothstep(0.35,1.0,s)*0.62-0.05,ph=smoothstep(-0.6,0.7,kv.y)*smoothstep(-0.10,0.22,ng+0.16)*smoothstep(0.0,0.10,s)*(1.0-smoothstep(0.70,1.0,s)),kh=smoothstep(0.45,0.95,s)*smoothstep(0.35,0.9,-c.y/bay_xa+0.25);
		vec3 m=mix(mix(mau_dat*1.6,toi*1.1,smoothstep(0.02,0.18,ng)),giua,smoothstep(0.16,0.42,ng));m=mix(m,sang,smoothstep(0.50,0.92,ng));m=mix(m,vec3(0.24,0.18,0.13),kh*0.80);
		o=cong(o,vec4(mix(toi,giua,0.4),0.4)*exp(min(kv.y,0.0)/3.0)*0.20*(1.0-kh)*smoothstep(0.0,0.10,s)*(1.0-smoothstep(0.55,0.9,s))*cum_lua*tl);o=tren(vec4(m,1.0)*ph*mix(0.96,0.40,kh)*min(cum_lua,1.0)*tl,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
