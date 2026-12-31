shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chong chóng khí xanh nở thành cánh cong, sụp xuống thành xoáy nước sáng, bọt nước bắn lên và sao lóe phía trên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 110.0, 1) = 72.0; // Cánh dài
uniform float so_canh : hint_range(3.0, 9.0, 1) = 5.0; // Số cánh
uniform float xoay_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Xoáy nước
uniform float bot_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt nước
uniform float sao_loe : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lóe

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.08, 0.86); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.44, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.50, 0.96, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);float g=ra(t/0.40),tat=1.0-smoothstep(0.78,0.99,t);
	// cánh cong: lúc đầu nhỏ, sau rộng ra, dẹt lại và hạ xuống
	float ha=smoothstep(0.22,0.52,t),ts=smoothstep(0.0,0.05,t)*(1.0-smoothstep(0.42,0.58,t));vec2 q=(p-vec2(0.0,mix(-26.0,24.0,ha)))/vec2(1.0,mix(1.0,0.60,ha));float l=length(q),L=ban_kinh*(0.30+0.85*g),y=l/L,gg=PI2/so_canh,xo=mix(0.2,2.2,smoothstep(0.05,0.45,t)),b=mod(atan(q.y,q.x)-xo*y-t*5.0+gg*0.5,gg)-gg*0.5,w=mix(5.5,2.2,y)*mix(1.0,0.8,g),e=b*l/w;
	float c=exp(-e*e)*(1.0-smoothstep(0.80,1.0,y)),m=exp(-pow((b+0.16)*l/(w*3.6),2.0))*(1.0-smoothstep(0.70,1.0,y));o=vec4(toi,0.72)*m*0.26*ts;o=cong(o,vec4(mix(toi*1.2,mix(giua,sang,0.35),smoothstep(0.35,1.0,c)),0.88)*c*ts);
	// xoáy nước
	vec2 d=(p-vec2(0.0,46.0))/vec2(1.0,0.50);float r=length(d),a=atan(d.y,d.x),sx=smoothstep(0.30,0.52,t)*tat,R=ban_kinh*0.86,n=min_hat(vec2(r/3.2,a*2.0*0.0+7.0)+vec2(0.0,t*3.0)),v=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float u=mod(a-z.x*PI2-t*6.0,PI2)/PI2,k=(r-R*(0.24+0.12*i)*(1.0-0.16*u))/(1.0+1.8*z.y);v+=exp(-k*k)*(1.0-u)*(0.5+0.5*z.y);}
	o=cong(o,vec4(mix(toi,giua,smoothstep(R,0.0,r)),0.72)*(1.0-smoothstep(0.30,1.05,r/R))*0.52*sx*xoay_nuoc);o=cong(o,vec4(mix(giua,sang,0.55),0.8)*min(v,1.0)*0.75*sx*xoay_nuoc);
	float gio=exp(-pow(length((p-vec2(0.0,34.0))/vec2(1.0,0.86))/25.0,2.0)*1.2);o=cong(o,vec4(mix(giua,sang,smoothstep(0.2,0.7,gio)),0.9)*gio*(0.55+0.65*may(p/4.0-vec2(0.0,t*7.0)))*smoothstep(0.24,0.40,t)*(1.0-smoothstep(0.64,0.86,t))*xoay_nuoc);
	o=cong(o,vec4(toi,0.6)*exp(-pow(length((p-vec2(0.0,8.0))/vec2(1.0,1.3))/36.0,2.0))*0.34*sx);
	// bọt nước: vòng tròn nhỏ có đốm sáng
	float bt=0.0,bs=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+5.0);float s=clamp((t-0.26-0.22*z2.x)/0.56,0.0,1.0),co=1.6+2.4*z2.y;vec2 u=p-vec2((z.x-0.5)*(18.0+58.0*s),36.0-(24.0+86.0*z.y)*ra(s));float k=length(u);bt+=(exp(-pow((k-co)/0.75,2.0))+0.25*(1.0-smoothstep(co*0.8,co,k)))*step(0.001,s)*(1.0-smoothstep(0.80,1.0,s));bs+=dom(u+vec2(co*0.35),0.7)*step(0.001,s)*(1.0-smoothstep(0.80,1.0,s));}
	o=cong(o,vec4(mix(giua,sang,0.75),0.8)*min(bt,1.0)*0.86*bot_nuoc);o=cong(o,vec4(vec3(0.95,1.0,1.0),0.9)*min(bs,1.0)*bot_nuoc);
	// sao lóe nhiều cánh
	vec2 h=p-vec2(2.0,-20.0);float sl=smoothstep(0.50,0.60,t)*(1.0-smoothstep(0.74,0.88,t)),k=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+9.0);float ag=(i+z.x*0.8)/12.0*PI2,La=ban_kinh*(0.18+0.55*z.y*z.y)*(0.6+0.6*sl),u=dot(h,vec2(cos(ag),sin(ag))),ww=abs(dot(h,vec2(-sin(ag),cos(ag))));k=max(k,(1.0-smoothstep(0.0,1.5*(1.0-u/La)+0.2,ww))*step(0.0,u)*step(u,La)*(1.0-0.6*u/La));}
	k=min(k+exp(-dot(h,h)/16.0),1.0)*sl*sao_loe;o=cong(o,vec4(mix(vec3(0.78,0.52,1.0),vec3(1.0),0.55),0.9)*k);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
