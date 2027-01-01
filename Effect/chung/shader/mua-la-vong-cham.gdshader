shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sợi lam rơi quanh vành chấm đổi màu, lá xanh và mảnh trắng bay, chùm kim trắng cắm xuống rồi để lại hoa tím nhỏ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 46.0; // Vành rộng
uniform float cao : hint_range(60.0, 250.0, 1) = 210.0; // Cao
uniform float soi_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi lam
uniform float vong_cham : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành chấm
uniform float la_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lá bay
uniform float kim_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.12, 0.10, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.28, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 1.0, 0.98); // Màu sáng
uniform vec3 mau_la : source_color = vec3(0.06, 0.74, 0.10); // Màu lá
uniform vec3 mau_hoa : source_color = vec3(0.76, 0.18, 0.80); // Màu hoa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,70.0);vec4 o=vec4(0.0);float e=smoothstep(-0.04,0.06,t)*(1.0-smoothstep(0.42,0.56,t)),f=0.0;
	for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+5.0);float g=i*2.39996,x=p.x-cos(g)*ban_kinh*(0.85+0.45*z.x),s=fract(z2.x+t*1.6),y1=sin(g)*ban_kinh*0.5+30.0*(1.0-s)*z.y+6.0,L=cao*(0.20+0.45*z.y);f+=exp(-x*x*1.4)*smoothstep(y1-L,y1-L*0.2,p.y)*(1.0-smoothstep(y1-10.0,y1,p.y))*sin(s*3.1416);}o=vec4(mix(toi,giua,min(f,1.0)),0.86)*min(f*1.6,1.0)*e*soi_lam;
	// vành chấm
	vec2 d=p/vec2(1.0,0.70);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*(0.36+1.05*t);vec3 c=mix(mix(vec3(0.42,0.90,0.70),vec3(1.0,0.72,0.20),smoothstep(0.08,0.18,t)),mau_hoa,smoothstep(0.22,0.32,t));float v=0.0;for(float i=0.0;i<3.0;i+=1.0){float N=28.0+4.0*i,b=(fract(a/PI2*N+0.5*i+t)-0.5)/N*PI2*r,l=r-R*(1.0+0.17*i);v+=exp(-b*b/1.5-l*l/2.6)*(i<1.0?1.0:0.55);}o=cong(o,vec4(c,0.5)*exp(-pow((r-R*1.12)/(ban_kinh*0.20),2.0))*0.42*e*vong_cham);o=cong(o,vec4(mix(c,sang,0.5),0.88)*min(v,1.0)*0.92*e*vong_cham);
	// kim trắng cắm: hai lượt
	for(float j=0.0;j<2.0;j+=1.0){float t0=0.24+0.13*j,s=clamp((t-t0)/0.13,0.0,1.0);vec2 q=p-(j<0.5?vec2(-9.0,-7.0):vec2(-34.0,24.0));float k=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+j*31.0+2.0);float g=(i-4.0)*0.055,L=cao*(0.20+0.30*z.x)*(i==4.0?1.7:1.0);vec2 b=vec2(sin(g),-cos(g));float x=dot(q,b)/L,y=dot(q,vec2(-b.y,b.x));k=max(k,(1.0-smoothstep(0.2,1.0,abs(y)/(1.1*(1.0-x)+0.25)))*step(0.0,x)*step(x,1.0)*(1.0-0.55*x));}float b2=step(0.001,s)*(1.0-smoothstep(0.65,1.0,s));o=tren(vec4(sang,0.97)*k*b2*kim_trang,o);
		float h=clamp((t-t0-0.02)/0.36,0.0,1.0),g=atan(q.y/0.7,q.x),l=length(q/vec2(1.0,0.7)),n=0.5+0.5*cos(g*8.0);o=cong(o,vec4(mix(toi,mau_hoa,0.6),0.8)*(1.0-smoothstep(0.55,1.0,l/(15.0*(0.55+0.45*n)*ra(h*3.0)+0.1)))*0.80*step(0.001,h)*(1.0-smoothstep(0.55,1.0,h)));}
	// lá và mảnh trắng
	for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+7.0),z2=bam(i*5.3+3.0);float s=clamp((t-0.10*z2.x)/0.92,0.0,1.0);vec2 u=xoay(z2.x*6.0+t*4.0*(z.x-0.5))*(p-vec2((z.x-0.5)*ban_kinh*3.1+9.0*sin(t*5.0+i),-cao*(0.12+0.62*z.y)*(1.0-0.30*s)+30.0*s*z2.y));float la=1.0-smoothstep(0.7,1.05,length(vec2(u.x/4.8,u.y/2.9*(1.0+0.35*u.x/4.8))));if(mod(i,2.0)<1.0)o=tren(vec4(mau_la*(0.65+0.5*step(0.0,u.y)),0.95)*la*smoothstep(0.08,0.18,t)*(1.0-smoothstep(0.58+0.2*z2.y,0.84+0.15*z2.y,t))*la_bay,o);else o=tren(vec4(sang,0.92)*(1.0-smoothstep(0.6,1.05,length(u/vec2(3.2,0.9))))*(1.0-smoothstep(0.40,0.62,t))*la_bay,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
