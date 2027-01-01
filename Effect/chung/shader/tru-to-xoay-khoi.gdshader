shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đám khói lục tròn trải dưới đất, xoáy vân xám ở giữa, trụ tơ xanh dựng lên từ tâm, sao lấm tấm tụ thành chớp.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 95.0, 1) = 88.0; // Khói rộng
uniform float cao_tru : hint_range(40.0, 130.0, 1) = 112.0; // Trụ cao
uniform float khoi_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đất
uniform float xoay_van : hint_range(0.0, 2.0, 0.01) = 1.0; // Xoáy vân
uniform float tru_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Trụ tơ
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.38, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.88, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.90); // Màu sáng
uniform vec3 mau_van : source_color = vec3(0.62, 0.76, 0.52); // Màu vân
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),d=(p-vec2(0.0,30.0))/vec2(1.0,0.72);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(0.02,0.16,t),tat=1.0-smoothstep(0.76,0.97,t),n=may(d/11.0+vec2(0.0,t*0.8)),n2=min_hat(d/3.0),R=ban_kinh*mix(0.84,0.98,t);vec4 o=vec4(0.0);
	float bien_=r/R+(may(vec2(cos(a),sin(a))*3.4+vec2(9.0,t*0.6))-0.5)*0.24+(may(d/8.0+vec2(50.0,t*0.5))-0.5)*0.42;o=vec4(mix(toi*0.9,toi*1.45,smoothstep(0.15,0.90,n)),0.76)*(1.0-smoothstep(0.70,1.0,bien_))*(0.60+0.45*n+0.12*n2)*0.86*hien*tat*khoi_dat;
	// xoáy vân
	float y=r/(R*0.55),x=a+1.4*log(max(y,0.05))-t*4.0,v=min_hat(vec2(abs(mod(x,PI2)-3.1416)*9.5+30.0,y*2.4)),vv=smoothstep(0.50,0.66,v)*smoothstep(0.12,0.34,y)*(1.0-smoothstep(0.62,1.02,y));o=cong(o,vec4(mix(toi*1.5,mau_van,smoothstep(0.58,0.80,v)),0.72)*vv*0.86*smoothstep(-0.02,0.10,t)*tat*xoay_van);o=tren(vec4(toi*0.45,0.55)*(1.0-smoothstep(0.16,0.30,y))*0.42*hien*tat,o);
	// trụ tơ: sợi đứng, thành trụ hai bên và vài sợi chéo gãy
	vec2 q=p-vec2(0.0,30.0);float yy=clamp(-q.y/cao_tru,0.0,1.0),len=step(q.y,5.0)*smoothstep(1.0,0.45,yy),f=0.0,g0=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+floor(t*7.0)*0.0);float u=q.x-(sin(i*2.4+t*3.0)*(9.0+5.0*z.x))-(z.y-0.5)*5.0*sin(yy*5.0+i);f+=exp(-u*u/(0.6+0.9*z.x))*(0.4+0.6*smoothstep(z.x*0.5,z.x*0.5+0.2,1.0-yy));}for(float i=0.0;i<2.0;i+=1.0){float W=ban_kinh*0.36*(1.0+0.04*sin(yy*7.0+t*9.0)),u=abs(q.x)-W+i*2.5;f+=exp(-u*u/1.0)*0.40*(1.0-i*0.4);}
	for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*4.3+3.0),z2=bam(i*6.1+8.0);float s=mod(i,2.0)*2.0-1.0;vec2 a1=vec2(-s*ban_kinh*0.34*z.x,-cao_tru*(0.10+0.35*z.y)),b1=vec2(s*ban_kinh*0.32,-cao_tru*(0.35+0.40*z2.x));f+=exp(-pow(doan(q,a1,b1)/0.9,2.0))*0.62;}
	g0=exp(-pow(q.x/(ban_kinh*0.20),2.0))*len;float tt=hien*(1.0-smoothstep(0.42,0.80,t));o=cong(o,vec4(mix(toi,giua,0.5),0.62)*g0*0.72*tt*tru_to);o=cong(o,vec4(mix(giua,vec3(0.55,1.0,0.35),0.25),0.92)*min(f,1.0)*len*tt*tru_to);
	float w=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+4.0);float g=i*2.39996,tu=smoothstep(0.05,0.80,t);vec2 c=mix(vec2((z.x-0.5)*ban_kinh*1.30,-8.0-cao_tru*0.80*z.y),vec2(cos(g)*16.0*z.x,-cao_tru*0.50+sin(g)*12.0*z.y),tu);w+=sao4(q-c,0.6+0.6*z2.x,1.0+1.9*z2.y*z2.y)*(0.55+0.45*sin(t*17.0+i));}o=cong(o,vec4(sang,0.95)*min(w,1.0)*(1.0-smoothstep(0.84,0.98,t))*sao);
	vec2 c=q+vec2(0.0,cao_tru*0.50);o=cong(o,vec4(1.0,1.0,1.0,0.95)*sao4(c,7.0,17.0)*smoothstep(0.58,0.76,t)*(1.0-smoothstep(0.86,0.98,t))*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
