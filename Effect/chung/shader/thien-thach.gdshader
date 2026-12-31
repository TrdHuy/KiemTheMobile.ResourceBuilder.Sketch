shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thiên thạch rơi: đầu là khối lửa sần cháy rực viền sẫm, đuôi là các cụm khói lửa nguội dần phía trên. Lặp được.
group_uniforms Hinh;
uniform float dau : hint_range(6.0, 40.0, 0.5) = 17.0; // Cỡ đầu
uniform float dai_duoi : hint_range(40.0, 230.0, 1) = 168.0; // Đuôi dài
uniform float duoi_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi khói
uniform float nong : hint_range(0.0, 2.0, 0.01) = 1.0; // Độ nóng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.13, 0.02); // Màu than
uniform vec3 giua : source_color = vec3(1.0, 0.52, 0.08); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.92, 0.42); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.27, 0.22, 0.17); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,dai_duoi*0.40);float n2=mix(min_hat(p/2.3+vec2(0.0,t*18.0)),min_hat(p/2.3+vec2(0.0,(t-1.0)*18.0)),t),n=mix(may(p/8.0+vec2(0.0,t*6.0)),may(p/8.0+vec2(0.0,(t-1.0)*6.0)),t);vec4 o=vec4(0.0);
	// các cụm khói trôi lên, càng cao càng nguội
	for(float i=9.0;i>=0.0;i-=1.0){float k=(i+t)/10.0;vec2 z=bam(i*0.0+floor(mod(i,5.0))*3.1+hat_giong+7.0);vec2 c=vec2(sin(k*13.0)*dau*0.34,-dai_duoi*pow(k,0.92)*0.95-dau*0.3),q=p-c;float co=dau*mix(0.95,0.72,k),e=length(q/vec2(1.0,1.15))/co+(0.5-n)*1.25+(0.5-n2)*0.45,m=(1.0-smoothstep(0.62,0.98,e))*(1.0-smoothstep(0.72,1.0,k))*smoothstep(0.0,0.08,k),h=clamp((1.0-k*1.55)*nong+(n2-0.5)*0.9+(n-0.5)*0.7,0.0,1.0);
		vec3 cc=mix(mix(mau_khoi,toi,smoothstep(0.0,0.30,h)),mix(giua,sang,smoothstep(0.72,1.0,h)),smoothstep(0.26,0.68,h));o=tren(vec4(cc,1.0)*m*mix(0.90,0.42,k)*duoi_khoi,o);}
	vec2 q=p/vec2(1.0,1.18);float r=length(q)/dau+(0.5-n2)*0.26,m=1.0-smoothstep(0.90,1.02,r),h=smoothstep(0.20,0.78,n2*0.7+n*0.3+0.26*(1.0-r)+0.10*(nong-1.0));vec3 c=mix(mix(toi,giua,smoothstep(0.0,0.5,h)),sang,smoothstep(0.55,0.95,h));o=tren(vec4(mix(c,toi*0.35,smoothstep(0.76,0.98,r)*0.8),1.0)*m*0.96,o);
	o=cong(o,vec4(giua,0.4)*exp(-max(length(q)-dau,0.0)/5.0)*(1.0-m)*0.36);COLOR=cuoi(o)*COLOR.a;
}
