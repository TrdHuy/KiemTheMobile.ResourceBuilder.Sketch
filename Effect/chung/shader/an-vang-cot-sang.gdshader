shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành bện lửa kết lại trên đất, ấn vàng dệt kín dần vào tâm, cột sáng mảnh dựng quanh người có khí vàng bay lên, lửa đỏ liếm hai bên rồi tan; có thể thêm khói và tơ đen. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 51.0; // Ấn vàng rộng
uniform float cao_cot : hint_range(30.0, 170.0, 1) = 112.0; // Cột sáng cao
uniform float tam_y : hint_range(-20.0, 90.0, 1) = 50.0; // Mặt đất cao thấp
uniform float an_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Ấn vàng
uniform float vanh_ben : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành bện
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột sáng
uniform float lua_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa đỏ
uniform float khi_den : hint_range(0.0, 2.0, 0.01) = 0.0; // Khói tơ đen

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.26, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.92, 0.76, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.40); // Màu sáng
uniform vec3 mau_do : source_color = vec3(0.86, 0.16, 0.03); // Màu lửa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,tam_y),d=c/vec2(1.0,0.53);float r=length(d),g=atan(d.y,d.x),s=r/ban_kinh,hien=smoothstep(0.03,0.30,t),tat=1.0-smoothstep(0.80,0.99,t),n=may(p/10.0+vec2(0.0,t*5.0)),h=min_hat(p/1.4),kin=smoothstep(0.30,0.74,t),W=ban_kinh*0.65,x=p.x/W,yc=tam_y+0.53*W*sqrt(max(1.0-x*x,0.0)),yk=(tam_y-p.y)/cao_cot;vec4 o=vec4(0.0);
	// khói và tơ đen
	if(khi_den>0.0){vec2 q=(p-vec2(0.0,tam_y-cao_cot*0.45))/vec2(W*1.55,cao_cot*0.72);o=vec4(0.06,0.055,0.045,0.9)*(1.0-smoothstep(0.35,1.0,length(q)+(0.5-n)*0.8))*0.52*hien*tat*min(khi_den,1.0);
		float f=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong);vec2 e=xoay(z.x*3.1+t*(z.y-0.5)*1.6)*(p-vec2((z.y-0.5)*26.0,tam_y-cao_cot*0.45))/vec2(1.0,0.52+0.34*z.y);float l=length(e)-ban_kinh*(1.35+0.42*z.x),b=mod(atan(e.y,e.x)-t*3.0-i*1.1,PI2)/PI2;f+=exp(-pow(l/(0.5+2.6*sin(b*3.1416)),2.0))*smoothstep(0.35,0.70,b)*(1.0-smoothstep(0.82,1.0,b));}o=tren(vec4(0.09,0.08,0.07,0.9)*min(f,1.0)*0.60*hien*tat*min(khi_den,1.0),o);}
	// ấn vàng: ba dải dệt, kín dần vào tâm
	float lo=mix(0.80,0.20,kin),day=0.0;for(float i=0.0;i<4.0;i+=1.0){float a=1.0-0.20*i,w=(a-s)/0.20;if(w<0.0||w>1.0)continue;float m=26.0-5.0*i,u=mod(g+t*(mod(i,2.0)<1.0?0.5:-0.5),PI2/m)*m/PI2-0.5;float ma=length(vec2(u*1.6,(w-0.5)*1.3));day=max(smoothstep(0.05,0.0,min(w,1.0-w)),(1.0-smoothstep(0.10,0.16,abs(ma-0.42)))+(1.0-smoothstep(0.12,0.22,ma)));}
	float ma2=(1.0-smoothstep(0.98,1.01,s))*smoothstep(lo-0.06,lo+0.08,s+(n-0.5)*0.12);o=tren(vec4(mix(toi,giua,0.45),0.72)*ma2*0.62*hien*tat*an_vang,o);o=tren(vec4(mix(mix(giua,sang,0.55*h),mau_do*0.9+giua*0.3,smoothstep(0.76,0.94,t)*0.6),0.95)*min(day,1.0)*ma2*(0.62+0.4*h)*hien*tat*an_vang,o);
	// vành bện hai sợi, ngả cam rồi đỏ
	float vb=0.0;for(float i=0.0;i<2.0;i+=1.0){float ph=g*13.0+t*3.0+(i<1.0?0.0:3.1416),l=(r-ban_kinh*1.21-ban_kinh*0.085*sin(ph))/1.35;vb+=exp(-l*l)*(0.45+0.55*smoothstep(-0.8,0.6,cos(ph)));}o=tren(vec4(mix(mix(giua,sang,0.3*h),mix(mau_do,giua,0.38),smoothstep(0.55,0.85,t)*0.85+0.15*sin(g*5.0)),0.95)*min(vb,1.0)*smoothstep(-0.10,0.16,t)*(1.0-smoothstep(0.78,0.92,t))*vanh_ben,o);
	// lửa đỏ liếm hai bên vành
	float fl=0.0;for(float i=-1.0;i<2.0;i+=2.0){vec2 q=vec2(p.x*i-ban_kinh*1.12,-(p.y-tam_y));float H=ban_kinh*(i>0.0?1.05:0.66),y=(q.y+6.0)/H,nx=min_hat(vec2(q.x/4.0+i*9.0,(p.y+t*120.0)/7.0));fl+=smoothstep(-0.02,0.12,y)*(1.0-smoothstep(0.55,1.0,y))*(1.0-smoothstep(0.35,1.0,abs(q.x-5.0*sin(y*4.0+t*9.0)*y)/(ban_kinh*0.17*(1.1-y))+(0.5-nx)*0.9));}o=tren(vec4(mix(mau_do,giua,0.20*h),0.88)*min(fl,1.0)*0.80*hien*(1.0-smoothstep(0.78,0.92,t))*lua_do,o);
	// cột sáng: nan mảnh trên mặt trụ, mép trái sáng nhất
	float cao_=smoothstep(0.04,0.42,t),tr=step(abs(x),1.0)*smoothstep(yc+0.5,yc-1.5,p.y);if(abs(x)<1.02){float a=asin(clamp(x,-1.0,1.0)),nn=0.0;for(float i=0.0;i<2.0;i+=1.0){float k=(i<1.0?a:3.1416-a)*9.0+i*20.0,z=o_bam(vec2(floor(k),7.0+i)),z2=o_bam(vec2(floor(k),17.0+i)),f=fract(k)-0.5;nn+=exp(-f*f/0.03)*step(0.36,z)*(1.0-smoothstep((0.45+0.55*z2)*0.72,0.45+0.55*z2,yk/max(cao_,0.05)))*(0.4+0.6*z);}
		float mp=pow(abs(x),5.0)*(x<0.0?1.0:0.5)*(1.0-smoothstep(0.55,0.95,yk));o=cong(o,vec4(mix(giua,sang,0.25),0.78)*min(nn*0.62+mp*0.75+0.13*(1.0-smoothstep(0.3,0.9,yk)),1.0)*tr*mix(1.0,0.35,smoothstep(tam_y-6.0,tam_y+8.0,p.y))*0.74*hien*(1.0-smoothstep(0.72,0.90,t))*cot_sang);}
	// khí vàng bay trong cột
	float kx=(1.0-smoothstep(0.55,1.15,abs(x)))*smoothstep(-0.02,0.12,yk)*(1.0-smoothstep(0.62,0.98,yk));o=cong(o,vec4(mix(giua,sang,0.2),0.72)*kx*smoothstep(0.56,0.76,may(vec2(p.x/13.0,(p.y+t*70.0)/6.0)))*0.72*smoothstep(0.08,0.24,t)*(1.0-smoothstep(0.55,0.98,t))*cot_sang);
	float f2=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+6.0),z2=bam(i*4.3+1.0);vec2 e=p-vec2((z.x-0.5)*ban_kinh*3.1,tam_y-cao_cot*(0.35+0.75*z.y)-10.0*t);f2+=(exp(-dot(e,e)/2.2)+sao4(xoay(0.7854)*e,0.8,3.4))*smoothstep(0.1+0.3*z2.x,0.25+0.3*z2.x,t)*(1.0-smoothstep(0.6+0.25*z2.y,0.75+0.25*z2.y,t));}o=cong(o,vec4(sang,0.95)*min(f2,1.0)*cot_sang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
