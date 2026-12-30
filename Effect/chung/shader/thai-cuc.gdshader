shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thái cực xoay có hào quang và tia sáng; "Cánh xoáy" cho luồng khí cuộn vào thành thái cực.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(8.0, 60.0, 1) = 20.0; // Bán kính
uniform float so_vong : hint_range(0.0, 3.0, 1) = 0.0; // Số vòng quay
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float tia_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia sáng quanh vành
uniform float canh_xoay : hint_range(0.0, 1.5, 0.01) = 0.0; // Cánh xoáy
uniform float tam_xoay : hint_range(40.0, 170.0, 1) = 115.0; // Tầm cánh xoáy

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV); float r=length(p),g=atan(p.y,p.x),R=ban_kinh; vec4 o=vec4(0.0);
	float nhip=mix(0.85+0.15*sin(t*PI2),1.0,vao_ra),hien=mix(1.0,muot(0.22,0.50,t),vao_ra),tat=mix(1.0,1.0-muot(0.90,1.0,t),vao_ra);
	if(canh_xoay>0.0){
		float thu=ra((t-0.40)/0.50),T=mix(tam_xoay*ra(t/0.30),R*1.35,thu),x=clamp((r-R*0.7)/max(T-R*0.7,1.0),0.0,1.0);
		float gx=g+3.6*pow(x,0.75)+t*5.5,c=0.5+0.5*cos(gx*9.0),c2=0.5+0.5*cos(gx*5.0+1.7); c=pow(c,1.4+3.0*x)*0.75+pow(c2,2.0+3.0*x)*0.45;
		float vv=texture(nhieu,vec2(gx*0.4775,x*0.35)).r; float e=c*(0.55+0.8*vv)*(1.0-smoothstep(0.55,1.0,x))*smoothstep(R*0.45,R*1.05,r)*muot(0.02,0.18,t)*(1.0-muot(0.74,0.92,t));
		o=lop(e*canh_xoay,toi,giua,sang,0.80);
	}
	float hq=exp(-max(r-R,0.0)/(R*0.34))*hao_quang*nhip; o=tren(vec4(giua*hq*0.72,hq*0.52)*hien,o);
	float n=texture(nhieu,vec2(g*0.9549+0.3,0.37)+vec2(0.0,sin(t*PI2)*0.04)).r,tia=pow(n,3.0)*2.4*exp(-max(r-R,0.0)/(R*0.55))*smoothstep(R*0.9,R*1.05,r)*tia_sang;
	float bn=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.3+1.0);float s=fract(t+z.y),gg=(i+z.x*0.7)/12.0*PI2;bn+=dom(p-vec2(cos(gg),sin(gg))*R*(1.0+0.75*s),1.0+z.x)*sin(s*3.1416);}
	bn*=tia_sang;o=cong(o,vec4(sang*min(tia*0.6+bn*0.8,1.0),min(tia*0.25+bn*0.4,1.0))*hien);
	vec2 k=xoay(-so_vong*PI2*t-0.35)*p; o=tren(dia_thai_cuc(k,R,0.8,toi,giua,sang)*hien,o);
	o=tren(net_sang(abs(r-R),0.9,toi,giua,sang,1.0)*hien,o);
	COLOR=cuoi(o*tat)*COLOR.a;
}
