shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm sáng tụ quanh người, dải khí cuộn lên thành ba vòng loe dần, dưới đất là xoáy lông tím rồi hóa vành khí hồng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 85.0, 1) = 50.0; // Vòng trên rộng
uniform float cao : hint_range(30.0, 150.0, 1) = 96.0; // Cao
uniform float vong_loe : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng loe
uniform float xoay_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Xoáy dưới đất
uniform float dom_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.12, 0.86); // Màu đậm
uniform vec3 giua : source_color = vec3(0.78, 0.40, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 0.90, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.06,0.18,t),tat=1.0-smoothstep(0.66,0.95,t),x=smoothstep(0.30,0.46,t);vec4 o=vec4(0.0);vec2 d=(p-vec2(0.0,cao*0.50))/vec2(1.0,0.58);float r=length(d),a=atan(d.y,d.x);
	// xoáy lông: vệt cong theo góc
	float y=r/(ban_kinh*1.02),g=a+y*1.7-t*5.0,n=min_hat(vec2(abs(mod(g,PI2)-3.1416)*6.5+30.0,y*2.0)),n2=o_bam(vec2(floor(mod(g,PI2)*3.6)+20.0,4.0)),e=smoothstep(0.42,0.62,n)*smoothstep(0.25,0.45,y)*(1.0-smoothstep(0.55+0.45*n2,0.72+0.48*n2,y));o=vec4(mix(toi,giua,0.35*smoothstep(0.65,0.85,n)),0.85)*e*0.95*hien*mix(1.0,0.45,x)*tat*xoay_dat;
	float vk=exp(-pow((y-0.66)/0.15,2.0)),h=min_hat(p/1.4);o=cong(o,vec4(mix(giua,sang,0.35*h),0.85)*vk*(0.35+0.75*h)*(0.45+0.55*smoothstep(-0.6,0.8,sin(a+t*4.0)))*x*tat*0.95*xoay_dat);
	// ba vòng loe dần, mỗi vòng dày mỏng theo góc
	float f=0.0,q0=0.0;for(float i=0.0;i<4.0;i+=1.0){float k=i/3.0,m=smoothstep(0.18+0.07*i,0.34+0.08*i,t);vec2 q=xoay(i==3.0?0.35:-0.05+0.04*i)*(p-vec2(3.0*sin(i*2.0),mix(cao*0.30,-cao*0.52,min(k*1.3,1.0))+(i==3.0?cao*0.42:0.0)))/vec2(1.0,0.54);float R=ban_kinh*(i==3.0?0.52:mix(0.72,1.0,k*1.5)),l=length(q)-R,b=mod(atan(q.y,q.x)-t*8.0-i*2.0,PI2)/PI2,w=0.8+1.9*b;f+=(exp(-pow(l/w,2.0))+0.35*exp(-pow((l+4.0)/0.9,2.0)))*smoothstep(1.0-m*1.1,1.0-m*1.1+0.15,b+0.08)*(i==3.0?0.6:1.0);q0+=exp(-l*l/60.0)*m;}
	o=cong(o,vec4(giua,0.5)*min(q0,1.0)*0.32*tat*vong_loe);o=cong(o,vec4(mix(giua,sang,0.62),0.90)*min(f,1.0)*0.92*tat*vong_loe);
	// dải khí cuộn lúc đầu
	float s=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 q=xoay(-0.18+0.16*i)*(p-vec2((i-1.0)*8.0,26.0-24.0*i))/vec2(1.0,0.34);float b=mod(atan(q.y,q.x)-t*7.0-i*2.2,PI2)/PI2,l=length(q)-ban_kinh*(0.50+0.10*i);s+=exp(-pow(l/(1.5+5.0*b),2.0))*b*(0.5+0.7*min_hat(p/2.0))*(1.0-smoothstep(0.9,1.0,b));}o=cong(o,vec4(mix(giua,sang,0.60),0.75)*min(s,1.0)*0.70*hien*(1.0-smoothstep(0.46,0.66,t))*vong_loe);
	float w=0.0,wq=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float g=i*2.39996+t*2.0;vec2 c=p-vec2(cos(g)*ban_kinh*(0.60+0.45*z.x),(z.y-0.62)*cao*1.05-14.0*t);w+=sao4(c,1.0+0.9*z2.x,3.0+2.0*z2.y)*(0.55+0.45*sin(t*13.0+i));wq+=exp(-dot(c,c)/34.0);}o=cong(o,vec4(vec3(0.42,0.44,1.0),0.6)*min(wq,1.0)*0.26*(1.0-smoothstep(0.60,0.86,t))*dom_sang);o=cong(o,vec4(sang,0.95)*min(w,1.0)*smoothstep(-0.05,0.05,t)*(1.0-smoothstep(0.62,0.90,t))*dom_sang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
