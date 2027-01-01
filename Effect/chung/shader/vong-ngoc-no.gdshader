shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vệt sáng quất chéo rồi nổ thành vòng hạt ngọc rực, trong lòng khí xanh, sợi khí lượn quanh và kim nhọn bật ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 56.0; // Vòng rộng
uniform float so_hat : hint_range(10.0, 40.0, 1) = 26.0; // Số hạt ngọc
uniform float long_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí trong lòng
uniform float soi_luon : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi lượn
uniform float kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim nhọn
uniform float vet_quat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt quất

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.26, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.62, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),n=min_hat(p/1.4+t*2.0),n2=may(p/10.0+vec2(t,0.0)),s=smoothstep(0.20,0.30,t),tat=1.0-smoothstep(0.70,0.99,t),R=ban_kinh*(0.74+0.30*ra((t-0.20)/0.40));vec4 o=vec4(0.0);
	float x=smoothstep(0.30,0.40,t)*(1.0-smoothstep(0.62,0.84,t));o=vec4(mix(toi,giua,smoothstep(0.42,0.70,n2)*0.75),0.75)*(1.0-smoothstep(0.82,1.02,r/R))*(0.62+0.55*smoothstep(0.40,0.75,n)*n2)*x*0.86*long_khi;
	o=cong(o,vec4(toi*1.2,0.6)*exp(-pow((r-R)/(ban_kinh*0.24),2.0))*(0.6+0.8*n*0.6)*s*tat*0.80);
	// hạt ngọc: thuôn theo hướng tâm
	float g=PI2/so_hat,b=(mod(a+g*0.5,g)-g*0.5)*r,z=o_bam(vec2(floor(a/g+0.5)+40.0,3.0)),h=exp(-b*b/(4.0+3.0*z)-pow((r-R)/(5.0+4.5*z),2.0)),tr=1.0-smoothstep(0.30,0.38,t);o=cong(o,vec4(mix(giua,mix(sang,vec3(1.0),tr),smoothstep(0.30,0.90,h)),0.92)*min(h*1.25,1.0)*s*tat);
	float v=exp(-pow((r-R)/1.5,2.0));o=cong(o,vec4(mix(giua,sang,0.3),0.7)*v*0.62*s*tat);
	// kim nhọn
	float k=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 zz=bam(i*2.3+hat_giong);float ag=(i+zz.x*0.8)/22.0*PI2,La=R*(1.10+0.95*zz.y*zz.y),u=dot(p,vec2(cos(ag),sin(ag))),w=abs(dot(p,vec2(-sin(ag),cos(ag)))),m=clamp((u-R*0.62)/(La-R*0.62),0.0,1.0);k=max(k,(1.0-smoothstep(0.0,1.8*(1.0-m)+0.2,w))*step(R*0.62,u)*step(u,La)*(1.0-0.6*m));}
	o=cong(o,vec4(mix(giua,sang,0.4),0.8)*k*0.86*smoothstep(0.34,0.46,t)*(1.0-smoothstep(0.62,0.86,t))*kim);
	// vệt quất chéo và sợi khí lượn
	vec2 q=xoay(0.50)*(p-vec2(-8.0,8.0));float vq=exp(-pow((q.y-4.0*sin(q.x*0.06))/(1.1+2.0*exp(-q.x*q.x/300.0)),2.0))*(1.0-smoothstep(30.0,76.0,abs(q.x+20.0-70.0*t)))*smoothstep(-0.02,0.05,t)*(1.0-smoothstep(0.26,0.40,t));o=cong(o,vec4(mix(giua,sang,0.45),0.9)*vq*vet_quat);
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 zz=bam(i*3.9+hat_giong);vec2 u=xoay(-0.42+i*0.5)*p/vec2(1.0,0.42+0.38*zz.x);float ag=mod(atan(u.y,u.x)-t*7.0-i*2.1,PI2)/PI2,e=(length(u)-ban_kinh*(1.36+0.10*zz.y)-3.0*sin(ag*20.0+i)*0.6)/0.9;f+=exp(-e*e)*sin(ag*3.1416);}
	o=cong(o,vec4(giua,0.8)*min(f,1.0)*0.90*smoothstep(0.16,0.28,t)*(1.0-smoothstep(0.60,0.82,t))*soi_luon);
	float dd=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 zz=bam(i*2.9+hat_giong+3.0),z2=bam(i*4.7+1.0);float ag=zz.x*PI2;dd+=dom(p-vec2(cos(ag),sin(ag))*ban_kinh*(0.45+0.85*zz.y)*(0.7+0.6*t),1.0+1.4*z2.x);}o=cong(o,vec4(1.0,0.97,0.80,0.9)*min(dd,1.0)*smoothstep(0.32,0.42,t)*(1.0-smoothstep(0.58,0.80,t))*0.9);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
