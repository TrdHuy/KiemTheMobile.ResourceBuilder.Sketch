shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vệt độc lục bắn lên, chùm tua cong trắng lục xòe ra từ một điểm, sao trắng lấp lánh, tua ngả ngọc rồi lam mà tắt, bóng sẫm phía sau.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 84.0; // Tua xòe rộng
uniform float vet_ban : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt bắn
uniform float tua_cong : hint_range(0.0, 2.0, 0.01) = 1.0; // Tua cong
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao
uniform float bong_sam : hint_range(0.0, 2.0, 0.01) = 1.0; // Bóng sẫm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.30, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.12, 0.78, 0.36); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.93); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.08, 0.70, 0.62); // Màu ngọc
uniform vec3 mau_lam : source_color = vec3(0.12, 0.34, 0.58); // Màu cuối
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,12.0);float r=length(c),hien=smoothstep(0.24,0.34,t),k=ra((t-0.24)/0.30),tat=1.0-smoothstep(0.66,0.96,t),n=may(p/11.0+3.0);vec4 o=vec4(0.0);vec3 m1=mix(mix(sang,mau_ngoc,smoothstep(0.44,0.62,t)),mau_lam,smoothstep(0.64,0.82,t));
	o=vec4(0.12,0.11,0.10,0.66)*(1.0-smoothstep(0.55,1.0,length((c-vec2(0.0,14.0))/vec2(0.70,1.15))/(ban_kinh*0.60)+(0.5-n)*0.3))*0.56*hien*tat*bong_sam;
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),1.6))/max(o.a,0.002));o=vec4(0.0);
	// vệt bắn lên lúc đầu
	float f=0.0;for(float i=0.0;i<54.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+1.0);float s=ra(t/0.30);vec2 a=vec2((z.x-0.5)*mix(10.0,54.0,s)*(1.0-0.6*z.y),mix(58.0,58.0-116.0*z.y,s));vec2 u=xoay((z.x-0.5)*0.8)*(p-a);f+=1.0-smoothstep(0.5,1.2,length(u/vec2(1.1,1.4+4.0*z2.x)));}o=cong(o,vec4(giua*0.4+vec3(0.0,0.62,0.0),0.94)*min(f,1.0)*smoothstep(-0.05,0.02,t)*(1.0-smoothstep(0.22,0.34,t))*vet_ban);
	// tua cong: mỗi tua là cung parabol từ tâm
	float g1=0.0,g2=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+2.0),z2=bam(i*5.3+7.0);float g=(i+z.x*0.8)/34.0*PI2,L=ban_kinh*(0.45+0.72*z.y)*k,cg=(z2.x-0.5)*1.9;vec2 q=xoay(-g)*c;float x=q.x/max(L,1.0),y=q.y-cg*L*0.42*x*x,w=0.32+0.8*max(1.0-x,0.0)*(0.4+0.6*z2.y);g1+=exp(-pow(y/w,2.0))*step(0.0,x)*(1.0-smoothstep(0.86,1.0,x))*(0.45+0.55*z2.y)*(1.0-smoothstep(0.50,0.68,t-0.12*z2.x));
		if(i<11.0){float b=smoothstep(0.62,0.72,x)*(1.0-smoothstep(0.96,1.04,x)),y2=q.y-cg*L*(0.55*x*x+1.3*pow(max(x-0.55,0.0),2.0));g2+=exp(-pow(y2/1.0,2.0))*b;}}
	o=cong(o,vec4(mix(m1,giua,0.25*n),0.80)*min(g1,1.0)*0.86*hien*tat*tua_cong);o=cong(o,vec4(mix(m1,mau_ngoc,0.4),0.88)*min(g2,1.0)*smoothstep(0.34,0.44,t)*(1.0-smoothstep(0.74,0.98,t))*tua_cong);
	float ti=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*2.1+9.0);float g=(i+z.x*0.5)/16.0*PI2;vec2 u=vec2(cos(g),sin(g));float x=dot(c,u),y=abs(dot(c,vec2(-u.y,u.x))),L=ban_kinh*(0.16+0.14*z.y);ti+=(1.0-smoothstep(0.2,1.0,y/(1.7*(1.0-x/L)+0.1)))*step(0.0,x)*step(x,L);}o=cong(o,vec4(mix(m1,mau_ngoc,smoothstep(0.4,0.6,t)*0.5),0.92)*min(ti+0.8*exp(-r*r/40.0),1.0)*hien*(1.0-smoothstep(0.80,1.0,t))*tua_cong);
	float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+5.0),z2=bam(i*4.3+3.0);float g=i*2.39996;vec2 e=c-vec2(cos(g),sin(g))*ban_kinh*(0.12+0.72*z.x)*k;s+=(exp(-dot(e,e)/(2.0+5.0*z2.x))+sao4(e,0.8,1.0+2.6*z2.y))*(0.3+0.7*abs(sin(t*9.0+z2.x*6.3)));}o=cong(o,vec4(1.0,1.0,0.98,0.95)*min(s,1.0)*hien*(1.0-smoothstep(0.60,0.78,t))*sao);COLOR=cuoi(tren(net_chung(o,0.0,1.0,1.0),mem))*COLOR.a;
}
