shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lá cờ lục rách mép phần phật cắm trên đất nứt, khe nứt rực sáng lan ra như rễ, tia vàng lục hắt lên từ khe.
group_uniforms Hinh;
uniform float rong_co : hint_range(25.0, 100.0, 1) = 62.0; // Cờ rộng
uniform float cao_co : hint_range(20.0, 80.0, 1) = 50.0; // Cờ cao
uniform float lan_nut : hint_range(40.0, 110.0, 1) = 100.0; // Vết nứt lan
uniform float la_co : hint_range(0.0, 2.0, 0.01) = 1.0; // Lá cờ
uniform float vet_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Vết nứt
uniform float tia_hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia hắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.10, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.62, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.26); // Màu sáng
uniform vec3 mau_co : source_color = vec3(0.30, 0.58, 0.40); // Màu cờ
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float nut_(vec2 p,out float gan){float f=99.0;gan=0.0;vec2 g=vec2(-22.0,20.0);for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.9+4.0);bool ph=i>5.5;vec2 c=ph?vec2(34.0,32.0):g;float a=(ph?(i-6.0)*1.9+0.4:i/6.0*PI2+0.5)+(z.x-0.5)*0.6,L=lan_nut*(ph?0.34:0.42+0.36*z.y);vec2 a1=c,u=vec2(cos(a),sin(a)*0.66);for(float j=0.0;j<4.0;j+=1.0){vec2 w=bam(i*7.0+j*2.3+9.0);vec2 b1=a1+(u*1.0+vec2(-u.y,u.x)*(w.x-0.5)*1.1)*L*0.25;float d=doan(p,a1,b1)/(1.0-0.21*j);if(d<f)f=d;gan=max(gan,exp(-dot(p-a1,p-a1)/26.0)*(1.0-0.2*j));if(j<2.5){vec2 c1=b1+(u*0.6+vec2(-u.y,u.x)*(w.y<0.5?-1.0:1.0))*L*0.16;f=min(f,doan(p,b1,c1)*1.9);}a1=b1;}}f=min(f,doan(p,g,vec2(34.0,32.0)+vec2(0.0,-3.0)));return f;}
void fragment(){
	vec2 p=diem(UV);float k=0.5-0.5*cos(t*PI2),n=min_hat(p/2.2),n2=may(p/10.0),gan;vec4 o=vec4(0.0);
	// nền tối và khe nứt
	vec2 d=(p-vec2(0.0,26.0))/vec2(1.0,0.50);o=vec4(toi*0.8,0.80)*(1.0-smoothstep(0.45,1.0,length(d)/(lan_nut*0.58)+(0.5-n2)*0.9))*0.62*vet_nut;float f=nut_(p+vec2(n-0.5,min_hat(p/2.2+30.0)-0.5)*3.0,gan);o=cong(o,vec4(mix(toi,giua,0.75),0.80)*exp(-f*f/34.0)*(0.62+0.38*k)*vet_nut);o=tren(vec4(toi*0.35,0.92)*(1.0-smoothstep(1.6,3.3,f))*0.90*vet_nut,o);o=cong(o,vec4(mix(giua,sang,0.30+0.55*n),0.95)*(1.0-smoothstep(0.4,1.9,f))*(0.62+0.38*k)*vet_nut);o=cong(o,vec4(sang,0.92)*gan*(0.30+0.40*k)*(0.5+0.6*n)*vet_nut);
	// cờ: gốc ở mép trái, mép phải tua rách lượn theo gió
	vec2 q=p-vec2(-22.0,-38.0);float x=q.x/rong_co,s=clamp(x,0.0,1.3),song=sin(s*6.5-t*PI2*2.0)*4.2*s+sin(s*11.0-t*PI2*3.0)*1.3*s,y=(q.y-song+4.0*s)/cao_co,vay=floor(y*5.0),fy=fract(y*5.0),lt=0.70+0.10*sin(vay*2.3)+0.58*(1.0-abs(fy*2.0-1.0))*(0.55+0.45*o_bam(vec2(vay+9.0,3.0)))*(1.0-smoothstep(0.45,0.95,y)*0.45),tren_=-0.05-0.09*max(0.0,sin(s*17.0-t*PI2))*s,day_=mix(1.0,0.60,smoothstep(0.25,1.2,s))+0.05*sin(s*21.0);
	float m=smoothstep(-0.01,0.01,x)*(1.0-smoothstep(lt-0.02,lt+0.02,x))*smoothstep(tren_-0.02,tren_+0.02,y)*(1.0-smoothstep(day_-0.02,day_+0.02,y));float sangv=0.5+0.5*cos(s*6.5-t*PI2*2.0),chay_=smoothstep(0.42,0.80,x+0.32*(0.5-y)+0.22*(n2-0.5));
	vec3 mv=mix(mau_co*(0.55+0.60*sangv+0.18*(n-0.5)),toi*(0.5+0.8*sangv),chay_);vec2 e=vec2((x-0.30)*rong_co,(y-0.42)*cao_co);float ve=exp(-pow((length(e)-9.5)/1.2,2.0))+exp(-pow((length(e)-5.0)/1.0,2.0))*0.8+(1.0-smoothstep(0.6,1.3,abs(e.x+0.4*e.y)))*step(length(e),8.0)*0.7;mv=mix(mv,toi,min(ve,1.0)*0.45);
	o=cong(o,vec4(mix(toi,giua,0.45),0.4)*exp(-pow((x-lt)*rong_co/9.0,2.0))*step(0.0,y)*step(y,0.9)*0.28*(1.0-m)*la_co);o=tren(vec4(mv,0.95)*m*la_co,o);o=tren(vec4(toi*0.7,0.96)*exp(-pow((q.x+0.5)/1.5,2.0))*step(-5.0,q.y)*step(q.y,cao_co+18.0)*la_co,o);o=cong(o,vec4(sang,0.8)*exp(-pow((q.x+2.2)/1.1,2.0))*smoothstep(0.0,cao_co,q.y)*step(q.y,cao_co+16.0)*0.55*la_co);
	// tia hắt lên
	float h=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+6.0),z2=bam(i*5.1+2.0);bool ph=i>4.5;vec2 c=ph?vec2(30.0+16.0*z.x,40.0-10.0*z.x):vec2(-26.0+22.0*(z.x-0.5),14.0);float a=ph?-0.85+0.25*z.y:-2.15+0.85*z.y;vec2 u=vec2(cos(a),sin(a)),w=p-c;float L=(ph?44.0:72.0)*(0.55+0.45*z2.x),xx=dot(w,u)/L,yy=dot(w,vec2(-u.y,u.x));h+=exp(-pow(yy/(1.2+4.5*xx),2.0))*smoothstep(0.0,0.08,xx)*(1.0-smoothstep(0.30,1.0,xx))*(0.35+0.65*sin(fract(t+z2.y)*3.1416));}o=cong(o,vec4(mix(giua,sang,0.62),0.62)*min(h,1.0)*0.95*tia_hat);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
