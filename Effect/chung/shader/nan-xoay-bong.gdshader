shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lưới nan mảnh xòe thành xoáy hai cánh, vành tơ hồng ở dưới, bong bóng và cánh hoa vỡ bay trên mặt.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 84.0; // Bán kính
uniform float so_nan : hint_range(20.0, 110.0, 1) = 64.0; // Số nan
uniform float nan : hint_range(0.0, 2.0, 0.01) = 1.0; // Nan mảnh
uniform float vet_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt xoáy
uniform float bong_bong : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng
uniform float canh_vo : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh hoa vỡ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.10, 0.78); // Màu đậm
uniform vec3 giua : source_color = vec3(0.52, 0.28, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.86, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.86, 0.36, 0.90); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.04,0.16,t),tat=1.0-smoothstep(0.70,0.94,t);vec4 o=vec4(0.0);vec2 d=p/vec2(1.0,0.74);float r=length(d),a=atan(d.y,d.x),y=r/ban_kinh,tr=1.0-smoothstep(0.70,1.02,y);
	o=vec4(toi,0.5)*exp(-y*y*2.2)*0.36*hien*tat;for(float i=0.0;i<2.0;i+=1.0){float s=i<1.0?1.0:-1.0,u=sin((a*s+y*(1.5+0.4*i)-t*2.0*s)*so_nan*0.5),w=r*2.0/so_nan;float e=exp(-pow(abs(u)*w/0.75,2.0));e*=smoothstep(1.2,2.4,w);o=cong(o,vec4(mix(toi*1.2,giua,0.35+0.5*i),0.75)*e*tr*smoothstep(0.22,0.42,y)*(0.45+0.45*i)*hien*tat*nan);}
	// hai cánh xoáy
	float f=0.0;for(float i=0.0;i<2.0;i+=1.0){for(float j=0.0;j<4.0;j+=1.0){float g=mod(a-i*3.1416+t*4.0-1.9*y-j*0.16+3.1416,PI2)-3.1416,e=(g*r)/(1.0+0.8*j);f+=exp(-e*e)*smoothstep(0.24,0.38,y)*(1.0-smoothstep(0.70,0.92-0.05*j,y))*(1.0-0.18*j);}}o=cong(o,vec4(mix(mau_hong,sang,0.55*min(f,1.0)),0.85)*min(f,1.0)*0.98*hien*tat*vet_xoay);
	vec2 q=(p-vec2(0.0,28.0))/vec2(1.0,0.86);float v=0.0;for(float i=0.0;i<5.0;i+=1.0){float l=length(q)-ban_kinh*(0.50-0.055*i);v+=exp(-l*l/1.0)*(1.0-0.14*i);}o=cong(o,vec4(mau_hong,0.65)*min(v,1.0)*0.48*smoothstep(0.24,0.40,t)*tat);
	// tâm: vành vỡ
	float n=min_hat(p/4.0+t*2.0),tm=exp(-pow((r-ban_kinh*0.17)/(ban_kinh*0.07),2.0))*smoothstep(0.32,0.60,n+0.2);o=cong(o,vec4(sang,0.9)*tm*0.95*hien*tat);
	float cv=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+6.0);float g=z.x*PI2-t*1.4;vec2 u=xoay(z2.x*6.0+t*2.0)*(p-vec2(cos(g),sin(g)*0.74)*ban_kinh*(0.16+0.58*z.y)*(0.75+0.4*t));cv+=(1.0-smoothstep(0.6,1.05,length(u/vec2(2.7+1.4*z2.y,1.5))))*(0.6+0.4*z2.x);}o=tren(vec4(mix(mau_hong,sang,0.75),0.88)*min(cv,1.0)*0.86*hien*tat*canh_vo,o);
	// bong bóng nổi lên và to dần
	float b=0.0,bm=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+4.0),z2=bam(i*5.7+1.0);float s=clamp((t+0.10-0.26*z2.x)/0.85,0.0,1.0),R=8.0+17.0*s*(0.6+0.5*z2.y);vec2 c=vec2((z.x-0.62)*ban_kinh*1.05,(z.y-0.45)*ban_kinh*0.80-34.0*s*z2.x);float l=length(p-c),k=smoothstep(0.0,0.06,s)*(1.0-smoothstep(0.72,1.0,s));b+=(exp(-pow((l-R)/0.9,2.0))+0.45*exp(-pow((l-R+3.0)/0.9,2.0)))*k;bm+=smoothstep(R*0.5,R,l)*step(l,R)*k;}
	o=cong(o,vec4(vec3(0.60,0.72,0.92),0.55)*min(bm,1.0)*0.26*bong_bong);o=cong(o,vec4(vec3(0.76,0.88,1.0),0.85)*min(b,1.0)*0.50*bong_bong);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
