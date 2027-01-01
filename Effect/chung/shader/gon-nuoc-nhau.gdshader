shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mặt nước tím gợn nhăn, nhiều vành sóng mép gãy lan ra nối nhau, sao xanh lóe trên mép sóng. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 62.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float vanh_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành sóng
uniform float mat_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Mặt nước nhăn
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao xanh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.30, 0.10, 0.42); // Màu đậm
uniform vec3 giua : source_color = vec3(0.70, 0.26, 0.78); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 0.84, 1.0); // Màu sáng
uniform vec3 mau_sao : source_color = vec3(0.34, 0.52, 1.0); // Màu sao
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float n=may(d/10.0+50.0),n2=min_hat(d/4.0+20.0),r=length(d)+(n-0.5)*14.0+(n2-0.5)*4.5,k=0.5-0.5*cos(t*PI2),a=atan(d.y,d.x);vec4 o=vec4(0.0);float R=ban_kinh;
	o=vec4(toi,0.62)*(1.0-smoothstep(0.80,1.0,r/R))*mix(0.35,0.78,k)*mat_nuoc;float g1=min_hat(d/vec2(3.4)+vec2(t*4.0,0.0)),g2=min_hat(d/vec2(3.4)+vec2((t-1.0)*4.0,0.0)),h=mix(g1,g2,t),nh=exp(-pow(abs(h-0.5)/0.09,1.5));o=cong(o,vec4(mix(giua,vec3(0.96,0.34,0.56),smoothstep(0.55,0.75,n)*0.6),0.8)*nh*(1.0-smoothstep(0.62,0.92,r/R))*mix(0.10,0.80,k)*mat_nuoc);
	float f=0.0,q=0.0;for(float i=0.0;i<5.0;i+=1.0){float x=fract((i+t)/5.0),Rr=R*mix(0.06,1.0,pow(x,0.80)),l=(r-Rr)/(0.8+1.5*x*n2*2.0),m=smoothstep(0.0,0.10,x)*(1.0-smoothstep(0.84,1.0,x)),s=0.42+0.58*smoothstep(-0.5,0.7,sin(a+(i+t)*1.9));f+=exp(-l*l)*m*s;q+=exp(-pow((r-Rr+4.0)/4.0,2.0))*m*s;}
	o=cong(o,vec4(giua,0.6)*min(q,1.0)*0.46*vanh_song);o=cong(o,vec4(mix(giua,sang,0.62),0.88)*min(f,1.0)*0.74*vanh_song);
	float w=0.0,wq=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=i*0.785+z.x*0.5+0.4,x=fract(t+z.y),s=sin(x*3.1416);vec2 c=p-vec2(cos(g),sin(g)*nghieng)*R*(0.60+0.34*x);w+=sao4(c,1.4,5.0)*s*s;wq+=exp(-dot(c,c)/40.0)*s*s;}o=cong(o,vec4(mau_sao,0.75)*min(wq,1.0)*0.80*sao);o=cong(o,vec4(mix(mau_sao,vec3(1.0),0.75),0.95)*min(w,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
