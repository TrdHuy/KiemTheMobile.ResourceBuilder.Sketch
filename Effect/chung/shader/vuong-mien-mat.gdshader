shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng mảnh sáng nhọn mọc thành vương miện, bung ra đĩa nan như con mắt, bụi trắng phun vọt lên rồi rơi như pháo hoa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 86.0; // Đĩa rộng
uniform float mieng_nhon : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh nhọn
uniform float dia_nan : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa nan
uniform float bui_phun : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi phun
uniform float khoi_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói tím

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.12, 0.74); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.44, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.97, 1.0); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.52, 0.22, 0.72); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,14.0),d=p/vec2(1.0,0.66);float r=length(d),a=atan(d.y,d.x),n=may(p/11.0+vec2(t*2.0,0.0)),h=min_hat(p/1.8),s=ra((t-0.34)/0.36),tat=1.0-smoothstep(0.72,0.94,t);vec4 o=vec4(0.0);
	// khói tím cuộn phía trên
	vec2 q=(p+vec2(0.0,18.0))/vec2(1.0,0.72);float k=length(q),kc=exp(-pow((k-ban_kinh*0.74+(n-0.5)*26.0)/(ban_kinh*0.17),2.0))*smoothstep(0.35,-0.45,q.y/ban_kinh);o=vec4(mau_khoi,0.62)*kc*(0.35+0.75*h)*0.62*smoothstep(0.0,0.22,t)*(1.0-smoothstep(0.56,0.92,t))*khoi_tim;
	// đĩa nan
	float R=ban_kinh*(0.48+0.55*s),y=r/R,nan=min_hat(vec2(abs(a)*17.0+50.0,1.0+y)),e=smoothstep(0.24,0.36,t)*tat;o=cong(o,vec4(mix(toi,vec3(0.16,0.42,0.74),smoothstep(0.55,0.95,y)),0.80)*(1.0-smoothstep(0.72,1.0,y+(nan-0.5)*0.22))*(0.36+0.62*nan)*0.92*e*dia_nan);o=cong(o,vec4(mix(giua,sang,0.62*nan),0.85)*exp(-pow((y-0.42)/0.17,2.0))*(0.35+0.80*nan)*e*mix(1.0,0.55,smoothstep(0.55,0.8,t))*dia_nan);o=tren(vec4(toi*0.55,0.75)*(1.0-smoothstep(0.17,0.27,y))*0.38*e,o);
	// vương miện mảnh nhọn
	float f=0.0,g0=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=i/16.0*PI2+0.2+t*0.5,mo=smoothstep(0.02+0.10*z.x,0.24+0.10*z.x,t);vec2 c=vec2(cos(g),sin(g)*0.62)*ban_kinh*0.36*(1.0+0.35*s);float H=(9.0+17.0*z.y+(sin(g)<0.0?4.0:0.0))*mo,w=3.6+1.6*z.x;vec2 u=p-c;u.x-=cos(g)*(-u.y)*0.32;float m=abs(u.x)/w+max(-u.y/H,u.y/(H*0.55+0.1));f=max(f,(1.0-smoothstep(0.75,1.05,m))*step(0.01,mo));g0+=exp(-dot(u,u)/120.0)*mo;}
	float tm=smoothstep(-0.02,0.06,t)*(1.0-smoothstep(0.34,0.50,t));o=cong(o,vec4(giua,0.6)*min(g0,1.0)*0.62*tm*mieng_nhon);o=cong(o,vec4(mix(giua,sang,smoothstep(0.10,0.24,t)),0.95)*f*tm*mieng_nhon);
	float w=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*2.9+7.0);float g=i*1.047+0.5;vec2 c=p-vec2(cos(g),sin(g)*0.62)*ban_kinh*0.42;w+=exp(-abs(c.x+c.y)*0.7-length(c)*0.075)+exp(-abs(c.x-c.y)*0.7-length(c)*0.075);}o=cong(o,vec4(sang,0.9)*min(w,1.0)*0.80*smoothstep(0.26,0.38,t)*(1.0-smoothstep(0.50,0.62,t)));
	// bụi phun: cung parabol, kéo vệt mảnh về cuối
	float b=0.0,ve=0.0;for(float i=0.0;i<86.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s2=clamp((t-0.12*z2.x-0.06)/0.86,0.0,1.0),vx=(z.x-0.5)*2.0,vy=0.55+0.85*z.y;vec2 c=vec2(vx*ban_kinh*1.15*s2,-ban_kinh*(vy*1.9*s2-1.7*s2*s2)-18.0),v=normalize(vec2(vx*1.15,-(vy*1.9-3.4*s2))),u=p-c;float x=dot(u,v),yy=dot(u,vec2(-v.y,v.x)),L=1.0+9.0*smoothstep(0.55,0.85,t);b+=exp(-yy*yy/(0.35+0.5*z2.y)-x*x/(1.0+0.0*L))*step(0.001,s2);ve+=exp(-yy*yy*2.0)*smoothstep(-L*1.6,0.0,x)*step(x,0.0)*step(0.001,s2);}
	o=cong(o,vec4(sang,0.95)*min(b+ve*0.42,1.0)*(1.0-smoothstep(0.86,1.0,t))*bui_phun);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
