shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vỏ cầu trong suốt nở ra, tia sét chạy bên trong, chớp ở tâm lúc nổ.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 100.0, 1.0) = 57.0; // Bán kính
uniform float vo_cau : hint_range(0.0, 3.0, 0.01) = 1.0; // Vỏ cầu
uniform float vanh_ria : hint_range(0.0, 2.5, 0.01) = 1.0; // Vành rìa
uniform float tia_set : hint_range(0.0, 2.5, 0.01) = 1.0; // Tia sét
uniform float set_day : hint_range(0.4, 3.0, 0.01) = 1.0; // Sét dày
uniform float chop_no : hint_range(0.0, 2.5, 0.01) = 1.0; // Chớp lúc nổ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.24, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.56, 0.95); // Màu chính
uniform vec3 sang : source_color = vec3(0.72, 0.93, 1.0); // Màu sáng
group_uniforms;

float set_(vec2 p,float i,float R){   // khoảng cách mềm tới tia sét, đổi hình bằng cách tan chéo hai dáng
	float nh=t*9.0, f=fract(nh), o=0.0;
	for(float j=0.0;j<2.0;j+=1.0){
		float k=floor(nh)+j+i*7.0+hat_giong*13.0; vec2 b=bam(k);
		float x=p.x-(b.y-0.5)*R*0.3, y=(i-1.0)*R*0.42+(b.x-0.5)*R*0.2+gap(x/16.0+b.y*9.0,k)*20.0+gap(x/6.5+b.x*9.0,k+5.0)*6.0;
		float d=abs(p.y-y)*0.88/max(set_day,0.05), dai=1.0-smoothstep(R*0.35,R*0.88,abs(x));
		o+=(exp(-d*d*0.55)+0.26*exp(-d*0.24))*dai*mix(1.0-f,f,j);
	}
	return o;
}
void fragment(){
	vec2 p=diem(UV); float r=length(p), g=atan(p.y,p.x);
	float no=ra(t/0.42), R=mix(10.0,ban_kinh,no)+t*5.0, x=r/R;
	float hien=muot(0.03,0.22,t)*(1.0-muot(0.55,0.98,t));
	float trong=1.0-smoothstep(mix(0.94,0.985,toon),mix(1.05,1.01,toon),x);
	vec3 n=vec3(p/R,sqrt(max(0.0,1.0-x*x)));
	float anh=dot(n,normalize(DEN_CHINH))*0.5+0.5;
	float may=texture(nhieu,p/R*(1.0+0.4*x*x)*0.17+vec2(t*0.25,hat_giong)).r;
	float ria=pow(clamp(x,0.0,1.0),4.5); ria=mix(ria,0.10+0.32*smoothstep(0.815,0.835,x)+0.50*smoothstep(0.915,0.935,x),toon); may=mix(may,0.35+0.3*smoothstep(0.47,0.53,may),toon);
	float e=ria*0.62+may*0.18+anh*0.16;
	float a=((0.10+may*0.12)*vo_cau+ria*0.50*vanh_ria)*trong*hien;
	a=mix(a,min(a*1.25,0.9),toon); vec4 o=vec4(tong(e+0.12,toi,giua,sang)*a,a*0.82);
	o+=vec4(giua*exp(-pow((r-R)/7.0,2.0))*0.30*vanh_ria*hien,0.0);
	float bd=dot(n,normalize(vec3(0.50,-0.60,0.62))); float bong=mix(smoothstep(0.86,0.97,bd),1.9*smoothstep(0.945,0.955,bd)*(1.0-smoothstep(0.965,0.975,dot(n,normalize(vec3(0.42,-0.50,0.75))))),toon)*trong*hien; o+=vec4(sang*bong*0.20,bong*0.05);
	float vv=net(x,1.0)*hien*0.85; o=tren(vec4(muc(toi)*vv,vv),o);
	float s=0.0; for(float i=0.0;i<3.0;i+=1.0) s+=set_(p,i,R); s*=tia_set*trong*muot(0.14,0.28,t)*(1.0-muot(0.72,0.99,t));
	float ss=mix(min(s,1.0),smoothstep(0.30,0.42,s)*min(1.0,tia_set*1.2),toon);
	vec4 st=vec4(mix(giua,mix(sang,vec3(1.0),0.8),mix(clamp(s*1.1,0.0,1.0),smoothstep(0.50,0.62,s),toon))*ss,ss*mix(0.62,0.90,toon));
	float vs=smoothstep(0.13,0.22,s)*dam()*0.75; o=tren(vec4(toi*0.7*vs,vs),o); o=tren(st,o);
	float sg=texture(nhieu,vec2(g*0.4775+hat_giong,0.13)).g*0.6+texture(nhieu,vec2(g*0.955+hat_giong,0.57)).g*0.4;
	float L=mix(24.0,92.0,ra(t/0.30));
	float tia=pow(sg,3.2)*1.5*exp(-r/L*1.9)*muot(0.0,0.05,t)*(1.0-muot(0.10,0.42,t));
	float loi=exp(-r*r/(120.0+620.0*no))*(1.0-muot(0.05,0.44,t));
	float ch=min((tia+loi*0.9)*chop_no,1.0); o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.8),clamp(loi*1.1+tia*0.35,0.0,1.0))*ch,ch*0.55),o);
	float bui=0.0; for(float i=0.0;i<14.0;i+=1.0){vec2 b=bam(i*3.7+hat_giong*41.0);float gg=(i+b.x*0.8)/14.0*6.2832;bui+=dom(p-vec2(cos(gg),sin(gg))*mix(12.0,84.0,ra(t/0.6))*(0.55+0.5*b.y),1.5+b.x);}
	bui*=1.0-muot(0.22,0.66,t); o+=vec4(sang*bui*0.8,bui*0.3);
	o+=vec4(giua*exp(-r*r/5200.0)*0.14*hien,0.0);
	COLOR=cuoi(net_chung(o,0.0,0.0,1.0))*COLOR.a;
}
