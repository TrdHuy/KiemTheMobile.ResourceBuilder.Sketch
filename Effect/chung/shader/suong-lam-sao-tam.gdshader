shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quầng lam bầu dục có lõi sáng, sương loang ra quanh, một vòng mờ nở chậm, ngôi sao trắng xoay nhẹ ở tâm rồi thu về quầng lam đậm.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 120.0, 1) = 88.0; // Quầng rộng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.68; // Độ nghiêng
uniform float quang_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng lam
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương
uniform float vong_no : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng nở
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao tâm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.12, 0.80); // Màu đậm
uniform vec3 giua : source_color = vec3(0.18, 0.36, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.96, 1.0); // Màu sáng
uniform vec3 mau_suong : source_color = vec3(0.42, 0.54, 0.84); // Màu sương
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),R=ban_kinh,y=r/R,n=may(p/12.0+vec2(t,2.0)),n2=min_hat(p/3.2+7.0),s=sin(clamp(t,0.0,1.0)*3.1416),c=smoothstep(0.78,1.0,t);vec4 o=vec4(0.0);
	o=vec4(mix(mau_suong*0.72,mau_suong,n2),0.46)*(1.0-smoothstep(0.45,1.0,y+(n-0.5)*0.75))*(0.35+0.75*n)*0.50*smoothstep(0.10,0.34,t)*(1.0-smoothstep(0.66,0.90,t))*suong;
	o=cong(o,vec4(mix(toi,giua,0.30+0.70*exp(-y*y*9.0)),0.70)*exp(-y*y*mix(4.4,3.4,c))*mix(0.86,0.62,s)*quang_lam);
	float Rv=R*mix(0.10,0.66,ra(t/0.95)*0.98),l=r/Rv;o=cong(o,vec4(mau_suong,0.42)*(1.0-smoothstep(0.97,1.01,l))*(0.07+0.24*pow(min(l,1.0),4.0))*smoothstep(0.08,0.20,t)*(1.0-smoothstep(0.74,0.94,t))*vong_no);
	float a=atan(p.y,p.x),k=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x*0.7)/9.0*PI2+t*0.6,L=R*(0.16+0.42*z.y*z.y)*s;vec2 u=vec2(cos(g),sin(g)*0.85);float x=dot(p,u),w=abs(dot(p,vec2(-u.y,u.x)));k=max(k,(1.0-smoothstep(0.0,1.6*(1.0-x/max(L,1.0))+0.25,w))*step(0.0,x)*step(x,L));}o=cong(o,vec4(mix(giua,sang,0.5),0.9)*exp(-y*y*mix(34.0,46.0,s))*1.1*quang_lam);o=cong(o,vec4(sang,0.96)*min(k+exp(-r*r/18.0)*s,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
