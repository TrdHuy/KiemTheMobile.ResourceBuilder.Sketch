shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi băng ngọc bay như nét bút, đầu trắng tua mảnh, hai bên tơ lượn và bụi sáng, hào quang lam kéo dài. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(20.0, 122.0, 1) = 110.0; // Mũi cách tâm
uniform float dai_duoi : hint_range(60.0, 236.0, 1) = 206.0; // Đuôi dài
uniform float dau_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đầu băng
uniform float to_luon : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lượn
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.26, 0.48); // Màu đậm
uniform vec3 giua : source_color = vec3(0.14, 0.64, 0.88); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float u=clamp(-x/dai_duoi,0.0,1.0),ve=step(x,3.0)*(1.0-smoothstep(0.55,1.0,u)),W=9.5*sqrt(min(max(-x+2.0,0.0)/16.0,1.0))*(1.0-0.55*u);o=vec4(mix(toi,giua,0.55*(1.0-u)),0.80)*exp(-pow(y/(W+1.5),2.0))*(1.0-smoothstep(0.10,1.0,u))*smoothstep(5.0,-4.0,x)*0.90*hao_quang;
	float f=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float A=(i-3.0)*2.1*sin(min(u*2.6,1.0)*3.1416)*(0.6+0.4*sin(t*PI2+i*1.7)),yy=A+0.7*sin(x*0.10+t*PI2+i),L=dai_duoi*(0.36+0.30*z.x);f+=exp(-pow((y-yy)/0.65,2.0))*(1.0-smoothstep(0.4,1.0,-x/L))*step(x,-4.0)*(0.45+0.55*z.y);}o=cong(o,vec4(mix(giua,sang,0.55),0.90)*min(f,1.0)*0.92*to_luon);
	// đầu băng: chùm lông nhọn phía trước
	float d=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+4.0);float g=(i-4.0)*0.085,x0=-3.0*abs(i-4.0)*0.9,L=22.0+15.0*z.x;vec2 q=xoay(-g)*vec2(x-x0,y);float xx=-q.x/L;d=max(d,(1.0-smoothstep(0.3,1.0,abs(q.y)/(2.0*sin(clamp(xx,0.0,1.0)*3.1416)+0.15)))*step(0.0,xx)*step(xx,1.0)*(0.65+0.35*z.y));}o=cong(o,vec4(giua,0.8)*exp(-(pow((x+14.0)/16.0,2.0)+y*y/34.0))*0.72*dau_bang);o=tren(vec4(mix(giua,sang,0.86),0.95)*d*dau_bang,o);
	float s=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+7.0),z2=bam(i*4.1+4.0);float q=fract(z.x+t),xx=-10.0-q*dai_duoi*0.52;s+=dom(vec2(x-xx,y-(z.y-0.5)*15.0*(0.5+0.6*sin(q*3.1416))),0.55+0.5*z2.x)*sin(q*3.1416);}o=cong(o,vec4(sang,0.95)*min(s,1.0)*bui);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
