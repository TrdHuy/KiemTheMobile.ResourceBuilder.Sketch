shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các vòng lụa nghiêng quấn quanh người, đổi màu từ lam sang tím rồi hồng, đốm sáng chạy theo vòng, hoa tuyết nhỏ bay. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 88.0, 1) = 54.0; // Vòng rộng
uniform float vong_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lụa
uniform float vong_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng ngoài
uniform float dom_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm chạy
uniform float hoa_tuyet : hint_range(0.0, 2.0, 0.01) = 1.0; // Hoa tuyết

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.20, 0.52); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.54, 0.90); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.90, 1.0); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.56, 0.36, 0.88); // Màu tím
uniform vec3 mau_hong : source_color = vec3(0.92, 0.34, 0.76); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// bông tuyết sáu cánh bán kính R
float tuyet_(vec2 p,float R){float f=99.0;vec2 a=vec2(abs(p.x),p.y);for(float i=0.0;i<3.0;i+=1.0){vec2 q=abs(xoay(i*1.0472)*p);f=min(f,q.y+max(q.x-R,0.0));f=min(f,abs(q.y-(q.x-R*0.50)*0.9)*0.8+max(q.x-R*0.86,0.0)*2.0+max(R*0.50-q.x,0.0)*2.0);}return f;}

void fragment(){
	vec2 p=diem(UV);float k=0.5-0.5*cos(t*PI2);vec3 c=mix(mix(giua,mau_tim,smoothstep(0.0,0.5,k)),mau_hong,smoothstep(0.62,1.0,k));vec4 o=vec4(0.0);
	// vòng ngoài mờ tím, lớn hơn
	float g0=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+2.0);vec2 q=xoay((z.x-0.5)*1.5+0.10*sin(t*PI2+i))*(p-(z2-0.5)*16.0)/vec2(1.0,0.62+0.34*z.y);float l=length(q)-ban_kinh*(1.0+0.30*z2.y),b=0.5+0.5*sin(atan(q.y,q.x)+t*PI2+i*2.1);g0+=exp(-l*l/(1.0+12.0*z2.x))*b*b;}o=vec4(mix(toi,mau_tim*0.7,0.45),0.72)*min(g0,1.0)*0.56*vong_ngoai;
	// vòng lụa chính: chùm sợi song song
	float f=0.0,m=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+6.0);float ng=(i-1.5)*0.24+0.10*sin(t*PI2+i*1.6);vec2 q=xoay(ng)*(p-vec2((z.x-0.5)*10.0,(i-1.5)*13.0+3.0*sin(t*PI2+i)))/vec2(1.0,0.48+0.10*z.y);float R=ban_kinh*(0.92-0.12*i*z.x),l=length(q)-R,g=atan(q.y,q.x),b=0.22+0.78*smoothstep(-0.6,0.9,sin(g-t*PI2-i*1.8));for(float j=0.0;j<5.0;j+=1.0){float e=l+j*2.6+1.2*sin(g*2.0+j);f+=exp(-e*e/0.8)*b*(1.0-0.14*j);}m+=exp(-pow((l+5.0)/6.5,2.0))*b;}
	o=cong(o,vec4(c*0.72,0.66)*min(m,1.0)*0.72*vong_lua);o=cong(o,vec4(mix(c,sang,0.18),0.86)*min(f,1.0)*0.72*vong_lua);
	// đốm chạy: đầu sáng trên vòng thứ hai
	vec2 q=xoay(-0.12+0.10*sin(t*PI2+1.6))*(p-vec2(0.0,-6.5))/vec2(1.0,0.52);float l=length(q)-ban_kinh*0.86,g=mod(atan(q.y,q.x)-t*PI2+3.1416,PI2)/PI2,b=smoothstep(0.62,0.95,g)*(1.0-smoothstep(0.975,1.0,g));o=cong(o,vec4(c,0.8)*exp(-pow(l/6.5,2.0))*b*0.70*dom_chay);o=cong(o,vec4(mix(c,sang,0.75),0.95)*exp(-pow(l/(0.8+3.2*b),2.0))*b*dom_chay);
	float s=0.0,sq=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*4.7+6.0);float x=fract(z2.x+t),ga=i*2.39996;vec2 u=p-vec2(cos(ga)*0.95,sin(ga))*ban_kinh*(0.35+0.85*z.x)-vec2(0.0,10.0-20.0*x);float nh=sin(x*3.1416);if(z2.y>0.45)s+=(1.0-smoothstep(0.2,0.9,tuyet_(xoay(z.y*3.0)*u,3.0+2.6*z2.y)))*nh;sq+=exp(-dot(u,u)/(8.0+18.0*z2.y))*nh;}o=cong(o,vec4(mix(toi*1.4,c,0.4),0.66)*min(sq,1.0)*0.62*hoa_tuyet);o=cong(o,vec4(sang,0.95)*min(s,1.0)*hoa_tuyet);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
