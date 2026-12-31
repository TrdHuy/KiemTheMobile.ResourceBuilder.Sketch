shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột lửa dựng thẳng nhiều lưỡi, khói lửa vàng cam cuồn cuộn quanh thân, nền sáng dưới chân và hai vòng mảnh.
group_uniforms Hinh;
uniform float nua_rong : hint_range(6.0, 50.0, 1) = 18.0; // Cột rộng
uniform float cao : hint_range(50.0, 220.0, 1) = 176.0; // Cột cao
uniform float khoi_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lửa
uniform float rong_khoi : hint_range(20.0, 110.0, 1) = 76.0; // Khói rộng
uniform float nen_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Nền sáng
uniform float vong_manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng mảnh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.32, 0.06); // Màu khói đậm
uniform vec3 giua : source_color = vec3(1.0, 0.62, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.66); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,72.0);float g=ra((t-0.04)/0.34),n=may(p/14.0+vec2(0.0,t*3.0)),n2=may(p/6.0+vec2(4.0,t*4.0));vec4 o=vec4(0.0);
	float tk=smoothstep(0.08,0.32,t)*(1.0-smoothstep(0.58,0.95,t));vec2 q=(p+vec2(0.0,cao*0.30*g))/vec2(1.0,1.12);float x=length(q)/(rong_khoi*(0.55+0.50*g))+(0.5-n)*0.70,k=1.0-smoothstep(0.35,1.0,x);o=vec4(mix(toi,mix(giua,sang,0.25*(1.0-t)),smoothstep(0.85,0.25,x+t*0.35)),0.72)*k*tk*(0.75+0.6*n2)*khoi_lua;
	vec2 d=p/vec2(1.0,0.46);float r=length(d),y=r/(rong_khoi*(0.45+0.55*g))+(0.5-n2)*0.55,m=(1.0-smoothstep(0.30,1.0,y))*smoothstep(0.03,0.16,t)*(1.0-smoothstep(0.60,0.92,t));o=cong(o,vec4(mix(giua,sang,smoothstep(0.7,0.1,y)),0.75)*m*(0.5+0.7*n2)*0.92*nen_sang);
	// cột: các lưỡi dọc cao thấp khác nhau
	float a=0.0,l=0.0,H=cao*g;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float cx=(i-3.0)/3.0*nua_rong*0.80+sin(t*9.0+i*2.0)*0.8,h=H*(0.72+0.28*z.y)*(1.0-0.22*abs(i-3.0)/3.0),yy=clamp(-p.y/max(h,1.0),0.0,1.0),w=nua_rong*0.34*(1.0-pow(yy,3.0))+0.2,e=abs(p.x-cx)/w;float b=(1.0-smoothstep(0.55,1.15,e))*step(-h,p.y)*smoothstep(5.0,-4.0,p.y);a=max(a,b*(1.0-0.55*yy*yy));l+=b*exp(-e*e*2.0)*z.x*1.1;}
	float tc=smoothstep(0.03,0.12,t)*(1.0-smoothstep(0.62,0.99,t));o=tren(vec4(mix(mix(toi,giua,0.72),sang,clamp(l*0.62,0.0,1.0)*(1.0-0.55*smoothstep(0.45,0.9,t))),0.84)*a*0.86*tc,o);
	float v=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 u=(p+vec2(0.0,6.0+i*46.0*g+8.0*t))/vec2(1.0,0.72);float e=(length(u)-nua_rong*(1.75+0.22*i))/1.0;v+=exp(-e*e)*(0.35+0.65*smoothstep(-0.4,0.9,sin(atan(u.y,u.x)+i*2.6+0.6)));}
	o=cong(o,vec4(sang,0.8)*min(v,1.0)*0.86*smoothstep(0.10,0.24,t)*(1.0-smoothstep(0.68,0.95,t))*vong_manh);
	float f=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);f+=dom(p-vec2((z.x-0.5)*rong_khoi*1.9,-cao*(0.08+0.55*z.y)-34.0*t),0.8+0.6*z2.x)*smoothstep(0.28,0.42,t)*(1.0-smoothstep(0.60+0.25*z2.y,0.74+0.25*z2.y,t));}
	o=cong(o,vec4(mix(giua,sang,0.5),0.8)*min(f,1.0)*0.85);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
