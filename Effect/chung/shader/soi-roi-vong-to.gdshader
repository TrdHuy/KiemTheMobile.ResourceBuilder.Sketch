shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chùm sợi tím rơi thẳng từ đốm sáng trên cao, nhiều vòng tơ mờ chồng nhau quanh người, bụi trắng rắc xuống.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 68.0; // Vòng rộng
uniform float cao : hint_range(60.0, 230.0, 1) = 190.0; // Cao
uniform float nua_chum : hint_range(10.0, 60.0, 1) = 30.0; // Nửa bề rộng chùm sợi
uniform float soi_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi rơi
uniform float vong_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tơ
uniform float bui_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi trắng
uniform float dom_dinh : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm trên đỉnh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.08, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.50, 0.18, 0.88); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 0.84, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float H=cao*0.5,tat=1.0-smoothstep(0.78,0.98,t);vec4 o=vec4(0.0);float f=0.0,g0=0.0;for(float i=0.0;i<19.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+5.0);float x=p.x-((i+z.x)/19.0*2.0-1.0)*nua_chum,y1=H*(0.35+0.60*z.y),e=exp(-x*x*(1.2+1.6*z2.x));f+=e*smoothstep(-H*1.02,-H*0.72,p.y)*(1.0-smoothstep(y1*0.3,y1,p.y))*(0.35+0.65*z2.y);}
	float ts=smoothstep(-0.02,0.12,t)*(1.0-smoothstep(0.46,0.80,t));o=vec4(mix(toi,giua,0.5+0.5*f),0.75)*min(f,1.0)*0.95*ts*soi_roi;o=cong(o,vec4(toi,0.5)*exp(-pow(p.x/nua_chum,2.0)*1.2)*smoothstep(-H,-H*0.4,p.y)*(1.0-smoothstep(H*0.2,H*0.9,p.y))*0.42*ts*soi_roi);
	float v=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+3.0),z2=bam(i*5.3+1.0);float cy=mix(-H*0.45,H*0.74,z.x),R=ban_kinh*(0.62+0.42*z.y)*(0.88+0.14*t);vec2 q=xoay((z2.x-0.5)*0.30)*(p-vec2((z2.y-0.5)*12.0,cy))/vec2(1.0,0.50+0.30*z2.x);float l=length(q)-R,b=atan(q.y,q.x);v+=(exp(-l*l/0.8)*0.85+exp(-pow(l/4.0,2.0))*0.14)*(0.20+0.80*smoothstep(-0.3,0.8,sin(b+t*5.0+z.x*6.0)));}
	o=cong(o,vec4(mix(toi*1.2,giua,0.55),0.7)*min(v,1.0)*0.66*smoothstep(0.08,0.30,t)*tat*vong_to);
	vec2 c=p+vec2(0.0,H*0.84);float l=length(c/vec2(1.3,1.0)),n=min_hat(c/2.4+t*6.0);o=cong(o,vec4(giua,0.6)*exp(-l*l/140.0)*0.75*tat*dom_dinh);o=cong(o,vec4(mix(giua,sang,0.65),0.92)*smoothstep(0.55,0.70,n+0.42*exp(-l*l/40.0)-0.12)*exp(-l*l/110.0)*1.2*tat*dom_dinh);float e=(length(c/vec2(1.35,1.0))-16.0)/1.2;o=cong(o,vec4(vec3(0.62,0.58,0.72),0.6)*(exp(-e*e)*0.5+0.22*step(e,0.0))*smoothstep(0.20,0.40,t)*tat*dom_dinh);
	float b=0.0;for(float i=0.0;i<70.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s=clamp((t-0.14-0.34*z2.x)/0.55,0.0,1.0);b+=dom(p-vec2((z.x-0.5)*nua_chum*(0.5+1.3*s),mix(-H*0.80,H*(0.05+0.62*z.y),s)),0.6+0.55*z2.y)*step(0.001,s)*(1.0-smoothstep(0.80,1.0,s));}o=cong(o,vec4(1.0,0.96,0.98,0.90)*min(b,1.0)*bui_trang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
