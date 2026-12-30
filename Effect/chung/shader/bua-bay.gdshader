shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lá bùa cuốn theo vòng khí rồi bay lên, hoặc hạ xuống khi bật "Hạ xuống". Có thể đi kèm tia sét.

group_uniforms Hinh;
uniform float cao_bua : hint_range(16.0, 70.0, 1) = 38.0; // Chiều cao lá bùa
uniform float quang_duong : hint_range(30.0, 200.0, 1) = 130.0; // Quãng đường bay
uniform float ha_xuong : hint_range(0.0, 1.0, 1) = 0.0; // Hạ xuống
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí
uniform float ban_kinh : hint_range(10.0, 60.0, 1) = 30.0; // Bán kính vòng khí
uniform float duoi_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi khói
uniform float tia_set : hint_range(0.0, 1.5, 0.01) = 0.0; // Tia sét
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng
uniform float mo_nhat : hint_range(0.0, 0.5, 0.01) = 0.0; // Mờ nhất, lớn hơn 0 khi lặp

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.44, 0.50, 0.56); // Màu đậm
uniform vec3 giua : source_color = vec3(0.80, 0.86, 0.90); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

// nét chữ trên lá bùa cao `cao_`, nửa rộng w: ấn vuông ở trên, nét gấp khúc chạy xuống
float net_bua(vec2 e,float w,float cao_){
	float yb=e.y/cao_,ch=abs(hop(e+vec2(0.0,cao_*0.17),vec2(w*0.50,cao_*0.10)));
	ch=min(ch,min(hop(e+vec2(0.0,cao_*0.17),vec2(w*0.16,cao_*0.02)),hop(e+vec2(0.0,cao_*0.36),vec2(w*0.62,0.3))));
	return min(ch,max(abs(e.x-w*0.42*(abs(fract(yb*5.0)*2.0-1.0)*2.0-1.0))*0.62,max(-0.02-yb,yb-0.40)*cao_));
}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);float T=mix(t,1.0-t,ha_xuong),len=T*T*(3.0-2.0*T)*quang_duong,env=max(bien(0.14,0.72),mo_nhat),R=ban_kinh;
	vec2 c=vec2(sin(T*7.0)*5.0,-len);
	// vòng khí dưới chân, tan khi bùa lên cao
	vec2 u=xoay(0.22)*p/vec2(1.0,0.86);float ru=length(u),gu=atan(u.y,u.x),mo=(1.0-muot(0.40,0.80,T)),s=fract(-gu/PI2+t*1.6),dd=smoothstep(0.05,0.80,s)*(1.0-smoothstep(0.86,1.0,s));
	float n=texture(nhieu,vec2(gu*0.4775-t,ru*0.012)).r,b=(ru-R+(n-0.5)*7.0)/(2.0+6.5*dd);o=lop(exp(-b*b)*(0.35+0.85*dd)*(0.65+0.65*n)*vong_khi,toi,giua,sang,0.84)*mo;
	// đuôi khói từ đất lên tới lá bùa
	float h=clamp(-p.y/max(len,1.0),0.0,1.0),nx=texture(nhieu,vec2(p.x*0.012+0.3,p.y*0.007+t*0.8)).r,x=(p.x-sin(h*T*7.0)*5.0-(nx-0.5)*16.0)/(3.0+5.0*(1.0-h));
	float d=exp(-x*x)*step(-len,p.y)*(1.0-smoothstep(0.0,6.0,p.y))*smoothstep(0.32,0.70,nx+0.25*h);o=tren(lop(d*duoi_khoi*0.95,toi,giua,sang,0.70),o);
	if(tia_set>0.0){float k=floor(t*7.0);float ds=tia_set_d(p,vec2(-4.0,-quang_duong*0.95),vec2(2.0,12.0),k*3.0+1.0,16.0);o=tren(net_sang(ds,1.3,toi,giua,sang,1.0)*min(tia_set,1.0)*muot(0.08,0.14,T)*(1.0-muot(0.40,0.50,T)),o);}
	// lá bùa
	float lat=0.72+0.28*cos(T*9.0),w=cao_bua*0.40;vec2 e=xoay(-0.16+0.24*sin(T*6.0))*(p-c);e.x/=lat;float dn=hop(e,vec2(w,cao_bua*0.5));
	float qg=exp(-max(dn,0.0)/6.0)*0.50;o=tren(vec4(giua*qg,qg*0.42),o);
	float a=1.0-smoothstep(-0.6,0.6,dn),vi=1.0-smoothstep(0.7,1.7,abs(dn+2.2)),ch=1.0-smoothstep(0.5,1.5,net_bua(e,w,cao_bua)*lat),k2=max(vi,ch)*a,bo=(1.0-smoothstep(0.7,1.9,dn))*dam()*0.6;
	o=tren(vec4(toi*0.5*bo,bo),o);o=tren(vec4(mix(toi,giua,0.35+0.30*(e.x/w*0.5+0.5))*a,a*0.86),o);o=tren(vec4(mix(sang,vec3(1.0),0.5)*k2,k2*0.95),o);
	if(bui_sang>0.0){float s2=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.3+4.0),z2=bam(i*1.9+7.0);float v=z.x;s2+=dom(p-vec2((z.y-0.5)*(26.0+30.0*(1.0-v))+sin(T*6.0+i)*3.0,-len*v+(z2.x-0.5)*24.0),1.0+1.3*z2.y)*(0.5+0.5*sin(PI2*(t*2.0+z2.x)));}
		s2=min(s2*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s2,s2*0.65));}
	COLOR=cuoi(o*env)*COLOR.a;
}
