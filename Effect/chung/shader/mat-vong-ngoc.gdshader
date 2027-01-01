shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chồng vành khí xanh mờ, hai vành đôi sáng nghiêng chạy chéo quanh, giữa là con ngươi nan trắng xanh, mảnh trắng rơi.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 62.0; // Vành rộng
uniform float vanh_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí mờ
uniform float vanh_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành sáng
uniform float con_nguoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Con ngươi
uniform float manh_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.42, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.84, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.74, 1.0, 0.74); // Màu sáng
uniform vec3 mau_nguoi : source_color = vec3(0.56, 0.80, 0.76); // Màu con ngươi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.08,0.24,t),tat=1.0-smoothstep(0.56,0.94,t),h=min_hat(p/1.6);vec4 o=vec4(0.0);
	float f=0.0,m=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+2.0);float k=i/14.0,R=ban_kinh*(0.70+0.28*sin(k*3.1416)+0.08*z.x);vec2 q=xoay((z.y-0.5)*0.5)*(p-vec2((z.x-0.5)*9.0,mix(-8.0,44.0,k)*(0.7+0.4*t)))/vec2(1.0,mix(0.92,0.52,k));float l=length(q)-R*mix(1.0,0.74,k),g=atan(q.y,q.x),s=0.25+0.75*smoothstep(-0.5,0.8,sin(g+t*5.0+z2.x*6.0));f+=exp(-pow(l/(1.0+1.8*z2.y),2.0))*s;m+=exp(-pow((l+5.0)/6.0,2.0))*s;}
	o=vec4(toi,0.55)*min(m*0.22,1.0)*0.85*hien*tat*vanh_mo;o=cong(o,vec4(mix(toi,giua,0.45+0.4*h),0.72)*min(f*0.42,1.0)*0.58*hien*tat*vanh_mo);
	// con ngươi: nan mảnh quanh lỗ rỗng, co lại rồi tắt
	vec2 c=p+vec2(0.0,ban_kinh*0.24);float r=length(c),a=atan(c.y,c.x),R=ban_kinh*0.17*mix(1.25,0.72,smoothstep(0.1,0.5,t)),nan=min_hat(vec2(abs(a)*13.0+50.0,1.0)),v=smoothstep(R*0.72,R*0.84,r)*exp(-max(r-R*0.84,0.0)/(R*(0.16+0.34*nan)));o=cong(o,vec4(mix(mau_nguoi*0.6,mau_nguoi,nan),0.80)*v*(0.40+0.75*nan)*0.80*smoothstep(-0.05,0.14,t)*(1.0-smoothstep(0.34,0.56,t))*con_nguoi);o=cong(o,vec4(mau_nguoi,0.35)*exp(-pow((r-R*2.0)/(R*0.7),2.0))*0.16*(1.0-smoothstep(0.12,0.40,t))*con_nguoi);
	// hai vành đôi sáng
	float s=0.0;for(float i=0.0;i<4.0;i+=1.0){float g0=(i<2.0?1.15:-0.38)+t*(i<2.0?-0.5:0.3);vec2 q=xoay(g0)*(p-(i<2.0?vec2(4.0,-6.0):vec2(-6.0,10.0)))/vec2(1.0,i<2.0?0.66:0.60);float R2=ban_kinh*(1.02-0.05*mod(i,2.0)),l=length(q)-R2,b=mod(atan(q.y,q.x)-t*6.0-i*0.12-(i<2.0?0.0:2.6),PI2)/PI2;s+=exp(-l*l/0.9)*smoothstep(0.10,0.60,b)*(1.0-smoothstep(0.88,1.0,b))*(0.72+0.5*step(0.45,min_hat(vec2(b*60.0,i))));}
	o=cong(o,vec4(mix(giua,sang,0.72*min(s,1.0)),0.90)*min(s,1.0)*0.92*smoothstep(0.12,0.26,t)*(1.0-smoothstep(0.80,0.98,t))*vanh_sang);
	float w=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+4.0),z2=bam(i*4.7+1.0);float s2=smoothstep(0.05,0.15,t-0.06*z2.x)*(1.0-smoothstep(0.55+0.3*z2.y,0.70+0.3*z2.y,t));vec2 u=xoay(z2.x*6.0+t*5.0)*(p-vec2((z.x-0.5)*ban_kinh*1.5+8.0*t,mix(34.0,-44.0*z.y,smoothstep(0.0,0.8,t))+(z2.y-0.5)*24.0));w+=(1.0-smoothstep(0.65,1.05,max(abs(u.x)/2.2,abs(u.y)/1.5)))*s2;}o=tren(vec4(vec3(0.97,1.0,0.97),0.96)*min(w,1.0)*manh_trang,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
