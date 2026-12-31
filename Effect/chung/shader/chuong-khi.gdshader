shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chuông vàng trong suốt úp quanh người: vai tròn, đai hoa văn, chân có núm, ánh quét quanh thân. Đứng yên lặp được; vao_ra = 1 thì hiện rồi tắt.
group_uniforms Hinh;
uniform float nua_rong : hint_range(20.0, 100.0, 1) = 50.0; // Chuông rộng
uniform float cao : hint_range(40.0, 190.0, 1) = 126.0; // Chuông cao
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt
uniform float than : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân chuông
uniform float hoa_van : hint_range(0.0, 2.0, 0.01) = 0.7; // Hoa văn
uniform float vong_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng mờ xoay
uniform float anh_quet : hint_range(0.0, 2.0, 0.01) = 1.0; // Ánh quét
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 0.0; // Hào quang quanh chuông

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.32, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.80, 0.62, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.66); // Màu sáng
uniform vec3 mau_quang : source_color = vec3(0.22, 0.34, 0.95); // Màu hào quang
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float ben(float y){float u=clamp(y,0.0,1.0);return sqrt(max(1.0-pow(1.0-min(u/0.46,1.0),2.3),0.0))*(0.84+0.16*u);}   // nửa rộng theo độ cao, 0 ở đỉnh
void fragment(){
	vec2 p=diem(UV);float hien=mix(1.0,bien(0.16,0.72),vao_ra),y=(p.y+cao*0.5)/cao,w=nua_rong*ben(y);vec4 o=vec4(0.0);
	float x=p.x/max(w,0.5),cong_=sqrt(max(1.0-x*x,0.0)),yc=y-0.075*cong_,ang=asin(clamp(x,-1.0,1.0)),trong=(1.0-smoothstep(0.97,1.02,abs(x)))*step(0.0,y)*(1.0-smoothstep(0.985,1.0,yc)),mep=pow(clamp(abs(x),0.0,1.0),7.0),xo=ang+t*PI2*0.125*(1.0-vao_ra);
	// hào quang nhiều cạnh phía sau
	if(hao_quang>0.0){vec2 q=p-vec2(0.0,cao*0.06);float a=atan(q.y,q.x),R=nua_rong*1.52,e=0.0;for(float i=0.0;i<3.0;i+=1.0){float g=PI2/7.0,b=mod(a+i*0.7+t*(1.4+i*0.6)+g*0.5,g)-g*0.5,l=length(q)*cos(b)-R*(0.84+0.03*i);e+=exp(-pow(l/(1.3+1.5*i),2.0))*smoothstep(0.42,0.72,texture(nhieu,vec2(a*0.4775+t+i*0.3,0.3*i)).r);}
		float qu=exp(-pow((length(q/vec2(1.0,1.12))-R*0.80)/(nua_rong*0.20),2.0));o=vec4(mix(mau_quang*0.55,vec3(0.50,0.08,0.16),0.45),0.6)*qu*0.62*hao_quang*hien*(1.0-smoothstep(0.45,0.85,t));o=cong(o,vec4(mau_quang,0.7)*min(e,1.0)*0.62*hao_quang*hien*(1.0-smoothstep(0.55,0.95,t)));}
	// thân: lòng trong, mép sáng, đai và ô chạm
	float dai1=0.0;for(float i=0.0;i<4.0;i+=1.0){float yy=yc-(i==0.0?0.155:0.27+0.215*(i-1.0)+0.02);dai1+=exp(-pow(yy*cao/1.25,2.0));}
	float nan_=exp(-pow((mod(xo,PI2/14.0)-PI2/28.0)*w*cong_/1.3,2.0))*smoothstep(0.03,0.07,yc)*(1.0-smoothstep(0.235,0.265,yc)),cham=smoothstep(0.50,0.64,min_hat(vec2(xo*nua_rong/3.2+300.0,yc*cao/2.6))*0.6+min_hat(vec2(xo*nua_rong/8.0+90.0,yc*cao/6.0))*0.4)*smoothstep(0.29,0.32,yc)*(1.0-smoothstep(0.86,0.90,yc))*(1.0-smoothstep(0.0,1.0,dai1)*0.6);
	float nen_=0.20+0.52*mep+0.10*(1.0-cong_),v=min((dai1*0.75+nan_*0.6+cham*0.55)*hoa_van,1.0);o=tren(vec4(mix(toi,giua,0.45+0.55*mep),0.80)*trong*nen_*than*hien,o);o=cong(o,vec4(mix(giua,sang,0.30+0.35*v),0.75)*trong*v*0.72*than*hien);
	o=cong(o,vec4(mix(giua,sang,0.55),0.8)*exp(-pow((abs(p.x)-w+1.0)/1.5,2.0))*step(0.02,y)*(1.0-smoothstep(0.92,0.96,yc))*0.72*than*hien);
	// núm tròn quanh chân
	float nu=0.0,nl=0.0;for(float i=0.0;i<8.0;i+=1.0){float b=(i/8.0+t*0.125)*PI2,c=cos(b);vec2 q=p-vec2(sin(b)*nua_rong*0.95,cao*(0.44+0.072*c));float f=length(q)-nua_rong*0.135*(0.72+0.28*c);float m=smoothstep(-0.35,0.15,c);nu+=(1.0-smoothstep(-0.8,0.8,f))*m;nl+=(exp(-f*f/2.2)+exp(-pow(length(q)-nua_rong*0.05,2.0)/1.6)*0.8)*m;}
	o=tren(vec4(mix(toi,giua,0.55),0.85)*min(nu,1.0)*0.50*than*hien,o);o=cong(o,vec4(mix(giua,sang,0.5),0.8)*min(nl,1.0)*0.72*than*hien);
	// vòng mờ chồng nhau trôi xuống
	float z=0.0;for(float i=0.0;i<7.0;i+=1.0){float u=fract(i/7.0+t),R=nua_rong*(1.06*ben(0.24+0.62*u)+0.05*sin(u*PI2));vec2 q=(p-vec2(0.0,cao*(-0.26+0.62*u)))/vec2(1.0,0.40);float l=(length(q)-R)/2.4;z+=exp(-l*l)*sin(u*3.1416);}o=cong(o,vec4(mix(toi,giua,0.7),0.6)*min(z*0.42*vong_mo,1.0)*hien);
	// ánh quét quanh thân, chỉ thấy ở mặt trước
	float g=t*PI2-1.6,qx=exp(-pow((ang-g+(g>3.1416?PI2:0.0))/0.24,2.0));o=cong(o,vec4(sang,0.8)*qx*trong*min(cham*1.5+dai1*0.6+0.06,1.0)*anh_quet*hien);
	o=cong(o,vec4(mix(giua,sang,0.4),0.7)*exp(-pow((length((p+vec2(0.0,cao*0.435))/vec2(1.0,0.45))-nua_rong*0.32)/1.6,2.0))*0.62*than*hien);COLOR=cuoi(o)*COLOR.a;
}
