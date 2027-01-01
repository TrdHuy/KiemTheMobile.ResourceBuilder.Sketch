shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mây lam tung hạt quanh các dải vòng ngọc lồng nhau, sao chéo trắng rạch ngang, bụi vàng li ti, bánh xe sao lóe trên đỉnh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 74.0; // Vòng rộng
uniform float may_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây lam
uniform float dai_vong : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải vòng
uniform float sao_cheo : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao chéo
uniform float bui_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.08, 0.84); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.42, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.98, 1.0); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.28, 0.72, 0.70); // Màu dải vòng
uniform vec3 mau_hong : source_color = vec3(0.52, 0.18, 0.54); // Màu lúc đầu
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.06,0.22,t),tat=1.0-smoothstep(0.72,0.95,t),r=length(p/vec2(1.12,1.0)),n=may(p/13.0+vec2(t*0.6,2.0)),h=min_hat(p/1.4),k=smoothstep(0.10,0.34,t)*(1.0-smoothstep(0.56,0.72,t));vec4 o=vec4(0.0);
	float m=1.0-smoothstep(0.42,1.0,r/(ban_kinh*1.28)+(0.5-n)*1.15);o=vec4(mix(toi,giua,k),0.82)*m*(0.30+0.85*smoothstep(0.22,0.80,n))*(0.62+0.6*h)*0.90*hien*tat*may_lam;float g0=0.0;for(float i=0.0;i<60.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996;g0+=dom(p-vec2(cos(g)*1.12,sin(g))*ban_kinh*(0.55+0.78*z.x)*mix(0.8,1.0,t),0.7+1.4*z2.x*z2.x);}o=cong(o,vec4(mix(toi,giua,k),0.88)*min(g0,1.0)*0.85*hien*tat*may_lam);
	// dải vòng như vành ruy băng dẹt, nửa trước sáng hơn
	for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+7.0);float R=ban_kinh*(i<2.0?0.80-0.16*i:0.52-0.11*(i-2.0)),yc=(i<2.0?-10.0+8.0*i:24.0+7.0*(i-2.0));vec2 q=xoay((z.x-0.5)*0.42+0.12*sin(t*4.0+i))*(p-vec2((z.y-0.5)*7.0,yc))/vec2(1.0,0.56);float l=length(q)-R,g=atan(q.y,q.x),w=R*0.15*(0.55+0.45*sin(g+i+t*5.0)),dv=(1.0-smoothstep(w*0.65,w+0.8,abs(l)))*(0.42+0.58*smoothstep(-0.8,0.9,sin(g+0.4)))*(0.50+0.50*smoothstep(-0.9,0.4,sin(g*1.0-t*6.0-i*2.0))),mp=exp(-pow((abs(l)-w)/0.8,2.0));
		vec3 c=mix(mau_hong,mix(mau_ngoc,vec3(0.66,0.70,0.62),(i>2.0?1.0:0.35)*smoothstep(0.5,0.75,t)),smoothstep(0.02,0.24,t));o=cong(o,vec4(c,0.66)*(dv*0.62+mp*0.26*smoothstep(-0.6,0.5,sin(g-t*6.0-i*2.0)))*smoothstep(-0.05,0.10,t)*tat*dai_vong);}
	float b=0.0;for(float i=0.0;i<150.0;i+=1.0){vec2 z=bam(i*2.1+hat_giong+13.0),z2=bam(i*3.7+6.0);float g=i*2.39996;b+=dom(p-vec2(cos(g),sin(g))*ban_kinh*1.05*sqrt(z.x)+vec2(-10.0*t,14.0*t*z2.y),0.62+0.35*z2.x)*step(0.35,fract(z2.x*7.0+t*3.0));}o=cong(o,vec4(0.86,0.84,0.62,0.92)*min(b,1.0)*k*bui_vang);
	float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+2.0),z2=bam(i*4.7+9.0);float cu=floor(i/6.0),pha=fract(z2.y+t*1.6);vec2 c=vec2(cos(cu*2.3+0.9),sin(cu*2.3+0.9)*0.8)*ban_kinh*0.52+(z-0.5)*vec2(48.0,34.0);s+=sao4(xoay(0.72)*(p-c),0.9,3.0+7.0*z2.x)*sin(pha*3.1416);}o=cong(o,vec4(sang,0.95)*min(s,1.0)*smoothstep(0.10,0.24,t)*(1.0-smoothstep(0.86,1.0,t))*sao_cheo);
	// bánh xe sao trên đỉnh
	vec2 c=p+vec2(0.0,ban_kinh*1.30);float bx=smoothstep(0.40,0.54,t)*(1.0-smoothstep(0.62,0.80,t)),rr=length(c),v=exp(-pow((rr-11.0)/0.8,2.0))*0.8;for(float i=0.0;i<4.0;i+=1.0){vec2 u=abs(xoay(i*0.7854+0.3)*c);v+=exp(-u.y*u.y*2.2)*(1.0-smoothstep(9.0,(i==1.0||i==3.0)?25.0:13.0,u.x));}o=cong(o,vec4(mix(giua,sang,0.7),0.92)*min(v,1.0)*bx*sao_cheo);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
