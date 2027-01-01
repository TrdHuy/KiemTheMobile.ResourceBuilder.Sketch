shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp kim trong bong bóng hồng, rồi nở thêm các bong bóng lam to dần chồng lệch nhau, hạt trắng văng quanh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(12.0, 70.0, 1) = 30.0; // Bong bóng rộng
uniform float so_bong : hint_range(2.0, 9.0, 1) = 6.0; // Số bong bóng
uniform float bong : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng
uniform float chop_kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp kim
uniform float hat_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.18, 0.94); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.50, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 0.98); // Màu sáng
uniform vec3 mau_dau : source_color = vec3(0.88, 0.14, 0.80); // Màu bóng đầu
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);for(float i=0.0;i<so_bong;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.9+2.0);float t0=i<1.0?-0.10:0.08+0.075*i,s=clamp((t-t0)/(1.02-t0),0.0,1.0),R=ban_kinh*(i<1.0?0.85+0.30*ra(s):(0.42+0.75*ra(s))*(0.85+0.25*z2.x)),g=i*2.2+0.7;vec2 c=(i<1.0?vec2(0.0):vec2(cos(g),sin(g))*ban_kinh*0.60)*(0.8+0.3*s);float r=length(p-c),y=r/R,k=step(0.001,s)*smoothstep(0.0,0.05,s)*(1.0-smoothstep(i<2.0?0.45:0.62,1.0,s));vec3 m=i<2.0?mau_dau:giua,mt=i<2.0?mau_dau*0.7:toi;float a=atan(p.y-c.y,p.x-c.x);
		o=cong(o,vec4(mt,0.62)*(1.0-smoothstep(0.97,1.01,y))*(0.06+0.42*pow(min(y,1.0),4.0))*0.86*k*bong);o=cong(o,vec4(mix(m,sang,0.28),0.90)*exp(-pow((r-R)/1.3,2.0))*(0.62+0.38*sin(a+i*2.0))*k*bong);}
	float r=length(p),a=atan(p.y,p.x),e=smoothstep(-0.05,0.02,t)*(1.0-smoothstep(0.16,0.34,t)),k=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);float g=(i+z.x*0.8)/22.0*PI2,L=ban_kinh*(0.40+0.75*z.y*z.y+0.15),u=dot(p,vec2(cos(g),sin(g))),w=abs(dot(p,vec2(-sin(g),cos(g))));k=max(k,(1.0-smoothstep(0.0,2.1*(1.0-u/L)+0.3,w))*step(0.0,u)*step(u,L));}
	o=tren(vec4(sang,0.95)*min(k+exp(-r*r/50.0),1.0)*e*chop_kim,o);vec2 q=p-vec2(15.0,-26.0);o=cong(o,vec4(sang,0.95)*sao4(q,2.6,5.5)*smoothstep(0.34,0.40,t)*(1.0-smoothstep(0.50,0.60,t))*chop_kim);o=cong(o,vec4(toi*1.15,0.65)*exp(-pow(abs(p.x*p.y)/150.0,1.0)-r*r/900.0)*0.60*smoothstep(0.56,0.74,t)*(1.0-smoothstep(0.86,1.0,t)));
	float f=0.0;for(float i=0.0;i<36.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+4.0);float g=i*2.39996,u=ban_kinh*(0.25+1.75*sqrt(z.y)*ra(t*0.9));vec2 c=p-vec2(cos(g),sin(g))*u;f+=(dom(c,0.7+0.9*z2.x*z2.x)+0.35*sao4(c,0.5,2.2)*step(0.7,z2.x))*smoothstep(0.10+0.1*z2.y,0.20+0.1*z2.y,t)*(1.0-smoothstep(0.80,1.0,t));}o=cong(o,vec4(sang,0.95)*min(f,1.0)*hat_vang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
