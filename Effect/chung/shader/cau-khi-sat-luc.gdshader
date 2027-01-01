shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng khí lục nhỏ hạ xuống, sét lục giáng theo, bùng thành cầu khói trắng có dải lục sẫm quấn quanh, đổi lục rồi lam mà tan, sao trắng đọng lại.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 80.0, 1) = 66.0; // Cầu rộng
uniform float vong_nho : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng nhỏ
uniform float set_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Sét lục
uniform float cau_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu khói
uniform float dai_quan : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải quấn
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.16, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.66, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.72); // Màu sáng
uniform vec3 mau_trang : source_color = vec3(0.82, 0.86, 0.82); // Màu cầu đầu
uniform vec3 mau_lam : source_color = vec3(0.14, 0.34, 0.54); // Màu cầu cuối
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,18.0);float r=length(c),n=may(p/10.0+vec2(t,1.0)),no=smoothstep(0.34,0.44,t),k=ra((t-0.34)/0.4),R=ban_kinh*mix(0.72,1.0,k),tat=1.0-smoothstep(0.80,1.0,t),luc=smoothstep(0.54,0.64,t),lam=smoothstep(0.68,0.80,t);vec4 o=vec4(0.0);
	// vòng nhỏ hạ xuống
	vec2 q=xoay(0.4)*(p-vec2(-4.0,mix(-58.0,-20.0,smoothstep(0.10,0.34,t))))/vec2(0.86,1.0);float l=length(q),hv=smoothstep(-0.06,0.05,t)*(1.0-smoothstep(0.34,0.42,t))*vong_nho;o=vec4(giua,0.70)*(exp(-pow((l-15.0)/4.6,2.0))*(0.5+0.6*n)+0.5*exp(-pow((abs(q.x*0.8+q.y*0.3)-6.0)/2.0,2.0))*step(l,15.0)*0.6)*hv;
	// sét lục giáng từ trên
	float f=99.0;vec2 g0=vec2(0.0,14.0);f=min(f,tia_set_d(p,vec2(12.0,-112.0),g0,3.0+floor(t*9.0),5.0));f=min(f,tia_set_d(p,vec2(-34.0,-72.0),vec2(-30.0,-16.0),5.0,4.0));f=min(f,tia_set_d(p,vec2(-30.0,-16.0),g0,7.0+floor(t*9.0),4.0));f=min(f,tia_set_d(p,vec2(52.0,-56.0),vec2(22.0,-14.0),9.0,5.0));f=min(f,tia_set_d(p,vec2(22.0,-14.0),g0,11.0,4.0));float hs=smoothstep(0.16,0.22,t)*(1.0-smoothstep(0.50,0.60,t))*set_luc;o=cong(o,vec4(giua,0.6)*exp(-f*f/12.0)*0.36*hs);o=cong(o,vec4(mix(sang,giua,0.25),0.95)*(1.0-smoothstep(0.2,1.2,f))*hs);o=cong(o,vec4(giua,0.70)*exp(-dot(p-g0,p-g0)/260.0)*0.84*hs*(1.0-no));
	// cầu khói đổi màu
	vec3 m=mix(mix(mau_trang,giua*0.72,luc),mau_lam,lam);float s=r/R;o=cong(o,vec4(m,0.80)*(1.0-smoothstep(0.55,1.05,s+(0.5-n)*0.18))*(0.42+0.5*exp(-dot(c+vec2(4.0,10.0),c+vec2(4.0,10.0))/420.0)+0.25*n)*mix(0.92,0.62,lam)*no*tat*cau_khoi);
	float cu=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 e=xoay(0.6*i-0.5)*(c+vec2(-6.0+5.0*i,14.0-4.0*i));float le=length(e/vec2(1.0,0.90))-R*(0.36+0.13*i),b=mod(atan(e.y,e.x)-t*4.0-i*1.8,PI2)/PI2;cu+=exp(-pow(le/(0.8+1.5*b),2.0))*smoothstep(0.2,0.75,b)*(1.0-smoothstep(0.9,1.0,b));}o=cong(o,vec4(mix(m,vec3(1.0),0.35*(1.0-luc)),0.80)*min(cu,1.0)*0.72*no*tat*cau_khoi);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),1.3))/max(o.a,0.002));o=vec4(0.0);
	// dải lục sẫm quấn quanh
	float d=0.0,dt=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 e=xoay(i<1.0?0.10:(i<2.0?0.75:(i<3.0?-0.35:0.05)))*(c-vec2(0.0,i<1.0?-6.0:(i<3.0?4.0:30.0)))/vec2(1.0,i<1.0?0.40:(i<3.0?0.62:0.34));float Rd=R*(i<3.0?0.76:0.62),le=(length(e)-Rd),b=mod(atan(e.y,e.x)-t*3.6-i*1.5,PI2)/PI2,w=0.9+2.0*sin(b*3.14);float x=(1.0-smoothstep(w*0.5,w*1.15,abs(le)*0.7))*smoothstep(0.08,0.30,b)*(1.0-smoothstep(0.86,1.0,b))*(0.62+0.38*step(0.0,sin(le*3.0)));d=max(d,x);}
	o=tren(vec4(mix(toi,mau_lam*0.7,lam*0.7),0.92)*d*0.66*smoothstep(0.20,0.36,t)*(1.0-smoothstep(0.70,0.90,t))*dai_quan,o);
	float ss=0.0;for(float i=0.0;i<17.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+5.0),z2=bam(i*4.3+3.0);float g=i*0.21-0.1;vec2 e=c-vec2(cos(g),sin(g)*0.72)*R*(0.34+0.56*z.x)+vec2(0.0,6.0-10.0*t);ss+=(exp(-dot(e,e)/(0.9+2.0*z2.x))+sao4(e,0.9,1.0+4.6*z2.y*z2.y))*(0.3+0.7*abs(sin(t*9.0+z2.x*6.3)));}o=cong(o,vec4(1.0,1.0,1.0,0.96)*min(ss,1.0)*smoothstep(0.38,0.48,t)*(1.0-smoothstep(0.88,1.0,t))*sao);COLOR=cuoi(tren(net_chung(o,0.0,1.0,1.0),mem))*COLOR.a;
}
