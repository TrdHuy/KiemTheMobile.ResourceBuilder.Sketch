shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa khí lam trong có lỗ giữa, các cung đôi trắng tím nghiêng nhiều hướng quay quanh, vụn ngọc bay ngang, đĩa tan để lại cung sáng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 72.0; // Đĩa rộng
uniform float dia_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa khí
uniform float cung_doi : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung đôi
uniform float vun_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn ngọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.14, 0.50); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.42, 0.90); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.88, 1.0); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.16, 0.76, 0.86); // Màu vụn
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.04,0.20,t),tat=1.0-smoothstep(0.60,0.80,t),R=ban_kinh*mix(0.74,1.0,ra(t/0.4)),n=may(p/14.0+vec2(t*1.5,3.0));vec4 o=vec4(0.0);
	vec2 d=xoay(0.25)*p/vec2(1.0,0.86);float r=length(d),a=atan(d.y,d.x);o=vec4(mix(toi,giua,0.35*n),0.72)*smoothstep(R*0.38,R*0.62,r+(n-0.5)*R*0.2)*(1.0-smoothstep(R*0.90,R*1.24,r))*(0.62+0.5*n)*0.90*hien*tat*dia_khi;
	float f=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);vec2 q=xoay(i*0.9+t*(1.2+z.x))*p/vec2(1.0,0.70+0.2*z.y);float l=length(q)-R*(0.66+0.30*z.y);f+=exp(-l*l/(5.0+26.0*z.x))*(0.25+0.75*smoothstep(-0.4,0.9,sin(atan(q.y,q.x)+t*6.0+i*1.9)));}o=cong(o,vec4(mix(toi,giua,0.55),0.72)*min(f*0.42,1.0)*0.55*hien*tat*dia_khi);
	// cung đôi: hai nét mảnh sát nhau, đầu cung nhọn
	float s=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+3.0),z2=bam(i*4.9+1.0);vec2 q=xoay(i*1.05+t*2.2*(mod(i,2.0)<1.0?1.0:0.6))*(p-(z2-0.5)*14.0)/vec2(1.0,0.46+0.30*z.y);float Rc=R*(0.62+0.26*z.x)*mix(0.84,1.12,t),g=mod(atan(q.y,q.x)-t*3.0-i*2.1,PI2)/PI2,b=smoothstep(0.46,0.66,g)*(1.0-smoothstep(0.86,0.97,g)),l=length(q)-Rc;s+=(exp(-pow(l/1.0,2.0))+0.8*exp(-pow((l+3.4)/0.75,2.0)))*b*(0.55+0.45*step(0.38,min_hat(vec2(g*70.0,i*5.0))))*mix(0.6,1.0,z.y);o=cong(o,vec4(giua,0.6)*exp(-pow((l+1.6)/4.5,2.0))*b*0.42*hien*(1.0-smoothstep(0.80,0.98,t))*cung_doi);}
	o=cong(o,vec4(mix(vec3(0.62,0.56,0.94),sang,0.55),0.92)*min(s,1.0)*0.95*smoothstep(0.08,0.24,t)*(1.0-smoothstep(0.82,0.99,t))*cung_doi);
	float v=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+6.0),z2=bam(i*4.1+2.0);float g=i*2.39996+t*2.8,rr=R*(0.35+0.78*z.x);vec2 c=p-vec2(cos(g),sin(g)*0.92)*rr,u=xoay(g+1.57)*c;v+=(1.0-smoothstep(0.5,1.1,length(u/vec2(1.8+4.6*z2.x,0.95))))*(0.4+0.6*z2.y);}o=cong(o,vec4(mau_ngoc,0.88)*min(v,1.0)*0.80*hien*(1.0-smoothstep(0.70,0.88,t))*vun_ngoc);float w=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.7+9.0),z2=bam(i*5.3+5.0);float g=i*2.39996;vec2 c=p-vec2(cos(g),sin(g))*R*0.9*z.x;w+=exp(-dot(c,c)/(3.0+22.0*z2.x*z2.x))*sin(fract(z2.y+t)*3.1416);}o=cong(o,vec4(sang,0.8)*min(w,1.0)*0.62*hien*(1.0-smoothstep(0.86,1.0,t))*vun_ngoc);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
