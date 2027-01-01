shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành bụi nước xoáy quanh người: hạt li ti sáng trắng, vệt nước cong phía trước, vòng mảnh dâng lên, cuối chiêu ngả tím rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 58.0; // Bán kính vành
uniform float det : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ dẹt
uniform float hat_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt nước
uniform float vet_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt nước
uniform float vong_dang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng dâng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.34, 0.86); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.62, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 0.98, 1.0); // Màu sáng
uniform vec3 mau_tan : source_color = vec3(0.32, 0.16, 0.92); // Màu lúc tan
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,28.0),d=p/vec2(1.0,det);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(0.0,0.16,t),tat=1.0-smoothstep(0.66,0.98,t),x=smoothstep(0.38,0.66,t);vec4 o=vec4(0.0);vec3 cg=mix(giua,mau_tan,x),ct=mix(toi,mau_tan*0.8,x);
	float n=min_hat(p/1.3+vec2(t*6.0,0.0)),n2=may(vec2(d.x,d.y)/11.0+vec2(t*2.0,0.0)),R=ban_kinh*(0.92+0.10*t);
	o=vec4(mix(toi,vec3(0.10,0.55,0.72),0.6),0.6)*(1.0-smoothstep(0.90,1.0,r/(ban_kinh*1.48)))*smoothstep(0.16,0.32,t)*(1.0-smoothstep(0.38,0.60,t))*(0.30+0.30*smoothstep(0.7,0.95,r/(ban_kinh*1.48)));
	float dy=p.y-(R*det*sqrt(max(1.0-p.x*p.x/(R*R),0.0))),v=exp(-pow((r-R)/(ban_kinh*0.31),2.0)),ch=v*smoothstep(0.28,0.66,n2+0.18*v);o=cong(o,vec4(mix(ct,cg,n2),0.78)*ch*0.86*hien*tat);
	float h=v*smoothstep(0.62-0.20*v,0.86-0.16*v,n)*smoothstep(0.30,0.55,n2+0.1);o=cong(o,vec4(mix(cg,sang,1.0-x*0.75),0.95)*h*hat_nuoc*hien*tat);
	// tua rủ xuống phía trước khi tan
	float tu=smoothstep(0.42,0.66,min_hat(vec2(p.x/3.4,7.0)))*smoothstep(-6.0,2.0,dy)*(1.0-smoothstep(6.0,26.0,dy))*step(abs(p.x),R)*x;o=cong(o,vec4(cg,0.7)*tu*0.62*tat);
	float w=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float g=mod(a-z.x*PI2-t*(3.0+2.0*z.y),PI2)/PI2,e=(r-R*(0.62+0.40*z.y))/(0.7+3.0*g*(0.34-g)*8.0);if(g<0.34)w+=exp(-e*e)*sin(g/0.34*3.1416);}
	o=cong(o,vec4(sang,0.9)*min(w,1.0)*0.66*vet_nuoc*smoothstep(0.14,0.34,t)*(1.0-smoothstep(0.62,0.86,t)));
	vec2 q=(p+vec2(0.0,18.0+30.0*ra(t/0.6)))/vec2(1.0,0.46);float e=(length(q)-ban_kinh*0.93)/1.2,vm=exp(-e*e)*smoothstep(0.34,0.66,may(vec2(atan(q.y,q.x)*3.0+9.0,t*3.0)));o=cong(o,vec4(mix(giua,sang,0.55),0.75)*vm*0.85*vong_dang*hien*(1.0-smoothstep(0.52,0.74,t)));
	float f=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+8.0);float g=z.x*PI2+t*1.2;vec2 c=vec2(cos(g)*ban_kinh*(0.75+0.65*z.y),sin(g)*ban_kinh*0.40-26.0-54.0*z2.x*(0.4+t));vec2 u=xoay(z2.y*6.0)*(p-c);f+=1.0-smoothstep(0.7,1.3,abs(u.x)/2.0+abs(u.y)/0.9);}
	o=cong(o,vec4(sang,0.85)*min(f,1.0)*0.85*hat_nuoc*smoothstep(0.10,0.24,t)*(1.0-smoothstep(0.62,0.90,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
