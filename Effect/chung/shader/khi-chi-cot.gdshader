shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tụ khí ngón tay: khói trắng xanh cuộn dưới chân, hai vòng elip nghiêng bắt chéo, ấn sáng trên cao thả chùm tia xuống đĩa khí.
group_uniforms Hinh;
uniform float cao_an : hint_range(30.0, 130.0, 1) = 92.0; // Ấn cao
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 74.0; // Đĩa rộng
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói
uniform float vong_cheo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng chéo
uniform float chum_tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Chùm tia
uniform float hat_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt bụi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.12, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.56, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 0.98, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,48.0),d=p/vec2(1.0,0.62);float hien=smoothstep(-0.02,0.08,t),tat=1.0-smoothstep(0.84,1.0,t),g=ra(t/0.75),r=length(d),n=may(p/12.0+vec2(0.0,t*4.0)),h1=min_hat(p/1.2);vec4 o=vec4(0.0);
	float R=ban_kinh*(0.42+0.58*g),x=smoothstep(0.42,0.70,t);o=vec4(mix(toi,giua*0.8,x),0.72)*(1.0-smoothstep(0.80,1.0,r/R+(0.5-n)*0.10))*(0.52+0.30*smoothstep(0.55,0.92,r/R))*0.88*hien*tat;
	float q0=exp(-pow(length((p+vec2(0.0,34.0))/vec2(1.0,1.5))/34.0,2.0));o=cong(o,vec4(toi,0.6)*q0*0.62*hien*(1.0-x));
	// khói cuộn
	float tk=smoothstep(0.08,0.26,t)*(1.0-smoothstep(0.50,0.74,t)),k=length((p+vec2(0.0,16.0))/vec2(1.05,0.95))/(ban_kinh*0.62)+(0.5-n)*1.1,m=1.0-smoothstep(0.35,1.0,k);o=tren(vec4(mix(mix(giua,vec3(0.86,0.80,0.92),0.55),sang,smoothstep(0.42,0.72,n+0.2*(1.0-k))),0.80)*m*tk*khoi*0.88,o);
	// vòng elip nghiêng
	for(float i=0.0;i<2.0;i+=1.0){vec2 q=xoay(i==0.0?-0.52:0.70)*(p+vec2(i==0.0?6.0:-4.0,44.0))/vec2(1.0,0.36);float l=length(q),e1=(l-46.0)/1.2,e2=(l-41.0)/0.9,s=i==0.0?smoothstep(0.0,0.12,t)*(1.0-smoothstep(0.52,0.66,t)):smoothstep(0.30,0.42,t)*(1.0-smoothstep(0.72,0.92,t));o=cong(o,vec4(mix(vec3(0.30,0.34,0.98),sang,0.35),0.8)*(exp(-e1*e1)+0.7*exp(-e2*e2))*(0.35+0.65*smoothstep(-0.6,0.8,sin(atan(q.y,q.x)+t*7.0+i*2.0)))*s*vong_cheo);}
	// ấn sáng và chùm tia
	float ta=smoothstep(0.34,0.44,t)*tat;vec2 a=p+vec2(0.0,cao_an);float l=length(a);o=cong(o,vec4(mix(toi,giua,0.5),0.7)*exp(-l*l/190.0)*ta*0.95);float an=exp(-pow((length(a/vec2(max(abs(cos(t*5.0)),0.25),1.0)-vec2(1.6,0.0))-3.6)/1.2,2.0))+exp(-pow((length(a/vec2(max(abs(cos(t*5.0)),0.25),1.0)+vec2(2.6,1.0))-2.4)/1.0,2.0));o=cong(o,vec4(sang,0.95)*min(an,1.0)*ta);
	float c=0.0,tt=smoothstep(0.46,0.66,t);for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float w=p.x-(i-5.0)*3.3*(0.6+0.8*tt)-(z.x-0.5)*2.0;c+=exp(-w*w*(0.5+0.8*z.y))*(0.35+0.65*z.x);}
	c=min(c,1.0)*smoothstep(-cao_an-26.0*tt,-cao_an+16.0,p.y)*(1.0-smoothstep(-34.0,2.0,p.y))*tt*tat;o=cong(o,vec4(mix(giua,sang,0.35*c),0.7)*c*0.86*chum_tia);
	float b=smoothstep(0.72,0.86,h1)*exp(-pow(r/(R*0.72),2.0)*1.3)*hien*tat*(0.35+0.65*x);o=cong(o,vec4(mix(giua,vec3(0.92,0.90,0.80),step(0.5,min_hat(p/3.0+40.0))),0.8)*b*0.9*hat_bui);
	float f=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+3.0);f+=dom(p-vec2((z.x-0.5)*ban_kinh*1.35,-8.0-60.0*z.y+6.0*sin(t*6.0+i)),0.8+1.0*z2.x);}o=cong(o,vec4(mix(sang,vec3(0.86,0.90,0.52),0.3),0.8)*min(f,1.0)*0.85*hat_bui*hien*(1.0-smoothstep(0.6,0.9,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
