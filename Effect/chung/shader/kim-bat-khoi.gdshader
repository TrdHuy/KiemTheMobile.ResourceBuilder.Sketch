shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói sáng phồng lên, cỏ kim xanh bật tung từ một điểm, kim trắng nhọn và sao lóe, vòng đất nhạt loang ra; khói tan để lại kim vàng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 85.0, 1) = 50.0; // Khói rộng
uniform float dai_kim : hint_range(20.0, 120.0, 1) = 72.0; // Kim dài
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói
uniform float kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lóe
uniform float vong_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng đất

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.40, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.62, 0.92, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.86); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,22.0);float s=ra((t-0.10)/0.45),n=may(p/11.0+vec2(0.0,t*2.0)),n2=may(p/5.0);vec4 o=vec4(0.0);
	float R=ban_kinh*(0.34+0.76*s);vec2 q=p+vec2(0.0,mix(40.0,14.0,smoothstep(0.08,0.30,t)));float l=length(q)/R+(0.5-n)*0.85,tk=smoothstep(-0.04,0.06,t)*mix(0.45,1.0,smoothstep(0.10,0.26,t))*(1.0-smoothstep(0.60,0.80,t));
	vec2 d=p/vec2(1.0,0.60);float Rv=ban_kinh*(0.60+1.10*s),e=(length(d)-Rv)/3.2;o=vec4(mix(toi,vec3(0.06,0.42,0.10),0.6),0.6)*exp(-e*e)*0.62*vong_dat*smoothstep(0.14,0.28,t)*(1.0-smoothstep(0.50,0.74,t));
	o=cong(o,vec4(mix(toi,mix(giua,sang,0.35*smoothstep(0.62,0.80,n2)),smoothstep(0.32,0.66,n2*0.6+n*0.4)),0.86)*(1.0-smoothstep(0.45,1.0,l))*0.95*tk*khoi);
	// cỏ kim cong sát đất
	float c=0.0;for(float i=0.0;i<17.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x)/17.0*PI2,L=dai_kim*(0.34+0.46*z.y)*s;vec2 b=normalize(vec2(cos(g),sin(g)*0.60)),m=vec2(-b.y,b.x);float x=dot(p,b)/max(L,1.0),y=dot(p,m)-(z.x-0.5)*L*0.5*x*x;if(x>0.0&&x<1.0)c=max(c,1.0-smoothstep(0.0,2.6*(1.0-x)+0.25,abs(y)));}
	o=tren(vec4(mix(toi,giua,0.75),0.92)*c*kim*smoothstep(0.18,0.26,t)*mix(1.0,0.35,smoothstep(0.62,0.80,t))*(1.0-smoothstep(0.86,1.0,t)),o);
	// kim thẳng nhọn
	float k=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+6.0);float g=-3.30+(i+z.x*0.8)/11.0*3.60,L=dai_kim*(0.70+0.75*z.y)*s,u=dot(p,vec2(cos(g),sin(g))),w=abs(dot(p,vec2(-sin(g),cos(g)))),x=u/max(L,1.0);k=max(k,(1.0-smoothstep(0.0,1.7*(1.0-abs(x*2.0-1.0)*0.8)+0.15,w))*step(0.0,x)*step(x,1.0));}
	float cu=smoothstep(0.58,0.74,t);o=tren(vec4(mix(sang,mix(giua,vec3(0.86,0.62,0.12),0.7),cu),0.94)*k*kim*smoothstep(0.18,0.26,t)*mix(1.0,0.72,cu)*(1.0-smoothstep(0.88,1.0,t)),o);
	float w=0.0,g0=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+2.0),z2=bam(i*4.3+7.0);float g=z.x*PI2;vec2 u=p+vec2(0.0,18.0)-vec2(cos(g),sin(g)*0.9)*ban_kinh*(0.35+0.75*z.y)*(0.55+0.55*s),b=abs(u);float a=smoothstep(0.12+0.10*z2.x,0.20+0.10*z2.x,t)*(1.0-smoothstep(0.48+0.22*z2.y,0.62+0.22*z2.y,t));w+=(dom(u,1.2+1.4*z2.x)+0.5*(exp(-b.x*1.1-b.y*0.36)+exp(-b.y*1.1-b.x*0.36)))*a;g0+=exp(-dot(u,u)/26.0)*a;}
	o=cong(o,vec4(sang,0.6)*min(g0,1.0)*0.42*sao);o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.95)*min(w,1.0)*sao);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
