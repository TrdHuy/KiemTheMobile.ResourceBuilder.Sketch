shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sương trắng xù tơ bung thành vành, tụ dần vào tâm thành cụm đặc, sao bốn cánh lấp lánh trong sương.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 86.0; // Sương rộng
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương
uniform float to_xu : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ xù
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.45, 0.46); // Màu đậm
uniform vec3 giua : source_color = vec3(0.78, 0.81, 0.82); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),k=smoothstep(0.10,0.62,t),hien=smoothstep(0.03,0.16,t),tat=1.0-smoothstep(0.76,0.95,t),R=ban_kinh*mix(1.0,0.80,k)*(1.0-0.42*smoothstep(0.66,0.88,t));vec4 o=vec4(0.0);
	vec2 u=vec2(cos(a),sin(a));float to=min_hat(vec2(abs(a)*34.0+30.0,r/13.0-t*2.5)),n=may(p/9.0+vec2(4.0,4.0+t*2.0)),n2=may(u*3.0+vec2(r/26.0,7.0)),y=r/R+(0.5-n2)*0.42+(0.5-to)*0.14;
	float lo=smoothstep(0.02,0.42,y),m=(1.0-smoothstep(0.42,1.0,y))*mix(lo,1.0,smoothstep(0.12,0.50,t));o=vec4(mix(toi,giua,smoothstep(0.28,0.68,n*0.9+to*0.12)),0.84)*m*(0.42+0.60*smoothstep(0.12,0.85,n))*hien*tat*suong;
	o=cong(o,vec4(giua,0.7)*smoothstep(0.52,0.76,to)*(1.0-smoothstep(0.70,1.08,y))*smoothstep(0.10,0.5,r/R)*0.16*hien*tat*to_xu);o=cong(o,vec4(sang,0.8)*exp(-r*r/(R*R*0.16))*(0.35+0.7*n)*0.72*k*tat*suong);
	float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float g=i*2.39996,x=fract(t*1.15+z2.x),nh=sin(x*3.1416)*step(z2.x-0.2,t+0.35);s+=sao4(p-vec2(cos(g),sin(g))*R*(0.16+0.68*z.x),1.1,2.0+4.4*z2.y)*nh;}o=cong(o,vec4(sang,0.96)*min(s,1.0)*(1.0-smoothstep(0.92,1.0,t))*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
