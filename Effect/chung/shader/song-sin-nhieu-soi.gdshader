shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sóng hình sin nhiều sợi lam cuộn tới, biên độ lớn dần về đầu, đoạn giữa đặc sáng, đuôi mảnh. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 60.0, 1) = 38.0; // Đầu sóng cách tâm
uniform float dai_song : hint_range(50.0, 124.0, 1) = 110.0; // Sóng dài
uniform float bien_do : hint_range(10.0, 60.0, 1) = 40.0; // Biên độ
uniform float so_nhip : hint_range(2.0, 9.0, 0.1) = 5.2; // Số nhịp
uniform float soi_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi sóng
uniform float hao_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.18, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.52, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.96, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float u=clamp((x+dai_song)/dai_song,0.0,1.0),trong_=step(-dai_song,x)*(1.0-smoothstep(-1.5,1.0,x)),f=0.0,q=0.0;
	for(float i=0.0;i<4.0;i+=1.0){float th=sin(t*PI2+i*1.57),ph=u*so_nhip*PI2*(1.0+0.05*th)-i*0.44*(0.6+0.4*th)+0.4*sin(t*PI2),A=bien_do*(0.24+0.76*u)*(1.0-0.09*i),yy=A*sin(ph),dc=A*cos(ph)*so_nhip*PI2/dai_song,l=abs(y-yy)/sqrt(1.0+dc*dc),dm=exp(-pow((u-0.60-0.05*th)/0.22,2.0)),w=0.75+0.45*dm;f+=exp(-l*l/(w*w))*(0.30+0.85*dm)*(i<1.0?1.0:0.72);q+=exp(-l*l/20.0-pow(max(abs(y)-A,0.0)/4.0,2.0))*(0.12+0.70*dm);}
	o=vec4(mix(toi,giua,0.35),0.80)*min(q,1.0)*0.85*trong_*smoothstep(0.0,0.10,u)*hao_song;o=cong(o,vec4(mix(giua,sang,smoothstep(0.7,2.2,f)),0.95)*min(f,1.0)*trong_*smoothstep(0.0,0.08,u)*soi_song);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
