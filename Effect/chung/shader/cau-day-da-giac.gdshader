shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gai trắng bùng ra, dây lửa đa giác nhiều lớp quấn thành cầu cam vàng, ánh hồng xé bên trong, rồi vỡ thành mảnh dây và tàn lửa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 57.0; // Cầu dây rộng
uniform float day_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Dây lửa
uniform float gai_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai trắng
uniform float anh_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Ánh hồng
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.56, 0.20, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.54, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.92, 0.46); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.90, 0.46, 0.84); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float r=length(p),R=ban_kinh*mix(0.62,1.04,ra(t/0.6)),hd=smoothstep(0.08,0.20,t),vo=smoothstep(0.55,0.95,t),n=may(p/9.0+5.0);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.3),0.5)*(1.0-smoothstep(0.5,1.05,r/R+(0.5-n)*0.3))*0.36*hd*(1.0-vo)*day_lua;
	// dây đa giác: mỗi lớp nghiêng một kiểu, sợi chập đôi ba
	float f=0.0,f2=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+2.0);vec2 q=xoay(z.x*6.28+t*(z2.x-0.5)*2.6)*p;q.y/=0.45+0.55*z.y;float N=6.0+floor(z2.y*3.0),a=atan(q.y,q.x)+z2.x*3.0,sg=PI2/N,am=mod(a,sg)-sg*0.5,l=length(q)*cos(am)-R*(0.34+0.64*z2.x)*cos(sg*0.5),con=smoothstep(vo-0.15,vo,min_hat(vec2(cos(a),sin(a))*1.7+i*5.0)*0.9+0.08);f+=(exp(-l*l/0.5)+0.6*exp(-pow(l+2.2,2.0)/0.6))*con*(0.45+0.55*z.x);f2+=exp(-l*l/10.0)*con;}
	float hv=hd*(1.0-smoothstep(0.84,1.0,t))*day_lua;o=cong(o,vec4(mix(toi,giua,0.5),0.62)*min(f2*0.5,1.0)*0.66*hv);o=cong(o,vec4(mix(giua,sang,0.55*smoothstep(0.7,2.0,f)),0.90)*min(f,1.0)*hv);
	// ánh hồng và gai trắng
	float g1=0.0,g2=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+7.0);float gg=(i+z.x*0.9)/30.0*PI2,L=ban_kinh*(0.35+0.95*z.y*z.y+0.25*z.x)*mix(0.75,1.15,ra(t/0.4));vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x))),w=(1.0-smoothstep(0.1,1.0,y/(2.8*(1.0-x/L)+0.1)))*step(0.0,x)*step(x,L);if(mod(i,3.0)<1.0)g2+=w;else g1+=w;}
	float hh=smoothstep(0.24,0.36,t)*(1.0-smoothstep(0.48,0.64,t)),ht=smoothstep(-0.05,0.04,t)*(1.0-smoothstep(0.40,0.60,t));o=cong(o,vec4(mau_hong,0.80)*min(g2+0.6*smoothstep(0.55,0.70,n)*(1.0-smoothstep(0.5,0.95,r/R)),1.0)*0.84*hh*anh_hong);o=cong(o,vec4(1.0,0.98,0.88,0.94)*min(g1+exp(-r*r/(ban_kinh*ban_kinh*0.05)),1.0)*ht*gai_trang);
	float s=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0),z2=bam(i*4.1+4.0);float g=i*2.39996,s1=ra((t-0.1)/0.8);vec2 c=p-vec2(cos(g),sin(g))*ban_kinh*(0.15+1.45*z.x*s1)-vec2(0.0,20.0*t*t);float nh=0.3+0.7*abs(sin(t*9.0+z2.x*6.3));s+=(i<14.0&&t<0.7?sao4(xoay(0.785)*c,0.9,2.6):dom(c,0.7+0.6*z2.y))*nh;}o=cong(o,vec4(mix(sang,vec3(1.0),0.4),0.95)*min(s,1.0)*smoothstep(0.10,0.22,t)*(1.0-smoothstep(0.88,1.0,t))*tan_lua);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
