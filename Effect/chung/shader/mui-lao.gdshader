shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi lao khí bay thẳng: đầu nhọn vàng rực, thân đỏ cam xù về sau, các sợi sáng dọc thân. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(30.0, 130.0, 1) = 116.0; // Mũi cách tâm
uniform float dai_lao : hint_range(40.0, 230.0, 1) = 176.0; // Lao dài
uniform float day_lao : hint_range(4.0, 40.0, 0.5) = 17.0; // Nửa bề dày
uniform float than_xu : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân xù
uniform float soi_doc : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi dọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.80, 0.20, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.46, 0.26); // Màu thân
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.12); // Màu mũi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float k=length(b),s=-dot(p,v)/k,w=dot(p,m),x=s/dai_lao;vec4 o=vec4(0.0);
	float n=mix(may(vec2(s/15.0-t*4.0,w/2.6)),may(vec2(s/15.0-(t-1.0)*4.0,w/2.6)),t),c=day_lao*pow(clamp(x/0.62,0.0,1.0),0.75)*(1.0-0.35*smoothstep(0.62,1.0,x));
	float e=abs(w)/max(c,0.4)+(0.5-n)*1.5*smoothstep(0.30,0.80,x),a=(1.0-smoothstep(0.72,1.08,e))*step(0.0,x)*(1.0-smoothstep(0.55,1.0,x+(0.5-n)*0.5));
	o=vec4(mix(toi,giua,smoothstep(0.35,0.70,n)),0.78)*a*mix(0.55,0.95,exp(-pow((x-0.52)/0.18,2.0)))*than_xu*0.92;
	float d=day_lao*0.30*(x<0.26?pow(clamp(x/0.20,0.0,1.0),0.7):1.0-smoothstep(0.26,0.40,x)*0.88),l=(1.0-smoothstep(d-0.5,d+0.8,abs(w)))*step(0.0,x)*(1.0-smoothstep(0.62,0.86,x));o=tren(vec4(mix(sang,vec3(1.0,1.0,0.72),(1.0-smoothstep(0.0,d+0.1,abs(w)))*0.5),0.94)*l*mix(1.0,0.62,smoothstep(0.4,0.8,x)),o);
	float nu=exp(-pow(length(vec2((x-0.36-0.07*sin(t*PI2))*dai_lao/4.6,w/3.6)),2.0)*1.4);o=cong(o,vec4(sang,0.8)*nu*0.9);
	float f=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float y=w-(z.x-0.5)*day_lao*1.25*smoothstep(0.1,0.6,x),u=fract(x*1.6-t+z.y);f+=exp(-y*y*2.4)*smoothstep(0.28,0.45,x)*(1.0-smoothstep(0.80,1.0,x))*sin(u*3.1416);}
	o=cong(o,vec4(mix(giua,sang,0.62),0.7)*min(f*soi_doc,1.0)*0.72);o=cong(o,vec4(giua,0.35)*exp(-abs(w)/(day_lao*0.42))*smoothstep(0.0,0.2,x)*(1.0-smoothstep(0.4,0.8,x))*0.32);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
