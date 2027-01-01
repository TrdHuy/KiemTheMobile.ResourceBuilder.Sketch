shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lõi sáng nhiều tia dài trong lưới tơ tím lam, lông vũ mảnh xoáy quanh rìa nở ra, hai vòng chấm vàng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 86.0; // Bán kính
uniform float so_long : hint_range(16.0, 70.0, 1) = 42.0; // Số lông
uniform float long_vu : hint_range(0.0, 2.0, 0.01) = 1.0; // Lông rìa
uniform float luoi_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưới tơ
uniform float tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia giữa
uniform float vong_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng chấm vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.18, 0.08, 0.84); // Màu đậm
uniform vec3 giua : source_color = vec3(0.76, 0.20, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),s=ra((t-0.06)/0.60),R=ban_kinh*(0.66+0.36*s),y=r/R,hien=smoothstep(0.05,0.16,t),tat=1.0-smoothstep(0.62,0.96,t);vec4 o=vec4(0.0);
	o=vec4(toi,0.70)*exp(-y*y*2.4)*0.24*hien*tat;
	// lưới tơ: mạng gân của nhiễu uốn xoáy
	vec2 q=xoay(-y*1.2-t*0.8)*p;float n=may(q/12.0+3.0),n2=may(q/6.5+vec2(t*2.0,9.0)),w=exp(-pow(abs(n-0.5)/0.045,1.4))+0.8*exp(-pow(abs(n2-0.5)/0.07,1.4));o=cong(o,vec4(mix(toi*1.3,giua,smoothstep(0.85,0.10,y)),0.80)*min(w,1.0)*(1.0-smoothstep(0.45,0.92,y))*0.78*hien*tat*luoi_to);
	// lông rìa cong
	float f=0.0;for(float j=0.0;j<2.0;j+=1.0){float g=PI2/so_long,u=a-1.15*y*y+t*1.8+j*g*0.5,b=(mod(u,g)-g*0.5),id=mod(floor(u/g),so_long),z=o_bam(vec2(id+20.0,j+3.0)),e=b*r/(0.75+0.8*(1.0-y));f+=exp(-e*e)*smoothstep(0.40,0.62,y)*(1.0-smoothstep(0.66+0.30*z,0.80+0.32*z,y))*(0.45+0.55*z);}o=cong(o,vec4(mix(toi*1.2,giua,0.65),0.82)*min(f,1.0)*0.86*hien*tat*long_vu);
	// tia dài
	float k=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float g=(i+z.x*0.7)/9.0*PI2-t*1.1,L=R*(0.42+0.55*z.y)*mix(1.12,0.55,smoothstep(0.2,0.8,t)),u=dot(p,vec2(cos(g),sin(g))),v=abs(dot(p,vec2(-sin(g),cos(g))));k=max(k,exp(-pow(v/(2.3*(1.0-u/L)+0.25),2.0))*step(0.0,u)*step(u,L)*(1.0-0.65*u/L));}o=cong(o,vec4(giua,0.7)*exp(-r*r/(R*R*0.055))*0.95*hien*tat*tia);o=cong(o,vec4(mix(giua,sang,0.85),0.93)*min(k+exp(-r*r/(R*R*0.008)),1.0)*hien*(1.0-smoothstep(0.55,0.92,t))*tia);
	float v=0.0;for(float i=0.0;i<2.0;i+=1.0){float Rv=ban_kinh*mix(0.16,i<1.0?0.92:0.52,ra(t/0.55)),N=i<1.0?70.0:46.0,u=abs(fract((a/PI2+0.5)*N+t*2.0)-0.5);v+=exp(-pow((r-Rv)/0.75,2.0))*smoothstep(0.40,0.22,u)*(i<1.0?1.0:0.6);}o=cong(o,vec4(1.0,0.86,0.50,0.85)*min(v,1.0)*0.82*smoothstep(-0.02,0.05,t)*(1.0-smoothstep(0.50,0.66,t))*vong_vang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
