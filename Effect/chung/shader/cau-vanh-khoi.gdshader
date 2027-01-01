shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu trong có vành nghiêng như hành tinh, mây tím loang quanh, bụi sao trong cầu văng ra thành sao trắng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 60.0, 1) = 38.0; // Bán kính cầu
uniform float may_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây tím
uniform float vo_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ cầu và vành
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.08, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.56, 0.26, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.92, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float s=ra(t/0.6),R=ban_kinh*(0.72+0.36*s),r=length(p),y=r/R,hien=smoothstep(-0.04,0.06,t);vec4 o=vec4(0.0);vec2 w=p+(vec2(may(p/16.0+7.0),may(p/16.0+41.0))-0.5)*34.0;float n=may(w/13.0+vec2(t,0.0)),e=length(w)/(ban_kinh*(1.35+1.75*s));
	o=vec4(mix(toi*0.8,giua,smoothstep(0.30,0.70,n)),0.72)*(1.0-smoothstep(0.35,1.0,e))*(0.45+0.65*n)*mix(1.15,0.70,smoothstep(0.1,0.5,t))*hien*(1.0-smoothstep(0.46,0.80,t))*may_khi;o=cong(o,vec4(giua,0.7)*exp(-y*y*0.9)*0.44*hien*(1.0-smoothstep(0.22,0.52,t))*may_khi);
	float tc=hien*(1.0-smoothstep(0.38,0.60,t)),v=exp(-pow((r-R)/1.0,2.0));o=cong(o,vec4(mix(giua,sang,0.55),0.7)*((1.0-smoothstep(0.98,1.01,y))*(0.18+0.34*y*y)+v*0.72)*tc*vo_cau);vec2 q=xoay(0.52)*p/vec2(1.0,0.42);float l=length(q),Rv=R*mix(0.98,1.95,smoothstep(0.0,0.42,t)),ev=(l-Rv)/1.2;o=cong(o,vec4(mix(giua,sang,0.50),0.7)*((1.0-smoothstep(0.97,1.0,l/Rv))*0.26*smoothstep(0.35,1.0,l/Rv)+exp(-ev*ev)*0.80)*tc*vo_cau);
	float bz=smoothstep(0.80,0.90,min_hat(p/1.3))*exp(-pow(y/0.80,4.0))*smoothstep(0.04,0.16,t)*(1.0-smoothstep(0.46,0.62,t));o=cong(o,vec4(sang,0.9)*bz*0.85*sao);
	float f=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996,u=ban_kinh*(0.20+2.45*sqrt(z.y)*ra((t-0.08)/0.62));vec2 c=p-vec2(cos(g),sin(g)*0.88)*u-vec2(0.0,16.0*t*t);f+=sao4(c,0.5+0.4*z2.x,1.0+2.6*z2.y*z2.y)*smoothstep(0.10,0.26,t)*(1.0-smoothstep(0.48+0.44*z2.x,0.60+0.40*z2.x,t));}o=cong(o,vec4(vec3(1.0),0.94)*min(f,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
