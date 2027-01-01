shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sen ngọc nở năm cánh, tan thành mưa giọt sáng, ngọn khí bốc lên đỉnh rồi nổ thành chùm sao trắng.
group_uniforms Hinh;
uniform float cao_sen : hint_range(30.0, 100.0, 1) = 84.0; // Sen cao
uniform float len_cao : hint_range(60.0, 200.0, 1) = 150.0; // Bay lên cao
uniform float canh_sen : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh sen
uniform float giot : hint_range(0.0, 2.0, 0.01) = 1.0; // Giọt sáng
uniform float ngon_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Ngọn khí
uniform float no_dinh : hint_range(0.0, 2.0, 0.01) = 1.0; // Nổ trên đỉnh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.44, 0.42); // Màu đậm
uniform vec3 giua : source_color = vec3(0.38, 0.86, 0.80); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),q=p-vec2(0.0,60.0);vec4 o=vec4(0.0);float no=ra(t/0.24),tan_=smoothstep(0.20,0.46,t);
	// cánh sen: cánh sau trước, cánh trước đè lên
	vec4 h=vec4(0.0);float g0=0.0;for(float i=0.0;i<7.0;i+=1.0){float b=i<3.0?(i-1.0)*0.40:(i<5.0?(i-3.5)*2.0*1.12:(i-5.5)*2.0*0.62),tr=i<3.0?0.0:(i<5.0?0.5:1.0),g=b*mix(0.45,1.15,no)*mix(1.0,1.45,tan_),L=cao_sen*mix(1.0,0.70,tr)*(0.70+0.30*no);vec2 d=vec2(sin(g),-cos(g)),m=vec2(-d.y,d.x),u=q-vec2(sin(g)*6.0,0.0);float x=dot(u,d)/L,y=dot(u,m)-sin(clamp(x,0.0,1.0)*3.1416)*sign(b)*-4.0,w=L*0.265*pow(sin(clamp(pow(clamp(x,0.0,1.0),0.86),0.0,1.0)*3.14),0.72);
		float a=(1.0-smoothstep(w-0.8,w+0.5,abs(y)))*step(0.0,x)*step(x,1.0);g0+=exp(-pow(max(abs(y)-w,0.0)/6.0,2.0))*step(-0.05,x)*step(x,1.05);if(a>0.0){float ria=exp(-(w-abs(y))/1.6),s=0.5+0.5*y/max(w,0.5);h=tren(vec4(mix(mix(toi*1.3,giua,0.30+0.70*s),sang,max(ria*0.70,smoothstep(0.45,1.0,x)*0.30)+0.20*smoothstep(0.6,1.0,s)),0.94)*a,h);}}
	// đài hoa cong ở đáy
	float dd=(length(vec2(q.x,(q.y+16.0)*1.35))-cao_sen*0.46)/3.0,dai_=exp(-dd*dd)*smoothstep(0.0,10.0,q.y+10.0);h=tren(vec4(mix(giua,sang,0.75),0.95)*dai_,h);
	float xoa=smoothstep(tan_*1.25-0.25,tan_*1.25,min_hat(vec2(p.x/3.0,p.y/9.0))*0.5+0.5*smoothstep(-cao_sen,0.0,q.y)+0.001),hs=smoothstep(-0.02,0.14,t);o=vec4(giua,0.5)*min(g0,1.0)*0.42*hs*(1.0-tan_);o=tren(h*0.93*mix(0.30,1.0,hs)*xoa*(1.0-smoothstep(0.46,0.62,t))*canh_sen,o);
	// giọt sáng: vệt đứng rơi quanh sen, sau hóa hạt cuộn theo ngọn khí
	float f=0.0;for(float i=0.0;i<74.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float k=smoothstep(0.24,0.74,t),x0=(z.x-0.5)*2.0,L=mix(5.5,0.9,smoothstep(0.42,0.60,t)),y1=mix(20.0-70.0*z.y*(0.4+0.6*(1.0-abs(x0))),-len_cao*(0.55+0.35*z.y),k*k*(0.6+0.5*z2.x))+16.0*fract(z2.y+t*3.0);float rx=cao_sen*1.05*mix(1.0,0.72*sqrt(max(1.0-pow((y1+len_cao*0.45)/(len_cao*0.62),2.0),0.05)),k);vec2 u=q-vec2(x0*rx,y1);f+=exp(-u.x*u.x*1.3-u.y*u.y/(L*L))*(0.4+0.6*z2.y);}
	o=cong(o,vec4(mix(giua,sang,0.65),0.93)*min(f,1.0)*smoothstep(0.18,0.28,t)*(1.0-smoothstep(0.62,0.78,t))*giot);
	// ngọn khí
	float kl=smoothstep(0.26,0.76,t),cy=mix(-6.0,-len_cao*0.94,kl),H=mix(46.0,34.0,kl);vec2 e=q-vec2(0.0,cy);float yy=e.y/H,b2=clamp(0.5-yy*0.5,0.0,1.0),w2=mix(34.0,14.0,kl)*pow(sin(clamp(1.0-b2,0.02,0.98)*3.1416),0.8)*mix(1.0,0.45,b2),n=min_hat(vec2(e.x/3.2,e.y/11.0+t*14.0)),lua_=(1.0-smoothstep(0.45,1.0,abs(e.x)/max(w2,0.5)+(0.5-n)*1.9))*step(abs(yy),1.0);o=cong(o,vec4(giua,0.6)*exp(-dot(e,e)/620.0)*0.42*smoothstep(0.30,0.42,t)*(1.0-smoothstep(0.72,0.82,t)));o=cong(o,vec4(mix(giua,sang,smoothstep(0.35,0.70,n)),0.95)*lua_*smoothstep(0.30,0.40,t)*(1.0-smoothstep(0.72,0.82,t))*ngon_khi);
	// nổ trên đỉnh: tia dài ngắn, cầu lưới, sao li ti
	vec2 c=q+vec2(0.0,len_cao*0.98);float r=length(c),a=atan(c.y,c.x),ht=smoothstep(0.72,0.80,t),z3=o_bam(vec2(floor((a+3.1416)*9.0),6.0)),fr=abs(fract((a+3.1416)*9.0)-0.5),R=34.0*ra((t-0.70)/0.24);o=cong(o,vec4(mix(giua,sang,0.8),0.95)*min(exp(-r/(3.0+16.0*z3))*(1.0-fr*1.3)*1.6+exp(-r*r/60.0),1.0)*ht*(1.0-smoothstep(0.88,0.98,t))*no_dinh);
	float v=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 u=xoay(i*0.63+t)*c;float l=length(u/vec2(1.0,0.28+0.15*i))-R;v+=exp(-l*l/0.8);}o=cong(o,vec4(mix(giua,vec3(0.86,0.90,0.90),0.6),0.7)*min(v,1.0)*0.52*ht*no_dinh);float w=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.3+8.0);float g=i*2.39996;w+=sao4(c-vec2(cos(g),sin(g))*R*(0.75+0.4*z.x),1.0,1.8+1.6*z.y);}o=cong(o,vec4(sang,0.95)*min(w,1.0)*ht*no_dinh);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
