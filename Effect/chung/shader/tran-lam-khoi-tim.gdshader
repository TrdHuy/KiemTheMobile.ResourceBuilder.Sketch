shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận vòng lam khắc vạch trên đất, mây trắng tím sôi bên trong, khói tím bốc cao, vòng hoa sáng thứ hai nâng lên quanh người.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 90.0, 1) = 54.0; // Trận rộng
uniform float cao_khoi : hint_range(60.0, 230.0, 1) = 205.0; // Khói cao
uniform float tran_vong : hint_range(0.0, 2.0, 0.01) = 1.0; // Trận vòng
uniform float may_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây trắng
uniform float khoi_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói tím
uniform float hoa_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hoa sáng
uniform float vach_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Vạch dựng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.20, 0.80); // Màu đậm
uniform vec3 giua : source_color = vec3(0.14, 0.60, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.98, 1.0); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.42, 0.16, 0.62); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vòng khắc vạch: hai vành mảnh, các đoạn dày đứt quãng
float khac_(vec2 d,float R,float q){float r=length(d),a=atan(d.y,d.x),f=exp(-pow((r-R)/1.0,2.0))*(0.5+0.5*smoothstep(-0.5,0.2,sin(a*3.0+q)))+exp(-pow((r-R*0.84)/0.9,2.0))*0.75*smoothstep(-0.2,0.2,sin(a*2.0-q));float id=floor((a+q*0.5)/PI2*14.0);vec2 z=bam(id-14.0*floor(id/14.0)+3.0);return min(f+exp(-pow((r-R*(0.90+0.16*z.x))/1.7,4.0))*step(0.45,z.y)*0.9,1.0);}
// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),g0=p-vec2(0.0,68.0),d=g0/vec2(1.0,0.72);float r=length(d),hien=smoothstep(0.03,0.18,t),tat=1.0-smoothstep(0.80,0.98,t),n=may(p/10.0+vec2(0.0,t*2.4)),n2=may(p/6.0+vec2(5.0,-t*2.0)),h=min_hat(p/1.4);vec4 o=vec4(0.0);
	// khói tím bốc lên
	float y=clamp(-(g0.y)/cao_khoi,0.0,1.0),kx=abs(p.x+7.0*sin(y*5.0+t*3.0))/(ban_kinh*mix(0.42,0.82,y));o=vec4(mau_tim,0.76)*(1.0-smoothstep(0.30,1.0,kx+(0.5-n)*1.3))*smoothstep(-0.02,0.20,y)*(1.0-smoothstep(0.58,0.84,y+(0.5-n)*0.3))*(0.55+0.7*h)*0.95*hien*(1.0-smoothstep(0.66,0.92,t))*khoi_tim;
	// mây trắng sôi trong trận
	float m=1.0-smoothstep(0.42,0.98,r/ban_kinh+(0.5-n2)*0.7);o=cong(o,vec4(mau_tim*1.15,0.8)*(1.0-smoothstep(0.85,1.0,r/ban_kinh))*0.68*hien*tat*may_trang);o=cong(o,vec4(mix(vec3(0.56,0.40,0.88),vec3(0.96,0.95,1.0),smoothstep(0.34,0.62,n2)),0.92)*m*smoothstep(0.28,0.60,n2+0.22*smoothstep(0.1,0.4,t))*smoothstep(0.06,0.26,t)*(1.0-smoothstep(0.70,0.92,t))*may_trang);
	o=cong(o,vec4(toi,0.8)*exp(-pow((r-ban_kinh)/7.0,2.0))*0.80*hien*tat*tran_vong);o=cong(o,vec4(mix(giua,sang,0.30),0.94)*khac_(d,ban_kinh,t*3.0)*hien*tat*tran_vong);
	// vòng hoa thứ hai nâng lên, khói trắng kéo theo
	float x=clamp((t-0.16)/0.62,0.0,1.0),yc=mix(20.0,-62.0,ra(x)),R2=ban_kinh*mix(0.95,0.80,x),t2=smoothstep(0.0,0.12,x)*tat;vec2 e=(p-vec2(0.0,68.0+yc))/vec2(1.0,0.72);o=cong(o,vec4(giua,0.80)*khac_(e,R2,-t*5.0+1.0)*0.62*t2*smoothstep(0.1,0.5,x)*tran_vong);
	float kt=1.0-smoothstep(0.35,1.0,abs(length(e)-R2*0.86)/(R2*0.40)+(0.5-n2)*1.0);o=cong(o,vec4(0.80,0.84,0.92,0.7)*kt*0.52*smoothstep(0.35,0.62,t)*(1.0-smoothstep(0.78,0.94,t))*may_trang);
	float s=0.0,sq=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float g=i/7.0*PI2+z.x*0.5+t*2.4;vec2 c=e-vec2(cos(g),sin(g))*R2;c.y*=0.72;float hb=0.55+0.45*sin(i*2.0+t*9.0),aa=atan(c.y,c.x),l=length(c);s+=(1.0-smoothstep(0.55,1.0,l/(4.6*(0.70+0.30*cos(aa*6.0+i)))))*(0.35+0.65*step(0.42,min_hat(c/1.0+i*7.0)))*hb+exp(-l*l/3.0);sq+=exp(-l*l/52.0);}o=cong(o,vec4(giua,0.6)*min(sq,1.0)*0.55*t2*hoa_sang);o=cong(o,vec4(sang,0.96)*min(s,1.0)*t2*hoa_sang);
	float v=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+4.0),z2=bam(i*4.9+2.0);float pha=fract(z2.x+t*1.5),xx=(z.x-0.5)*ban_kinh*1.35,yy=mix(48.0,-72.0,z.y*0.6+pha*0.4),L=11.0+16.0*z2.y;v+=exp(-pow((p.x-xx)/0.9,2.0))*(1.0-smoothstep(0.3,1.0,abs(p.y-yy)/L))*sin(pha*3.1416);}o=cong(o,vec4(0.88,0.84,1.0,0.90)*min(v,1.0)*0.85*hien*tat*vach_dung);
	float w=0.0,wq=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+8.0),z2=bam(i*4.1+4.0);vec2 c=p-vec2((z.x-0.5)*ban_kinh*1.8,mix(70.0,-76.0,fract(z.y+t*0.5)));w+=dom(c,0.9+0.7*z2.x);wq+=exp(-dot(c,c)/16.0);}o=cong(o,vec4(giua,0.7)*min(wq,1.0)*0.62*hien*tat*hoa_sang);o=cong(o,vec4(sang,0.95)*min(w,1.0)*hien*tat*hoa_sang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
