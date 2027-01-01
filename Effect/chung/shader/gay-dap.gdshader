shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gậy bay từ ngoài đập dồn vào tâm: mỗi gậy một chớp tím và khói bụi, cuối cùng bung một vòng tia vàng rồi tan.
group_uniforms Hinh;
uniform float so_gay : hint_range(1.0, 9.0, 1) = 6.0; // Số gậy
uniform float dai_gay : hint_range(15.0, 80.0, 1) = 52.0; // Gậy dài
uniform float day_gay : hint_range(0.8, 5.0, 0.1) = 2.1; // Gậy dày
uniform float vung : hint_range(10.0, 70.0, 1) = 40.0; // Vùng đập
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp khi đập
uniform float khoi_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi
uniform float no_to : hint_range(20.0, 90.0, 1) = 68.0; // Vòng nổ to
uniform float no_dam : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng nổ đậm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.85, 0.20, 0.02); // Màu đầu gậy
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.60); // Màu sáng
uniform vec3 mau_chop : source_color = vec3(0.66, 0.45, 1.0); // Màu chớp
uniform vec3 mau_khoi : source_color = vec3(0.62, 0.60, 0.50); // Màu khói
group_uniforms;

float gai(vec2 q,float r,float k){float a=atan(q.y,q.x),d=length(q),g=0.35+0.65*(texture(nhieu,vec2(a*1.11408+k*0.13,k*0.37)).r*texture(nhieu,vec2(a*1.75070+k*0.13,k*0.37)).r*2.0)*1.5;return exp(-d*d/(r*r*g*g));}
void fragment(){
	vec2 p=diem(UV)*vec2(1.0,1.15);float nx=texture(nhieu,p*0.012).r*0.6+texture(nhieu,p*0.031).r*0.4;vec4 o=vec4(0.0),tren_=vec4(0.0);
	for(float i=0.0;i<so_gay;i+=1.0){
		vec2 z=bam(i*5.3+hat_giong+1.0),z2=bam(i*3.1+7.0);float ti=0.10+0.34*i/max(so_gay-1.0,1.0),g=-1.5708+(mod(i*2.0,5.0)-2.0)*0.52+(z.x-0.5)*0.35,u=t-ti;   // rơi từ phía trên, xòe hai bên
		vec2 v=-vec2(cos(g),sin(g)),L=vec2((z.y-0.5)*2.0,(z2.x-0.62)*1.5)*vung,dau=L-v*max(-u,0.0)*620.0;float con=u<0.0?1.0:1.0-smoothstep(0.03,0.22,u),dl=dai_gay*(u<0.0?1.0:0.34);
		float x=clamp(dot(p-dau,-v)/dl,0.0,1.0),d=length(p-dau+v*x*dl),a=(1.0-smoothstep(day_gay-0.5,day_gay+0.8,d))*con*smoothstep(-0.26,-0.18,u),qu=exp(-max(d-day_gay,0.0)*0.42)*0.35*con*smoothstep(-0.26,-0.18,u);
		tren_=cong(tren_,vec4(giua,0.5)*qu);tren_=tren(vec4(mix(mix(toi,giua,smoothstep(0.0,0.22,x)),sang,(1.0-smoothstep(0.0,day_gay,d))*0.7),0.95)*a,tren_);
		if(u>0.0){float k=smoothstep(0.0,0.06,u)*(1.0-smoothstep(0.18,0.50,u)),r=9.0+26.0*ra(u*2.6);vec2 q=p-L-vec2((z2.y-0.5)*10.0,-u*22.0);float m=exp(-dot(q,q)/(r*r)*1.7)*(0.40+1.1*nx);o=tren(vec4(mau_khoi*mix(0.75,1.25,nx),0.92)*smoothstep(0.16,0.85,m)*k*0.62*khoi_bui,o);
			float c=(1.0-smoothstep(0.04,0.15,u))*chop,b=gai(p-L,17.0,i+2.0),lo=gai(p-L,8.0,i+4.0);tren_=cong(tren_,vec4(mix(mau_chop,giua,0.25)*b,b*0.6)*c);tren_=cong(tren_,vec4(vec3(1.0,0.97,0.94),0.95)*min(lo*1.5,1.0)*c);}
	}
	o=tren(tren_,o);
	// cú nổ chung: lõi trắng xanh, tia sợi vàng, vòng dẹt lan ra
	float s=clamp((t-0.42)/0.50,0.0,1.0);if(t>0.42){float R=no_to*(0.50+0.50*ra(s*1.3)),tat=1.0-smoothstep(0.42,1.0,s);vec2 q=p*vec2(1.0,1.12);float r=length(q),a=atan(q.y,q.x),sg=pow((texture(nhieu,vec2(a*1.11408,r*0.006+0.2)).r*texture(nhieu,vec2(a*1.75070,r*0.006+0.2)).r*2.0),1.6)*1.5;
		float ti=sg*(1.0-smoothstep(0.55,1.02,r/R))*smoothstep(R*(0.10+0.55*s),R*(0.30+0.60*s),r)*tat*no_dam;o=cong(o,vec4(mix(toi,giua,0.85)*ti,ti*0.7));
		float vg=exp(-pow((r-R*0.86)/1.7,2.0))*(0.45+0.75*sg)*tat*no_dam;o=cong(o,vec4(mix(giua,sang,0.3)*vg,vg*0.7));
		float lo=gai(q,R*0.62,11.0)*(1.0-smoothstep(0.10,0.42,s))*(1.0-0.55*exp(-r*r/30.0));o=cong(o,vec4(vec3(0.86,0.95,1.0),0.85)*min(lo*1.7,1.0)*min(no_dam,1.0));}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
