shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành khí vàng trên đất có tám đốm sao, bụi ngọc rắc từ viên cầu trên cao, các vòng nối tầng hạ xuống thành hình tháp.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 60.0; // Vành đất
uniform float cao : hint_range(40.0, 190.0, 1) = 146.0; // Cầu cao
uniform float vanh_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành đất
uniform float vong_tang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tầng
uniform float bui_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi ngọc
uniform float cau_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu ngọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.36, 0.34, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.72, 0.68, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.72); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,50.0);float hien=smoothstep(0.02,0.18,t),tat=1.0-smoothstep(0.74,0.96,t);vec4 o=vec4(0.0);vec2 d=p/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*(0.92+0.08*t),n=min_hat(p/1.6),nan=min_hat(vec2(abs(a)*15.0+40.0,r/20.0));
	float m=smoothstep(R*0.56,R*0.70,r)*(1.0-smoothstep(R*0.94,R*1.02,r));o=vec4(mix(toi,giua,0.55+0.45*sin(a+1.0)),0.76)*m*(0.70+0.35*n)*0.82*hien*tat*vanh_dat;o=cong(o,vec4(sang,0.6)*exp(-pow((r-R*0.46)/(R*0.12),2.0))*smoothstep(0.42,0.72,nan)*0.62*hien*tat*vanh_dat);float e=(r-R*0.62)/1.7,cu=mix(0.25,1.0,smoothstep(0.1,0.9,sin(a)));o=cong(o,vec4(mix(giua,sang,0.42),0.85)*exp(-e*e)*cu*smoothstep(-0.05,0.04,t)*tat*vanh_dat);
	// vòng tầng: hạ dần, rộng dần
	float f=0.0,fm=0.0;for(float i=0.0;i<5.0;i+=1.0){float s=clamp((t-0.16-0.09*i)/0.36,0.0,1.0),k=(5.0-i)/5.0,cy=mix(-cao*0.90,-cao*0.94+cao*0.80*k,ra(s)),Rr=mix(8.0,ban_kinh*(0.20+0.46*k),ra(s));vec2 q=(p-vec2(0.0,cy))/vec2(1.0,0.44);float l=length(q),b=atan(q.y,q.x),g=step(0.001,s)*(1.0-smoothstep(0.80,0.98,t));f+=exp(-pow((l-Rr)/1.0,2.0))*(0.35+0.65*smoothstep(-0.4,0.7,sin(b)))*g;fm+=smoothstep(Rr*0.66,Rr*0.80,l)*(1.0-smoothstep(Rr*0.96,Rr*1.02,l))*g;}
	o=cong(o,vec4(mix(toi,giua,0.6),0.62)*min(fm,1.0)*0.40*vong_tang);o=cong(o,vec4(mix(giua,sang,0.35),0.82)*min(f,1.0)*0.62*vong_tang);
	float b=0.0;for(float i=0.0;i<90.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s=clamp((t-0.12-0.40*z2.x)/0.40,0.0,1.0);b+=dom(p-vec2((z.x-0.5)*(14.0+48.0*s*s),mix(-cao*0.88,-4.0+20.0*(z.y-0.3),s)),0.55+0.5*z2.y)*step(0.001,s)*(1.0-smoothstep(0.86,1.0,s));}o=cong(o,vec4(vec3(1.0,1.0,0.90),0.92)*min(b,1.0)*bui_ngoc);
	float w=0.0,wv=0.0;for(float i=0.0;i<8.0;i+=1.0){float g=i*0.7854+0.39+t*0.35;vec2 c=p-vec2(cos(g),sin(g)*0.60)*R*0.92,x=abs(c);w+=exp(-dot(c,c)/3.2)+exp(-x.x*1.3-x.y*0.13)*step(c.y,3.0)+0.5*exp(-x.y*1.3-x.x*0.30);float l=length(c/vec2(1.0,0.62))-7.0*smoothstep(0.2,0.5,t);wv+=exp(-l*l/0.7);}o=cong(o,vec4(sang,0.95)*min(w,1.0)*0.92*smoothstep(0.08,0.18,t)*(1.0-smoothstep(0.66,0.86,t))*vanh_dat);o=cong(o,vec4(giua,0.8)*min(wv,1.0)*0.70*smoothstep(0.26,0.40,t)*(1.0-smoothstep(0.62,0.80,t))*vanh_dat);
	vec2 c=p+vec2(0.0,cao);float l=length(c),nc=may(xoay(t*5.0)*c/3.4+8.0);o=cong(o,vec4(giua,0.6)*exp(-l*l/200.0)*0.48*tat*cau_ngoc);o=cong(o,vec4(mix(giua,sang,0.6),0.86)*exp(-pow((l-11.5)/0.9,2.0))*0.85*hien*tat*cau_ngoc);o=cong(o,vec4(sang,0.96)*smoothstep(0.42,0.56,nc+0.22*exp(-l*l/20.0)-0.03)*(1.0-smoothstep(5.0,9.5,l))*tat*cau_ngoc);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
