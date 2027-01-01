shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng nước lam trên đất, cột khí hồng tím bốc lên, nét bút ngọc lượn quanh, bông tuyết ngọc bay trên đỉnh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 72.0; // Vòng rộng
uniform float cao_cot : hint_range(50.0, 160.0, 1) = 112.0; // Cột cao
uniform float vong_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng nước
uniform float cot_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột khí
uniform float net_but : hint_range(0.0, 2.0, 0.01) = 1.0; // Nét bút
uniform float bong_tuyet : hint_range(0.0, 2.0, 0.01) = 1.0; // Bông tuyết

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.20, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.42, 0.44, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 0.90, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.80, 0.56, 0.84); // Màu cột
uniform vec3 mau_ngoc : source_color = vec3(0.28, 0.88, 0.86); // Màu ngọc
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// bông tuyết sáu cánh bán kính R
float tuyet_(vec2 p,float R){float f=99.0;vec2 a=vec2(abs(p.x),p.y);for(float i=0.0;i<3.0;i+=1.0){vec2 q=abs(xoay(i*1.0472)*p);f=min(f,q.y+max(q.x-R,0.0));f=min(f,abs(q.y-(q.x-R*0.50)*0.9)*0.8+max(q.x-R*0.86,0.0)*2.0+max(R*0.50-q.x,0.0)*2.0);}return f;}

void fragment(){
	vec2 p=diem(UV),g0=p-vec2(0.0,74.0),d=g0/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(0.03,0.18,t),tat=1.0-smoothstep(0.72,0.97,t);vec4 o=vec4(0.0);
	float f=0.0;for(float i=0.0;i<4.0;i+=1.0){float R=ban_kinh*(0.54+0.15*i)*(1.0+0.05*sin(t*9.0+i)),l=(r-R)/(i==2.0?2.6:1.7);f+=exp(-l*l)*(0.42+0.58*smoothstep(-0.7,0.8,sin(a+t*(4.0+i)+i*2.0)))*(i==2.0?1.0:0.7);}
	o=vec4(mix(toi,giua,0.3),0.72)*exp(-pow((r-ban_kinh*0.72)/(ban_kinh*0.30),2.0))*0.80*hien*tat*vong_nuoc;o=cong(o,vec4(mix(giua,sang,0.30*min(f,1.0)),0.90)*min(f,1.0)*hien*tat*vong_nuoc);
	// cột khí: vách ống, mép sáng, tan dần lên cao
	float y=-(g0.y)/cao_cot,W=ban_kinh*(0.76+0.05*sin(y*5.0+t*6.0)),x=p.x/W,so=min_hat(vec2(p.x/3.4,p.y/46.0+t*2.0)),so2=may(vec2(p.x/8.0,p.y/34.0+t*2.0)),dinh=1.0-smoothstep(0.30,1.0,y+(0.5-so2)*0.45),day_=smoothstep(-0.20*sqrt(max(1.0-x*x,0.0))-0.05,0.0,y+0.02),c=(1.0-smoothstep(0.80,1.06,abs(x)))*(0.50+0.55*pow(min(abs(x),1.0),2.0))*(0.62+0.55*so);
	o=cong(o,vec4(mau_hong,0.78)*c*dinh*day_*0.96*hien*tat*cot_khi);o=cong(o,vec4(sang,0.5)*exp(-dot(p-vec2(-6.0,-30.0),p-vec2(-6.0,-30.0))/60.0)*0.55*hien*(1.0-smoothstep(0.40,0.60,t))*cot_khi);
	// nét bút ngọc: cung ba chiều quấn quanh cột
	float b=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.1+4.0);float yc=mix(70.0,-34.0,z.x),R=ban_kinh*(0.72+0.34*z.y);vec2 q=xoay((z2.x-0.5)*1.9)*(p-vec2(0.0,yc))/vec2(1.0,0.36+0.22*z2.y);float l=length(q)-R,g=mod(atan(q.y,q.x)-i*2.3-t*4.5,PI2)/PI2,w=(0.9+3.4*z2.x)*sin(clamp((g-0.66)/0.32,0.0,1.0)*3.14);b+=(1.0-smoothstep(0.4,1.0,abs(l)/(w+0.12)))*step(0.66,g)*step(g,0.98)*(0.55+0.45*step(0.35,min_hat(vec2(g*60.0,l+i*9.0))));}o=cong(o,vec4(mix(mau_ngoc,sang,0.28),0.90)*min(b,1.0)*0.95*smoothstep(0.14,0.30,t)*(1.0-smoothstep(0.62,0.80,t))*net_but);
	float s=0.0,sq=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*4.7+6.0);float k=t*0.35;vec2 c=vec2((z.x-0.5)*ban_kinh*1.35+5.0*sin(t*5.0+i),i<9.0?mix(-104.0,-44.0,z.y)+k*26.0:mix(-30.0,64.0,z.y)+k*20.0),u=xoay(z2.x*3.0+t*1.5)*(p-c);float co=4.2+4.6*z2.y*z2.y;s+=1.0-smoothstep(0.25,0.95,tuyet_(u,co));sq+=exp(-dot(u,u)/(co*co*2.6));}
	float ts=smoothstep(0.04,0.16,t)*tat;o=cong(o,vec4(mau_ngoc*0.8,0.6)*min(sq,1.0)*0.40*ts*bong_tuyet);o=cong(o,vec4(mix(mau_ngoc,sang,0.42),0.95)*min(s,1.0)*ts*bong_tuyet);float w=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.3+11.0),z2=bam(i*5.9+1.0);w+=dom(p-vec2((z.x-0.5)*ban_kinh*1.7,mix(70.0,-70.0,fract(z.y+t*0.4))),0.8+0.9*z2.x);}o=cong(o,vec4(sang,0.9)*min(w,1.0)*0.9*ts*bong_tuyet);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
