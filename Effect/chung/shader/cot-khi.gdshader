shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột khí dựng từ mặt đất: linh khí tụ về, cột bừng sáng rồi mở thành vòng. Có thể thêm dải lượn, viền bát giác, cột nhiều màu.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(10.0, 90.0, 1) = 24.0; // Bán kính cột
uniform float no_vong : hint_range(0.5, 4.0, 0.01) = 2.0; // Vòng nở cuối lượt
uniform float cao_cot : hint_range(30.0, 200.0, 1) = 100.0; // Chiều cao cột
uniform float nghieng : hint_range(0.25, 0.9, 0.01) = 0.45; // Độ nghiêng
uniform float than_cot : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân cột
uniform float tu_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Linh khí tụ về
uniform float tam_tu : hint_range(30.0, 120.0, 1) = 78.0; // Tầm tụ
uniform float vong_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng mặt đất
uniform float dai_luon : hint_range(0.0, 1.5, 0.01) = 0.0; // Dải lượn
uniform float bat_giac_ : hint_range(0.0, 1.5, 0.01) = 0.0; // Tường bát giác
uniform float cau_vong : hint_range(0.0, 1.0, 0.01) = 0.0; // Nhiều màu
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi bốc lên

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.44, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.70, 0.92, 0.20); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.80); // Màu sáng
group_uniforms;

uniform vec3 mau_khi : source_color = vec3(0.30, 0.86, 0.18); // Màu linh khí
vec3 sac(float x){vec3 c=0.5+0.5*cos(PI2*(x+vec3(0.02,0.36,0.68)));return mix(vec3(dot(c,vec3(0.333))),c,1.15);}
void fragment(){
	vec2 p=diem(UV);float env=bien(0.10,0.80),bung=muot(0.08,0.38,t),R=ban_kinh*mix(0.55,1.0,bung)*mix(1.0,no_vong,muot(0.55,0.95,t)),H=cao_cot*(0.25+0.75*bung);vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);
	// quầng và vòng trên đất
	float n=texture(nhieu,vec2(g*0.4775+t*0.5,r*0.008)).r,qd=exp(-pow((r-R)/(R*0.42+6.0),2.0))*(0.45+0.6*n);o=quang(qd*vong_dat*0.85,toi,giua,sang,0.55);
	vec4 vg=net_sang(abs(r-R),1.1+0.02*R,toi,giua,sang,1.0)*min(vong_dat,1.0);if(q.y<0.0)o=tren(vg*0.8,o);else truoc=vg;
	// linh khí tụ về theo hai cánh xoắn
	if(tu_khi>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*3.0),z2=bam(i*1.7+4.0);float v=clamp((t-0.10*z2.x)/0.52,0.0,1.0),xa=mix(tam_tu*(0.85+0.3*z.y),ban_kinh*0.6,v*v),gg=mod(i,2.0)*3.1416+(z.x-0.5)*1.9+v*4.2;vec2 c=vec2(cos(gg),sin(gg)*mix(0.95,nghieng,v))*xa,e=p-c;float co=2.6+3.6*z2.y;s+=exp(-dot(e,e)/(co*co))*sin(v*3.1416)*1.1;}
		s=min(s,1.25)*tu_khi;o=tren(quang(s*0.85,mau_khi*0.35,mau_khi,mix(mau_khi,vec3(1.0),0.65),0.72),o);}
	// thân cột: vỏ trụ, sáng ở mép, vân dọc
	float x=p.x/R,day_=sqrt(max(0.0,1.0-x*x))*R*nghieng,chan=day_-p.y,h=chan/H,vo=(1.0-smoothstep(0.94,1.03,abs(x)))*smoothstep(-0.01,0.03,h),van=texture(nhieu,vec2(asin(clamp(x,-1.0,1.0))*0.42+0.2,t*0.25+h*0.06)).r;
	float tat=1.0-muot(0.58,0.92,t),e=vo*pow(max(1.0-h,0.0),1.25)*(0.66+0.35*pow(min(abs(x),1.0),3.0)+0.60*smoothstep(0.38,0.66,van))*than_cot*bung*tat;
	vec3 m1=mix(giua,sac(asin(clamp(x,-1.0,1.0))*0.32+0.1),cau_vong),m0=mix(toi,m1*0.45,cau_vong),m2=mix(sang,mix(m1,vec3(1.0),0.6),cau_vong);
	o=tren(quang(min(e,1.1),m0,m1,m2,0.74),o);
	float loe=exp(-pow(x/0.80,2.0))*exp(-pow((h-0.10)/0.40,2.0))*muot(0.25,0.42,t)*(1.0-muot(0.50,0.72,t))*than_cot*vo;loe=min(loe,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*loe*0.9,loe*0.62)*(1.0-0.55*cau_vong),o);
	if(bat_giac_>0.0){for(float i=0.0;i<3.0;i+=1.0){vec2 u=(p+vec2(0.0,i*H*0.24*bung))/vec2(1.0,nghieng);vec4 v=net_sang(abs(bat_giac(xoay(t*1.2*(i==1.0?-1.0:1.0))*u,R*(1.06+0.10*i))),1.1,toi,giua,sang,1.0)*(0.95-0.22*i)*bung*min(bat_giac_,1.0);if(u.y<0.0)o=tren(v*0.7,o);else truoc=tren(v,truoc);}}
	if(dai_luon>0.0){for(float i=0.0;i<3.0;i+=1.0){float ng=(i-1.0)*0.75;vec2 u=xoay(-ng)*(p+vec2(0.0,H*0.40))/vec2(1.0,0.46);float Ri=ban_kinh*1.75,ru=length(u),gu=atan(u.y,u.x),s=fract(-gu/PI2+t*1.4+i*0.33),dd=smoothstep(0.30,0.86,s)*(1.0-smoothstep(0.86,1.0,s)),b=(ru-Ri)/(0.8+3.0*dd);vec4 v=lop(exp(-b*b)*dd*1.1,toi,giua,sang,0.88)*dai_luon*bung*step(0.02,dd);if(u.y<0.0)o=tren(v*0.6,o);else truoc=tren(v,truoc);}}
	o=tren(truoc,o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float v=clamp((t-0.22-0.35*z2.x)/0.45,0.0,1.0),gg=z.x*PI2;s+=dom(p-vec2(cos(gg)*R*z.y,sin(gg)*R*z.y*nghieng-v*H*(0.35+0.6*z2.y)),1.2+1.7*z2.y)*sin(v*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.65));}
	COLOR=cuoi(o*env)*COLOR.a;
}
