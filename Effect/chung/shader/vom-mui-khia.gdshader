shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòm khí tím lam khía múi như quả bầu, vệt sáng trườn từ chân lên đỉnh dọc các múi, sao chữ thập lấp lánh. Lặp được.
group_uniforms Hinh;
uniform float rong_vom : hint_range(30.0, 90.0, 1) = 51.0; // Vòm rộng
uniform float cao_vom : hint_range(30.0, 92.0, 1) = 64.0; // Vòm cao
uniform float vo_vom : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ vòm
uniform float mui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Múi sáng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao chữ thập

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.50, 0.90); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.94); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.38, 0.76, 0.76); // Màu vệt trên đỉnh
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(rong_vom,cao_vom);float r=length(d),k=0.5-0.5*cos(t*PI2);vec4 o=vec4(0.0);float vo=(1.0-smoothstep(0.96,1.02,r));o=vec4(toi*1.1,0.70)*vo*(0.12+0.88*smoothstep(0.62,1.0,r))*(0.24+0.66*k)*vo_vom;o=cong(o,vec4(mix(toi,giua,0.4),0.8)*exp(-pow((r-0.975)*rong_vom/1.6,2.0))*(0.14+0.62*k)*vo_vom);
	// múi: kinh tuyến tụ ở đỉnh (0,-0.92)
	float y=clamp((d.y+0.94)/1.88,0.0,1.0),be=sqrt(max(1.0-pow(min(y*2.0-1.0,0.0)+0.55*max(y*2.0-1.0,0.0),2.0),0.02)),x=d.x/max(be,0.05),g=asin(clamp(x,-1.0,1.0))/3.1416*9.0,f=abs(fract(g)-0.5)*2.0,mu=1.0-smoothstep(0.18,0.72,f),day_=pow(max(1.0-abs(x),0.0),0.35);
	float dau=1.25-1.5*t,vt=exp(-pow((y-dau)/0.34,2.0))+exp(-pow((y-dau-1.5)/0.34,2.0))+exp(-pow((y-dau+1.5)/0.34,2.0));vec3 c=mix(mau_ngoc,giua,smoothstep(0.10,0.55,y));o=cong(o,vec4(c,0.88)*mu*vt*vo*day_*smoothstep(0.0,0.05,y)*0.95*mui_sang);o=cong(o,vec4(mix(c,sang,0.5),0.7)*exp(-f*f*22.0)*vt*vo*0.42*mui_sang);
	float s=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float q=fract(z2.x+t),nh=sin(q*3.1416);vec2 u=p-vec2((z.x-0.5)*rong_vom*1.05,mix(-0.82,0.55,z.y)*cao_vom+8.0*q);s+=(exp(-dot(u,u)/0.9)+exp(-abs(u.y)*1.9-abs(u.x)/(1.0+4.6*z2.y))+exp(-abs(u.x)*1.9-abs(u.y)/(1.0+3.6*z2.y)))*nh;}o=cong(o,vec4(sang,0.96)*min(s,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
