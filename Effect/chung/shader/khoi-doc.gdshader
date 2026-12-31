shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói cuộn: "Đạn bay" cho cụm khói bay theo hướng và lặp, tắt đi là khói nổ bung rồi tan.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 110.0, 1) = 46.0; // Bán kính
uniform float dan_bay : hint_range(0.0, 1.0, 1) = 0.0; // Đạn bay
uniform float cuon : hint_range(0.0, 30.0, 0.5) = 12.0; // Độ cuộn
uniform float khoi_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói dày
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp hình sao
uniform float giot : hint_range(0.0, 2.0, 0.01) = 1.0; // Giọt văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.26, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.66, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.52); // Màu sáng
group_uniforms;

// khói mềm: nhiều cụm tròn chồng lên nhau, mép tan dần vào nền; không viền, không chia dải
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh;vec4 o=vec4(0.0);bool bay=dan_bay>0.5;
	vec2 u=vec2(cos(huong),sin(huong)),q=bay?vec2(dot(p,u),dot(p,vec2(-u.y,u.x))):p,tr=bay?vong(0.05):vec2(hat_giong,-t*0.10);
	vec2 nh=vec2(texture(nhieu,q*0.0068+tr).r,texture(nhieu,q*0.0068+vec2(0.43,0.17)-tr).r)-0.5;
	float n2=texture(nhieu,xoay(0.7)*q*0.0083+tr+0.6).r*0.62+texture(nhieu,xoay(2.1)*q*0.0231-tr+0.2).r*0.38;n2=clamp((n2-0.5)*1.35+0.5,0.0,1.0);
	float no=bay?1.0:0.42+0.58*ra(t/0.55),am=0.0,sg=0.0;
	for(float i=0.0;i<14.0;i+=1.0){
		vec2 z=bam(i*7.3+hat_giong),z2=bam(i*3.9+4.0),c;float co_;
		if(bay){float s=fract((i+z.x*0.6)/14.0+t);co_=R*mix(0.44,0.30,s)*(0.8+0.4*z.y);c=vec2(R*mix(0.55,-1.35,s),(z2.x-0.5)*R*mix(0.35,0.85,s));float hi=smoothstep(0.0,0.12,s)*(1.0-smoothstep(0.50,1.0,s));vec2 d=(q-c+nh*cuon*1.6)/co_;float e=exp(-dot(d,d)*1.7)*hi;am+=e*(0.5+0.4*z2.y);sg+=e*mix(0.85,0.30,s);}
		else{float g=i*2.39996+hat_giong,xa=sqrt((i+0.5)/14.0)*R*0.68*no;co_=R*0.46*(0.65+0.6*z.x)*no;c=vec2(cos(g),sin(g)*0.85)*xa-vec2(0.0,R*0.12*t*z2.x);vec2 d=(q-c+nh*cuon*2.2)/co_;float e=exp(-dot(d,d)*1.9);am+=e*(0.55+0.5*z2.x);sg+=e*clamp(0.5+dot(d,normalize(vec2(0.45,-0.62)))*0.55,0.0,1.0)*0.75;}
	}
	float mat=1.0-exp(-am*1.15*(0.35+1.15*n2)),tan_=bay?0.0:muot(0.45,1.0,t);mat*=mix(1.0,smoothstep(tan_*0.8-0.30,tan_*0.8+0.20,n2),step(0.001,tan_));
	float s0=clamp(sg/max(am,0.25)*0.95+(n2-0.5)*0.45,0.0,1.0);vec3 c=mix(mix(toi,giua,smoothstep(0.10,0.55,s0)),sang,smoothstep(0.55,1.0,s0)*0.7);float a=min(mat*khoi_day*0.74,0.86);o=vec4(c*a,a*0.92);
	vec2 w=q-(bay?vec2(R*0.30,0.0):vec2(0.0));float l=min(exp(-dot(w,w)/(R*R*(bay?0.07:0.12)))*loi_sang*(0.45+0.8*n2)*(bay?0.9:1.0-muot(0.12,0.55,t)),1.0);o=tren(vec4(mix(giua,sang,0.75)*l,l*0.62),o);
	if(!bay){
		if(giot>0.0){float s=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong*5.0),z2=bam(i*2.3+9.0);float g=z.x*PI2;s+=dom(p-vec2(cos(g),sin(g))*R*(0.30+0.75*z.y)*ra(t/0.45),1.2+1.6*z2.x)*(0.4+0.6*z2.y);}
			s=min(s*giot,1.0)*muot(0.04,0.14,t)*(1.0-muot(0.45,0.85,t));o=cong(o,vec4(mix(giua,sang,0.7)*s,s*0.7));}
		vec2 e2=abs(p);float ch=min((exp(-dot(e2,e2)/(R*R*0.020))+exp(-e2.x*0.60-e2.y*0.085)+exp(-e2.y*0.60-e2.x*0.085))*chop*(1.0-muot(0.10,0.36,t)),1.0);o=tren(vec4(mix(sang,vec3(1.0),0.8)*ch,ch*0.85),o);
		o*=muot(-0.06,0.05,t)*(1.0-muot(0.80,1.0,t));
	}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
