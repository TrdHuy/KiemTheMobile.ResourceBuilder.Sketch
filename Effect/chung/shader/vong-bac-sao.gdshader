shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhiều cung bạc lồng nhau xoay quanh bầu xanh trong suốt, sao trắng và đốm sáng bay từ trong ra ngoài.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 72.0; // Bán kính bầu
uniform float so_cung : hint_range(4.0, 20.0, 1) = 13.0; // Số cung bạc
uniform float cung_bac : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung bạc
uniform float bau_xanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Bầu xanh
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao và đốm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.26, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.40, 0.56, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.95, 1.0, 0.86); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float s=ra(t/0.6),tat=1.0-smoothstep(0.62,0.84,t),hien=smoothstep(0.06,0.18,t);vec4 o=vec4(0.0);
	vec2 q=p/vec2(1.0,0.72);float R=ban_kinh*(0.98+0.30*s),r=length(q),a=atan(q.y,q.x),v=exp(-pow((r-R)/1.0,2.0)),m=smoothstep(0.60,0.98,r/R)*(1.0-smoothstep(0.98,1.01,r/R)),k=0.35+0.65*smoothstep(-0.3,0.8,sin(a*2.0+t*3.0+0.6)),n=min_hat(vec2(p.x,p.y*2.0)/1.5);
	o=vec4(mix(toi,giua,smoothstep(0.80,1.0,r/R)),0.74)*m*k*(0.72+0.4*n)*0.86*bau_xanh*hien*tat;o=cong(o,vec4(mix(giua,sang,0.75),0.85)*v*(0.25+0.75*k)*0.86*hien*(1.0-smoothstep(0.70,0.92,t)));
	// cung bạc
	float f=0.0;for(float i=0.0;i<so_cung;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float h=i/so_cung,b=mod(a-t*6.5-floor(mod(i,3.0))*0.35-h*0.5,PI2)/PI2;vec2 c=p-vec2(5.0*sin(h*9.0+t*4.0),8.0*h-3.0);float l=length(c/vec2(1.0,0.72))-R*(0.60+0.36*h),x=smoothstep(0.02,0.40,b)*(1.0-smoothstep(0.60,0.86,b));f+=exp(-pow(l/(0.55+1.3*x*z.x),2.0))*x*(0.45+0.55*z.y);}
	o=cong(o,vec4(mix(vec3(0.70,0.80,0.52),sang,min(f,1.0)),0.90)*min(f,1.0)*0.94*cung_bac*hien*(1.0-smoothstep(0.56,0.76,t)));
	// đốm tròn mềm và sao bốn cánh
	float g=0.0,w=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float ag=i*2.39996,u=0.18+1.30*sqrt(z.y)*ra(t*0.85+0.05);vec2 c=p-vec2(cos(ag),sin(ag)*0.74)*ban_kinh*u,b=abs(c);float co=1.1+2.3*z2.x*z2.x,nh=0.5+0.5*sin(t*11.0+i*1.9);if(mod(i,5.0)<1.0)w+=(dom(c,1.2)+exp(-b.x*1.2-b.y*0.20)+exp(-b.y*1.2-b.x*0.20))*(0.35+0.65*nh);else g+=exp(-dot(c,c)/(co*co))*smoothstep(0.06,0.16,t)*(1.0-smoothstep(0.55+0.30*z2.y,0.70+0.30*z2.y,t));}
	o=cong(o,vec4(vec3(0.94,1.0,0.94),0.92)*min(g,1.0)*0.92*sao);o=cong(o,vec4(1.0,1.0,1.0,0.95)*min(w,1.0)*sao*smoothstep(-0.03,0.05,t)*(1.0-smoothstep(0.86,1.0,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
