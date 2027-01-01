shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sao băng trắng tím đuôi dài nhiều sợi, các vạch sáng dựng ngang đuôi chớp lên xuống theo nhịp. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(20.0, 124.0, 1) = 122.0; // Mũi cách tâm
uniform float dai_duoi : hint_range(60.0, 242.0, 1) = 222.0; // Đuôi dài
uniform float than_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân sao
uniform float soi_duoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi đuôi
uniform float vach_nhip : hint_range(0.0, 2.0, 0.01) = 1.0; // Vạch nhịp

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.34, 0.30, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.68, 0.62, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float n=min_hat(vec2(x/3.0,y/0.9));for(float i=0.0;i<5.0;i+=1.0){float yy=(i-2.0)*2.5,L=dai_duoi*(0.60-0.10*abs(i-2.0));o=cong(o,vec4(mix(toi,giua,0.75),0.80)*exp(-pow((y-yy)/(i==2.0?1.0:0.7),2.0))*smoothstep(-L,-L*0.30,x)*(1.0-smoothstep(-26.0,-8.0,x))*(0.62+0.5*n)*soi_duoi);}
	float u=clamp(-x/84.0,0.0,1.0),w=3.9*sqrt(min(u*7.0,1.0))*(1.0-0.62*u);o=cong(o,vec4(giua,0.7)*exp(-pow(y/(w*1.6+1.0),2.0))*(1.0-smoothstep(0.6,1.0,u))*step(x,2.0)*0.62*than_sao);o=tren(vec4(sang,0.97)*(1.0-smoothstep(w*0.6,w+0.6,abs(y)+(n-0.5)*0.8))*(1.0-smoothstep(0.55,1.0,u))*step(x,0.0)*than_sao,o);
	// vạch dựng: vị trí cố định, đoạn sáng trượt dọc vạch
	float f=0.0,q=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float x0=-dai_duoi*(0.14+0.15*i-0.035*z.x),s=sin(t*PI2+i*2.1),H=23.0+6.0*z.y,l=(x-x0)/(1.4+1.0*z.x);f+=exp(-l*l)*(1.0-smoothstep(0.75,1.0,abs(y)/H))*(0.26+0.74*exp(-pow((y-s*H*0.72)/(H*0.52),2.0)));q+=exp(-pow((x-x0)/4.5,2.0))*(1.0-smoothstep(0.6,1.1,abs(y)/H));}o=cong(o,vec4(toi,0.6)*min(q,1.0)*0.34*vach_nhip);o=cong(o,vec4(mix(giua,sang,0.30*f),0.92)*min(f,1.0)*0.95*vach_nhip);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
