shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng tàn lửa hiện quanh chân, lửa vụn bốc cuộn ở giữa, các thiên thạch đầu cháy đen lần lượt phóng vút lên trời kéo đuôi lửa.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 54.0; // Vòng lửa rộng
uniform float co_da : hint_range(10.0, 44.0, 1) = 24.0; // Cỡ thiên thạch
uniform float tam_phong : hint_range(80.0, 260.0, 1) = 196.0; // Tầm phóng
uniform float vong_tan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tàn lửa
uniform float lua_giua : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa vụn ở giữa
uniform float khoi_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.13, 0.01); // Màu lửa đậm
uniform vec3 giua : source_color = vec3(1.0, 0.47, 0.04); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.88, 0.34); // Màu sáng
uniform vec3 mau_than : source_color = vec3(0.10, 0.03, 0.02); // Màu đá cháy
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

// thiên thạch: p tính từ tâm đá, đuôi về phía y âm; rong là bề ngang đầu; dang 0..3 là dáng lăn; troi là quãng gió đã thổi qua
vec4 da_chay(vec2 p,float rong,float dang,float troi){
	const float T=0.52620;float co=250.0/rong;vec2 q=p*co;if(abs(q.x)>150.0||q.y>150.0||q.y<-800.0)return vec4(0.0);
	float cx=dang<0.5?197.0:(dang<1.5?572.0:(dang<2.5?957.0:1342.0));vec2 w=0.5+(vec2(cx,792.0)+q-vec2(769.5,479.0))*T/vec2(768.0,512.0),s=vec2(0.25*co*T)/vec2(768.0,512.0);
	vec4 k=(texture(vat,w+s)+texture(vat,w-s)+texture(vat,w+vec2(s.x,-s.y))+texture(vat,w+vec2(-s.x,s.y)))*0.25;float d=(k.g-0.5)*48.0/(co*T),e=k.r;
	float da=1.0-smoothstep(0.86,1.06,length(q/vec2(104.0,138.0))),cao_=clamp(-q.y/780.0,0.0,1.0),soc=min_hat(vec2(p.x/1.7+dang*9.0,(p.y+troi)/26.0))*0.6+min_hat(vec2(p.x/3.6+4.0,(p.y+troi*0.8)/14.0))*0.4;
	// lửa ở đuôi bị gió xé thành sọc dọc, càng xa đá càng rách
	float nong=e*1.12+(soc-0.5)*mix(0.30,0.75,cao_)-cao_*0.22,a=smoothstep(-0.6,0.5,d)*max(da,smoothstep(0.10,0.34,nong+0.05));
	vec3 lua_=mix(mix(toi*0.8,giua,smoothstep(0.12,0.46,nong)),sang,smoothstep(0.55,0.98,nong));
	vec3 than=mix(mau_than,mix(mau_than,toi,0.55),smoothstep(0.08,0.42,e));than=mix(than,mix(toi*0.9,giua,smoothstep(0.10,0.55,e+(soc-0.5)*0.7)),0.85*(1.0-smoothstep(10.0,95.0,q.y)));
	vec3 m=mix(lua_,than,da*(1.0-smoothstep(0.40,0.60,e)));
	// mũi lao phía trước cháy đen, chỉ còn quầng đỏ quanh mép
	float mui=smoothstep(40.0,122.0,q.y+abs(q.x)*0.18);m=mix(m,mix(mau_than,toi,smoothstep(0.45,1.0,e)*0.80),mui*0.97);
	return vec4(m,1.0)*a;
}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.64);float r=length(d),R=ban_kinh*mix(0.72,1.0,ra(clamp(t*3.0,0.0,1.0))),hien=smoothstep(-0.03,0.05,t),tv=hien*(1.0-smoothstep(0.52,0.82,t)),tk=smoothstep(0.05,0.35,t)*(1.0-smoothstep(0.66,0.97,t));vec4 o=vec4(0.0);
	float n=may(p/19.0+vec2(4.0,t*2.4)),n2=may(p/6.5+vec2(1.0,t*4.0));
	// khói đỏ quanh chân
	float k=(1.0-smoothstep(0.45,1.0,r/(ban_kinh*2.25)+(0.5-n)*0.60))*smoothstep(0.24,0.66,n*0.68+n2*0.32)*mix(0.45,1.0,smoothstep(0.35,0.85,r/ban_kinh));o=vec4(mix(toi*1.05,giua*0.85,smoothstep(0.42,0.74,n2)),0.72)*k*0.62*tk*khoi_lua;
	// vòng tàn lửa: hạt vụn dày ở vành, thưa dần ra ngoài
	float b=(r-R)/(R*0.17),vg=exp(-b*b),hat=min_hat(p/1.35+vec2(0.0,t*22.0)),hat2=min_hat(p/2.7+vec2(9.0,t*14.0)),vl=smoothstep(0.62-0.34*vg,0.84-0.26*vg,hat*0.6+hat2*0.4)*exp(-b*b*0.40);
	o=tren(vec4(mix(toi,giua,n2),0.75)*vg*(0.25+0.6*n2)*0.62*tv*min(vong_tan,1.0),o);o=tren(vec4(mix(giua,sang,smoothstep(0.55,0.90,hat)*vg),1.0)*vl*0.92*tv*min(vong_tan,1.0),o);
	// ngọn lửa thấp ở giữa
	float h=ngon(p-vec2(0.0,10.0),ban_kinh*0.50,128.0,0.62,0.12,7.5)-0.44-smoothstep(0.50,0.80,t)*1.2-(1.0-smoothstep(0.04,0.26,t))*1.1,fl=smoothstep(0.04,0.42,h);o=tren(vec4(mix(mix(toi,giua,smoothstep(0.10,0.45,h)),sang,smoothstep(0.55,1.05,h)),0.9)*fl*0.86*min(lua_giua,1.0),o);
	// lửa vụn: từng mảnh lửa nhỏ bốc lên, lắc nhẹ, cháy từ vàng sang đỏ
	float ts=smoothstep(0.03,0.16,t)*(1.0-smoothstep(0.80,0.99,t));for(float i=0.0;i<60.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*5.7+3.0);float q=fract(z.x+t*(0.9+0.7*z2.x)),len=min(1.0,t*4.5);vec2 u=p-vec2((z.y-0.5)*ban_kinh*1.35*(1.0-0.35*q)+4.0*sin(q*8.0+i),2.0-pow(q,0.72)*len*(78.0+tam_phong*0.72*z2.y));float cz=(2.4+5.4*z2.x*z2.x)*(1.0-0.55*q);if(dot(u,u)>cz*cz*7.0)continue;
		u=xoay((z2.y-0.5)*1.5+0.8*sin(q*9.0+i*2.0))*u;float y=u.y/(cz*2.0),e=length(vec2(u.x/(cz*(0.75+0.55*y)),y))+(min_hat(u/2.2+i*3.0)-0.5)*0.9,m=(1.0-smoothstep(0.55,0.95,e))*smoothstep(0.0,0.12,q)*(1.0-smoothstep(0.70,1.0,q)),nn=0.98-q*0.80-e*0.45;o=tren(vec4(mix(mix(toi,giua,smoothstep(0.05,0.42,nn)),sang,smoothstep(0.50,0.90,nn)),1.0)*m*0.95*ts*min(lua_giua,1.0),o);}
	// thiên thạch phóng lên: xx, yy là chỗ bật khỏi đất, s0 là lúc bật
	for(float i=0.0;i<7.0;i+=1.0){vec3 z=i<0.5?vec3(0.70,-0.42,0.03):(i<1.5?vec3(-1.02,-0.22,0.10):(i<2.5?vec3(0.08,0.62,0.17):(i<3.5?vec3(-0.66,0.10,0.34):(i<4.5?vec3(0.98,0.16,0.37):(i<5.5?vec3(0.16,-0.60,0.30):vec3(0.62,0.40,0.52))))));float s=(t-z.z)/0.34;if(s<=0.0||s>=0.93)continue;
		vec2 g=z.xy*vec2(1.0,0.64)*ban_kinh,c=g-vec2(0.0,tam_phong*(0.55*s+0.45*s*s)),q=p-c;float ra_=smoothstep(0.0,0.10,s)*(1.0-smoothstep(0.76,0.92,s)),che=1.0-smoothstep(-2.0,5.0,p.y-g.y);
		// chớp bật khỏi đất
		vec2 e=(p-g)/vec2(1.0,0.5);o=cong(o,vec4(mix(giua,sang,0.5),0.7)*exp(-dot(e,e)/(co_da*co_da*0.55))*(1.0-smoothstep(0.0,0.40,s))*0.80);
		float ce=clamp(q.y/(co_da*6.6),0.0,1.0),nd=may(vec2(q.x/4.0+i*5.0,(q.y-t*400.0)/11.0)),m=(1.0-smoothstep(0.5,1.1,abs(q.x+(nd-0.5)*co_da*0.6*ce)/(co_da*mix(0.44,0.24,ce))))*smoothstep(0.0,co_da*0.5,q.y)*(1.0-smoothstep(0.6,1.0,ce))*smoothstep(mix(0.30,0.50,ce),mix(0.50,0.64,ce),nd);
		o=tren(vec4(mix(giua,mix(mau_than*1.8,toi,0.35),smoothstep(0.0,0.75,ce)),1.0)*m*mix(0.92,0.50,ce)*ra_*che,o);o=tren(da_chay(vec2(q.x,-q.y),co_da,mod(i+floor(s*5.0),4.0),t*400.0)*ra_*che,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
