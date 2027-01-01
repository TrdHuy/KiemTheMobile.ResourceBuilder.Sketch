shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng rơi: vòng sáng nhỏ xoay trên đầu, thả thành chuỗi vòng xuống đất, bật ống sáng trắng rồi các lưỡi khí xoáy tỏa ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(10.0, 50.0, 1) = 24.0; // Bán kính vòng
uniform float cao : hint_range(40.0, 160.0, 1) = 104.0; // Cao từ đất
uniform float ong_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Ống sáng
uniform float luoi_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi khí xoáy
uniform float sai_luoi : hint_range(30.0, 110.0, 1) = 72.0; // Lưỡi vươn xa
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.82, 0.28); // Màu vòng đầu
uniform vec3 giua : source_color = vec3(0.90, 0.88, 0.14); // Màu chuỗi vòng
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.76); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,cao*0.5);vec4 o=vec4(0.0);
	// vòng đầu xoay trên cao
	float d0=smoothstep(0.03,0.12,t)*(1.0-smoothstep(0.34,0.44,t)),k=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 q=xoay(0.5+i*1.05+t*7.0)*(p+vec2(0.0,cao));q/=vec2(0.55+0.45*abs(cos(t*8.0+i)),1.0);float e=(length(q)-ban_kinh*0.66)/1.6;k+=exp(-e*e)+0.22*exp(-e*e*0.08);}
	o=vec4(mix(toi,vec3(0.9,1.0,0.9),smoothstep(0.9,1.8,k)*0.8),0.8)*min(k*0.75,1.0)*d0;
	// chuỗi vòng rơi xuống
	float s=clamp((t-0.32)/0.30,0.0,1.0),h=0.0,w=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float u=i/10.0,tr=clamp(s*1.7-u*0.7,0.0,1.0),yv=-cao*(1.0-tr*(1.0-0.30*(1.0-u)*(1.0-s)));vec2 q=xoay((z.x-0.5)*0.5)*(p-vec2((z.y-0.5)*6.0,yv+u*-12.0))/vec2(1.0,0.46+0.22*z.x);float e=(length(q)-ban_kinh*(0.92+0.16*z.y))/1.2;h+=exp(-e*e)*0.75;w+=(1.0-smoothstep(0.7,1.0,length(q)/ban_kinh))*0.13;}
	float ds=smoothstep(0.30,0.38,t)*(1.0-smoothstep(0.60,0.72,t));o=cong(o,vec4(giua,0.6)*min(w,0.8)*ds);o=cong(o,vec4(mix(mix(toi,giua,smoothstep(0.1,0.5,s)),sang,0.35*min(h,1.0)),0.8)*min(h,1.0)*ds);
	// ống sáng và vành đất
	float no=smoothstep(0.56,0.64,t)*(1.0-smoothstep(0.74,0.90,t)),W=ban_kinh*1.42,x=p.x/W,c=sqrt(max(1.0-x*x,0.0)),H=62.0*ra((t-0.56)/0.12),tr2=(1.0-smoothstep(0.96,1.02,abs(x)))*smoothstep(-H-c*8.0,-H*0.55,p.y)*(1.0-smoothstep(c*14.0,c*14.0+2.0,p.y));
	o=tren(vec4(mix(sang,vec3(1.0),0.6),0.85)*tr2*(0.50+0.42*abs(x))*no*ong_sang,o);
	vec2 e2=p/vec2(1.0,0.56);float rg=length(e2),vd=smoothstep(0.56,0.62,t)*(1.0-smoothstep(0.80,1.0,t)),v=exp(-pow((rg-W*1.42)/5.0,2.0))+0.75*exp(-pow((rg-W*1.02)/3.4,2.0));o=cong(o,vec4(mix(giua,sang,0.55),0.65)*min(v*0.75,1.0)*vd);
	// lưỡi khí xoáy tỏa
	float l=0.0,g=clamp((t-0.60)/0.34,0.0,1.0);vec2 m=(p+vec2(0.0,cao*0.46))/vec2(1.0,0.78);for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);float b=i/7.0*PI2+g*1.5+z.x*1.1;vec2 q=xoay(-b)*m;q.x-=sai_luoi*(0.34+0.26*g);float Rr=sai_luoi*(0.56+0.22*z.y),aa=atan(q.y-Rr*0.9,q.x),e=length(q-vec2(0.0,Rr*0.9))-Rr,uu=clamp((aa+2.5)/2.3,0.0,1.0);l+=exp(-pow(e/(0.5+1.5*sin(uu*3.1416)),2.0))*step(-2.5,aa)*step(aa,-0.2)*sin(uu*3.1416);}
	l=min(l*1.3,1.0)*smoothstep(0.60,0.68,t)*(1.0-smoothstep(0.82,0.99,t))*luoi_xoay;o=cong(o,vec4(mix(giua,sang,0.6),0.85)*l);
	float f=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong),z2=bam(i*5.7+7.0);vec2 q=p-vec2((z.x-0.5)*ban_kinh*4.0,-cao*(0.1+1.05*z.y));float s0=0.30+0.20*z2.x;f+=(dom(q,0.8+0.7*z2.y)+0.6*exp(-abs(q.x)*2.0-abs(q.y)*0.20)+0.6*exp(-abs(q.y)*2.0-abs(q.x)*0.20))*smoothstep(s0,s0+0.05,t)*(1.0-smoothstep(s0+0.10,s0+0.22,t));}
	f=min(f*sao,1.0);o=cong(o,vec4(sang*f,f*0.85));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
