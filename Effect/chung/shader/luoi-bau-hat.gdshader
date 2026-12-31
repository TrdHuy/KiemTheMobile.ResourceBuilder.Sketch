shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu khí bầu dục bay: vành sáng trắng phía trước mỏng dần ra hai bên, bụng đầy hạt sáng trôi lùi, sao lóe lệch ở mũi. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(15.0, 110.0, 1) = 46.0; // Mũi cách tâm
uniform float dai_bau : hint_range(20.0, 150.0, 1) = 78.0; // Bầu dài
uniform float nua_cao : hint_range(8.0, 70.0, 0.5) = 24.0; // Nửa bề cao
uniform float hat_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng
uniform float sao_mui : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao ở mũi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.42, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.90, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.86); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float s=-dot(p,v)/length(b),w=dot(p,m);vec4 o=vec4(0.0);
	float k=clamp(s/dai_bau,0.0,1.0),h=nua_cao*sqrt(clamp(1.0-pow(1.0-min(s/(dai_bau*0.62),1.0),2.0),0.0,1.0)),y=abs(w)/max(h,0.3),trong=step(0.0,s)*(1.0-smoothstep(0.94,1.04,y)),mo=1.0-smoothstep(0.42,1.0,k),vien_=trong*exp(-(h-abs(w))/(3.0+5.0*k)*(1.0+0.0*k))*mo;
	float mt=trong*exp(-s/5.0);o=vec4(mix(toi,giua,0.25),0.72)*trong*mo*(0.26+0.20*y*y)*0.95;o=cong(o,vec4(mix(toi*1.25,giua,exp(-s/16.0)),0.80)*vien_*0.86);
	float x2=length(vec2((s-nua_cao)/nua_cao,w/nua_cao)),rim=exp(-pow((x2-0.97)/0.09,2.0))*step(s,nua_cao)*step(-2.0,s)*(1.0-smoothstep(0.55,1.0,y*step(3.0,s)*0.0+abs(w)/nua_cao));o=cong(o,vec4(mix(giua,sang,0.85),0.95)*max(rim,mt*0.55)*0.96);
	float f=0.0,g=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+6.0);float u=fract(z.x+t*(z2.y<0.5?1.0:2.0)*0.5*2.0),ss=3.0+dai_bau*0.92*u,hh=nua_cao*0.82*sqrt(clamp(1.0-pow(1.0-min(ss/(dai_bau*0.55),1.0),2.0),0.0,1.0));vec2 q=vec2(s-ss,w-(z.y-0.5)*2.0*hh);float a=smoothstep(0.0,0.08,u)*(1.0-smoothstep(0.62,1.0,u)),co=0.8+0.9*z2.x;f+=dom(q*vec2(0.62,1.0),co)*a;g+=exp(-dot(q,q)/14.0)*a;}
	o=cong(o,vec4(giua,0.6)*min(g*0.5,1.0)*0.52*hat_sang);f=min(f,1.0);o=cong(o,vec4(mix(giua,sang,f*0.55),0.88)*f*hat_sang);
	vec2 c=p+v*9.0-m*5.0*(v.x<0.0?-1.0:1.0)*1.0;float l=length(c),st=0.62+0.38*cos(t*PI2),sa=exp(-l*l/13.0)*1.3+0.8*exp(-abs(c.x)*1.5-abs(c.y)*0.17)+0.7*exp(-abs(c.y)*1.5-abs(c.x)*0.19)+0.45*(exp(-abs(c.x+c.y)*1.3-l*0.18)+exp(-abs(c.x-c.y)*1.3-l*0.18));sa=min(sa*st*sao_mui,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6),0.92)*sa);COLOR=cuoi(o)*COLOR.a;
}
