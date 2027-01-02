shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi độc lục lao đi, dải sáng trắng lục xoắn quanh trục, tơ mảnh uốn ngoài như con thoi, sao trắng lấp lánh phía sau. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 90.0, 1) = 72.0; // Mũi cách tâm
uniform float dai_than : hint_range(60.0, 170.0, 1) = 146.0; // Thân dài
uniform float nua_cao : hint_range(6.0, 40.0, 1) = 21.0; // Nửa chiều cao
uniform float dai_xoan : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải xoắn
uniform float to_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ ngoài
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.16, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.72, 0.28); // Màu chính
uniform vec3 sang : source_color = vec3(0.82, 1.0, 0.92); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float u=-x/dai_than,vo=sin(clamp(u,0.0,1.0)*3.14),bh=nua_cao*pow(max(vo,0.0),0.8);o=vec4(mix(toi,giua,0.35),0.78)*exp(-pow(y/(bh*0.62+0.8),2.0))*smoothstep(0.0,0.12,u)*(1.0-smoothstep(0.80,1.0,u))*0.72*to_ngoai;
	o=tren(vec4(toi*0.8,0.85)*exp(-pow(y/1.6,2.0))*smoothstep(0.0,0.04,u)*(1.0-smoothstep(0.24,0.40,u))*0.7*to_ngoai,o);
	float f=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float yy=bh*(1.05-0.10*mod(i,3.0))*sin(u*(4.0+3.0*z.x)-t*PI2+i*0.7+z.y*6.3)*(0.72+0.4*z.y);f+=exp(-pow((y-yy)/0.62,2.0))*smoothstep(0.04,0.22,u)*(1.0-smoothstep(0.70,0.98,u))*(0.4+0.6*z.y);}o=cong(o,vec4(mix(giua,sang,0.15),0.84)*min(f,1.0)*0.86*to_ngoai);
	// hai dải bản rộng xoắn quanh trục, mặt sau sẫm hơn
	for(float i=0.0;i<3.0;i+=1.0){float ph=u*12.5-t*PI2+i*2.0944,yy=nua_cao*0.78*sin(ph)*smoothstep(0.26,0.44,u)*(1.0-smoothstep(0.72,0.90,u)),w=0.5+1.4*abs(cos(ph)),e=(1.0-smoothstep(w*0.45,w*1.1+0.3,abs(y-yy)*0.85))*smoothstep(0.30,0.40,u)*(1.0-smoothstep(0.72,0.86,u)),tr=smoothstep(-0.5,0.6,cos(ph));o=tren(vec4(mix(giua*0.9,sang,0.25+0.75*tr),0.92)*e*(0.45+0.5*tr)*dai_xoan,o);}
	o=cong(o,vec4(sang,0.95)*exp(-pow(y/0.9,2.0))*smoothstep(0.26,0.42,u)*(1.0-smoothstep(0.92,1.02,u))*0.92*dai_xoan);
	float s=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+5.0),z2=bam(i*4.3+3.0);float q=fract(z.x+t),uu=0.34+0.64*q;vec2 e=vec2(x+uu*dai_than,y-(z.y-0.5)*nua_cao*(0.7+0.7*q));float l=sin(q*3.1416);s+=(exp(-dot(e,e)/(0.8+4.0*z2.x*z2.x))+sao4(e,0.7,0.8+3.2*z2.y*z2.y))*l*(0.35+0.65*abs(sin(t*PI2+z2.x*6.3)));}o=cong(o,vec4(1.0,1.0,0.98,0.94)*min(s,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
