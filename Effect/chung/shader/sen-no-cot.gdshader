shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đài hoa sen xòe từng cánh, cột khí hồng dựng giữa hoa, vòng tơ quấn quanh, tia mảnh rơi thẳng xuống, đế sáng dưới hoa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 62.0; // Cánh dài
uniform float cao_cot : hint_range(30.0, 150.0, 1) = 92.0; // Cột cao
uniform float canh_sen : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh sen
uniform float cot_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột hồng
uniform float tia_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia rơi
uniform float de_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đế sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.36, 0.14, 0.74); // Màu đậm
uniform vec3 giua : source_color = vec3(0.80, 0.40, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,62.0);float no=ra((t-0.04)/0.60),hien=smoothstep(0.04,0.14,t),tat=1.0-smoothstep(0.74,0.95,t);vec4 o=vec4(0.0);
	vec2 d=p/vec2(1.0,0.72);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*0.84;o=vec4(vec3(0.62,0.80,0.74),0.55)*exp(-pow((r-R*0.72)/(R*0.26),2.0))*(0.35+0.65*smoothstep(0.30,0.62,min_hat(vec2(abs(a)*9.0+40.0,1.0))))*0.80*hien*(1.0-smoothstep(0.46,0.70,t))*de_sang;
	float hq=length((p+vec2(0.0,26.0))/vec2(1.0,0.9))/(ban_kinh*0.86);o=cong(o,vec4(toi,0.6)*smoothstep(0.55,0.95,hq)*(1.0-smoothstep(0.96,1.0,hq))*0.50*hien*tat);
	// vòng tơ quấn cột
	float v=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);vec2 q=xoay((z.y-0.5)*0.5)*(p+vec2((z.x-0.5)*16.0,16.0+cao_cot*0.52*i/11.0))/vec2(1.0,0.42);float l=length(q)-ban_kinh*(0.42+0.20*z.x),g=atan(q.y,q.x);v+=(exp(-l*l/1.2)*0.7+exp(-l*l/20.0)*0.28)*(0.30+0.70*smoothstep(-0.6,0.7,sin(g+t*6.0+z.x*6.0)));}o=cong(o,vec4(mix(giua,vec3(0.92,0.24,0.76),0.45),0.7)*min(v,1.0)*0.66*hien*tat);
	// cánh sen: tám cánh, cánh sau vẽ trước; góc xòe tăng dần
	vec4 h=vec4(0.0);for(float i=0.0;i<9.0;i+=1.0){float k=floor((i+1.0)*0.5)*(mod(i,2.0)<1.0?1.0:-1.0),g=-1.5708+k*0.6981+t*0.30,xa=sin(g);vec2 b=vec2(cos(g),xa*0.74-mix(0.95,0.10,no)*(0.75-0.35*xa));float L=ban_kinh*(0.66+0.40*no)*mix(0.9,1.06,o_bam(vec2(i,3.0)))*length(b)*mix(1.0,0.88,step(0.3,xa));b=normalize(b);vec2 m=vec2(-b.y,b.x);float x=dot(p,b)/L,y=dot(p,m),w=ban_kinh*0.235*pow(sin(clamp(x*0.92+0.08,0.0,1.0)*3.1416),0.75)*(1.0-0.30*x)*mix(0.72,1.0,abs(m.x));
		float tr=(1.0-smoothstep(w-0.8,w+0.4,abs(y)))*step(0.0,x)*step(x,1.0);if(tr>0.0){float ria=exp(-(w-abs(y))/1.3),gan=0.5+0.5*sin(y*1.5);vec3 c=mix(mix(giua*0.82,sang,smoothstep(0.75,0.0,x)*0.85),sang,ria*0.85);h=tren(vec4(mix(c,giua,gan*0.16*x),1.0)*tr*mix(0.72,0.95,ria),h);}}
	o=tren(h*canh_sen*0.92*hien*tat,o);o=tren(vec4(toi*0.9,0.85)*(1.0-smoothstep(0.55,1.0,length(p/vec2(7.0,4.0))))*smoothstep(0.20,0.42,t)*tat,o);
	// cột hồng và tia rơi
	float y=clamp(-p.y/cao_cot,0.0,1.0),W=mix(19.0,25.0,smoothstep(0.10,0.35,t)),c=(1.0-smoothstep(W-2.0,W+1.0,abs(p.x)))*step(p.y,4.0*sqrt(max(1.0-p.x*p.x/(W*W),0.0)))*(1.0-smoothstep(0.55,1.0,y))*(0.55+0.45*min_hat(vec2(p.x/2.6,7.0)));o=cong(o,vec4(mix(vec3(0.90,0.26,0.80),sang,0.35*(1.0-y)),0.70)*c*0.74*hien*(1.0-smoothstep(0.60,0.86,t))*cot_hong);
	float f=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float x=p.x-(z.x-0.5)*ban_kinh*1.5,s=clamp((t-0.16-0.45*z2.x)/0.38,0.0,1.0),y1=mix(-cao_cot*1.1,-4.0,s),L=cao_cot*(0.65+0.5*z.y);f+=exp(-x*x*2.2)*smoothstep(y1-L,y1-L*0.4,p.y)*(1.0-smoothstep(y1-3.0,y1,p.y))*step(0.001,s)*(1.0-smoothstep(0.84,1.0,s));}
	o=cong(o,vec4(mix(giua,sang,0.6),0.92)*min(f,1.0)*tia_roi);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
